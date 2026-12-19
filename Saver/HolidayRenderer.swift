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

enum SnowTool: String, CaseIterable {
    case off = "None", shovel = "Shovel", blower = "Leaf blower", broom = "Broom", melt = "Heat lamp"
}
struct SnowSettings {
    static let sliders: [(String,String,ClosedRange<Double>,Double)] = [
        ("Flurry density","snowDensity",0.25...3,1),
        ("Fall speed","snowFallSpeed",0.35...2.5,1),
        ("Flake size","snowFlakeSize",0.55...2.2,1),
        ("Wind","snowWind",(-95)...95,0),
        ("Drift depth","snowDriftDepth",0...120,64),
        ("Tool size","snowToolSize",18...115,52)
    ]
    var values = SnowSettings.sliders.map { row -> Double in
        guard let v = UserDefaults.standard.object(forKey:row.1) as? Double, v.isFinite else { return row.3 }
        return min(row.2.upperBound,max(row.2.lowerBound,v))
    }
    var tool = SnowTool(rawValue:UserDefaults.standard.string(forKey:"snowTool") ?? "") ?? .shovel
    var holdShift = UserDefaults.standard.object(forKey:"snowHoldShift") as? Bool ?? true
    func caption(_ n:Int) -> String {
        let title = Self.sliders[n].0, value = values[n]
        if n == 3 { return value.rounded() == 0 ? "Wind: calm" : "Wind: \(Int(abs(value).rounded())) \(value < 0 ? "←" : "→")" }
        if n == 4 && value < 2 { return "Drift depth: off" }
        if n >= 4 { return "\(title): \(Int(value.rounded())) pt" }
        return "\(title): \(Int((value*100).rounded()))%"
    }
}

