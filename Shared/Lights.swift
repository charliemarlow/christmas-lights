import AppKit
import QuartzCore


enum LightsTheme: String, CaseIterable {
    case classic = "Classic", elicit = "Elicit"

    var palette: [NSColor] {
        switch self {
        case .classic: return [
            NSColor(srgbRed:1,green:0.25,blue:0.28,alpha:1),
            NSColor(srgbRed:0.34,green:1,blue:0.58,alpha:1),
            NSColor(srgbRed:1,green:0.78,blue:0.30,alpha:1),
            NSColor(srgbRed:0.45,green:0.75,blue:1,alpha:1)]
        case .elicit: return [
            NSColor(srgbRed:0.34,green:0.92,blue:0.77,alpha:1),
            NSColor(srgbRed:0.73,green:0.97,blue:0.94,alpha:1),
            NSColor(srgbRed:0.81,green:0.99,blue:0.45,alpha:1),
            NSColor(srgbRed:0.36,green:0.78,blue:0.87,alpha:1)]
        }
    }
    var wire: NSColor {
        self == .classic ? NSColor(srgbRed:0.16,green:0.31,blue:0.22,alpha:0.67)
                         : NSColor(srgbRed:0.10,green:0.43,blue:0.42,alpha:0.82)
    }
    var snow: NSColor {
        self == .classic ? NSColor(srgbRed:0.91,green:0.97,blue:1,alpha:1)
                         : NSColor(srgbRed:0.78,green:0.98,blue:0.95,alpha:1)
    }
}

enum BulbShape: String, CaseIterable {
    case mini = "Mini incandescent", c7 = "C7 strawberry", globe = "G40 globe"

    func path() -> CGPath {
        let p = CGMutablePath()
        switch self {
        case .mini:
            p.move(to:CGPoint(x:-1.35,y:-2.65))
            p.addQuadCurve(to:CGPoint(x:-2.1,y:0.75),control:CGPoint(x:-2.3,y:-1.5))
            p.addQuadCurve(to:CGPoint(x:0,y:4.2),control:CGPoint(x:-1.8,y:3.5))
            p.addQuadCurve(to:CGPoint(x:2.1,y:0.75),control:CGPoint(x:1.8,y:3.5))
            p.addQuadCurve(to:CGPoint(x:1.35,y:-2.65),control:CGPoint(x:2.3,y:-1.5))
            p.closeSubpath()
        case .c7:
            p.move(to:CGPoint(x:-1.45,y:-2.4))
            p.addCurve(to:CGPoint(x:0,y:5.05),control1:CGPoint(x:-5,y:-0.6),control2:CGPoint(x:-3.0,y:3.4))
            p.addCurve(to:CGPoint(x:1.45,y:-2.4),control1:CGPoint(x:3.0,y:3.4),control2:CGPoint(x:5,y:-0.6))
            p.closeSubpath()
        case .globe:
            p.addEllipse(in:CGRect(x:-3.15,y:-2.9,width:6.3,height:6.3))
        }
        return p
    }
}

enum ScreenEdge: Int {
    // Same order used by the cord geometry.
    case top = 0, right, bottom, left

    static let menuOrder: [Self] = [.top,.left,.bottom,.right]
    static let allMask = 15
    var bit: Int { 1 << rawValue }
    var title: String {
        switch self {
        case .top: return "Top"
        case .left: return "Left"
        case .bottom: return "Bottom"
        case .right: return "Right"
        }
    }
    func isEnabled(in mask:Int) -> Bool { mask & bit != 0 }
}

struct StrandPower {
    var on: Bool
    private(set) var warmth: CGFloat
    private(set) var retraction: CGFloat
    init(on:Bool) {
        self.on = on
        warmth = on ? 1 : 0
        retraction = on ? 0 : 1
    }
    var stowed: Bool { !on && retraction >= 1 }
    var slide: CGFloat {
        let x = retraction
        return x*x*(3-2*x)
    }
    @discardableResult mutating func step(_ seconds:Double) -> Bool {
        let oldWarmth = warmth, oldRetraction = retraction
        let dt = CGFloat(max(0,min(seconds,0.05)))
        if on {
            if retraction > 0 {
                retraction = max(0,retraction-dt/0.43)
            } else {
                warmth = min(1,warmth+dt/0.17)
            }
        } else if warmth > 0 {
            warmth = max(0,warmth-dt/0.12)
        } else {
            retraction = min(1,retraction+dt/0.35)
        }
        return warmth != oldWarmth || retraction != oldRetraction
    }
}

