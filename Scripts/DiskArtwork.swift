// Usage: swift Scripts/DiskArtwork.swift scene.png background.tiff
// The image comes from the app's own album, never from the user's screen.
import AppKit

guard CommandLine.arguments.count == 3,
      let scene = NSImage(contentsOfFile: CommandLine.arguments[1]) else {
    fatalError("Supply a rendered album photograph and a new TIFF path.")
}
let canvas = NSSize(width: 604, height: 436)
let output = URL(fileURLWithPath: CommandLine.arguments[2])
func color(_ rgb: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: alpha)
}
func render(_ scale: Int) -> NSBitmapImageRep {
    let frame = NSRect(origin: .zero, size: canvas)
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(canvas.width) * scale,
        pixelsHigh: Int(canvas.height) * scale, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
        isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    bitmap.size = canvas
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    NSGraphicsContext.current!.imageInterpolation = .high
    NSGradient(starting: color(0xe1edf5), ending: color(0xf7fbfb))!.draw(in: frame, angle: 90)

    // Keep the area behind Finder's labels clear even for longer localized names.
    let photo = NSRect(x: 0, y: 0, width: canvas.width, height: 266)
    func band(_ rect: NSRect, y: CGFloat) {
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(rect: rect).addClip()
        scene.draw(in: photo.offsetBy(dx: 0, dy: y), from: .zero,
                   operation: .copy, fraction: 1)
        NSGraphicsContext.restoreGraphicsState()
    }
    band(NSRect(x: 0, y: 312, width: 604, height: 124), y: canvas.height - photo.height)
    band(NSRect(x: 0, y: 0, width: 604, height: 136), y: 0)
    NSGradient(starting: color(0xe1edf5,0), ending: color(0xe1edf5))!.draw(
        in: NSRect(x: 0, y: 103, width: 604, height: 33), angle: 90)
    color(0x111b33,0.32).setFill()
    NSBezierPath(rect: NSRect(x: 0, y: 312, width: 604, height: 89)).fill()
    NSGradient(starting: color(0x111b33,0.32), ending: color(0x111b33,0))!.draw(
        in: NSRect(x: 0, y: 401, width: 604, height: 21), angle: 90)
    color(0xf5cc77).setFill()
    NSBezierPath(rect: NSRect(x: 0, y: 310, width: 604, height: 2)).fill()
    func center(_ text: String, _ y: CGFloat, _ font: NSFont, _ tint: NSColor) {
        let attrs: [NSAttributedString.Key:Any] = [.font: font, .foregroundColor: tint]
        let s = text as NSString
        s.draw(at: NSPoint(x: (canvas.width - s.size(withAttributes: attrs).width) / 2, y: y),
               withAttributes: attrs)
    }
    center("Christmas Lights", 352, NSFont(name: "Baskerville-Bold", size: 37) ??
           .systemFont(ofSize: 35, weight: .bold), color(0xffefc9))
    center("Drag the app into Applications", 326, .systemFont(ofSize: 17, weight: .medium), .white)
    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: 258, y: 233))
    arrow.line(to: NSPoint(x: 346, y: 233))
    arrow.move(to: NSPoint(x: 328, y: 251))
    arrow.line(to: NSPoint(x: 346, y: 233))
    arrow.line(to: NSPoint(x: 328, y: 215))
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    arrow.lineWidth = 6
    color(0x197068).setStroke()
    arrow.stroke()
    return bitmap
}
let art = NSBitmapImageRep.representationOfImageReps(in: [render(1),render(2)],
                                                       using: .tiff, properties: [:])!
try art.write(to: output, options: .withoutOverwriting)
