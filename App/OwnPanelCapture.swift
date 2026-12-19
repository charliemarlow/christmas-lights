import AppKit
import ScreenCaptureKit

// Only called from --check-workshop --visible-fixtures using a fresh fixture.
// Never captures a screen, another process or audio. No permission prompts.
enum OwnPanelCapture {
    @available(macOS 14.2, *)
    static func take(_ panel:NSPanel) throws -> Data? {
        guard CGPreflightScreenCaptureAccess() else { return nil }
        let wasIgnoring = panel.ignoresMouseEvents
        let oldStyle = panel.styleMask
        let level = panel.level
        panel.styleMask.insert(.nonactivatingPanel)
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        let behind = ProcessInfo.processInfo.environment["CHRISTMAS_LIGHTS_TEST_BEHIND"] != nil
        panel.level = behind ? NSWindow.Level(rawValue:NSWindow.Level.normal.rawValue-1) : .floating
        panel.center()
        if behind { panel.order(.below,relativeTo:0) }
        else { panel.orderFrontRegardless() }
        defer {
            panel.orderOut(nil)
            panel.ignoresMouseEvents = wasIgnoring
            panel.styleMask = oldStyle
            panel.level = level
        }
        RunLoop.current.run(until:Date().addingTimeInterval(0.18))
        let ownID = CGWindowID(panel.windowNumber)
        let pid = ProcessInfo.processInfo.processIdentifier
        var done = false
        var picture:CGImage?
        SCShareableContent.getExcludingDesktopWindows(true,onScreenWindowsOnly:true) { content,_ in
            guard let match = content?.windows.first(where: { $0.windowID == ownID && $0.owningApplication?.processID == pid }) else {
                DispatchQueue.main.async { done = true }
                return
            }
            let filter = SCContentFilter(desktopIndependentWindow:match)
            let config = SCStreamConfiguration()
            config.width = Int(match.frame.width)
            config.height = Int(match.frame.height)
            config.ignoreShadowsSingleWindow = true
            config.showsCursor = false
            config.capturesAudio = false
            SCScreenshotManager.captureImage(contentFilter:filter,configuration:config) { image,_ in
                DispatchQueue.main.async { picture = image; done = true }
            }
        }
        let deadline = Date().addingTimeInterval(2)
        while !done && Date()<deadline { RunLoop.current.run(until:Date().addingTimeInterval(0.01)) }
        guard let picture else { throw LightError("test","Own fixture window capture failed.") }
        return NSBitmapImageRep(cgImage:picture).representation(using:.png,properties:[:])
    }
}
