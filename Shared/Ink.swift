import AppKit
import QuartzCore

// Small vector drawings are rasterized once at Retina scale. Animated instances
// reuse the same surfaces, so a dense forest doesn't redraw thousands of paths.
struct Ink {
    typealias Point = (CGFloat, CGFloat)
    let c: CGContext
    static func rgb(_ hex:UInt32, _ alpha: CGFloat = 1) -> CGColor {
        CGColor(srgbRed:CGFloat((hex>>16)&255)/255,green:CGFloat((hex>>8)&255)/255,blue:CGFloat(hex&255)/255,alpha:alpha)
    }
    static func bitmap(_ width:Int,_ height:Int,scale:Int = 2,paint:(Ink)->Void) -> CGImage {
        let context = CGContext(data:nil,width:width*scale,height:height*scale,bitsPerComponent:8,bytesPerRow:0,
            space:CGColorSpace(name:CGColorSpace.sRGB)!, bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.scaleBy(x:CGFloat(scale),y:CGFloat(scale))
        context.setLineCap(.round); context.setLineJoin(.round)
        paint(Ink(c:context))
        return context.makeImage()!
    }
    func rgb(_ hex:UInt32,_ alpha:CGFloat = 1) -> CGColor { Self.rgb(hex,alpha) }
    func rect(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ color:CGColor,_ radius:CGFloat = 0) {
        c.setFillColor(color)
        let box = CGRect(x:x,y:y,width:w,height:h)
        if radius > 0 { c.addPath(CGPath(roundedRect:box,cornerWidth:radius,cornerHeight:radius,transform:nil)); c.fillPath() }
        else { c.fill(box) }
    }
    func dot(_ x:CGFloat,_ y:CGFloat,_ radius:CGFloat,_ color:CGColor) {
        ellipse(x,y,radius,radius,color)
    }
    func ellipse(_ x:CGFloat,_ y:CGFloat,_ rx:CGFloat,_ ry:CGFloat,_ color:CGColor) {
        c.setFillColor(color)
        c.fillEllipse(in:CGRect(x:x-rx,y:y-ry,width:2*rx,height:2*ry))
    }
    func path(_ points:[Point]) {
        guard let p = points.first else { return }
        c.move(to:CGPoint(x:p.0,y:p.1))
        for p in points.dropFirst() { c.addLine(to:CGPoint(x:p.0,y:p.1)) }
    }
    func poly(_ points:[Point],_ color:CGColor) {
        c.setFillColor(color); path(points); c.closePath(); c.fillPath()
    }
    func line(_ points:[Point],_ color:CGColor,_ width:CGFloat) {
        c.setStrokeColor(color); c.setLineWidth(width); path(points); c.strokePath()
    }
    func glow(_ x:CGFloat,_ y:CGFloat,_ radius:CGFloat,_ color:CGColor) {
        let colors = [color,color.copy(alpha:0)!]
        guard let gradient = CGGradient(colorsSpace:CGColorSpace(name:CGColorSpace.sRGB),colors:colors as CFArray,locations:[0,1]) else { return }
        let point = CGPoint(x:x,y:y)
        c.drawRadialGradient(gradient,startCenter:point,startRadius:0,endCenter:point,endRadius:radius,options:[])
    }
    func star(_ x:CGFloat,_ y:CGFloat,_ size:CGFloat,_ color:CGColor) {
        var points = [Point]()
        for i in 0..<8 {
            let a = Double(i)*Double.pi/4
            let r = i%2 == 0 ? size : size*0.29
            points.append((x+cos(a)*r,y+sin(a)*r))
        }
        poly(points,color)
    }
    func withTransform(x:CGFloat = 0,y:CGFloat = 0,scaleX:CGFloat = 1,scaleY:CGFloat = 1,angle:CGFloat = 0,_ draw:()->Void) {
        c.saveGState()
        c.translateBy(x:x,y:y)
        c.rotate(by:angle)
        c.scaleBy(x:scaleX,y:scaleY)
        draw()
        c.restoreGState()
    }
}

struct WinterRandom {
    var state: UInt64
    init(_ seed:Int) { state = UInt64(truncatingIfNeeded:seed) &+ 0x935292b2 }
    mutating func next() -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((state >> 36) & 0xFFFFFF) / 16777216
    }
    mutating func range(_ a:CGFloat,_ b:CGFloat) -> CGFloat { a+(b-a)*next() }
}