struct EdgeMotion {
    var powers = (0..<4).map { _ in StrandPower(on:true) }
    static let outward = [CGVector(dx:0,dy:1),CGVector(dx:1,dy:0),
                          CGVector(dx:0,dy:-1),CGVector(dx:-1,dy:0)]
    mutating func set(_ mask:Int, animated:Bool) {
        for side in powers.indices {
            let enabled = mask & (1 << side) != 0
            if animated { powers[side].on = enabled }
            else { powers[side] = StrandPower(on:enabled) }
        }
    }
    mutating func step(_ seconds:Double) -> Bool {
        var changed = false
        for side in powers.indices {
            if powers[side].step(seconds) { changed = true }
        }
        return changed
    }
    func shifts(global:CGFloat, travel:CGFloat) -> [CGFloat] {
        powers.map { (1 - (1-global)*(1-$0.slide))*travel }
    }
    static func offset(side:Int,fraction:CGFloat,length:CGFloat,shifts:[CGFloat]) -> CGVector {
        let prior = (side+3)%4, next = (side+1)%4
        func blend(_ distance:CGFloat) -> CGFloat {
            let x = max(0,1-distance/68)
            return x*x*(3-2*x)
        }
        let a = shifts[prior]*blend(fraction*length)
        let b = shifts[next]*blend((1-fraction)*length)
        let middle = shifts[side]
        let d = outward
        return CGVector(dx:d[prior].dx*a+d[side].dx*middle+d[next].dx*b,
                        dy:d[prior].dy*a+d[side].dy*middle+d[next].dy*b)
    }
}

struct CordPhysics {
    struct Node {
        var base: CGPoint
        var outset: CGVector
        var offset: CGFloat = 0
        var velocity: CGFloat = 0
        var pressure: CGFloat = 0
        var lastContact = -Double.infinity
    }
    static let defaultHold = 3.0
    var hold = Self.defaultHold
    var spring: CGFloat = 1
    var tensionScale: CGFloat = 38
    var bounds = CGRect.zero
    var nodes = [Node]()
    var starts = [Int]()
    var counts = [Int]()
    var lastTick: Double?
    private static let outward = [CGVector(dx:0,dy:1),CGVector(dx:1,dy:0),
                                    CGVector(dx:0,dy:-1),CGVector(dx:-1,dy:0)]

