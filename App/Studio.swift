import AppKit
import QuartzCore

enum Studio {
    static func start() {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.accessory)
    }
    static func rawImage(width: Int, height: Int, scale: Int, draw: (CGContext) -> Void) throws -> CGImage {
        let pixelWidth = width * scale, pixelHeight = height * scale
        guard let c = CGContext(data:nil, width:pixelWidth, height:pixelHeight, bitsPerComponent:8, bytesPerRow:0,
                                space:CGColorSpace(name:CGColorSpace.sRGB)!, bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else {
            throw LightError("render","Cannot allocate the preview image.")
        }
        c.scaleBy(x:CGFloat(scale),y:CGFloat(scale))
        let graphics = NSGraphicsContext(cgContext:c,flipped:false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = graphics
        draw(c)
        NSGraphicsContext.restoreGraphicsState()
        guard let image=c.makeImage() else { throw LightError("render","Cannot finish the image.") }
        return image
    }
    static func bitmap(width: Int, height: Int, scale: Int, draw: (CGContext) -> Void) throws -> Data {
        let image=try rawImage(width:width,height:height,scale:scale,draw:draw)
        guard let data = NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:]) else {
            throw LightError("render","Could not encode preview.")
        }
        return data
    }

    static func write(_ bytes: Data, to url: URL) throws {
        do { try bytes.write(to:url, options:.withoutOverwriting) }
        catch { throw LightError("cannot_create","Choose a new, writable PNG filename.") }
    }

    static func still(_ stage: HolidayStage, scale: Int = 2) throws -> CGImage {
        stage.layoutSubtreeIfNeeded()
        stage.northern.paintIfNeeded()
        stage.displayIfNeeded()
        return try rawImage(width:Int(stage.bounds.width),height:Int(stage.bounds.height),scale:scale) { c in
            for view in stage.subviews where !view.isHidden {
                c.saveGState()
                if view === stage.lights {
                    c.beginTransparencyLayer(auxiliaryInfo:nil)
                    stage.lights.draw(stage.lights.bounds)
                    c.endTransparencyLayer()
                } else {
                    view.layer?.displayIfNeeded()
                    view.layer?.render(in:c)
                }
                c.restoreGState()
            }
            if !stage.tool.layer.isHidden, let image = stage.tool.art {
                c.draw(image,in:stage.tool.layer.frame)
            }
        }
    }

    static func snapshot(_ stage: HolidayStage, scale: Int = 2) throws -> Data {
        let image=try still(stage,scale:scale)
        guard let data=NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:]) else {
            throw LightError("render","Could not encode preview.")
        }
        return data
    }
    static func render(look: Look, width: Int, height: Int, time: Double, scale: Int, to url: URL) throws {
        let scene=Recording(look:look,width:width,height:height)
        scene.advance(time)
        try write(snapshot(scene.stage,scale:scale),to:url)
    }
}

// One invisible stage per export. All frames share the same snow, theatre,
// embers and flights. No display capture and no sound engine.
final class Recording {
    let host:NSPanel
    let stage:HolidayStage
    init(look:Look,width:Int,height:Int) {
        Studio.start()
        let frame=NSRect(x:0,y:0,width:width,height:height)
        host=NSPanel(contentRect:frame,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        stage=HolidayStage(frame:frame)
        host.contentView=stage
        stage.northern.postponePaint=true
        stage.apply(look)
        stage.layoutSubtreeIfNeeded()
    }
    func advance(_ seconds:Double) {
        let n=Int(ceil(seconds*60))
        for i in 0..<max(1,n) {
            autoreleasepool {
                stage.frame(n>0 ? max(0,min(1/60.0,seconds-Double(i)/60)):0)
                if i%60==0 { CATransaction.flush() }
            }
        }
    }
    func image() throws -> CGImage { try Studio.still(stage,scale:1) }
}
