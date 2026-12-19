import AppKit
import UniformTypeIdentifiers

enum FamilyAlbum {
    static let perPage=6
    static let bounds=NSRect(x:0,y:0,width:680,height:504)
    static func pageCount(_ count:Int)->Int { max(1,(count+perPage-1)/perPage) }
    static var pages:Int { pageCount(Album.entries.count) }
    static func slots(_ page:Int, count n:Int = Album.entries.count) -> [(Int,CGRect)] {
        guard (0..<pageCount(n)).contains(page) else { return [] }
        let start = n-page*perPage
        let count = min(perPage,start)
        var tiles = [(Int,CGRect)]()
        for i in 0..<count {
            let width:CGFloat = count==1 ? 378 : count==2 ? 281 : count==4 ? 233 : 194
            let height:CGFloat = count==1 ? 277 : count==2 ? 207 : 172
            let columns=count==4 ? 2 : 3
            let row=i/columns, col=i%columns
            let placed = min(columns,count-row*columns)
            let origin = (680-CGFloat(placed)*width-CGFloat(placed-1)*16)/2
            let y:CGFloat = count<=3 ? 230-height/2 : (row==0 ? 239 : 50)
            tiles.append((start-1-i,CGRect(x:origin+CGFloat(col)*(width+16),y:y,width:width,height:height)))
        }
        return tiles
    }
    static let evergreen=NSColor.holiday("#103C35")!, parchment=NSColor.holiday("#FFF7E6")!
    static let gilt=NSColor.holiday("#DBB77E")!, cranberry=NSColor.holiday("#9C3731")!
    private static func text(_ caption:String, _ font:NSFont,_ ink:NSColor,at p:CGPoint,w:CGFloat, tracking:CGFloat=0) {
        let paragraph=NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineBreakMode = .byTruncatingTail
        var type=font
        let start=font.pointSize
        while type.pointSize > start*0.72 && (caption as NSString).size(withAttributes:[.font:type,.kern:tracking]).width>w {
            type=NSFontManager.shared.convert(type,toSize:type.pointSize-0.5)
        }
        (caption as NSString).draw(in:NSRect(x:p.x-w/2,y:p.y-(type.ascender-type.descender)/2,width:w,height:type.ascender-type.descender+3),
                                    withAttributes:[.font:type,.paragraphStyle:paragraph,.foregroundColor:ink,.kern:tracking])
    }
    private static func sprig(_ c:CGContext,_ x:CGFloat,_ y:CGFloat, _ sign:CGFloat) {
        c.saveGState(); defer { c.restoreGState() }
        c.translateBy(x:x,y:y)
        c.scaleBy(x:sign,y:1)
        c.setLineWidth(1.4)
        c.setLineCap(.round)
        c.setStrokeColor(gilt.cgColor)
        c.move(to:CGPoint(x:0,y:0)); c.addQuadCurve(to:CGPoint(x:88,y:8),control:CGPoint(x:40,y:-8)); c.strokePath()
        for i in 0..<16 {
            let t=CGFloat(i)/16
            let x=3+84*t
            let y=24*t*t-16*t
            c.setStrokeColor(Ink.rgb(i%3==0 ? 0xB2CEA6:0x75A992,0.99))
            for v:CGFloat in [-1,1] {
                c.move(to:CGPoint(x:x,y:y))
                c.addLine(to:CGPoint(x:x+8+4*t,y:y+(6+5*sin(t*3))*v+3*t)); c.strokePath()
            }
        }
        for (x,y):(CGFloat,CGFloat) in [(16,1),(24,-4),(30,3)] {
            c.setFillColor(Ink.rgb(0xBD4542))
            c.fillEllipse(in:NSRect(x:x-4,y:y-4,width:8,height:8))
            c.setFillColor(Ink.rgb(0xFFB79A))
            c.fillEllipse(in:NSRect(x:x-1,y:y+0.4,width:2.2,height:2.2))
        }
    }
    static func drawIndex(page:Int,count:Int = Album.entries.count) {
        guard let c=NSGraphicsContext.current?.cgContext else { return }
        c.saveGState(); defer { c.restoreGState() }
        NSGradient(starting:NSColor.holiday("#072C28")!,ending:NSColor.holiday("#1D5045")!)?.draw(in:bounds,angle:83)
        c.setFillColor(Ink.rgb(0xDFC68D,0.043))
        for y in stride(from:4,to:504,by:5) {
            c.fill(CGRect(x:0,y:CGFloat(y),width:680,height:0.5))
        }
        for inset:CGFloat in [9,13] {
            let path=NSBezierPath(roundedRect:bounds.insetBy(dx:inset,dy:inset),xRadius:9,yRadius:9)
            gilt.withAlphaComponent(inset==9 ? 0.85:0.50).setStroke()
            path.lineWidth=inset==9 ? 1.4:0.7
            path.stroke()
        }
        sprig(c,184,451,-1); sprig(c,496,451,1)
        text("The Christmas album",NSFont(name:"Baskerville-SemiBold",size:29) ?? .systemFont(ofSize:27,weight:.semibold),
             parchment,at:CGPoint(x:340,y:453),w:293)
        let countLabel = String(format:"%02d   /   %02d",page+1,pageCount(count))
        text("✦     "+countLabel+"     ✦",.monospacedSystemFont(ofSize:11,weight:.medium),gilt,at:CGPoint(x:340,y:29),w:265,tracking:2)
        for (index,rect) in slots(page,count:count) {
            let entry=Album.entries[index]
            c.saveGState()
            c.setShadow(offset:CGSize(width:1,height:-3),blur:6,color:Ink.rgb(0x031611,0.63))
            parchment.setFill()
            NSBezierPath(roundedRect:rect,xRadius:2,yRadius:2).fill()
            c.restoreGState()
            let large = rect.width>250
            let rim:CGFloat=large ? 10:7
            let image=CGRect(x:rect.minX+rim,y:rect.minY+(large ? 72:58),width:rect.width-rim*2,height:rect.height-(large ? 72:58)-rim)
            c.saveGState()
            c.clip(to:image)
            c.setFillColor(evergreen.cgColor); c.fill(image)
            if let photo=entry.image {
                let scale=max(image.width/photo.size.width,image.height/photo.size.height)
                let w=photo.size.width*scale, h=photo.size.height*scale
                photo.draw(in:NSRect(x:image.midX-w/2,y:image.midY-h/2,width:w,height:h))
            }
            c.restoreGState()
            for sign:CGFloat in [-1,1] {
                let x = sign<0 ? rect.minX : rect.maxX
                let y = rect.maxY
                c.setFillColor(Ink.rgb(0xCC9F60))
                c.move(to:CGPoint(x:x,y:y))
                c.addLine(to:CGPoint(x:x-sign*19,y:y))
                c.addLine(to:CGPoint(x:x,y:y-19))
                c.closePath(); c.fillPath()
                c.setStrokeColor(Ink.rgb(0xFFE1A7))
                c.setLineWidth(0.8)
                c.move(to:CGPoint(x:x-sign*15,y:y-2))
                c.addLine(to:CGPoint(x:x-sign*2,y:y-15))
                c.strokePath()
            }
            let label="V"+entry.version+"   ·   "+entry.date.uppercased()
            text(label,.monospacedSystemFont(ofSize:large ? 11:9,weight:.medium),cranberry,
                 at:CGPoint(x:rect.midX,y:rect.minY+(large ? 17:14)),w:rect.width-8,tracking:large ? 0.75:0.25)
            text(entry.title,NSFont(name:"Baskerville-SemiBold",size:large ? 23:17) ?? .systemFont(ofSize:16,weight:.semibold),evergreen,
                 at:CGPoint(x:rect.midX,y:rect.minY+(large ? 43:35)),w:rect.width-12)
        }
    }
    static func indexPNG(page:Int) throws -> Data {
        guard (1...pages).contains(page) else { throw LightError("no_page","Choose a page from 1 to \(pages).","page") }
        Studio.start()
        return try Studio.bitmap(width:680,height:504,scale:2) { _ in drawIndex(page:page-1) }
    }

