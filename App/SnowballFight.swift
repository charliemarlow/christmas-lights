import AppKit

final class SnowballFight {
    private let ball = CALayer()
    private var start: CGPoint
    private let target: CGPoint
    private var previousPointer: CGPoint?
    private var swipe: (origin: CGPoint, time: Double)?
    private var age = 0.0
    private var velocity: CGVector?

    enum Result { case flying, returned, missed, hit }

    init(in scene: CALayer, from hand: CGPoint, toward cursor: CGPoint) {
        start = hand
        target = cursor
        previousPointer = cursor
        ball.name = "Snowball"
        ball.contents = WinterArt.snowballArt
        ball.bounds = CGRect(x: 0, y: 0, width: 18, height: 18)
        ball.position = hand
        ball.zPosition = 10
        ball.shadowColor = Ink.rgb(0x24446A)
        ball.shadowOpacity = 0.65
        ball.shadowOffset = CGSize(width: 0, height: -1)
        ball.shadowRadius = 2
        scene.addSublayer(ball)
    }

    func remove() { ball.removeFromSuperlayer() }

    // Sweep between frames so a fast swipe or return can't skip over its target.
    private func nearest(_ from: CGPoint, _ to: CGPoint, to point: CGPoint) -> CGFloat {
        let dx = to.x - from.x, dy = to.y - from.y
        let projection = (point.x - from.x) * dx + (point.y - from.y) * dy
        let t = min(1, max(0, projection / max(0.001, dx * dx + dy * dy)))
        return hypot(from.x + t * dx - point.x, from.y + t * dy - point.y)
    }

    func step(_ dt: Double, cursor: CGPoint?, elf: CGPoint) -> Result {
        let before = ball.position
        age += dt
        if let velocity {
            let p = CGPoint(x: start.x + velocity.dx * age,
                            y: start.y + velocity.dy * age - 240 * age * age)
            ball.position = p
            if nearest(before, p, to: elf) <= 24 { return .hit }
            if age > 1.5 || p.y < -10 { return .missed }
            return .flying
        }

        let t = min(1, age / 1.05)
        let f = t * (2 - t)
        let p = CGPoint(x: start.x + (target.x - start.x) * f,
                        y: start.y + (target.y - start.y) * f + 300 * f * (1 - f))
        ball.position = p
        defer { previousPointer = cursor }
        if let swipe, age - swipe.time > 0.09 { self.swipe = nil }
        guard age <= 1.22 || swipe != nil else { return .missed }
        guard let cursor, let last = previousPointer else {
            swipe = nil
            return .flying
        }
        if swipe == nil {
            let a = CGPoint(x: last.x - before.x, y: last.y - before.y)
            let b = CGPoint(x: cursor.x - p.x, y: cursor.y - p.y)
            guard hypot(cursor.x - last.x, cursor.y - last.y) >= max(1, dt * 110),
                  nearest(a, b, to: .zero) <= 23 else { return .flying }
            swipe = (last, age)
        }
        // Measure a short stroke instead of taking the first few pixels as the aim.
        guard let swipe else { return .flying }
        let dx = cursor.x - swipe.origin.x, dy = cursor.y - swipe.origin.y
        let length = hypot(dx, dy)
        guard length >= 22 else { return .flying }

        // Compensate for gravity at the range of the elf. Aim comes from the swipe.
        let range = hypot(elf.x - p.x, elf.y - p.y)
        let speed = max(650, range / 0.7)
        velocity = CGVector(dx: speed * dx / length, dy: speed * dy / length + 240 * range / speed)
        start = p
        age = 0
        return .returned
    }
}
