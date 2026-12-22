import AppKit

// The hole is a cutaway in the snowbank, behind the stonework of one arch.
final class FoxDen {
    let x: CGFloat
    private let scale: CGFloat
    private(set) var buried = true
    private var floorY: CGFloat = 0
    private let hole = CALayer()
    private let nap = Double.random(in: 600...900)
    private var elapsed = 0.0
    var entered: Bool { elapsed > 0 }
    private var emerging: Double?
    private var scoops = 0

    init(surfaceAt x: CGFloat) {
        self.x = x
        scale = 1
        buried = false
    }

    init?(rail: RailwayView, snow: SnowCanvas, east: Bool) {
        guard !rail.isHidden, let route = rail.route, snow.look.flag("railBridge") else { return nil }
        let width = snow.bounds.width
        let field = snow.model
        let candidates = (0..<route.spanCount).compactMap { i -> CGFloat? in
            let center = (CGFloat(i) + 0.5) * route.spanWidth
            let local = center + rail.frame.minX
            guard local > 55, local < width - 55, route.archHeight(at: center) >= 20,
                  route.spanWidth >= 54, field.surface(local) >= 18 else { return nil }
            return local
        }
        // Prefer the nearer half so the fox has time to settle before the next visit.
        let near = candidates.filter { ($0 < width / 2) == east }
        guard let target = near.randomElement() ?? candidates.randomElement() else { return nil }
        x = target
        scale = min(1.1, route.spanWidth / 85, route.archHeight(at: x - rail.frame.minX) / 33)
        hole.name = "Fox burrow"
        hole.bounds = CGRect(x: 0, y: 0, width: 62, height: 32)
        hole.anchorPoint = CGPoint(x: 0.5, y: 0)
        hole.position = CGPoint(x: x, y: 0)
        hole.contents = Self.entrance
    }

    func contains(_ point: CGPoint) -> Bool {
        entered && abs(point.x - x) < 32 * scale + 6 && abs(point.y - floorY - 17 * scale) < 17 * scale + 6
    }

    func wake() {
        if elapsed > 0 && emerging == nil { emerging = 0 }
    }

    func remove() { hole.removeFromSuperlayer() }

    // Returns true while the fox is digging, sleeping or climbing back out.
    func step(_ dt: Double, body: CALayer, direction: CGFloat, ground: CGFloat, snow: SnowCanvas,
              shovel: CGPoint?, radius: CGFloat) -> Bool {
        let depth = snow.model.surface(x)
        if elapsed == 0 && buried {
            buried = depth >= 12
            if buried { body.superlayer?.insertSublayer(hole, below: body) }
        }
        elapsed += dt
        floorY = buried ? 0 : ground
        if buried && depth < 5 { wake() }
        if let shovel, abs(shovel.x - x) < radius + 10 * scale,
           shovel.y < max(depth, floorY + 24 * scale) + radius {
            wake()
        }
        let dug = buried ? min(1, elapsed / 2.4) : 1
        let climb = min(1, (emerging ?? 0) / 0.7)
        let size = 1 - (1 - scale) * dug * (1 - climb)
        var y = ground
        if buried { y += (2 * scale - ground) * dug * (1 - climb) }
        var tilt = 0.0
        var breath = 1.0
        if let age = emerging {
            emerging = age + dt
            body.contents = WinterArt.fox
            y += 16 * sin(climb * .pi)
            hole.opacity = Float(1 - climb)
            if climb >= 1 { return false }
        } else if dug < 1 {
            let paw = sin(elapsed * 16)
            tilt = -0.32 + 0.22 * paw
            y += 4 * abs(paw)
            if Int(elapsed / 0.4) > scoops {
                scoops += 1
                snow.plow(at: x + direction * 6, direction: -direction)
            }
        } else {
            body.contents = Self.curled
            breath = 1 + 0.045 * sin(elapsed * 2.6)
            if elapsed >= nap + 2.4 { wake() }
        }
        hole.setAffineTransform(CGAffineTransform(scaleX: scale * sqrt(dug), y: scale * dug))
        body.position = CGPoint(x: x, y: y)
        body.setAffineTransform(CGAffineTransform(scaleX: direction * size, y: size * breath).rotated(by: tilt))
        return true
    }

    private static let entrance = Ink.bitmap(62, 32, scale: 3) { p in
        p.ellipse(31, 14, 31, 16, p.rgb(0xD9EFFB))
        p.ellipse(31, 14, 29, 14, p.rgb(0x809DBA))
        p.ellipse(31, 12, 27, 12, p.rgb(0x26374E))
        p.ellipse(31, 3, 27, 3, p.rgb(0xF2FBFF))
    }

    private static let curled = Ink.bitmap(54, 36, scale: 3) { p in
        let fur = p.rgb(0xD5602B), white = p.rgb(0xFFF1D7), dark = p.rgb(0x302136)
        p.ellipse(24, 12, 19, 11, fur)
        p.poly([(29, 18), (28, 27), (36, 22), (43, 26), (43, 16)], dark)
        p.ellipse(36, 15, 10, 8, fur)
        p.ellipse(40, 12, 7, 4, white)
        p.dot(46, 13, 1.7, dark)
        p.line([(35, 16), (37, 15), (39, 16)], dark, 1.4)
        p.line([(10, 13), (13, 8), (21, 5), (31, 5)], p.rgb(0xAF421D), 10)
        p.line([(11, 13), (15, 8), (24, 6), (32, 6)], p.rgb(0xF08134), 7)
        p.line([(31, 6), (37, 6), (41, 8)], white, 6)
    }
}
