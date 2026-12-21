import AppKit

// One transparent desktop layer per display. Local scenery follows that display's
// drift, while the controller schedules events shared by a whole train.
final class LivingWorld: NSView {
    private let cabin = CALayer(), windows = CALayer(), silhouette = CALayer(), pond = CALayer()
    private let cracks = CAShapeLayer(), prints = CAShapeLayer(), bell = CALayer(), bolt = CALayer()
    private let smoke = (0..<5).map { _ in CALayer() }
    private let skaters = [CALayer(), CALayer()]
    private var ice = [CALayer]()
    private var footprints = [CGPoint]()
    private var clock = 0.0, lastMinute = -1.0
    private var flash = 0.0, thaw = 0.0, damage = 0.0, ring = 0.0, scatter = 0.0
    private var nextLightning = Double.random(in: 12...29), nextSlide = Double.random(in: 16...30)
    private var wildlife = 26.0, nextBuilder = Double.random(in: 80...210), nextIce = 25.0
    private var lastPointer: CGPoint?, motion = CGVector.zero, lastMotion = 0.0
    private var pointer: CGPoint?, roll: CALayer?, rolled = 0.0
    private var throwTime = 0.0
    private var perch: CGPoint?
    private var configured = CGSize.zero
    private var lightsMask = 0
    private var railOrigin: CGFloat = 0
    private let trackSnow = CAShapeLayer()
    private var accumulation = 0.0, lastCover = 0.0
    private var clearedThrough: CGFloat?
    private var clearingEast = true
    private(set) var daylight = 0.0

    private enum Kind {
        case fox, rabbit, bird, owl, squirrel, worker, climber, snowman, yeti, penguin, santa, ufo, fighter
    }
    private struct Visitor {
        let kind: Kind, body: CALayer, origin: CGPoint
        var age = 0.0, life: Double, speed: Double
        var startled = 0.0
    }
    private var visitors = [Visitor]()
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func apply(_ look: Look) {
        wantsLayer = true
        isHidden = !look.flag("snowfall")
        lightsMask = look.int("lightsEdgeMask")
        if isHidden { reset() }
    }
    func reset() {
        trackSnow.removeFromSuperlayer()
        trackSnow.path = nil
        accumulation = 0
        lastCover = 0
        clearedThrough = nil
        for item in ice { item.removeFromSuperlayer() }
        visitors.removeAll()
        layer?.sublayers = nil
        ice.removeAll()
        footprints.removeAll()
        prints.path = nil
        roll = nil
        rolled = 0
        configured = .zero
        clock = 0
        ring = 0
        thaw = 0
        flash = 0
        damage = 0
    }

    @discardableResult
    private func place(
        _ item: CALayer, _ image: CGImage, _ w: CGFloat, _ h: CGFloat, _ z: CGFloat = 3, parent: CALayer? = nil
    ) -> CALayer {
        item.contents = image
        item.bounds = CGRect(x: 0, y: 0, width: w, height: h)
        item.anchorPoint = CGPoint(x: 0.5, y: 0)
        item.zPosition = z
        (parent ?? layer)?.addSublayer(item)
        return item
    }

    private func setup() {
        reset()
        configured = bounds.size
        place(cabin, WinterArt.cabinArt, 108, 92)
        place(windows, WinterArt.cabinGlow, 80, 60, 4)
        place(silhouette, WinterArt.shadow, 8, 15, 5)
        for puff in smoke { place(puff, WinterArt.puff, 30, 26, 2) }
        place(pond, WinterArt.pondArt, 190, 54, 1)
        place(bell, WinterArt.bellArt, 23, 33, 7)
        bell.anchorPoint.y = 1
        place(bolt, WinterArt.lightningArt, 300, 260, 9)
        cracks.zPosition = 2
        cracks.strokeColor = Ink.rgb(0x315E86)
        cracks.fillColor = nil
        prints.fillColor = Ink.rgb(0x456895, 0.48)
        layer?.addSublayer(cracks)
        layer?.addSublayer(prints)
        for skater in skaters { place(skater, WinterArt.skaterArt, 26, 33) }
        let count = max(2, min(30, Int(bounds.width / 90)))
        for i in 0..<(count * 2) {
            let item = place(CALayer(), WinterArt.icicleArt, 11, 28, 5)
            item.anchorPoint.y = 1
            item.position.x = (CGFloat(i % count) + 0.45) * bounds.width / CGFloat(count)
            ice.append(item)
        }
        animals()
    }