    mutating func layout(_ rect:CGRect) {
        guard rect != bounds || nodes.isEmpty else { return }
        bounds = rect
        nodes.removeAll()
        starts.removeAll()
        counts.removeAll()
        let l:CGFloat = 10, r = rect.width-10, b:CGFloat = 9, t = rect.height-9
        let corners = [CGPoint(x:l,y:t),CGPoint(x:r,y:t),CGPoint(x:r,y:b),CGPoint(x:l,y:b)]
        for side in 0..<4 {
            let a = corners[side], b = corners[(side+1)%4]
            let dx = b.x-a.x, dy = b.y-a.y, length = hypot(dx,dy)
            let count = max(4,Int(ceil(length/7.5)))
            starts.append(nodes.count)
            counts.append(count)
            for k in 0..<count {
                let f = CGFloat(k)/CGFloat(count)
                nodes.append(Node(base:CGPoint(x:a.x+dx*f,y:a.y+dy*f),
                                  outset:Self.direction(side:side,fraction:f,length:length)))
            }
        }
        lastTick = nil
    }
    static func direction(side:Int,fraction:CGFloat,length:CGFloat) -> CGVector {
        let own = outward[side]
        let neighbor = outward[(side + (fraction < 0.5 ? 3 : 1)) % 4]
        let blend = 0.5 * max(0,1-min(fraction,1-fraction)*length/45)
        let x = own.dx*(1-blend) + neighbor.dx*blend
        let y = own.dy*(1-blend) + neighbor.dy*blend
        let magnitude = hypot(x,y)
        return CGVector(dx:x/magnitude,dy:y/magnitude)
    }
    static func closestDistanceSquared(_ p:CGPoint,_ a:CGPoint,_ b:CGPoint) -> CGFloat {
        let dx = b.x-a.x, dy = b.y-a.y
        let length = dx*dx+dy*dy
        let f = length > 0 ? min(1,max(0,((p.x-a.x)*dx+(p.y-a.y)*dy)/length)) : 0
        let x = p.x-a.x-dx*f, y = p.y-a.y-dy*f
        return x*x+y*y
    }
    mutating func tick(previous:CGPoint?, current:CGPoint?, now:Double, radius:CGFloat, travel:CGFloat) -> Bool {
        guard !nodes.isEmpty else { return false }
        let elapsed = min(1.0/24.0,max(1.0/240.0,now-(lastTick ?? now-1.0/60.0)))
        lastTick = now
        let radiusSquared = radius*radius
        let start = current.map { end in
            previous.flatMap { hypot($0.x-end.x,$0.y-end.y) < 8_192 ? $0 : nil } ?? end
        }
        var targets = [CGFloat](repeating:0,count:nodes.count)
        var active = false
        for i in nodes.indices {
            if let start, let current {
                let squared = Self.closestDistanceSquared(nodes[i].base,start,current)
                if squared < radiusSquared {
                    let x = min(1,max(0,(1-sqrt(squared)/radius)/0.60))
                    let contact = x*x*(3-2*x)
                    // A glancing contact may pull gently, but doesn't extend a hard shove.
                    if contact > 0.008 && (contact >= nodes[i].pressure*0.90 ||
                                           now-nodes[i].lastContact > max(hold,0.075)) {
                        nodes[i].pressure = contact
                        nodes[i].lastContact = now
                    }
                    targets[i] = contact * travel
                }
            }
            if now-nodes[i].lastContact <= max(hold,0.075) {
                targets[i] = max(targets[i],nodes[i].pressure*travel)
            } else {
                nodes[i].pressure = 0
            }
            active = active || targets[i] > 0 || abs(nodes[i].offset) > 0 || abs(nodes[i].velocity) > 0
        }
        guard active else { return false }
        let steps = max(1,Int(ceil(elapsed*150)))
        let dt = CGFloat(elapsed)/CGFloat(steps)
        let count = nodes.count
        for _ in 0..<steps {
            let offsets = nodes.map(\.offset)
            for i in nodes.indices {
                let x = offsets[i]
                let pushing = targets[i] > x
                let k:CGFloat = (pushing ? 615 : 280) * spring
                let friction:CGFloat = (pushing ? 43 : 25) * sqrt(spring)
                let tension = tensionScale * (offsets[(i+count-1)%count]+offsets[(i+1)%count]-2*x)
                nodes[i].velocity += (k*(targets[i]-x)-friction*nodes[i].velocity+tension)*dt
                nodes[i].offset += nodes[i].velocity*dt
                if targets[i] == 0 && abs(nodes[i].offset) < 0.012 && abs(nodes[i].velocity) < 0.10 {
                    nodes[i].offset = 0
                    nodes[i].velocity = 0
                }
            }
        }
        return true
    }

    func displacement(side:Int, fraction:CGFloat) -> CGVector {
        guard starts.count == 4 else { return .zero }
        let p = max(0,min(1,fraction))*CGFloat(counts[side])
        let whole = Int(p)
        let blend = p-CGFloat(whole)
        let a = nodes[(starts[side]+whole)%nodes.count]
        let b = nodes[(starts[side]+whole+1)%nodes.count]
        return CGVector(dx:a.outset.dx*a.offset*(1-blend)+b.outset.dx*b.offset*blend,
                        dy:a.outset.dy*a.offset*(1-blend)+b.outset.dy*b.offset*blend)
    }
}

