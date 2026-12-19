import AppKit

/// Local AppKit events only. No global cursor hooks, event taps or pointer warps.
final class GlassGrid:NSView {
    weak var desk:GlassWindow?
    var mark:GlassOutline.Point?
    private var grabbed=false
    var scale:CGFloat { min(bounds.width,bounds.height)/13.4 }
    override var acceptsFirstResponder:Bool { true }
    override func resetCursorRects() { addCursorRect(bounds,cursor:.crosshair) }
    func screen(_ p:CGPoint)->CGPoint { CGPoint(x:bounds.midX-scale*p.x,y:bounds.midY-scale*p.y) }
    func local(_ p:CGPoint)->CGPoint {
        let factor:CGFloat=desk?.snap.state == .on ? 4:100
        func clamp(_ n:CGFloat)->CGFloat { min(6,max(-6,(n*factor).rounded()/factor)) }
        return CGPoint(x:clamp((bounds.midX-p.x)/scale),y:clamp((bounds.midY-p.y)/scale))
    }
    func nearest(_ p:CGPoint)->GlassOutline.Point? {
        guard let desk else { return nil }
        var best:GlassOutline.Point?
        var distance:CGFloat=14
        for ref in desk.art.outline.refs {
            let q=screen(desk.art.outline.value(ref))
            let d=hypot(q.x-p.x,q.y-p.y)
            if d<distance { distance=d;best=ref }
        }
        return best
    }
    override func mouseDown(with event:NSEvent) {
        guard let desk else { return }
        window?.makeFirstResponder(self)
        let p=convert(event.locationInWindow,from:nil)
        if let ref=nearest(p) {
            desk.select(ref)
            desk.beginDrag()
            grabbed=true
        } else if event.clickCount>=2 {
            desk.splitNearest(local(p),within:15/scale)
        }
    }
    override func mouseDragged(with event:NSEvent) {
        guard grabbed else { return }
        desk?.drag(local(convert(event.locationInWindow,from:nil)))
    }
    override func mouseUp(with event:NSEvent) {
        if grabbed { desk?.endDrag() }
        grabbed=false
    }
    override func keyDown(with event:NSEvent) {
        let delta:CGFloat=event.modifierFlags.contains(.shift) ? 0.5:0.1
        switch event.keyCode {
        case 123:desk?.nudge(delta,0)
        case 124:desk?.nudge(-delta,0)
        case 125:desk?.nudge(0,delta)
        case 126:desk?.nudge(0,-delta)
        case 51,117:desk?.removeRow()
        default:super.keyDown(with:event)
        }
    }
    override func draw(_ dirtyRect:NSRect) {
        guard let desk,let c=NSGraphicsContext.current?.cgContext else { return }
        let model=desk.art.outline
        c.saveGState();defer { c.restoreGState() }
        NSBezierPath(roundedRect:bounds,xRadius:10,yRadius:10).addClip()
        NSGradient(starting:NSColor.holiday("#112438")!,ending:NSColor.holiday("#193951")!)?.draw(in:bounds,angle:100)
        func line(_ p:CGPoint,_ q:CGPoint) {
            c.move(to:screen(p));c.addLine(to:screen(q));c.strokePath()
        }
        for i in -6...6 {
            c.setStrokeColor(Ink.rgb(0xAECFDF,i==0 ? 0.39 : 0.11))
            c.setLineWidth(i==0 ? 1.4:0.75)
            line(CGPoint(x:i,y:-6),CGPoint(x:i,y:6))
            line(CGPoint(x:-6,y:i),CGPoint(x:6,y:i))
        }
        c.saveGState()
        c.translateBy(x:bounds.midX,y:bounds.midY)
        c.scaleBy(x:-scale,y:-scale)
        c.setFillColor(Ink.rgb(0x7891A1,0.31))
        c.fill(CGRect(x:-1.55,y:-5.6,width:3.1,height:3.6))
        for j in 0..<3 { c.fill(CGRect(x:-1.75,y:-5.24+Double(j)*0.55,width:3.5,height:0.17)) }
        c.addPath(model.path)
        c.setFillColor(desk.art.color.withAlphaComponent(0.33).cgColor)
        c.setStrokeColor(desk.art.color.blended(withFraction:0.35,of:.white)?.cgColor ?? NSColor.white.cgColor)
        c.setLineWidth(2.2/scale)
        c.drawPath(using:.fillStroke)
        c.restoreGState()
        c.setStrokeColor(Ink.rgb(0xFDCF73,0.82))
        c.setLineWidth(1.15);c.setLineDash(phase:0,lengths:[4,4])
        for i in model.parts.indices.dropFirst() where model.parts[i].count>=4 {
            let z=model.endpoint(i)
            line(model.value(model.endpoint(i-1)),model.value(.init(segment:i,pair:0)))
            line(model.value(z),model.value(.init(segment:i,pair:z.pair-1)))
        }
        c.setLineDash(phase:0,lengths:[])
        func dot(_ ref:GlassOutline.Point,_ focus:Bool) {
            let q=screen(model.value(ref))
            let anchor=model.endpoint(ref.segment)==ref
            let r:CGFloat=focus ? 6.6:(anchor ? 5:4.5)
            let rect=CGRect(x:q.x-r,y:q.y-r,width:r*2,height:r*2)
            c.setLineWidth(1.4)
            c.setStrokeColor(Ink.rgb(0x0E2330))
            c.setFillColor(Ink.rgb(focus ? 0xFF755A:(anchor ? 0xF6F7F3:0xFFD88C)))
            if focus {
                c.setStrokeColor(Ink.rgb(0xFFF2BC))
                c.strokeEllipse(in:rect.insetBy(dx:-3,dy:-3))
            }
            if anchor { c.addEllipse(in:rect) } else { c.addRect(rect) }
            c.drawPath(using:.fillStroke)
        }
        for ref in model.refs where ref != mark { dot(ref,false) }
        if let mark,model.contains(mark) { dot(mark,true) }
        let style:[NSAttributedString.Key:Any]=[.font:NSFont.monospacedSystemFont(ofSize:10,weight:.medium),
                                                .foregroundColor:NSColor.holiday("#CCE4EE")!,.kern:1.0]
        ("CORD" as NSString).draw(at:CGPoint(x:16,y:bounds.height-20),withAttributes:style)
        ("+Y ↓" as NSString).draw(at:CGPoint(x:16,y:8),withAttributes:style)
        ("← +X" as NSString).draw(at:CGPoint(x:bounds.width-49,y:8),withAttributes:style)
    }
}
