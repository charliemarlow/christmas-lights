import ScreenSaver
import Darwin

// Keep the desktop app as the single source of truth for visual preferences.
struct HolidaySaverSettings {
    static let appID = "local.jess.christmas-lights"
    let theme: LightsTheme
    let shape: BulbShape
    let size, speed, intensity: Double
    let edges: Int
    let powered, snowEnabled: Bool
    var snow: SnowSettings

    static func readSettings() -> [String: Any] {
        if let live = UserDefaults.standard.persistentDomain(forName: appID), !live.isEmpty {
            return live
        }
        // The system saver host may have a different preferences container.
        guard let home = getpwuid(getuid())?.pointee.pw_dir else { return [:] }
        let file = URL(fileURLWithPath: String(cString: home))
            .appendingPathComponent("Library/Preferences/" + appID + ".plist")
        guard let data = try? Data(contentsOf: file),
              let parsed = try? PropertyListSerialization.propertyList(from: data, format: nil)
        else { return [:] }
        return parsed as? [String: Any] ?? [:]
    }

    init(_ prefs: [String: Any] = Self.readSettings()) {
        func number(_ key: String, _ range: ClosedRange<Double>, _ fallback: Double) -> Double {
            guard let value = (prefs[key] as? NSNumber)?.doubleValue, value.isFinite else { return fallback }
            return min(range.upperBound, max(range.lowerBound, value))
        }
        theme = LightsTheme(rawValue: prefs["lightsTheme"] as? String ?? "") ?? .classic
        shape = BulbShape(rawValue: prefs["bulbShape"] as? String ?? "") ?? .mini
        size = number("bulbSize", 0.65...1.85, 1)
        speed = number("twinkleSpeed", 0.25...2.5, 1)
        intensity = number("twinkleIntensity", 0...1, 1)
        edges = (prefs["lightsEdgeMask"] as? Int ?? ScreenEdge.allMask) & ScreenEdge.allMask
        powered = prefs["lightsPowered"] as? Bool ?? true
        snowEnabled = prefs["snowfall"] as? Bool ?? false
        snow = SnowSettings()
        snow.values = SnowSettings.sliders.map { number($0.1, $0.2, $0.3) }
        snow.tool = .off
        snow.holdShift = true
    }
}

final class HolidayNight: NSView {
    private let gradient = CAGradientLayer()
    private let smallStars = CAShapeLayer(), brightStars = CAShapeLayer()
    var theme = LightsTheme.classic { didSet { redrawSky() } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.addSublayer(gradient)
        layer?.addSublayer(smallStars)
        layer?.addSublayer(brightStars)
        smallStars.fillColor = NSColor.white.withAlphaComponent(0.17).cgColor
        brightStars.fillColor = NSColor.white.withAlphaComponent(0.36).cgColor
        redrawSky()
    }
    required init?(coder: NSCoder) { fatalError("not used") }
    override func layout() {
        super.layout()
        redrawSky()
    }
    private func redrawSky() {
        CATransaction.begin(); CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        let upper = NSColor(srgbRed: 0.022, green: 0.044, blue: 0.085, alpha: 1)
        let lower = theme == .classic
            ? NSColor(srgbRed: 0.085, green: 0.16, blue: 0.22, alpha: 1)
            : NSColor(srgbRed: 0.045, green: 0.20, blue: 0.19, alpha: 1)
        gradient.frame = bounds
        gradient.startPoint = CGPoint(x: 0.5, y: 0)
        gradient.endPoint = CGPoint(x: 0.5, y: 1)
        gradient.colors = [lower.cgColor, upper.cgColor]
        let a = CGMutablePath(), b = CGMutablePath()
        for i in 0..<68 {
            let x = CGFloat((i * 881 + 37) % 1009) / 1009 * bounds.width
            let y = (0.21 + 0.76 * CGFloat((i * 367 + 91) % 1013) / 1013) * bounds.height
            let diameter = i % 13 == 0 ? 2.0 : 0.9
            (i % 13 == 0 ? b : a).addEllipse(in: CGRect(x: x, y: y, width: diameter, height: diameter))
        }
        smallStars.frame = bounds; brightStars.frame = bounds
        smallStars.path = a; brightStars.path = b
    }
}