final class Lights: NSView {
    private var cord = CordPhysics()
    private var look = Look()
    private var cachedGlass: CGPath?
    private var cachedColors = [NSColor]()
    var borderDepth: CGFloat { max(44, ceil(13 + look.number("cordSag") + (6 + look.number("glowRadius")) * bulbSize)) }
    func configure(_ next: Look, animateEdges: Bool = false) {
        look = next
        cachedGlass = next.glass
        cachedColors = next.palette
        theme = next.theme
        shape = next.shape
        bulbSize = next.number("bulbSize")
        intensity = next.number("twinkleIntensity")
        paused = next.flag("steady")
        eraserRadius = next.number("eraserRadius")
        eraserDelay = next.number("eraserDelay")
        cord.spring = next.number("cordBounce")
        cord.tensionScale = next.number("cordTension")
        setEdges(next.int("lightsEdgeMask"),animated:animateEdges)
        needsDisplay = true
    }
    private var edgeMask = ScreenEdge.allMask
    private var edgeMotion = EdgeMotion()
    func setEdges(_ mask:Int, animated:Bool) {
        edgeMask = mask
        edgeMotion.set(mask,animated:animated)
        redrawBorder()
    }
    func stepEdges(_ seconds:Double) -> Bool { edgeMotion.step(seconds) }
    var eraserRadius: CGFloat = 76
    var eraserDelay: Double {
        get { cord.hold }
        set { cord.hold = newValue }
    }
    private var borderStrips: [NSRect] {
        let w = bounds.width, h = bounds.height, depth = borderDepth
        let strips = [NSRect(x:0,y:h-depth,width:w,height:depth),NSRect(x:w-depth,y:0,width:depth,height:h),
                      NSRect(x:0,y:0,width:w,height:depth),NSRect(x:0,y:0,width:depth,height:h)]
        return strips
    }
    func redrawBorder() { borderStrips.forEach { setNeedsDisplay($0) } }
    func resetEraser() {
        cord = CordPhysics(hold:cord.hold,spring:cord.spring,tensionScale:cord.tensionScale)
        redrawBorder()
    }
    func updateEraser(global:CGPoint, previous:CGPoint?, frame:NSRect, now:Double) -> Bool {
        guard edgeMask != 0 && bounds.width > 100 && bounds.height > 100 else { return false }
        func local(_ point:CGPoint) -> CGPoint {
            CGPoint(x:point.x-frame.minX,y:point.y-frame.minY)
        }
        cord.layout(bounds)
        return cord.tick(previous:previous.map(local),current:local(global),now:now,
                         radius:eraserRadius,travel:max(33+12*bulbSize,borderDepth))
    }
    var electricity: CGFloat = 1
    var switchSlide: CGFloat = 0
    var intensity: Double = 1 { didSet { needsDisplay = true } }
    var bulbSize: CGFloat = 1 { didSet { needsDisplay = true } }
    var shape: BulbShape = .mini { didSet { needsDisplay = true } }
    var paused = false { didSet { needsDisplay = true } }
    var phase: Double = 0
    private let space = CGColorSpace(name: CGColorSpace.sRGB)!
    private let glowStops: [CGFloat] = [0, 0.27, 0.59, 1]
    private func gradient(_ colors: [CGColor], _ stops: [CGFloat]) -> CGGradient? {
        CGGradient(colorsSpace: space, colors: colors as CFArray, locations: stops)
    }

