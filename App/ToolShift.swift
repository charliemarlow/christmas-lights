import AppKit

// Shift changes modifier flags. Ordinary key presses reset the idle time.
// Query only elapsed time, never the key or the contents of the focused app.
struct ToolShift {
    private var began:Double?
    mutating func active(now:Double,held:Bool,keyboardIdle:@autoclosure ()->Double)->Bool {
        guard held else { began=nil; return false }
        if began==nil { began=now }
        guard let began,now-began>=0.25 else { return false }
        return keyboardIdle()>=1
    }
}