    private func animals() {
        let w = bounds.width
        add(.fox, at: w * 0.31, speed: 19, life: 65)
        add(.rabbit, at: w * 0.82, speed: -24, life: 55)
        if !visitors.contains(where: { $0.kind == .owl }) { add(.owl, at: w * 0.44, life: 120) }
        for i in 0..<4 { add(.bird, at: w * 0.38 + Double(i) * 19, life: 48) }
    }
    private func add(_ kind: Kind, at x: CGFloat, speed: CGFloat = 0, life: Double = 15) {
        guard visitors.count < 32 else { return }
        let body = CALayer()
        body.name = String(describing: kind)
        switch kind {
        case .fox: place(body, WinterArt.fox, 54, 36)
        case .rabbit: place(body, WinterArt.rabbit, 31, 30)
        case .squirrel: place(body, WinterArt.squirrel, 28, 30)
        case .owl: place(body, WinterArt.owlArt, 26, 31)
        case .bird: place(body, WinterArt.birdArt, 19, 14)
        case .yeti: place(body, WinterArt.yetiArt, 86, 117)
        case .penguin: place(body, WinterArt.penguinArt, 170, 145)
        case .ufo:
            place(body, WinterArt.ufoArt, 123, 65, 9)
            place(CALayer(), WinterArt.beam, 92, 141, 1, parent: body).position = CGPoint(x: 61, y: -134)
            place(CALayer(), SleighArt.deer(0, phase: 2), 67, 57, 2, parent: body)
        case .santa:
            place(body, SleighArt.sleigh(Look(), wave: 1), 135, 90, 6)
            place(CALayer(), SleighArt.deer(0, phase: 4), 80, 69, 1, parent: body).position = CGPoint(x: 175, y: 3)
        case .snowman: place(body, WinterArt.snowmanArt, 52, 76)
        case .worker, .climber, .fighter:
            place(body, FestiveCargo.elf.art(), 31, 40, 7)
            if kind == .worker {
                place(CALayer(), ElfVisit.canopies[0], 65, 60, 2, parent: body).position = CGPoint(x: 15, y: 21)
            }
            if kind == .climber {
                let rope = CALayer()
                rope.backgroundColor = Ink.rgb(0x905C37)
                rope.anchorPoint = CGPoint(x: 0.5, y: 0)
                rope.position = CGPoint(x: 14, y: 25)
                body.addSublayer(rope)
            }
        }
        body.position = CGPoint(x: x, y: 0)
        visitors.append(Visitor(kind: kind, body: body, origin: body.position, life: life, speed: speed))
    }

    func trigger(_ event: DesktopEvent) {
        guard !isHidden else { return }
        let w = bounds.width
        switch event {
        case .wildlife: animals()
        case .lightning: flash = 0.55
        case .snowmen: build(at: w * 0.49)
        case .snowball: add(.fighter, at: w * 0.41, life: 26)
        case .bell: ringBell()
        case .santaCrash:
            add(.santa, at: w * 0.4, life: 16)
            for side: CGFloat in [-1, 1] { add(.worker, at: w * 0.4 + side * 51, speed: 4, life: 12) }
        case .yeti: add(.yeti, at: -55, speed: 49, life: (w + 120) / 49)
        case .penguin: add(.penguin, at: -95, speed: 218, life: (w + 200) / 218)
        case .ufo: add(.ufo, at: w * 0.57, life: 13)
        case .avalanche: scatter = 1
        default: break
        }
    }
    private func build(at x: CGFloat) {
        add(.worker, at: x - 32, life: 10)
        add(.worker, at: x + 32, life: 10)
        add(.snowman, at: x, life: 320)
    }