    // Thermal response of a tiny filament: it heats quickly and cools more slowly.
    // Deterministic, staggered intervals keep neighboring bulbs from breathing in sync.
    static func heat(time: Double, bulb: Int, side: Int, warm: Double = 0.075, cool: Double = 0.14) -> Double {
        let seed = bulb * 31 + side * 127
        let t = time + Double((seed * 67) % 441) / 73.0
        var remaining = t.truncatingRemainder(dividingBy: 43.0)
        for event in 0..<11 {
            let code = (seed * 29 + event * 113 + event * event * 19) % 149
            let interval = 2.4 + Double(code) / 45.0
            if remaining < interval {
                let duration = 0.33 + Double(code % 14) * 0.036
                let low = 0.20 + Double(code % 7) * 0.026
                if remaining < duration {
                    return low + (1 - low) * exp(-remaining / cool)
                }
                let atSwitch = low + (1 - low) * exp(-duration / cool)
                return 1 - (1 - atSwitch) * exp(-(remaining - duration) / warm)
            }
            remaining -= interval
        }
        return 1
    }
    var theme: LightsTheme = .classic { didSet { redrawBorder() } }
    override var isOpaque: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext, bounds.width > 100, bounds.height > 100 else { return }
        c.clear(dirtyRect)
        let shifts = edgeMotion.shifts(global:switchSlide,travel:max(52+13*bulbSize,borderDepth+5))
        let colors = cachedColors.isEmpty ? theme.palette : cachedColors
        let spacing = look.number("bulbSpacing"), sag = look.number("cordSag")
        let wire = look.color("cordColor",theme.wire), wireWidth = look.number("cordWidth")
        let socket = look.color("socketColor",.darkGray)
        let glow = look.number("glowOpacity"), radius = look.number("glowRadius")
        let brightness = look.number("bulbBrightness"), mode = look.string("twinkleMode")
        let warm = look.number("filamentHeat"), cool = look.number("filamentCool")
        let reach = max(radius,8) * bulbSize + 2
        let left: CGFloat = 10, right = bounds.width - 10, bottom: CGFloat = 9, top = bounds.height - 9
        let corners = [CGPoint(x:left,y:top), CGPoint(x:right,y:top), CGPoint(x:right,y:bottom), CGPoint(x:left,y:bottom)]
        for side in 0..<4 where !edgeMotion.powers[side].stowed {
            let a = corners[side], b = corners[(side+1)%4]
            let dx = b.x-a.x, dy = b.y-a.y
            let length = hypot(dx,dy)
            let n = max(3, Int(length/spacing))
            let nx: CGFloat = side == 1 ? -1 : side == 3 ? 1 : 0
            let ny: CGFloat = side == 0 ? -1 : side == 2 ? 1 : 0
            func pos(_ t: CGFloat) -> CGPoint {
                let f = max(0,min(1,t))
                let sway = sin(f * CGFloat(n) * .pi) * sag
                let d = cord.displacement(side:side,fraction:f)
                let slide = EdgeMotion.offset(side:side,fraction:f,length:length,shifts:shifts)
                return CGPoint(x:a.x + dx*f + nx*sway + d.dx + slide.dx,
                               y:a.y + dy*f + ny*sway + d.dy + slide.dy)
            }
            c.setLineWidth(max(0.01,wireWidth))
            c.setStrokeColor(wireWidth > 0 ? wire.cgColor : NSColor.clear.cgColor)
            c.move(to:pos(0))
            for j in 1...(n*8) { c.addLine(to:pos(CGFloat(j)/CGFloat(n*8))) }
            c.strokePath()
            let edgeElectricity = electricity * edgeMotion.powers[side].warmth
            for j in 0..<n {
                let f = (CGFloat(j)+0.5)/CGFloat(n)
                let pt = pos(f)
                let delta = 0.12/CGFloat(n)
                let before = pos(f-delta), after = pos(f+delta)
                let bend = atan2(dx*(after.y-before.y)-dy*(after.x-before.x),
                                 dx*(after.x-before.x)+dy*(after.y-before.y))
                let tilt = min(0.68,max(-0.68,bend))*0.72
                let ix = nx*cos(tilt)-ny*sin(tilt), iy = nx*sin(tilt)+ny*cos(tilt)
                let color = colors[(j+side)%colors.count]
                let bx = pt.x + ix*5*bulbSize, by = pt.y + iy*5*bulbSize
                guard dirtyRect.intersects(CGRect(x:bx-reach,y:by-reach,width:reach*2,height:reach*2)) else { continue }
                let rawHeat: Double
                switch mode {
                case "Chase": rawHeat = 0.36 + 0.64 * pow((1 + cos(phase * 3 - Double(j+side) * 0.71)) * 0.5,3)
                case "Tide": rawHeat = 0.62 + 0.38 * sin(phase * 1.7 + Double(side) * 0.7 + f * 4.3)
                case "Duet": rawHeat = 0.65 + 0.35 * cos(phase * 2.1 + Double((j+side)%2) * .pi)
                case "Sparkle": rawHeat = 0.52 + 0.48 * pow(max(0,cos(phase * (1.9 + 0.21 * Double(j%7)) + Double(j*37+side))),12)
                default: rawHeat = Self.heat(time:phase,bulb:j,side:side,warm:warm,cool:cool)
                }
                let heat = Double(edgeElectricity) * (paused ? 1.0 : 1 - intensity * (1 - rawHeat))
                let emission = min(1, CGFloat(pow(heat, 2.15)) * brightness)
                c.saveGState()
                c.translateBy(x:bx,y:by)
                c.rotate(by:atan2(-ix, iy))
                c.scaleBy(x:bulbSize,y:bulbSize)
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

                let shell = cachedGlass ?? shape.path()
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
                c.restoreGState()
            }
        }

    }
}
