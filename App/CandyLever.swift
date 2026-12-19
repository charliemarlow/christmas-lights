import AppKit
import QuartzCore

enum CandyLever {
    static func icon(on:Bool) -> NSImage {
        let image = NSImage(size:NSSize(width:30,height:20),flipped:false) { _ in
            guard let c = NSGraphicsContext.current?.cgContext else { return false }
            let ivory = NSColor(srgbRed:1,green:0.96,blue:0.88,alpha:1)
            let red = NSColor(srgbRed:0.87,green:0.09,blue:0.16,alpha:1)
            let darkRed = NSColor(srgbRed:0.48,green:0.04,blue:0.10,alpha:1)
            func fill(_ rect:CGRect, _ radius:CGFloat, _ color:NSColor) {
                c.setFillColor(color.cgColor)
                c.addPath(CGPath(roundedRect:rect,cornerWidth:radius,cornerHeight:radius,transform:nil))
                c.fillPath()
            }
            fill(CGRect(x:1.5,y:2,width:27,height:7.5),3,darkRed)
            fill(CGRect(x:2,y:3.1,width:26,height:7.5),3,ivory)
            fill(CGRect(x:10.6,y:5.7,width:8.8,height:3.6),1.7,darkRed)
            c.saveGState()
            c.translateBy(x:15,y:7.4)
            c.rotate(by:on ? -0.48 : 0.58)
            let lever = CGRect(x:-2.3,y:0,width:4.6,height:10.7)
            let leverPath = CGPath(roundedRect:lever,cornerWidth:2.1,cornerHeight:2.1,transform:nil)
            c.addPath(leverPath); c.clip()
            c.setFillColor(ivory.cgColor); c.fill(lever)
            c.setStrokeColor(red.cgColor); c.setLineWidth(2.0)
            for y:CGFloat in [0.8,4.5,8.2,11.9] {
                c.move(to:CGPoint(x:-3,y:y-1.4))
                c.addLine(to:CGPoint(x:3,y:y+1.2))
            }
            c.strokePath()
            c.setStrokeColor(darkRed.withAlphaComponent(0.48).cgColor); c.setLineWidth(0.65)
            c.addPath(leverPath); c.strokePath()
            c.restoreGState()
            let status = on ? NSColor(srgbRed:0.12,green:0.65,blue:0.30,alpha:1) : NSColor(srgbRed:0.83,green:0.14,blue:0.20,alpha:1)
            fill(CGRect(x:on ? 22.8 : 4.6,y:5.2,width:2.9,height:2.9),1.45,status)
            return true
        }
        image.isTemplate = false
        return image
    }
}