    func impact(at p: CGPoint, power: CGFloat) {
        guard !isHidden else { return }
        let radius = 300 * power
        guard p.x > -radius, p.x < bounds.width + radius else { return }
        func force(_ point: CGPoint) -> Double {
            max(0, 1 - hypot(point.x - p.x, point.y - p.y) / radius)
        }
        for i in visitors.indices {
            let body = visitors[i].body
            let f = force(body.position)
            guard f > 0 else { continue }
            if visitors[i].kind == .snowman {
                body.contents = WinterArt.damagedSnowmanArt
                visitors[i].life = visitors[i].age + 3
                spray(body.position)
            } else {
                visitors[i].startled = 1 + f * 3
            }
            visitors[i].speed = (body.position.x < p.x ? -1 : 1) * (55 + 185 * f)
        }
        for item in ice
        where force(CGPoint(x: item.position.x + (item.superlayer === layer ? 0 : railOrigin), y: item.position.y)) > 0
        { drop(item) }
        if force(pond.position) > 0 { thaw = 18 }
        damage = max(damage, force(cabin.position) * 18)
        if bounds.contains(p) {
            for side: CGFloat in [-1, 1] { add(.worker, at: p.x + side * 40, life: 14) }
        }
    }

    func flame(_ jet: FlameJet, dt: Double) {
        if jet.contains(pond.position) { thaw = 15 }
        for i in visitors.indices where visitors[i].kind == .snowman {
            let body = visitors[i].body
            if jet.contains(CGPoint(x: body.position.x, y: body.position.y + 24)) {
                body.opacity = max(0, body.opacity - Float(dt * 0.65))
                body.contents = WinterArt.damagedSnowmanArt
                if body.opacity == 0 { visitors[i].life = 0 }
            }
        }
    }

