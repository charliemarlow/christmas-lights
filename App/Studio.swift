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

    static func snapshot(_ stage: HolidayStage, scale: Int = 2) throws -> Data {
        stage.layoutSubtreeIfNeeded()
        stage.displayIfNeeded()
        return try bitmap(width:Int(stage.bounds.width),height:Int(stage.bounds.height),scale:scale) { c in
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
    static func render(look: Look, width: Int, height: Int, time: Double, scale: Int, to url: URL) throws {
        start()
        let frame = NSRect(x:0,y:0,width:width,height:height)
        let panel = NSPanel(contentRect:frame,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        let stage = HolidayStage(frame:frame)
        panel.contentView = stage
        stage.apply(look)
        stage.layoutSubtreeIfNeeded()
        // Advance the same simulation used live, never capture the display.
        let frames = Int(ceil(time * 60))
        for i in 0..<max(1,frames) {
            autoreleasepool {
                stage.frame(frames > 0 ? min(1/60.0,time-Double(i)/60) : 0)
                if i % 60 == 0 { CATransaction.flush() }
            }
        }
        try write(snapshot(stage,scale:scale),to:url)
    }
}