    /// Recompose a historical spread even as new entries join the archive.
    static func spread(through version:String) throws -> Data {
        Studio.start()
        guard let end=Album.entries.firstIndex(where: { $0.version==version }) else {
            throw LightError("no_card","Find a version with lights album list.")
        }
        let sheet=try Studio.rawImage(width:680,height:504,scale:2) { _ in drawIndex(page:0,count:end+1) }
        let face=try card(end,scale:2)
        let page:CGImage
        if end>0 {
            let turn=LeafTurn(first:try card(end-1,scale:2),last:face,backwards:false)
            guard let leaf=turn.image(0.635) else { throw LightError("render","Cannot draw page fold.") }
            page=leaf
        } else { page=face }
        return try Studio.bitmap(width:604,height:266,scale:2) { c in
            NSGradient(starting:NSColor.holiday("#4C1120")!,ending:NSColor.holiday("#993D3A")!)?.draw(
                in:CGRect(x:0,y:0,width:604,height:266),angle:74)
            c.interpolationQuality = .high
            for row in stride(from:1,to:267,by:3) {
                c.setFillColor(Ink.rgb(0xFCDE97,0.043))
                c.fill(CGRect(x:0,y:CGFloat(row),width:604,height:0.5))
            }
            c.setLineWidth(0.8)
            c.setStrokeColor(Ink.rgb(0xE5BB83,0.9))
            c.setLineDash(phase:0,lengths:[3,2])
            c.addPath(CGPath(roundedRect:CGRect(x:6,y:6,width:592,height:254),cornerWidth:6,cornerHeight:6,transform:nil))
            c.strokePath()
            c.setLineDash(phase:0,lengths:[])
            let w:CGFloat=281, h=w*504/680
            for (picture,x) in [(sheet,CGFloat(16)),(page,CGFloat(307))] {
                c.saveGState()
                let mat=CGRect(x:x,y:(266-h)/2,width:w,height:h)
                c.setShadow(offset:CGSize(width:2,height:-5),blur:9,color:Ink.rgb(0x210515,0.77))
                c.setFillColor(Ink.rgb(0xDEB97F))
                c.fill(mat.insetBy(dx:-1.75,dy:-1.75))
                c.restoreGState()
                for i in 1...3 {
                    c.setFillColor(Ink.rgb(i%2==0 ? 0xDAB684:0xAF8159))
                    c.fill(CGRect(x:x,y:mat.minY-CGFloat(i)-1.5,width:w,height:1.2))
                }
                c.draw(picture,in:mat)
            }
            for y:CGFloat in [62,74,192,204] {
                c.setLineWidth(3)
                c.setLineCap(.round)
                c.setStrokeColor(Ink.rgb(0x684121))
                c.move(to:CGPoint(x:295,y:y-0.3)); c.addQuadCurve(to:CGPoint(x:309,y:y-0.3),control:CGPoint(x:302,y:y+2))
                c.strokePath()
                c.setLineWidth(1.8)
                c.setStrokeColor(Ink.rgb(0xFCE0A6))
                c.move(to:CGPoint(x:295,y:y+0.3)); c.addQuadCurve(to:CGPoint(x:309,y:y+0.3),control:CGPoint(x:302,y:y+2.8))
                c.strokePath()
            }
        }
    }