    private func ringBell() {
        if ring <= 0 { NSSound(named: "Tink")?.play() }
        ring = 1.3
    }
    func observe(pointer: CGPoint?) { self.pointer = pointer }
    private func gestures(_ snow: SnowCanvas) {
        guard let p = pointer else {
            lastPointer = nil
            motion = .zero
            return
        }
        guard let last = lastPointer, clock - lastMotion < 0.4 else {
            lastPointer = p
            lastMotion = clock
            motion = .zero
            return
        }
        let dx = p.x - last.x
        let dy = p.y - last.y
        let distance = hypot(dx, dy)
        guard distance > 9 else { return }
        if dx * motion.dx + dy * motion.dy < -48 {
            if !bell.isHidden && hypot(p.x - bell.position.x, p.y - bell.position.y + 15) < 37 {
                ringBell()
            } else if let top = snow.hillside.perch(near: p.x), abs(p.x - top.x) < 32, p.y < top.y + 20,
                p.y > snow.model.surface(p.x)
            {
                snow.hillside.boughs.shake(near: p.x)
                if Int.random(in: 0..<5) == 0 { add(.squirrel, at: p.x, speed: 70, life: 4) }
            }
        }
        if clock < throwTime && distance > 22, let elf = visitors.first(where: { $0.kind == .fighter }) {
            snowball(from: p, to: elf.body.position)
            throwTime = 0
        }
        let bank = snow.model.surface(p.x)
        if p.y < bank + 10 && bank > 12 && abs(dx) < 75 && abs(dy) < 20 {
            if roll == nil { roll = place(CALayer(), WinterArt.snowballArt, 15, 15, 7) }
            rolled += abs(dx)
            roll?.position = CGPoint(x: p.x, y: bank - 5)
            let scale = 1 + min(3, rolled / 90)
            roll?.setAffineTransform(CGAffineTransform(scaleX: scale, y: scale))
            if rolled > 250 {
                build(at: p.x)
                clearRoll()
            }
        } else {
            clearRoll()
        }
        motion = CGVector(dx: dx, dy: dy)
        lastPointer = p
        lastMotion = clock
    }
    private func clearRoll() {
        roll?.removeFromSuperlayer()
        roll = nil
        rolled = 0
    }
    private func snowball(from: CGPoint, to: CGPoint) {
        let ball = place(CALayer(), WinterArt.snowballArt, 14, 14, 10)
        let path = CGMutablePath()
        path.move(to: from)
        path.addQuadCurve(to: to, control: CGPoint(x: (from.x + to.x) / 2, y: max(from.y, to.y) + 85))
        let flight = CAKeyframeAnimation(keyPath: "position")
        flight.path = path
        flight.duration = 0.72
        ball.position = to
        ball.add(flight, forKey: "throw")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.73) { ball.removeFromSuperlayer() }
    }

    private func spray(_ point: CGPoint) {
        for _ in 0..<7 {
            let shard = place(CALayer(), WinterArt.snowballArt, 6, 7, 9)
            shard.position = point
            let burst = CAKeyframeAnimation(keyPath: "position")
            let dx = Double.random(in: -55...55)
            burst.values = [
                point, CGPoint(x: point.x + dx / 2, y: point.y + Double.random(in: 10...42)),
                CGPoint(x: point.x + dx, y: point.y - 6),
            ]
            burst.duration = 0.42
            shard.add(burst, forKey: "spray")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) { shard.removeFromSuperlayer() }
        }
    }
    private func drop(_ item: CALayer) {
        guard !item.isHidden, item.animation(forKey: "drop") == nil else { return }
        let base = CGPoint(x: item.position.x, y: min(80, item.position.y - 32))
        let fall = CABasicAnimation(keyPath: "position")
        fall.fromValue = item.position
        fall.toValue = base
        fall.duration = 0.62
        fall.timingFunction = CAMediaTimingFunction(name: .easeIn)
        item.add(fall, forKey: "drop")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.62) { [weak self] in
            guard let self, item.superlayer != nil else { return }
            self.spray(CGPoint(x: base.x + (item.superlayer === self.layer ? 0 : self.railOrigin), y: base.y))
            item.setAffineTransform(CGAffineTransform(scaleX: 1, y: 0.01))
            item.setValue(self.clock, forKey: "frozenAt")
        }
    }
    static func daylight(at hour: Double) -> Double {
        let t = max(0, min(1, (7.5 - abs(hour - 12)) / 3))
        return t * t * (3 - 2 * t)
    }

    private func coverTrack(_ dt: Double, rail: RailwayView, storm: Double, field: SnowField) {
        guard let route = rail.route, !rail.isHidden else { return }
        if storm > 0.4 && accumulation == 0 { clearedThrough = nil }
        accumulation = min(1, max(0, accumulation + dt * (storm > 0.4 ? 0.18 : -0.017)))
        if let blade = rail.plowPosition {
            clearedThrough = blade
            clearingEast = rail.plowDirection > 0
        }
        guard accumulation > 0 else {
            if trackSnow.path != nil { trackSnow.path = nil }
            return
        }
        guard clock - lastCover > 0.16 else { return }
        lastCover = clock
        if trackSnow.superlayer == nil {
            trackSnow.fillColor = Ink.rgb(0xF5FCFF, 0.94)
            trackSnow.zPosition = 1.6
            rail.layer?.addSublayer(trackSnow)
        }
        let path = CGMutablePath()
        for local in stride(from: 0.0, to: Double(bounds.width), by: 5) {
            let x = local - rail.frame.minX
            if let edge = clearedThrough, clearingEast ? x <= edge : x >= edge { continue }
            let height = min(13, field.surface(local) * 0.18) * accumulation
            if height > 1 { path.addRect(CGRect(x: x, y: route.point(x).y - 2, width: 5.2, height: height)) }
        }
        trackSnow.path = path
    }

    func step(_ dt: Double, snow: SnowCanvas, rail: RailwayView, lights: Lights, weather: SnowSettings) {
        guard !isHidden, bounds.width > 100 else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        if configured != bounds.size { setup() }
        clock += dt
        let minute = floor(Date.timeIntervalSinceReferenceDate / 60)
        if minute != lastMinute {
            lastMinute = minute
            let parts = Calendar.autoupdatingCurrent.dateComponents([.hour, .minute], from: Date())
            let hour = Double(parts.hour ?? 12) + Double(parts.minute ?? 0) / 60
            daylight = Self.daylight(at: hour)
            rail.rushHour = (7..<10).contains(hour) || (16..<19).contains(hour)
            lights.daylight = daylight
        }
        let field = snow.model
        let w = bounds.width
        railOrigin = rail.frame.minX
        coverTrack(dt, rail: rail, storm: weather.storm, field: field)
        let route = rail.isHidden ? nil : rail.route
        func ground(_ x: CGFloat) -> CGFloat {
            let track = route?.point(min(rail.bounds.width, max(0, x - rail.frame.minX))).y ?? 0
            return max(track + 4, field.surface(x, radius: 5) - 2)
        }
        let station = route?.platforms.first(where: { $0 + railOrigin > 0 && $0 + railOrigin < w }).map {
            $0 + railOrigin
        }
        bell.isHidden = station == nil || !rail.hasStations
        if let x = station, let route {
            bell.position = CGPoint(x: x + 50 * route.scale, y: route.point(x - rail.frame.minX).y + 119 * route.scale)
        }
        ring = max(0, ring - dt)
        bell.setAffineTransform(CGAffineTransform(rotationAngle: min(1, ring) * sin(clock * 24) * 0.53))
        if clock - lastMotion > 0.65 { clearRoll() }
        gestures(snow)
        let home = w * 0.085
        cabin.position = CGPoint(x: home, y: ground(home) - 7)
        damage = max(0, damage - dt)
        cabin.setAffineTransform(CGAffineTransform(rotationAngle: min(0.16, damage * 0.025)))
        cabin.opacity = Float(0.76 + 0.24 * daylight)
        windows.position = CGPoint(x: home, y: cabin.position.y + 5)
        windows.opacity = damage > 0 ? 0 : Float((1 - daylight) * (0.72 + 0.25 * sin(clock * 0.37)))
        silhouette.position = CGPoint(x: home + 19 + 8 * sin(clock), y: cabin.position.y + 23)
        silhouette.isHidden = damage > 0 || sin(clock * 0.36) < 0.32
        for (i, puff) in smoke.enumerated() {
            let t = (clock / 3.4 + Double(i) / 5).truncatingRemainder(dividingBy: 1)
            puff.position = CGPoint(x: home + 24 + weather.values[3] * t * 0.5, y: cabin.position.y + 63 + 42 * t)
            puff.opacity = Float((1 - t) * 0.68)
        }
        let water = w * 0.78
        pond.position = CGPoint(x: water, y: ground(water) - 24)
        thaw = max(0, thaw - dt)
        cracks.position = CGPoint(x: water, y: pond.position.y + 24)
        if thaw > 0 && cracks.path == nil {
            let path = CGMutablePath()
            for i in 0..<9 {
                let a = Double(i) * 0.7
                path.move(to: .zero)
                path.addLine(to: CGPoint(x: cos(a) * 23, y: sin(a) * 7))
                path.addLine(to: CGPoint(x: cos(a + 0.19) * 65, y: sin(a + 0.19) * 15))
            }
            cracks.path = path
        } else if thaw == 0 {
            cracks.path = nil
        }
        for (i, skater) in skaters.enumerated() {
            let t = clock * 0.9 + Double(i) * Double.pi
            let edge = min(1, thaw / 2)
            let x = cos(t) * 56 * (1 - edge) + (i == 0 ? -86.0 : 86.0) * edge
            skater.position = CGPoint(x: water + x, y: pond.position.y + 26 + 10 * sin(t))
            skater.setAffineTransform(CGAffineTransform(scaleX: sin(t) > 0 ? 1 : -1, y: 1))
        }
        if weather.storm > 0.75 {
            nextSlide -= dt
            nextLightning -= dt
            if nextSlide <= 0 {
                snow.avalanche()
                scatter = 1
                nextSlide = 90
            }
            if nextLightning <= 0 {
                flash = 0.55
                nextLightning = 65
            }
        }
        if flash == 0.55 {
            let x = Double.random(in: w * 0.2...w * 0.8)
            bolt.position = CGPoint(x: x, y: bounds.height - 260)
            lights.damage(near: CGPoint(x: x, y: bounds.height - 10), radius: 76, duration: 9)
            add(.climber, at: x, life: 12)
        }
        flash = max(0, flash - dt)
        bolt.opacity = Float(min(1, flash * 3))
        lights.flash = flash
        nextIce -= dt
        if nextIce <= 0, let item = ice.randomElement() {
            drop(item)
            nextIce = Double.random(in: 28...90)
        }
        for (i, item) in ice.enumerated() {
            let top = i < ice.count / 2
            if !top, let railLayer = rail.layer, item.superlayer !== railLayer {
                item.removeFromSuperlayer()
                item.zPosition = 1.3
                railLayer.addSublayer(item)
            }
            item.isHidden = top ? lightsMask & 1 == 0 : route == nil
            if item.isHidden { continue }
            if !top {
                item.position.x = (Double(i - ice.count / 2) + 0.45) * w / Double(ice.count / 2) - rail.frame.minX
            }
            item.position.y = top ? bounds.height - 9 : (route?.point(item.position.x).y ?? 0) - 5
            let age = clock - ((item.value(forKey: "frozenAt") as? Double) ?? -30)
            item.setAffineTransform(
                CGAffineTransform(scaleX: 0.85, y: min(1, max(0.01, age / 110)) * (0.56 + Double(i % 4) * 0.13)))
        }
        wildlife -= dt
        nextBuilder -= dt
        if wildlife <= 0 {
            animals()
            wildlife = Double.random(in: 40...80) * (1.6 - daylight * 0.6)
        }
        if nextBuilder <= 0 && field.surface(w * 0.45) > 15 {
            let x = Double.random(in: w * 0.3...w * 0.9)
            if Int.random(in: 0...2) == 0 { add(.fighter, at: x, life: 25) } else { build(at: x) }
            nextBuilder = Double.random(in: 220...540)
        }
        scatter = max(0, scatter - dt)
        let engine = rail.visibleEngineX.map { $0 + rail.frame.minX }
        for i in visitors.indices.reversed() {
            var a = visitors[i]
            let body = a.body
            a.age += dt
            let t = a.age
            if t >= a.life {
                body.removeFromSuperlayer()
                visitors.remove(at: i)
                continue
            }
            var x = body.position.x + a.speed * dt
            var y = ground(x)
            switch a.kind {
            case .fox, .rabbit, .squirrel, .bird, .owl:
                let flying = a.kind == .bird || a.kind == .owl
                if a.startled == 0 {
                    var danger = engine.flatMap { abs($0 - x) < 115 ? $0 : nil }
                    if let p = pointer, hypot(p.x - x, p.y - body.position.y - 15) < 95 { danger = p.x }
                    if scatter > 0 { danger = w / 2 }
                    if let danger {
                        a.speed = x < danger ? -100 : 100
                        a.startled = 2.5
                    }
                }
                if flying {
                    if a.startled > 0 {
                        y = body.position.y + dt * 92
                    } else if a.kind == .owl {
                        if Int(t * 3) != Int((t - dt) * 3) || t <= dt { perch = snow.hillside.perch(near: a.origin.x) }
                        if let top = perch {
                            x = top.x
                            y = top.y - 5
                        } else {
                            x = home
                            y = cabin.position.y + 82
                        }
                    } else {
                        y += 9 + 4 * sin(t * 5 + x)
                    }
                } else {
                    y += abs(sin(t * 8)) * min(9, abs(a.speed) * 0.15)
                    if Int(t * 3) != Int((t - dt) * 3) {
                        footprints.append(CGPoint(x: x, y: ground(x)))
                        if footprints.count > 60 { footprints.removeFirst() }
                        let path = CGMutablePath()
                        for p in footprints { path.addEllipse(in: CGRect(x: p.x, y: p.y, width: 4, height: 2)) }
                        prints.path = path
                    }
                }
                body.setAffineTransform(
                    CGAffineTransform(scaleX: a.speed < 0 ? -1 : 1, y: 1).rotated(by: 0.08 * sin(t * 9)))
            case .penguin: body.setAffineTransform(CGAffineTransform(rotationAngle: -0.55 + 0.06 * sin(t * 7)))
            case .yeti:
                y += abs(sin(t * 3)) * 6
                body.setAffineTransform(CGAffineTransform(rotationAngle: 0.1 * sin(t * 3)))
            case .worker:
                let landing = t - a.speed
                x = a.origin.x
                y = ground(x) + max(0, 1 - landing / 3.2) * bounds.height + abs(sin(t * 7)) * 2
                body.sublayers?.first?.isHidden = landing > 3.2
                body.setAffineTransform(CGAffineTransform(rotationAngle: 0.2 * sin(t * 7)))
                if landing > 3.2 && Int(t * 2) != Int((t - dt) * 2) {
                    let sparkle = place(CALayer(), WinterArt.spark, 14, 14, 9)
                    sparkle.position = CGPoint(x: x + 14, y: y + 19)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { sparkle.removeFromSuperlayer() }
                }
            case .climber:
                y += (bounds.height - y - 49) * min(1, t / 6, max(0, (12 - t) / 3))
                body.sublayers?.first?.bounds = CGRect(x: 0, y: 0, width: 2, height: max(0, bounds.height - y - 30))
                x = a.origin.x + sin(t * 12) * 2
            case .fighter:
                if Int(t / 4) != Int((t - dt) / 4), let pointer {
                    snowball(from: CGPoint(x: x, y: y + 24), to: pointer)
                    throwTime = clock + 1.8
                }
            case .snowman:
                let growth = min(1, max(0, (t - 3) / 5))
                if t > 22 && t - dt <= 22 {
                    body.contents = WinterArt.noseless
                    let carrot = place(CALayer(), WinterArt.carrot, 19, 6, 5, parent: body)
                    carrot.position = CGPoint(x: 39, y: 46)
                    let fall = CABasicAnimation(keyPath: "position.y")
                    fall.fromValue = 46
                    fall.toValue = 3
                    fall.duration = 0.5
                    carrot.position.y = 3
                    carrot.add(fall, forKey: "nose")
                }
                body.isHidden = growth == 0
                body.setAffineTransform(CGAffineTransform(scaleX: sqrt(growth), y: growth))
                if a.startled > 0 { y += abs(sin(t * 5)) * 20 }
            case .santa:
                let landing = max(0, 1 - t / 4)
                let depart = max(0, (t - 11) / 5)
                x = a.origin.x * (1 - landing) - 215 * landing + (w - a.origin.x + 125) * depart
                y = ground(x) + (landing * landing + depart * depart) * bounds.height * 0.72
                body.setAffineTransform(
                    CGAffineTransform(rotationAngle: t > 4 && t < 10 ? -0.16 + 0.03 * sin(t * 14) : 0))
                if t >= 4 && t - dt < 4 { spray(CGPoint(x: x, y: y)) }
            case .ufo:
                let lift = min(1, max(0, (t - 4) / 4))
                let leave = max(0, (t - 9) / 4)
                x = a.origin.x + leave * (w - a.origin.x + 90)
                y = ground(a.origin.x) + 145 + sin(t * 3) * 5 + max(0, 1 - t / 3) * bounds.height + leave * 320
                body.sublayers?[0].opacity = t > 3 && t < 8.5 ? 1 : 0
                body.sublayers?[1].position = CGPoint(x: 61, y: (ground(a.origin.x) - y) * (1 - lift))
                body.sublayers?[1].opacity = Float(1 - lift * lift)
            }
            body.position = CGPoint(x: x, y: y)
            if x < -250 || x > w + 250 { a.life = t }
            if a.kind != .snowman { body.opacity = Float(max(0, min(1, (a.life - t) * 2))) }
            visitors[i] = a
        }
    }
}
