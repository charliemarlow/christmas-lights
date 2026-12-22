import AppKit

final class SnowballFight {
    private let ball = CALayer()
    private let start: CGPoint
    private let target: CGPoint
    private var previousPointer: CGPoint?
    private var swipe: (origin: CGPoint, time: Double)?
    private var age = 0.0
    private var velocity: CGVector?
    private var returned = false
    private var bounced = false
    private let gravity = 900.0
    private let throwDuration = 1.22

    enum Result { case flying, returned, missed, landed(CGPoint), hit }

    init(in scene: CALayer, from hand: CGPoint, toward cursor: CGPoint) {
        start = hand
        target = cursor
        previousPointer = cursor
        ball.name = "Snowball"
        ball.contents = WinterArt.snowballArt
        ball.bounds = CGRect(x: 0, y: 0, width: 22, height: 22)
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

    func step(_ dt: Double, cursor: CGPoint?, elf: CGPoint, width: CGFloat,
              ground: (CGFloat) -> CGFloat) -> Result {
        let before = ball.position
        age += dt
        var p = before
        if velocity == nil {
            let t = min(1, age / throwDuration)
            let f = t * (2 - t)
            p.x = start.x + (target.x - start.x) * f
            p.y = start.y + (target.y - start.y) * f + 300 * f * (1 - f)
            if t >= 1 { velocity = .zero }
        }
        if var speed = velocity {
            let h = returned || bounced ? dt : min(dt, age - throwDuration)
            p.x += speed.dx * h
            p.y += speed.dy * h - 0.5 * gravity * h * h
            speed.dy -= gravity * h
            velocity = speed
        }
        guard p.x >= -11, p.x <= width + 11 else { return .missed }
        if returned && nearest(before, p, to: elf) <= 26 { return .hit }
        let floor = ground(p.x) + 10
        if p.y <= floor && p.y <= before.y {
            p.y = floor
            if bounced { return .landed(p) }
            let impact = velocity?.dy ?? (p.y - before.y) / max(dt, 0.001)
            velocity = CGVector(dx: (velocity?.dx ?? 0) * 0.45, dy: min(205, max(65, -impact * 0.3)))
            bounced = true
        }
        ball.position = p
        guard !returned else { return .flying }
        return swat(from: before, to: p, dt: dt, cursor: cursor, elf: elf)
    }

    private func swat(from before: CGPoint, to p: CGPoint, dt: Double, cursor: CGPoint?, elf: CGPoint) -> Result {
        defer { previousPointer = cursor }
        if let swipe, age - swipe.time > 0.16 { self.swipe = nil }
        guard let cursor, let last = previousPointer else {
            swipe = nil
            return .flying
        }
        if swipe == nil {
            let a = CGPoint(x: last.x - before.x, y: last.y - before.y)
            let b = CGPoint(x: cursor.x - p.x, y: cursor.y - p.y)
            guard hypot(cursor.x - last.x, cursor.y - last.y) >= max(1, dt * 75),
                  nearest(a, b, to: .zero) <= 36 else { return .flying }
            swipe = (last, age)
        }
        // Measure a short stroke instead of taking the first few pixels as the aim.
        guard let swipe else { return .flying }
        let dx = cursor.x - swipe.origin.x, dy = cursor.y - swipe.origin.y
        let length = hypot(dx, dy)
        guard length >= 14 else { return .flying }

        // Give near misses a 14-degree aim assist, leaving wider swipes free to miss.
        let range = max(1, hypot(elf.x - p.x, elf.y - p.y))
        let toward = CGVector(dx: (elf.x - p.x) / range, dy: (elf.y - p.y) / range)
        var aim = CGVector(dx: dx / length, dy: dy / length)
        if aim.dx * toward.dx + aim.dy * toward.dy >= cos(14 * Double.pi / 180) {
            aim = toward
        }
        let speed = max(650, range / 0.7)
        velocity = CGVector(dx: speed * aim.dx, dy: speed * aim.dy + 0.5 * gravity * range / speed)
        returned = true
        bounced = false
        return .returned
    }
}
