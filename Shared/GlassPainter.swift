import AppKit

/// One renderer for the strand, passive saver and magnified Workshop proof.
enum GlassPainter {
    private static let space = CGColorSpace(name: CGColorSpace.sRGB)!
    private static let glowStops: [CGFloat] = [0, 0.27, 0.59, 1]
    private static func gradient(_ colors: [CGColor], _ stops: [CGFloat]) -> CGGradient? {
        CGGradient(colorsSpace: space, colors: colors as CFArray, locations: stops)
    }

    static func draw(_ c:CGContext,shell:CGPath,color:NSColor,socket:NSColor,heat:Double,edgeElectricity:CGFloat,
                     brightness:CGFloat,glow:CGFloat,radius:CGFloat) {
        let emission = min(1, CGFloat(pow(heat, 2.15)) * brightness)
        let rgb = (color.redComponent, color.greenComponent, color.blueComponent)
        // Retain the original saturated bulb color at full power.
        // Dim the colored glass and emitted glow, without a black rim.
        func glass(_ lightMix: CGFloat) -> CGColor {
            let power = 0.15 + (0.33 * edgeElectricity + 0.52 * CGFloat(heat)) * min(1,brightness)
            func channel(_ hue: CGFloat) -> CGFloat {
                let base = hue * power
                return base + (1 - base) * lightMix
            }
            return NSColor(srgbRed:channel(rgb.0), green:channel(rgb.1),
                           blue:channel(rgb.2), alpha:1).cgColor
        }

        // Only the light spills over the background; the socket and glass are solid.
        let bloom = min(1,glow * emission * max(1,brightness))
        if let glow = gradient([color.withAlphaComponent(bloom).cgColor,
                                color.withAlphaComponent(bloom * 0.70).cgColor,
                                color.withAlphaComponent(bloom * 0.22).cgColor,
                                color.withAlphaComponent(0).cgColor], glowStops) {
            c.drawRadialGradient(glow, startCenter: .zero, startRadius: 1,
                                  endCenter: .zero, endRadius: radius * (0.5 + 0.5 * emission), options: [])
        }
        c.setFillColor(socket.cgColor)
        c.fill(CGRect(x:-1.55,y:-5.6,width:3.1,height:3.6))

        c.saveGState()
        c.addPath(shell)
        c.clip()
        if let shade = gradient([glass(0.10 + 0.14 * emission),
                                 glass(0.035 + 0.035 * emission),
                                 glass(0.0)], [0,0.43,1]) {
            c.drawLinearGradient(shade, start:CGPoint(x:-2.2,y:2.3),
                                 end:CGPoint(x:2.2,y:-2), options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
        }
        // The warm filament changes color with temperature, not transparency.
        let filament = NSColor(srgbRed:0.32 + 0.67 * emission,
                               green:0.13 + 0.82 * emission * (0.58 + 0.42 * rgb.1),
                               blue:0.08 + 0.85 * emission * (0.45 + 0.55 * rgb.2),alpha:1)
        c.setStrokeColor(filament.cgColor)
        c.setLineCap(.round); c.setLineWidth(0.68 + 0.24 * emission)
        c.move(to:CGPoint(x:-0.42,y:-0.75)); c.addQuadCurve(to:CGPoint(x:0.40,y:0.85),control:CGPoint(x:0.57,y:-0.3))
        c.strokePath()
        // Small, steady reflection on the curved glass, even when nearly unlit.
        c.setFillColor(NSColor.white.withAlphaComponent(0.34).cgColor)
        c.fillEllipse(in:CGRect(x:-1.62,y:0.78,width:0.72,height:1.48))
        c.restoreGState()
    }
}
