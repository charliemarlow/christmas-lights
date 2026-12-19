import ScreenSaver
import Darwin

@objc(ChristmasLightsSaverView)
final class ChristmasLightsSaverView: ScreenSaverView {
    private let store = WorkshopStore()
    private var stage: HolidayStage?
    private var lastFrame = 0.0
    private var lastCheck = 0.0
    private var revision: String?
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
        let view = HolidayStage(frame:bounds)
        view.autoresizingMask = [.width,.height]
        addSubview(view)
        stage = view
        view.apply(Look())
        applySettings()
    }
    private func applySettings() {
        // Malformed hand edits leave the last good frame running. No writes, input or audio.
        guard let state = try? store.read(), revision != state.revision else { return }
        stage?.apply(state.look)
        revision = state.revision
    }
    override func startAnimation() {
        guard !started else { return }
        started = true
        applySettings()
        stage?.reset()
        lastFrame = 0
        lastCheck = 0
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
        if now - lastCheck > 1.5 {
            lastCheck = now
            applySettings()
        }
        stage?.frame(dt)
    }
}