    static func card(_ index:Int,scale:Int=1) throws -> CGImage {
        guard Album.entries.indices.contains(index) else { throw LightError("no_card","Unknown card.") }
        let card=Letterpress(index:index)
        guard card.photo != nil else { throw LightError("no_picture","Missing album photograph.") }
        return try Studio.rawImage(width:680,height:504,scale:scale) { _ in card.draw(bounds) }
    }
}

// The active page wraps around a cylinder tilted toward the upper right.
// Work in coordinates along and across the fold. The shadow falls only on
// the page below. This also renders in a process with no visible windows.
final class LeafTurn {
    private let front, back:CGImage
    private let backwards:Bool
    init(first:CGImage,last:CGImage,backwards:Bool) {
        self.backwards=backwards
        front=backwards ? last:first
        back=backwards ? first:last
    }
    func image(_ fraction:Double)->CGImage? {
        let t=CGFloat(min(1,max(0,backwards ? 1-fraction:fraction)))
        if t==0 { return front }
        if t==1 { return back }
        let w=CGFloat(front.width), h=CGFloat(front.height)
        let sheet=CGRect(x:0,y:0,width:w,height:h)
        guard let c=CGContext(data:nil,width:front.width,height:front.height,bitsPerComponent:8,bytesPerRow:0,
                              space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        c.interpolationQuality = .medium
        c.draw(back,in:sheet)
        let a:CGFloat=0.34 + 0.08*sin(t * .pi)
        let cs=cos(a), sn=sin(a)
        let width=w*cs+h*sn
        let radius=w*0.052*sin(.pi*t)
        let hinge=width*(1-t)-radius*t
        let edge=hinge+radius
        let full=radius * .pi
        let cut=hinge+full/2
        let projection=CGAffineTransform(rotationAngle:-a)
        let corners=[CGPoint(x:0,y:0),CGPoint(x:w,y:0),CGPoint(x:w,y:h),CGPoint(x:0,y:h)].map { $0.applying(projection) }
        c.rotate(by:a)
        func band(_ x:CGFloat,_ end:CGFloat)->CGRect { CGRect(x:x,y:-w,width:end-x,height:w+h) }
        func shade(_ start:CGFloat,_ stop:CGFloat,_ colors:[CGColor],_ at:[CGFloat]) {
            guard let g=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:colors as CFArray,locations:at) else { return }
            c.drawLinearGradient(g,start:CGPoint(x:start,y:0),end:CGPoint(x:stop,y:0),options:[])
        }
        shade(edge,edge+radius*2,[Ink.rgb(0x201308,0.47),Ink.rgb(0x24180C,0.16),Ink.rgb(0x24180C,0)],[0,0.31,1])
        c.saveGState()
        c.clip(to:band(0,edge))
        c.rotate(by:-a)
        c.draw(front,in:sheet)
        c.restoreGState()
        // Compress the picture into the leading quarter cylinder.
        c.saveGState()
        c.setShouldAntialias(false)
        let n=16
        for i in 0..<n {
            let x0=CGFloat(i)/CGFloat(n), x1=CGFloat(i+1)/CGFloat(n)
            let start=hinge+radius*sin(x0 * .pi/2)
            let end=hinge+radius*sin(x1 * .pi/2)
            let from=hinge+full*x0/2
            if end<=start || from>=width { continue }
            c.saveGState()
            c.clip(to:band(start,end))
            c.translateBy(x:start,y:0)
            c.scaleBy(x:(end-start)/(full/(2*CGFloat(n))),y:1)
            c.translateBy(x:-from,y:0)
            c.rotate(by:-a)
            c.draw(front,in:sheet)
            c.restoreGState()
        }
        c.restoreGState()
        shade(hinge,edge,[Ink.rgb(0xFEFAEF,0),Ink.rgb(0xFFFBE3,0.28),Ink.rgb(0x3C270E,0.46)],[0,0.53,1])
        var outline=[CGPoint]()
        func project(_ p:CGPoint)->CGPoint {
            let d=p.x-hinge
            return CGPoint(x:hinge+(d<full ? radius*sin(d/radius) : full-d),y:p.y)
        }
        for i in 0..<4 {
            let p=corners[i], q=corners[(i+1)%4]
            if max(p.x,q.x) < cut { continue }
            func between(_ f:CGFloat)->CGPoint { CGPoint(x:p.x+f*(q.x-p.x),y:p.y+f*(q.y-p.y)) }
            let start:CGFloat=p.x>=cut ? 0 : (cut-p.x)/(q.x-p.x)
            let end:CGFloat=q.x>=cut ? 1 : (cut-p.x)/(q.x-p.x)
            let steps=max(1,Int(ceil(abs((end-start)*(q.x-p.x))/(w/180))))
            for j in 0...steps { outline.append(project(between(start+(end-start)*CGFloat(j)/CGFloat(steps)))) }
        }
        if outline.count>2 {
            let path=CGMutablePath()
            path.addLines(between:outline); path.closeSubpath()
            c.saveGState()
            c.setShadow(offset:CGSize(width:-radius*0.27,height:-radius*0.32),blur:radius*0.88,color:Ink.rgb(0x251002,0.5))
            c.setFillColor(Ink.rgb(0xF4E3C2))
            c.addPath(path); c.fillPath()
            c.restoreGState()
            c.addPath(path); c.clip()
            // A double gilt rule on the reverse of each card.
            c.saveGState()
            c.translateBy(x:2*hinge+full,y:0)
            c.scaleBy(x:-1,y:1)
            c.rotate(by:-a)
            for inset in [w*0.013,w*0.018] {
                c.setStrokeColor(Ink.rgb(0xAC8039,0.77)); c.setLineWidth(w/890)
                c.stroke(sheet.insetBy(dx:inset,dy:inset))
            }
            c.restoreGState()
            shade(2*hinge+full-width,edge,[Ink.rgb(0x9C6732,0.16),Ink.rgb(0xFFFCED,0.51),Ink.rgb(0xFDF7EA,0)],[0,0.28,1])
            shade(hinge-radius*1.7,edge,[Ink.rgb(0x815529,0),Ink.rgb(0xA27034,0.23),Ink.rgb(0x4B3219,0.48),Ink.rgb(0xF8E9CF,0.66)],[0,0.56,0.92,1])
        }
        return c.makeImage()
    }
}