// Snow particles and the resting drift live in separate Core Animation layers.
// Only the moving paths change at frame rate; the bank changes at 12 Hz.
final class SaverSnow: NSView {
    private var field = SnowField()
    private let bank = CAShapeLayer()
    private let shades = (0..<3).map { _ in CAShapeLayer() }
    private let flakes = [CAShapeLayer(), CAShapeLayer()]
    private var elapsedBank: Double = 0
    private var geometry: CGSize = .zero
    var theme: LightsTheme = .classic { didSet { updateColors() } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        ([bank] + shades + flakes).forEach { layer?.addSublayer($0) }
        updateColors()
    }
    required init?(coder: NSCoder) { fatalError("not used") }

    private func updateColors() {
        let tint = theme.snow
        CATransaction.begin(); CATransaction.setDisableActions(true)
        bank.fillColor = tint.withAlphaComponent(0.76).cgColor
        shades[0].fillColor = NSColor.white.withAlphaComponent(0.32).cgColor
        shades[1].fillColor = tint.withAlphaComponent(0.82).cgColor
        shades[2].fillColor = NSColor(srgbRed: 0.64, green: 0.80, blue: 0.91, alpha: 0.30).cgColor
        flakes[0].fillColor = tint.withAlphaComponent(0.54).cgColor
        flakes[1].fillColor = tint.withAlphaComponent(0.90).cgColor
        CATransaction.commit()
    }
    func reset() {
        field = SnowField()
        geometry = .zero
        elapsedBank = 1
        CATransaction.begin(); CATransaction.setDisableActions(true)
        ([bank] + shades + flakes).forEach { $0.path = nil }
        CATransaction.commit()
    }
    func step(_ dt: Double, settings: SnowSettings) {
        guard bounds.width > 0, bounds.height > 0 else { return }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        if geometry != bounds.size {
            geometry = bounds.size
            field.layout(geometry)
            flakes.forEach { $0.frame = bounds }
            let driftFrame = CGRect(x: 0, y: 0, width: bounds.width, height: min(bounds.height, CGFloat(SnowField.rows) * SnowField.cell + 2))
            ([bank] + shades).forEach { $0.frame = driftFrame }
            elapsedBank = 1
        }
        field.tick(dt, settings: settings, pointer: nil, prior: nil)
        let falling = [CGMutablePath(), CGMutablePath()]
        let size = CGFloat(settings.values[2])
        for f in field.flakes {
            let r = f.radius * size
            guard f.y - r < bounds.height else { continue }
            falling[f.radius > 1.25 ? 1 : 0].addEllipse(in: CGRect(x: f.x-r, y: f.y-r, width: 2*r, height: 2*r))
        }
        for i in 0..<2 { flakes[i].path = falling[i] }

        elapsedBank += dt
        guard elapsedBank >= 1.0 / 12 else { return }
        elapsedBank = 0
        guard settings.values[4] >= Double(SnowField.cell) else {
            if bank.path != nil { bank.path = nil; shades.forEach { $0.path = nil } }
            return
        }
        let drift = CGMutablePath()
        let texture = (0..<3).map { _ in CGMutablePath() }
        let c = SnowField.cell
        var x = 0
        while x < field.heights.count {
            let h = field.heights[x], start = x
            x += 1
            while x < field.heights.count && field.heights[x] == h { x += 1 }
            if h > 0 { drift.addRect(CGRect(x: CGFloat(start)*c, y: 0, width: CGFloat(x-start)*c, height: CGFloat(h)*c)) }
        }
        for i in field.heights.indices {
            let h = field.heights[i]
            guard h > 0 else { continue }
            for y in max(0, h-3)..<h {
                let shade = Int(field.shade(i,y))-1
                guard texture.indices.contains(shade) else { continue }
                texture[shade].addRect(CGRect(x: CGFloat(i)*c+0.18, y: CGFloat(y)*c+0.2, width: c-0.32, height: c-0.34))
            }
        }
        bank.path = drift
        for i in 0..<3 { shades[i].path = texture[i] }
    }
}