struct SnowField {
    struct Flake { var x:CGFloat, y:CGFloat, speed:CGFloat, radius:CGFloat, phase:CGFloat, drift:CGFloat }
    struct Grain { var x:CGFloat, y:CGFloat, vx:CGFloat, vy:CGFloat, shade:UInt8, life:CGFloat }
    static let cell:CGFloat = 2.5
    static let rows = 48
    private(set) var size = CGSize.zero
    private(set) var flakes = [Flake]()
    private(set) var airborne = [Grain]()
    private(set) var heights = [Int]()
    private var cells = [UInt8]()
    private var state:UInt64 = 0x192b28e58a195b7
    private var time:CGFloat = 0
    private var parity = false
    private var toolCredit:CGFloat = 0
    var mass: Int { heights.reduce(0,+) + airborne.count }
    func shade(_ x:Int,_ y:Int) -> UInt8 { cells[x*Self.rows+y] }
    func height(_ x:Int) -> CGFloat { CGFloat(heights[x])*Self.cell }
    func column(_ x:CGFloat) -> Int { min(heights.count-1,max(0,Int(x/Self.cell))) }
    private mutating func random() -> CGFloat {
        state = state &* 2862933555777941757 &+ 3037000493
        return CGFloat((state >> 40) & 0xFFFFFF) / 16777216
    }
    private mutating func flake(seed:Bool) -> Flake {
        let x = random()*size.width, y = seed ? random()*size.height : size.height+random()*32
        let depth = random()
        return Flake(x:x,y:y,speed:47+depth*95,radius:0.52+depth*1.42,phase:random()*6.28,drift:random()*25-12.5)
    }
    mutating func layout(_ next:CGSize) {
        guard next != size, next.width > 0, next.height > 0 else { return }
        size = next
        let n = max(1,Int(ceil(size.width/Self.cell)))
        heights = Array(repeating:0,count:n)
        cells = Array(repeating:0,count:n*Self.rows)
        airborne.removeAll(); flakes.removeAll()
    }
    @discardableResult mutating func add(_ grain:UInt8, to x:Int, cap:Int) -> Bool {
        let y = heights[x]
        guard y < min(Self.rows,cap) else { return false }
        cells[x*Self.rows+y] = grain
        heights[x] += 1
        return true
    }
    private mutating func pop(_ x:Int) -> UInt8 {
        heights[x] -= 1
        let i = x*Self.rows+heights[x], grain = cells[i]
        cells[i] = 0
        return grain
    }
    mutating func settle() {
        guard heights.count > 1 else { return }
        parity.toggle()
        // One top grain moves sideways and down per pair; sweeping both directions avoids a leftward bias.
        for j in stride(from:parity ? 0 : 1,to:heights.count-1,by:2) {
            let right = j+1
            let dx = heights[j]-heights[right]
            let leftHigher = dx > 0
            let from = leftHigher ? j : right, to = leftHigher ? right : j
            if abs(dx) >= 3 || (abs(dx) == 2 && shade(from,heights[from]-1) == 1) {
                let g = pop(from)
                _ = add(g,to:to,cap:Self.rows)
            }
        }
        // Melt cells only when explicitly using the heat lamp or clearing snow.
    }
    mutating func clear() {
        heights = Array(repeating:0,count:heights.count)
        cells = Array(repeating:0,count:cells.count)
        airborne.removeAll()
    }
    mutating func work(_ tool:SnowTool, at p:CGPoint, from prior:CGPoint?, radius:CGFloat, dt:CGFloat) {
        guard tool != .off, !heights.isEmpty else { return }
        let a = prior ?? p
        guard min(a.y,p.y) < CGFloat(Self.rows)*Self.cell+radius, max(a.y,p.y) >= -radius else { return }
        let d = CGPoint(x:p.x-a.x,y:p.y-a.y), denominator = d.x*d.x+d.y*d.y
        let side:CGFloat = abs(d.x)>0.35 ? (d.x < 0 ? -1 : 1) : (p.x < size.width/2 ? -1 : 1)
        let lo = column(min(a.x,p.x)-radius), hi = column(max(a.x,p.x)+radius)
        let speed:CGFloat = tool == .blower ? 880 : tool == .melt ? 650 : tool == .broom ? 530 : 760
        toolCredit = min(80,toolCredit+dt*speed)
        let candidates = (lo...hi).filter { x in
            guard heights[x] > 0 else { return false }
            let cx = (CGFloat(x)+0.5)*Self.cell, cy = height(x)
            let t = denominator > 0 ? min(1,max(0,((cx-a.x)*d.x+(cy-a.y)*d.y)/denominator)) : 1
            return hypot(cx-a.x-t*d.x,cy-a.y-t*d.y) < radius
        }
        guard !candidates.isEmpty else { return }
        let start = Int(random()*CGFloat(candidates.count))
        var used = 0
        for j in 0..<min(Int(toolCredit),candidates.count*(tool == .shovel ? 3 : 2)) {
            let x = candidates[(j+start)%candidates.count]
            guard heights[x] > 0, airborne.count < 1800 || tool == .melt else { continue }
            let y = height(x), g = pop(x)
            used += 1
            if tool == .melt { continue }
            let h = random()
            let vx:CGFloat, vy:CGFloat
            switch tool {
            case .blower: vx = side*(165+245*h); vy = 46+180*random()
            case .shovel: vx = side*(55+135*h); vy = 100+100*random()
            case .broom: vx = side*(72+100*h); vy = 16+29*random()
            default: continue
            }
            airborne.append(Grain(x:(CGFloat(x)+0.5)*Self.cell,y:y+1,vx:vx,vy:vy,shade:g,life:3))
        }
        toolCredit -= CGFloat(used)
    }
    mutating func tick(_ seconds:Double, settings:SnowSettings, pointer:CGPoint?, prior:CGPoint?) {
        guard !heights.isEmpty else { return }
        let dt = CGFloat(min(0.065,max(0,seconds)))
        time += dt
        let desired = min(530,max(7,Int(CGFloat(settings.values[0])*min(190,max(24,size.width*size.height/13000)))))
        while flakes.count < desired { let f = flake(seed:true); flakes.append(f) }
        if flakes.count > desired { flakes.removeLast(flakes.count-desired) }
        let cap = Int(settings.values[4]/Double(Self.cell))
        let wind = CGFloat(settings.values[3])
        for i in flakes.indices {
            var f = flakes[i]
            f.x += (wind+f.drift+sin(time*0.9+f.phase)*17)*dt
            f.y -= f.speed*CGFloat(settings.values[1])*dt
            f.x = (f.x.truncatingRemainder(dividingBy:size.width)+size.width).truncatingRemainder(dividingBy:size.width)
            let x = column(f.x)
            if f.y <= height(x) {
                if cap > 0 {
                    let g = UInt8(1+Int(random()*3))
                    _ = add(g,to:x,cap:cap)
                }
                f = flake(seed:false)
            }
            flakes[i] = f
        }
        if let p = pointer { work(settings.tool,at:p,from:prior,radius:CGFloat(settings.values[5]),dt:dt) }
        var write = 0
        for i in airborne.indices {
            var g = airborne[i]
            let oldY = g.y
            g.life -= dt; g.vx *= max(0,1-0.24*dt)
            g.vy -= 420*dt; g.x += (g.vx+wind*0.25)*dt; g.y += g.vy*dt
            guard g.x >= 0 && g.x < size.width && g.life > 0 else { continue }
            let x = column(g.x)
            if g.y <= height(x) && (g.vy <= 0 || oldY <= height(x)-Self.cell) {
                if !add(g.shade,to:x,cap:max(cap,heights[x]+1)) {
                    let side = g.vx >= 0 ? 1 : -1
                    let adjacent = x+side
                    if heights.indices.contains(adjacent), add(g.shade,to:adjacent,cap:Self.rows) { continue }
                    if heights.indices.contains(adjacent) {
                        g.y = height(adjacent)+1
                        g.x = (CGFloat(adjacent)+0.5)*Self.cell
                        g.vy = 8
                    } else { continue }
                } else { continue }
            }
            airborne[write] = g; write += 1
        }
        if write < airborne.count { airborne.removeLast(airborne.count-write) }
        settle(); settle()
    }
}