final class TurnOverlay:NSView {
    private var turn:LeafTurn?
    private var start=0.0
    private var timer:Timer?
    private var current:CGImage?
    private(set) var frameCount=0
    var isPlaying:Bool { timer != nil }
    override func hitTest(_ point:NSPoint)->NSView? { nil }
    override func draw(_ dirtyRect:NSRect) {
        if let current { NSGraphicsContext.current?.cgContext.draw(current,in:bounds) }
    }
    func stop() {
        timer?.invalidate()
        timer=nil
        turn=nil
        current=nil
        isHidden=true
    }
    func display(_ image:CGImage) {
        isHidden=false
        current=image
        needsDisplay=true
        frameCount+=1
    }
    func animate(_ turn:LeafTurn) {
        stop()
        frameCount=0
        guard let first=turn.image(0) else { return }
        self.turn=turn
        display(first)
        start=ProcessInfo.processInfo.systemUptime
        let loop=Timer(timeInterval:1.0/60,repeats:true) { [weak self] timer in
            guard let self,let flip=self.turn else { timer.invalidate(); return }
            let t=(ProcessInfo.processInfo.systemUptime-self.start)/0.53
            guard t<1, let frame=flip.image(t*t*(3-2*t)) else { self.stop(); return }
            self.display(frame)
        }
        timer=loop
        RunLoop.main.add(loop,forMode:.common)
    }
}