@objc(ChristmasLightsSaverView)
final class ChristmasLightsSaverView: ScreenSaverView {
    private var scene: HolidayNight?
    private var bulbs: Lights?
    private var flakes: SaverSnow?
    private var settings = HolidaySaverSettings()
    private var phase = 0.0
    private var lastFrame = 0.0
    private var lastLights = 0.0
    private var vsyncLink: AnyObject?
    private var started = false
    private var lastDisplayTick = 0.0

    override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        configure()
    }
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configure()
    }
    private func configure() {
        animationTimeInterval = 1.0 / 60
        wantsLayer = true
        let backdrop = HolidayNight(frame: bounds)
        let snow = SaverSnow(frame: bounds)
        let lights = Lights(frame: bounds)
        for view in [backdrop as NSView, snow as NSView, lights as NSView] {
            view.wantsLayer = true
            view.autoresizingMask = [.width, .height]
            addSubview(view)
        }
        scene = backdrop
        bulbs = lights
        flakes = snow
        applySettings()
    }
    private func applySettings() {
        settings = HolidaySaverSettings()
        scene?.theme = settings.theme
        scene?.needsDisplay = true
        bulbs?.theme = settings.theme
        bulbs?.shape = settings.shape
        bulbs?.bulbSize = settings.size
        bulbs?.intensity = settings.intensity
        bulbs?.setEdges(settings.edges, animated: false)
        bulbs?.isHidden = !settings.powered || settings.edges == 0
        flakes?.theme = settings.theme
        flakes?.isHidden = !settings.snowEnabled
        flakes?.reset()
    }
    override func startAnimation() {
        guard !started else { return }
        started = true
        applySettings()
        phase = 0
        lastFrame = 0
        lastLights = 0
        // Fallback timer, and a watchdog for hosts that stop driving the display link.
        animationTimeInterval = (window != nil && clockAvailable) ? 1.0 / 30 : 1.0 / 60
        startDisplayClockIfPossible()
        super.startAnimation()
        renderFrame(ProcessInfo.processInfo.systemUptime)
    }
    private var clockAvailable: Bool {
        if #available(macOS 14.0, *) { return true }
        return false
    }
    private func startDisplayClockIfPossible() {
        guard started, vsyncLink == nil, window != nil else { return }
        if #available(macOS 14.0, *) {
            let link = displayLink(target: self, selector: #selector(displayFrame(_:)))
            link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 60, preferred: 60)
            vsyncLink = link
            lastDisplayTick = ProcessInfo.processInfo.systemUptime
            link.add(to: .main, forMode: .common)
        }
    }
    private func stopDisplayClock() {
        if #available(macOS 14.0, *) { (vsyncLink as? CADisplayLink)?.invalidate() }
        vsyncLink = nil
    }
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { stopDisplayClock() }
        else { startDisplayClockIfPossible() }
    }
    override func stopAnimation() {
        started = false
        stopDisplayClock()
        super.stopAnimation()
        lastFrame = 0
    }
    @available(macOS 14.0, *)
    @objc private func displayFrame(_ link: CADisplayLink) {
        guard started else { return }
        let now = ProcessInfo.processInfo.systemUptime
        lastDisplayTick = now
        renderFrame(now)
    }
    override func animateOneFrame() {
        guard started else { return }
        let now = ProcessInfo.processInfo.systemUptime
        if vsyncLink == nil || now - lastDisplayTick > 0.15 { renderFrame(now) }
    }
    private func renderFrame(_ now: Double) {
        // Use elapsed time instead of artificially advancing snow on early timer ticks.
        let dt = lastFrame > 0 ? min(0.065, max(0, now - lastFrame)) : animationTimeInterval
        lastFrame = now
        phase += dt * settings.speed
        if settings.snowEnabled { flakes?.step(dt, settings: settings.snow) }
        if settings.powered && settings.edges != 0 &&
            (lastLights == 0 || (settings.intensity > 0 && now - lastLights >= 0.030)) {
            bulbs?.phase = phase
            bulbs?.redrawBorder()
            lastLights = now
        }
    }
}