final class SnowCanvas: NSView {
    var theme: LightsTheme = .classic
    private var field = SnowField()
    private let dust = CAShapeLayer(), flakes = CAShapeLayer(), bank = CAShapeLayer()
    private let shadeLayers = (0..<3).map { _ in CAShapeLayer() }
    override init(frame:NSRect) {
        super.init(frame:frame)
        wantsLayer = true
        ([bank]+shadeLayers+[dust,flakes]).forEach { layer?.addSublayer($0) }
    }
    required init?(coder:NSCoder) { fatalError("not used") }
    func clearSnow() { field.clear() }
    func paintSnow(in context: CGContext) {
        for shape in [bank] + shadeLayers + [dust, flakes] {
            guard let path = shape.path, let color = shape.fillColor else { continue }
            context.setFillColor(color)
            context.addPath(path)
            context.fillPath()
        }
    }
    func step(_ seconds:Double, settings:SnowSettings, pointer:CGPoint?, prior:CGPoint?) {
        field.layout(bounds.size)
        field.tick(seconds,settings:settings,pointer:pointer,prior:prior)
        let distant = CGMutablePath(), near = CGMutablePath(), drift = CGMutablePath()
        let shades = (0..<3).map { _ in CGMutablePath() }
        for f in field.flakes {
            let r = f.radius*CGFloat(settings.values[2]), target = f.radius > 1.25 ? near : distant
            target.addEllipse(in:CGRect(x:f.x-r,y:f.y-r,width:2*r,height:2*r))
        }
        for g in field.airborne {
            shades[Int(g.shade)-1].addEllipse(in:CGRect(x:g.x-1.45,y:g.y-1.45,width:2.9,height:2.9))
        }
        let c = SnowField.cell
        var x = 0
        while x < field.heights.count {
            let h = field.heights[x]
            let start = x
            x += 1
            while x < field.heights.count && field.heights[x] == h { x += 1 }
            if h > 0 {
                drift.addRect(CGRect(x:CGFloat(start)*c,y:0,width:CGFloat(x-start)*c,height:CGFloat(h)*c))
            }
        }
        for i in field.heights.indices {
            let h = field.heights[i]
            guard h > 0 else { continue }
            for y in max(0,h-3)..<h {
                let shade = Int(field.shade(i,y))-1
                shades[shade].addRect(CGRect(x:CGFloat(i)*c+0.18,y:CGFloat(y)*c+0.2,width:c-0.32,height:c-0.34))
            }
        }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        for child in [bank,dust,flakes]+shadeLayers { child.frame = bounds }
        let tint = theme.snow
        bank.fillColor = tint.withAlphaComponent(0.76).cgColor; bank.path = drift
        let shadesInk = [NSColor.white.withAlphaComponent(0.32),tint.withAlphaComponent(0.82),NSColor(srgbRed:0.64,green:0.80,blue:0.91,alpha:0.30)]
        for i in 0..<3 { shadeLayers[i].fillColor = shadesInk[i].cgColor; shadeLayers[i].path = shades[i] }
        dust.fillColor = tint.withAlphaComponent(0.54).cgColor; dust.path = distant
        flakes.fillColor = tint.withAlphaComponent(0.90).cgColor; flakes.path = near
        CATransaction.commit()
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

enum CandyLever {
    static func icon(on:Bool) -> NSImage {
        let image = NSImage(size:NSSize(width:30,height:20),flipped:false) { _ in
            guard let c = NSGraphicsContext.current?.cgContext else { return false }
            let ivory = NSColor(srgbRed:1,green:0.96,blue:0.88,alpha:1)
            let red = NSColor(srgbRed:0.87,green:0.09,blue:0.16,alpha:1)
            let darkRed = NSColor(srgbRed:0.48,green:0.04,blue:0.10,alpha:1)
            func fill(_ rect:CGRect, _ radius:CGFloat, _ color:NSColor) {
                c.setFillColor(color.cgColor)
                c.addPath(CGPath(roundedRect:rect,cornerWidth:radius,cornerHeight:radius,transform:nil))
                c.fillPath()
            }
            fill(CGRect(x:1.5,y:2,width:27,height:7.5),3,darkRed)
            fill(CGRect(x:2,y:3.1,width:26,height:7.5),3,ivory)
            fill(CGRect(x:10.6,y:5.7,width:8.8,height:3.6),1.7,darkRed)
            c.saveGState()
            c.translateBy(x:15,y:7.4)
            c.rotate(by:on ? -0.48 : 0.58)
            let lever = CGRect(x:-2.3,y:0,width:4.6,height:10.7)
            let leverPath = CGPath(roundedRect:lever,cornerWidth:2.1,cornerHeight:2.1,transform:nil)
            c.addPath(leverPath); c.clip()
            c.setFillColor(ivory.cgColor); c.fill(lever)
            c.setStrokeColor(red.cgColor); c.setLineWidth(2.0)
            for y:CGFloat in [0.8,4.5,8.2,11.9] {
                c.move(to:CGPoint(x:-3,y:y-1.4))
                c.addLine(to:CGPoint(x:3,y:y+1.2))
            }
            c.strokePath()
            c.setStrokeColor(darkRed.withAlphaComponent(0.48).cgColor); c.setLineWidth(0.65)
            c.addPath(leverPath); c.strokePath()
            c.restoreGState()
            let status = on ? NSColor(srgbRed:0.12,green:0.65,blue:0.30,alpha:1) : NSColor(srgbRed:0.83,green:0.14,blue:0.20,alpha:1)
            fill(CGRect(x:on ? 22.8 : 4.6,y:5.2,width:2.9,height:2.9),1.45,status)
            return true
        }
        image.isTemplate = false
        return image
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
                let k:CGFloat = pushing ? 615 : 280
                let friction:CGFloat = pushing ? 43 : 25
                let tension = 38 * (offsets[(i+count-1)%count]+offsets[(i+1)%count]-2*x)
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
        let w = bounds.width, h = bounds.height
        let strips = [NSRect(x:0,y:h-44,width:w,height:44),NSRect(x:w-44,y:0,width:44,height:h),
                      NSRect(x:0,y:0,width:w,height:44),NSRect(x:0,y:0,width:44,height:h)]
        return strips
    }
    func redrawBorder() { borderStrips.forEach { setNeedsDisplay($0) } }
    func resetEraser() {
        cord = CordPhysics(hold:cord.hold)
        redrawBorder()
    }
    func updateEraser(global:CGPoint, previous:CGPoint?, frame:NSRect, now:Double) -> Bool {
        guard edgeMask != 0 && bounds.width > 100 && bounds.height > 100 else { return false }
        func local(_ point:CGPoint) -> CGPoint {
            CGPoint(x:point.x-frame.minX,y:point.y-frame.minY)
        }
        cord.layout(bounds)
        return cord.tick(previous:previous.map(local),current:local(global),now:now,
                         radius:eraserRadius,travel:33+12*bulbSize)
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
    static func heat(time: Double, bulb: Int, side: Int) -> Double {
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
                    return low + (1 - low) * exp(-remaining / 0.14)
                }
                let atSwitch = low + (1 - low) * exp(-duration / 0.14)
                return 1 - (1 - atSwitch) * exp(-(remaining - duration) / 0.075)
            }
            remaining -= interval
        }
        return 1
    }
    var theme: LightsTheme = .classic { didSet { redrawBorder() } }
    var clearsDrawingSurface = true
    override var isOpaque: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext, bounds.width > 100, bounds.height > 100 else { return }
        if clearsDrawingSurface { c.clear(dirtyRect) }
        let shifts = edgeMotion.shifts(global:switchSlide,travel:52+13*bulbSize)
        let colors = theme.palette
        let left: CGFloat = 10, right = bounds.width - 10, bottom: CGFloat = 9, top = bounds.height - 9
        let corners = [CGPoint(x:left,y:top), CGPoint(x:right,y:top), CGPoint(x:right,y:bottom), CGPoint(x:left,y:bottom)]
        for side in 0..<4 where !edgeMotion.powers[side].stowed {
            let a = corners[side], b = corners[(side+1)%4]
            let dx = b.x-a.x, dy = b.y-a.y
            let length = hypot(dx,dy)
            let n = max(3, Int(length/37))
            let nx: CGFloat = side == 1 ? -1 : side == 3 ? 1 : 0
            let ny: CGFloat = side == 0 ? -1 : side == 2 ? 1 : 0
            func pos(_ t: CGFloat) -> CGPoint {
                let f = max(0,min(1,t))
                let sway = sin(f * CGFloat(n) * .pi) * 2
                let d = cord.displacement(side:side,fraction:f)
                let slide = EdgeMotion.offset(side:side,fraction:f,length:length,shifts:shifts)
                return CGPoint(x:a.x + dx*f + nx*sway + d.dx + slide.dx,
                               y:a.y + dy*f + ny*sway + d.dy + slide.dy)
            }
            c.setLineWidth(1)
            c.setStrokeColor(theme.wire.cgColor)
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
                guard dirtyRect.intersects(CGRect(x:bx-23,y:by-23,width:46,height:46)) else { continue }
                let rawHeat = Self.heat(time: phase, bulb: j, side: side)
                let heat = Double(edgeElectricity) * (paused ? 1.0 : 1 - intensity * (1 - rawHeat))
                let emission = CGFloat(pow(heat, 2.15))
                c.saveGState()
                c.translateBy(x:bx,y:by)
                c.rotate(by:atan2(-ix, iy))
                c.scaleBy(x:bulbSize,y:bulbSize)
                let rgb = (color.redComponent, color.greenComponent, color.blueComponent)
                // Retain the original saturated bulb color at full power.
                // Dim the colored glass and emitted glow, without a black rim.
                func glass(_ lightMix: CGFloat) -> CGColor {
                    let power = 0.15 + 0.33 * edgeElectricity + 0.52 * CGFloat(heat)
                    func channel(_ hue: CGFloat) -> CGFloat {
                        let base = hue * power
                        return base + (1 - base) * lightMix
                    }
                    return NSColor(srgbRed:channel(rgb.0), green:channel(rgb.1),
                                   blue:channel(rgb.2), alpha:1).cgColor
                }

                // Only the light spills over the background; the socket and glass are solid.
                let bloom = 0.43 * emission
                if let glow = gradient([color.withAlphaComponent(bloom).cgColor,
                                        color.withAlphaComponent(bloom * 0.70).cgColor,
                                        color.withAlphaComponent(bloom * 0.22).cgColor,
                                        color.withAlphaComponent(0).cgColor], glowStops) {
                    c.drawRadialGradient(glow, startCenter: .zero, startRadius: 1,
                                          endCenter: .zero, endRadius: 5 + 5 * emission, options: [])
                }
                c.setFillColor(NSColor(srgbRed:0.13,green:0.21,blue:0.14,alpha:1).cgColor)
                c.fill(CGRect(x:-1.55,y:-5.6,width:3.1,height:3.6))

                let shell = shape.path()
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