final class AlbumPanel:NSPanel {
    var navigate:((Int)->Void)?
    var closeIndex:(()->Bool)?
    override func keyDown(with event:NSEvent) {
        if event.modifierFlags.intersection([.command,.control,.option]).isEmpty {
            switch event.keyCode {
            case 123,126: navigate?(-1); return
            case 124,125: navigate?(1); return
            case 53: if closeIndex?() == true { return }
            default: break
            }
        }
        super.keyDown(with:event)
    }
    override func swipe(with event:NSEvent) {
        guard abs(event.deltaX)>0 else { super.swipe(with:event); return }
        navigate?(event.deltaX>0 ? -1 : 1)
    }
}

final class AlbumTile:NSButton {
    override func resetCursorRects() { addCursorRect(bounds,cursor:.pointingHand) }
    override func draw(_ dirtyRect:NSRect) {
        if isHighlighted || window?.firstResponder === self {
            NSColor.controlAccentColor.setStroke()
            let ring=NSBezierPath(roundedRect:bounds.insetBy(dx:1,dy:1),xRadius:4,yRadius:4)
            ring.lineWidth=3
            ring.stroke()
        }
    }
}

final class IndexBoard:NSView {
    var didChoose:((Int)->Void)?
    private(set) var tiles=[AlbumTile]()
    private(set) var page=0
    override init(frame:NSRect) {
        super.init(frame:frame)
        setAccessibilityLabel("Album index")
    }
    required init?(coder:NSCoder) { fatalError("not used") }
    func open(_ page:Int) {
        guard (0..<FamilyAlbum.pages).contains(page) else { return }
        self.page=page
        tiles.forEach { $0.removeFromSuperview() }
        tiles=[]
        for (index,rect) in FamilyAlbum.slots(page) {
            let entry=Album.entries[index]
            let button=AlbumTile(frame:rect)
            button.tag=index
            button.target=self
            button.action = #selector(choose(_:))
            button.setButtonType(.momentaryChange)
            button.isBordered=false
            button.title=""
            button.setAccessibilityLabel("\(entry.title), version \(entry.version), \(entry.date)")
            button.toolTip=entry.caption
            addSubview(button)
            tiles.append(button)
        }
        needsDisplay=true
    }
    @objc func choose(_ sender:NSButton) { didChoose?(sender.tag) }
    override func draw(_ dirtyRect:NSRect) { FamilyAlbum.drawIndex(page:page) }
}
