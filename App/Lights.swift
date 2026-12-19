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

struct HolidayRelease {
    static let id = "1.6-screen-saver"
    static let title = "Snow day, on demand"
    static let note = "Start your Mac’s screen saver right from the Christmas Lights menu. No need to wait for the idle timer."
}

final class PostcardArt: NSView {
    override func draw(_ dirtyRect:NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext else { return }
        let space = CGColorSpace(name:CGColorSpace.sRGB)!
        func col(_ r:CGFloat,_ g:CGFloat,_ b:CGFloat,_ a:CGFloat=1)->CGColor { CGColor(srgbRed:r,green:g,blue:b,alpha:a) }
        let clip = CGPath(roundedRect:bounds,cornerWidth:7,cornerHeight:7,transform:nil)
        c.addPath(clip); c.clip()
        c.scaleBy(x:bounds.width/300,y:bounds.height/112)
        let sky = CGGradient(colorsSpace:space,colors:[col(0.035,0.15,0.16),col(0.10,0.32,0.34)] as CFArray,locations:[0,1])!
        c.drawLinearGradient(sky,start:CGPoint(x:0,y:112),end:CGPoint(x:0,y:0),options:[])
        for i in 0..<82 {
            let x = CGFloat((i*113+19)%300)
            let y = CGFloat(14+(i*73+17)%97)
            let r:CGFloat = i%13 == 0 ? 1.55 : 0.65
            c.setFillColor(col(0.93,0.99,1,i%5==0 ? 0.78 : 0.42))
            c.fillEllipse(in:CGRect(x:x,y:y,width:2*r,height:2*r))
        }
        func hill(_ height:CGFloat,_ color:CGColor) {
            c.setFillColor(color)
            c.move(to:CGPoint(x:0,y:height+2))
            c.addCurve(to:CGPoint(x:300,y:height+5),control1:CGPoint(x:110,y:height+39),
                       control2:CGPoint(x:220,y:height-22))
            c.addLine(to:CGPoint(x:300,y:0)); c.addLine(to:.zero); c.closePath(); c.fillPath()
        }
        hill(17,col(0.60,0.79,0.77))
        hill(7,col(0.88,0.94,0.89))
        for (x,y,h) in [(36.0,15.0,36.0),(64,22,22),(237,14,29),(260,15,40)] {
            c.setFillColor(col(0.15,0.38,0.33))
            c.move(to:CGPoint(x:x,y:y+h)); c.addLine(to:CGPoint(x:x-h*0.35,y:y))
            c.addLine(to:CGPoint(x:x+h*0.35,y:y)); c.closePath(); c.fillPath()
        }
        c.setStrokeColor(col(0.66,0.77,0.51)); c.setLineWidth(1.3)
        c.move(to:CGPoint(x:-4,y:108))
        c.addQuadCurve(to:CGPoint(x:304,y:103),control:CGPoint(x:145,y:42))
        c.strokePath()
        let lights = [col(1,0.34,0.31),col(1,0.82,0.37),col(0.45,0.96,0.66),col(0.49,0.81,1)]
        for i in 1..<13 {
            let f = CGFloat(i)/13
            let x = (1-f)*(1-f)*(-4)+2*(1-f)*f*145+f*f*304
            let y = (1-f)*(1-f)*108+2*(1-f)*f*42+f*f*103-4
            let color = lights[i%4]
            c.saveGState(); c.setShadow(offset:.zero,blur:7,color:color.copy(alpha:0.9))
            c.setFillColor(color); c.fillEllipse(in:CGRect(x:x-2.2,y:y-2.2,width:4.4,height:5.4))
            c.restoreGState()
        }
        c.setStrokeColor(col(1,0.87,0.50,0.9)); c.setLineWidth(0.85)
        for (x,y,z) in [(101.0,49.0,5.0),(174,44,6),(212,63,4)] {
            c.move(to:CGPoint(x:x-z,y:y)); c.addLine(to:CGPoint(x:x+z,y:y))
            c.move(to:CGPoint(x:x,y:y-z)); c.addLine(to:CGPoint(x:x,y:y+z))
        }
        c.strokePath()
    }
}

final class PostcardView: NSView {
    override func draw(_ dirtyRect:NSRect) {
        let border = NSBezierPath(roundedRect:bounds.insetBy(dx:0.5,dy:0.5),xRadius:12,yRadius:12)
        NSColor(srgbRed:0.995,green:0.974,blue:0.91,alpha:1).setFill()
        border.fill()
        NSColor(srgbRed:0.78,green:0.57,blue:0.36,alpha:0.95).setStroke()
        border.lineWidth = 1
        border.stroke()
        let inner = NSBezierPath(roundedRect:bounds.insetBy(dx:5.5,dy:5.5),xRadius:8,yRadius:8)
        NSColor(srgbRed:0.80,green:0.22,blue:0.21,alpha:0.25).setStroke()
        inner.lineWidth = 0.7
        inner.stroke()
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
    override var isOpaque: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext, bounds.width > 100, bounds.height > 100 else { return }
        c.clear(dirtyRect)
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
final class Overlay: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
final class Controller: NSObject, NSApplicationDelegate {
    var panels = [Overlay]()
    var views = [Lights]()
    var snowViews = [SnowCanvas]()
    var snowSettings = SnowSettings()
    var snowToolRows = [NSButton]()
    var snowEnabled = UserDefaults.standard.bool(forKey:"snowfall")
    var theme = LightsTheme(rawValue:UserDefaults.standard.string(forKey:"lightsTheme") ?? "") ?? .classic
    var themeRows = [NSButton]()
    var lastSnowDraw = ProcessInfo.processInfo.systemUptime
    var lastSnowPointer: CGPoint?
    var postcard: Overlay?
    var postcardTimer: Timer?
    var item: NSStatusItem?
    var tick: Timer?
    let preferences = NSPopover()
    var preferencePages = [NSView]()
    var powerMenuRow: NSButton?
    var launchScreenSaver: (URL, @escaping (Error?) -> Void) -> Void = { url, completion in
        let configuration = NSWorkspace.OpenConfiguration()
        NSWorkspace.shared.openApplication(at: url, configuration: configuration) { _, error in
            completion(error)
        }
    }
    static let screenSaverEngine = URL(fileURLWithPath:
        "/System/Library/CoreServices/ScreenSaverEngine.app", isDirectory: true)
    var power = StrandPower(on:UserDefaults.standard.object(forKey:"lightsPowered") as? Bool ?? true)
    var steady = false
    var lastTick = ProcessInfo.processInfo.systemUptime
    var lastTwinkleDraw = 0.0
    var previousPointer: CGPoint?
    var phase = 0.0
    var size: CGFloat = {
        let stored = UserDefaults.standard.double(forKey:"bulbSize")
        return stored > 0 ? min(1.85, max(0.65, stored)) : 1.0
    }()
    var shape = BulbShape(rawValue:UserDefaults.standard.string(forKey:"bulbShape") ?? "") ?? .mini
    var shapeRows = [NSButton]()
    var edgeMask = (UserDefaults.standard.object(forKey:"lightsEdgeMask") as? Int ?? ScreenEdge.allMask) & ScreenEdge.allMask
    var speed = min(2.5, max(0.25, UserDefaults.standard.object(forKey:"twinkleSpeed") as? Double ?? 1))
    var intensity = min(1, max(0, UserDefaults.standard.object(forKey:"twinkleIntensity") as? Double ?? 1))
    var labels = [Int: NSTextField]()
    var eraserEnabled = UserDefaults.standard.object(forKey:"eraserEnabled") as? Bool ?? true
    var eraserDelay = min(10, max(0, UserDefaults.standard.object(forKey:"eraserDelay") as? Double ?? CordPhysics.defaultHold))
    var eraserRadius = min(200, max(24, UserDefaults.standard.object(forKey:"eraserRadius") as? Double ?? 76))

    func addSlider(to container:NSView, x:CGFloat, width:CGFloat, y:CGFloat, tag:Int, label:String,
                   range:ClosedRange<Double>, value:Double, display:String) {
        let field = NSTextField(labelWithString:display)
        field.font = .systemFont(ofSize:12)
        field.frame = NSRect(x:x,y:y+22,width:width,height:17)
        container.addSubview(field)
        labels[tag] = field
        let slider = NSSlider(value:value,minValue:range.lowerBound,maxValue:range.upperBound,
                              target:self,action:#selector(changeSlider(_:)))
        slider.tag = tag
        slider.frame = NSRect(x:x,y:y+2,width:width,height:20)
        slider.isContinuous = true
        slider.setAccessibilityLabel(label)
        container.addSubview(slider)
    }
    private func prefLabel(_ label:String, frame:NSRect, weight:NSFont.Weight = .regular, size:CGFloat = 13,
                           color:NSColor = .labelColor, into view:NSView) {
        let field = NSTextField(labelWithString:label)
        field.font = .systemFont(ofSize:size,weight:weight)
        field.textColor = color
        field.frame = frame
        view.addSubview(field)
    }
    private func icon(_ name:String, _ label:String) -> NSImage? {
        NSImage(systemSymbolName:name,accessibilityDescription:label)?
            .withSymbolConfiguration(.init(pointSize:13,weight:.semibold))
    }
    @discardableResult private func prefButton(_ label:String, _ symbol:String, _ action:Selector,
                    _ frame:NSRect, into view:NSView, selected:Bool? = nil) -> NSButton {
        let row = NSButton(title:label,target:self,action:action)
        if let on = selected { row.setButtonType(.pushOnPushOff); row.state = on ? .on : .off }
        row.image = icon(symbol,label)
        row.imagePosition = .imageLeading
        row.imageHugsTitle = true
        row.bezelStyle = .rounded
        row.controlSize = .regular
        row.frame = frame
        row.setAccessibilityLabel(label)
        view.addSubview(row)
        return row
    }
    private func prefCheck(_ label:String, on:Bool, at rect:NSRect, action:Selector, into view:NSView) {
        let button = NSButton(checkboxWithTitle:label,target:self,action:action)
        button.state = on ? .on : .off
        button.frame = rect
        view.addSubview(button)
    }
    private func section(_ label:String, _ symbol:String, at y:CGFloat, into parent:NSView) {
        let picture = NSImageView(frame:NSRect(x:0,y:y,width:18,height:18))
        picture.image = icon(symbol,label)
        picture.contentTintColor = .controlAccentColor
        parent.addSubview(picture)
        prefLabel(label,frame:NSRect(x:26,y:y,width:362,height:18),weight:.semibold,into:parent)
    }
    private func line(at y:CGFloat, into view:NSView) {
        let rule = NSBox(frame:NSRect(x:0,y:y,width:view.bounds.width,height:1))
        rule.boxType = .separator; view.addSubview(rule)
    }
    fileprivate func buildPreferencesForTest() { buildPreferences() }
    private func buildPreferences() {
        let controller = NSViewController()
        let shell = NSView(frame:NSRect(x:0,y:0,width:428,height:501))
        controller.view = shell
        prefLabel("Christmas Lights",frame:NSRect(x:20,y:463,width:300,height:28),weight:.semibold,size:20,into:shell)
        let close = prefButton("","xmark",#selector(closePreferences(_:)),NSRect(x:374,y:467,width:34,height:24),into:shell)
        close.setAccessibilityLabel("Close preferences"); close.toolTip = "Close preferences"
        let tabs = NSSegmentedControl(labels:["Lights","Snow","Pointer"],trackingMode:.selectOne,target:self,action:#selector(showPreferencePage(_:)))
        tabs.frame = NSRect(x:20,y:428,width:388,height:28)
        for (i,symbol) in ["lightbulb","snowflake","cursorarrow"].enumerated() {
            tabs.setImage(icon(symbol,["Lights","Snow","Pointer"][i]),forSegment:i)
            tabs.setWidth(129,forSegment:i)
        }
        tabs.selectedSegment = 0
        shell.addSubview(tabs)
        let lights = NSView(frame:NSRect(x:20,y:53,width:388,height:362))
        let snow = NSView(frame:lights.frame)
        let pointer = NSView(frame:lights.frame)
        preferencePages = [lights,snow,pointer]
        for (i,page) in preferencePages.enumerated() {
            page.isHidden = i != 0
            shell.addSubview(page)
        }

        section("Bulbs","lightbulb",at:334,into:lights)
        for (i,shape) in BulbShape.allCases.enumerated() {
            let symbol = ["lightbulb","drop","circle"][i]
            let row = prefButton(shape.rawValue,symbol,#selector(changeShape(_:)),
                       NSRect(x:i*131,y:295,width:126,height:27),into:lights,selected:shape == self.shape)
            row.font = .systemFont(ofSize:11)
            shapeRows.append(row)
        }
        addSlider(to:lights,x:0,width:185,y:250,tag:0,label:"Bulb size",range:0.65...1.85,value:Double(size),display:"Bulb size: \(Int((size*100).rounded()))%")
        line(at:242,into:lights)
        section("Theme & edges","rectangle",at:218,into:lights)
        for (i,choice) in LightsTheme.allCases.enumerated() {
            let row = prefButton(choice.rawValue,i == 0 ? "gift" : "leaf",#selector(selectTheme(_:)),
                       NSRect(x:i*197,y:180,width:191,height:28),into:lights,selected:choice == theme)
            themeRows.append(row)
        }
        for (i,edge) in ScreenEdge.menuOrder.enumerated() {
            let row = prefButton(edge.title,["arrow.up","arrow.left","arrow.down","arrow.right"][i],#selector(toggleEdge(_:)),
                       NSRect(x:i*99,y:143,width:92,height:27),into:lights,selected:edge.isEnabled(in:edgeMask))
            row.tag = edge.rawValue
            row.setAccessibilityLabel("\(edge.title) edge")
        }
        line(at:132,into:lights)
        section("Twinkle","sparkles",at:105,into:lights)
        prefCheck("Keep lights steady",on:steady,at:NSRect(x:210,y:104,width:175,height:21),action:#selector(toggleSteady(_:)),into:lights)
        addSlider(to:lights,x:0,width:187,y:50,tag:1,label:"Twinkle speed",range:0.25...2.5,value:speed,display:String(format:"Twinkle speed: %.2f×",speed))
        addSlider(to:lights,x:202,width:186,y:50,tag:2,label:"Twinkle intensity",range:0...1,value:intensity,display:"Twinkle intensity: \(Int((intensity*100).rounded()))%")

        section("Snowfall","snowflake",at:334,into:snow)
        prefCheck("Enable snowfall",on:snowEnabled,at:NSRect(x:226,y:332,width:160,height:22),action:#selector(toggleSnow(_:)),into:snow)
        for (i,row) in SnowSettings.sliders.enumerated() where i < 5 {
            addSlider(to:snow,x:CGFloat((i%2)*202),width:186,y:CGFloat(284-(i/2)*41),tag:i+30,label:row.0,range:row.2,
                      value:snowSettings.values[i],display:snowSettings.caption(i))
        }
        line(at:190,into:snow)
        section("Snow tools","wand.and.stars",at:165,into:snow)
        for (i,tool) in SnowTool.allCases.enumerated() {
            let symbols = ["nosign","tray.and.arrow.up","wind","paintbrush","sun.max"]
            let row = prefButton(tool.rawValue,symbols[i],#selector(selectSnowTool(_:)),
                       NSRect(x:(i%3)*132,y:130-(i/3)*34,width:124,height:26),into:snow,selected:tool == snowSettings.tool)
            snowToolRows.append(row)
        }
        prefButton("Clear drifts","trash",#selector(clearSnow(_:)),NSRect(x:264,y:96,width:124,height:26),into:snow)
        let t = SnowSettings.sliders[5]
        addSlider(to:snow,x:0,width:186,y:47,tag:35,label:t.0,range:t.2,value:snowSettings.values[5],display:snowSettings.caption(5))
        prefCheck("Hold Shift to use tool",on:snowSettings.holdShift,at:NSRect(x:199,y:48,width:188,height:24),action:#selector(toggleSnowShift(_:)),into:snow)
        prefLabel("Move the pointer through a drift to use your selected tool.",
                  frame:NSRect(x:0,y:13,width:388,height:20),size:11,color:.secondaryLabelColor,into:snow)

        section("Push the light cord","cursorarrow.rays",at:332,into:pointer)
        prefCheck("Move lights out of the way with the pointer",on:eraserEnabled,
                  at:NSRect(x:0,y:291,width:388,height:26),action:#selector(toggleEraser(_:)),into:pointer)
        prefLabel("The strand slides aside and springs back after the delay.",
                  frame:NSRect(x:0,y:260,width:388,height:20),size:12,color:.secondaryLabelColor,into:pointer)
        addSlider(to:pointer,x:0,width:186,y:196,tag:3,label:"Cord push size",range:24...200,value:eraserRadius,display:"Cord push size: \(Int(eraserRadius.rounded())) pt")
        addSlider(to:pointer,x:202,width:186,y:196,tag:4,label:"Cord return delay",range:0...10,value:eraserDelay,
                  display:String(format:"Cord return delay: %.1f s",eraserDelay))

        let footer = NSView(frame:NSRect(x:20,y:8,width:388,height:43)); shell.addSubview(footer)
        line(at:42,into:footer)
        powerMenuRow = prefButton("Lights On","power",#selector(toggleLights(_:)),NSRect(x:0,y:6,width:142,height:28),into:footer)
        let saver = prefButton("Start Screen Saver","play.rectangle",#selector(startScreenSaver(_:)),
                               NSRect(x:145,y:6,width:165,height:28),into:footer)
        saver.toolTip = "Starts the screen saver selected in System Settings"
        prefButton("Quit","xmark.circle",#selector(quit(_:)),NSRect(x:315,y:6,width:73,height:28),into:footer)
        preferences.behavior = .transient
        preferences.animates = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        preferences.contentSize = shell.bounds.size
        preferences.contentViewController = controller
    }
    @objc private func showPreferencePage(_ sender:NSSegmentedControl) {
        for (i,page) in preferencePages.enumerated() { page.isHidden = i != sender.selectedSegment }
    }
    @objc private func closePreferences(_ sender:Any?) { preferences.performClose(sender) }
    @objc private func startScreenSaver(_ sender: NSButton) {
        preferences.performClose(sender)
        launchScreenSaver(Self.screenSaverEngine) { error in
            guard let error = error else { return }
            DispatchQueue.main.async {
                let alert = NSAlert()
                alert.messageText = "Couldn’t start the screen saver"
                alert.informativeText = error.localizedDescription
                alert.runModal()
            }
        }
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength:62)
        item?.button?.imagePosition = .imageOnly
        item?.button?.target = self
        item?.button?.action = #selector(pressStatusItem(_:))
        item?.button?.sendAction(on:[.leftMouseUp,.rightMouseUp])
        buildPreferences()
        refreshPowerControl()
        NotificationCenter.default.addObserver(self, selector:#selector(rebuild), name:NSApplication.didChangeScreenParametersNotification, object:nil)
        rebuild()
        DispatchQueue.main.async { [weak self] in self?.showPostcard() }
        let timer = Timer(timeInterval:1.0/60.0,repeats:true) { [weak self] _ in
            guard let self = self else { return }
            let now = ProcessInfo.processInfo.systemUptime
            let elapsed = now - self.lastTick
            self.lastTick = now
            let wasStowed = self.power.stowed
            let changedPower = self.power.step(elapsed)
            if self.power.stowed {
                self.previousPointer = nil
                if !wasStowed {
                    self.panels.forEach { $0.orderOut(nil) }
                    self.views.forEach {
                        $0.resetEraser()
                        $0.setEdges(self.edgeMask,animated:false)
                        $0.switchSlide = 1; $0.electricity = 0
                    }
                }
                return
            }
            let snowElapsed = now-self.lastSnowDraw
            if self.snowEnabled && snowElapsed >= 0.031 {
                let cursor = NSEvent.mouseLocation
                let toolActive = !self.snowSettings.holdShift || NSEvent.modifierFlags.contains(.shift)
                let prev = snowElapsed < 0.14 ? self.lastSnowPointer : nil
                for (panel, snow) in zip(self.panels,self.snowViews) {
                    let frame = panel.frame
                    func local(_ p:CGPoint) -> CGPoint { CGPoint(x:p.x-frame.minX,y:p.y-frame.minY) }
                    let point = toolActive && frame.contains(cursor) ? local(cursor) : nil
                    let start = prev.flatMap { frame.contains($0) ? local($0) : nil }
                    snow.alphaValue = 1-self.power.slide
                    snow.step(snowElapsed,settings:self.snowSettings,pointer:point,prior:start)
                }
                self.lastSnowPointer = toolActive ? cursor : nil
                self.lastSnowDraw = now
            }
            let animates = self.edgeMask != 0 && !self.steady && self.intensity > 0 && self.power.warmth > 0
            if animates { self.phase += min(elapsed, 0.12) * self.speed }
            let paintTwinkle = animates && now - self.lastTwinkleDraw >= 0.046
            if paintTwinkle { self.lastTwinkleDraw = now }
            let pointer = self.eraserEnabled && self.power.on && self.power.retraction == 0 &&
                          self.power.warmth == 1 ? NSEvent.mouseLocation : nil
            let prior = elapsed < 0.12 ? self.previousPointer : nil
            self.previousPointer = pointer
            for (panel, view) in zip(self.panels,self.views) {
                let changedEdge = view.stepEdges(elapsed)
                let erasing = pointer.map { view.updateEraser(global:$0,previous:prior,frame:panel.frame,now:now) } ?? false
                if paintTwinkle { view.phase = self.phase }
                if changedPower {
                    view.switchSlide = self.power.slide
                    view.electricity = self.power.warmth
                }
                if paintTwinkle || erasing || changedPower || changedEdge { view.redrawBorder() }
            }
        }
        tick = timer; RunLoop.main.add(timer, forMode:.common)
    }
    @objc func rebuild() {
        panels.forEach { $0.orderOut(nil) }; panels.removeAll(); views.removeAll(); snowViews.removeAll()
        for screen in NSScreen.screens {
            var f = screen.frame
            let top = min(screen.frame.maxY, screen.visibleFrame.maxY)
            f.size.height = top-f.minY
            let panel = Overlay(contentRect:f, styleMask:[.borderless,.nonactivatingPanel], backing:.buffered, defer:false)
            panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false
            panel.ignoresMouseEvents = true; panel.hidesOnDeactivate = false; panel.level = .floating
            panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.stationary,.ignoresCycle]
            let view = Lights(frame:NSRect(origin:.zero,size:f.size)); view.paused = steady
            view.bulbSize = size
            view.setEdges(edgeMask,animated:false)
            view.shape = shape
            view.intensity = intensity
            view.phase = phase
            view.eraserRadius = eraserRadius
            view.eraserDelay = eraserDelay
            view.switchSlide = power.slide
            view.electricity = power.warmth
            view.theme = theme
            let stage = NSView(frame:NSRect(origin:.zero,size:f.size))
            stage.wantsLayer = true
            let snow = SnowCanvas(frame:stage.bounds)
            snow.theme = theme
            snow.isHidden = !snowEnabled
            snow.alphaValue = 1-power.slide
            snow.autoresizingMask = [.width,.height]
            view.autoresizingMask = [.width,.height]
            view.wantsLayer = true
            stage.addSubview(snow)
            stage.addSubview(view)
            panel.contentView = stage
            panel.setFrame(f,display:true)
            panels.append(panel); views.append(view); snowViews.append(snow)
            if !power.stowed { panel.orderFrontRegardless() }
        }
        NSLog("Christmas Lights: %d click-through display overlays", panels.count)
        if panels.count > 0 {
            let ready = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("local.jess.christmas-lights-live")
            try? "v17 start screen saver, preferences, granular snow, postcard: \(panels.count) display(s)".write(to: ready, atomically: true, encoding: .utf8)
        }
    }
    @objc private func selectTheme(_ sender:NSButton) {
        guard let next = LightsTheme(rawValue:sender.title) else { return }
        theme = next
        UserDefaults.standard.set(next.rawValue,forKey:"lightsTheme")
        themeRows.forEach { $0.state = $0 === sender ? .on : .off }
        views.forEach { $0.theme = next }
        snowViews.forEach { $0.theme = next }
    }
    @objc private func toggleSnow(_ sender:NSButton) {
        snowEnabled.toggle()
        sender.state = snowEnabled ? .on : .off
        UserDefaults.standard.set(snowEnabled,forKey:"snowfall")
        lastSnowDraw = ProcessInfo.processInfo.systemUptime
        lastSnowPointer = nil
        snowViews.forEach { $0.isHidden = !snowEnabled }
    }
    @objc private func selectSnowTool(_ sender:NSButton) {
        guard let tool = SnowTool(rawValue:sender.title) else { return }
        snowSettings.tool = tool
        snowToolRows.forEach { $0.state = $0 === sender ? .on : .off }
        UserDefaults.standard.set(tool.rawValue,forKey:"snowTool")
        lastSnowPointer = nil
    }
    @objc private func toggleSnowShift(_ sender:NSButton) {
        snowSettings.holdShift.toggle()
        UserDefaults.standard.set(snowSettings.holdShift,forKey:"snowHoldShift")
        sender.state = snowSettings.holdShift ? .on : .off
        lastSnowPointer = nil
    }
    @objc private func clearSnow(_ sender:NSButton) { snowViews.forEach { $0.clearSnow() } }
    private func showPostcard() {
        guard UserDefaults.standard.string(forKey:"lastChristmasCard") != HolidayRelease.id, postcard == nil,
              let screen = NSScreen.screens.first(where:{$0.frame.contains(NSEvent.mouseLocation)}) ?? NSScreen.main else { return }
        let visible = screen.visibleFrame
        let w:CGFloat = 310, h:CGFloat = 225
        let frame = NSRect(x:visible.maxX-w-22,y:visible.minY+24,width:w,height:h)
        let card = Overlay(contentRect:frame,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        card.isReleasedWhenClosed = false
        card.isOpaque = false
        card.backgroundColor = .clear
        card.hasShadow = true
        card.hidesOnDeactivate = false
        card.level = NSWindow.Level(rawValue:NSWindow.Level.floating.rawValue+1)
        card.collectionBehavior = [.moveToActiveSpace,.fullScreenAuxiliary,.ignoresCycle]
        let paper = PostcardView(frame:NSRect(origin:.zero,size:frame.size))
        let art = PostcardArt(frame:NSRect(x:11,y:108,width:288,height:106))
        paper.addSubview(art)
        let close = NSButton(frame:NSRect(x:267,y:182,width:24,height:24))
        close.isBordered = false
        close.image = NSImage(systemSymbolName:"xmark.circle.fill",accessibilityDescription:"Dismiss Christmas card")
        close.imagePosition = .imageOnly
        close.contentTintColor = NSColor(srgbRed:1,green:0.96,blue:0.85,alpha:0.95)
        close.target = self
        close.action = #selector(dismissPostcard(_:))
        close.toolTip = "Dismiss Christmas card"
        close.setAccessibilityLabel("Dismiss Christmas card")
        paper.addSubview(close)
        let kicker = NSTextField(labelWithString:"CHRISTMAS LIGHTS   /   WHAT’S NEW")
        kicker.font = .monospacedSystemFont(ofSize:9,weight:.semibold)
        kicker.textColor = NSColor(srgbRed:0.57,green:0.16,blue:0.15,alpha:1)
        kicker.frame = NSRect(x:20,y:88,width:270,height:12)
        paper.addSubview(kicker)
        let title = NSTextField(labelWithString:HolidayRelease.title)
        title.font = NSFont(name:"Snell Roundhand Bold",size:31) ?? NSFont.systemFont(ofSize:25,weight:.semibold)
        title.textColor = NSColor(srgbRed:0.11,green:0.29,blue:0.23,alpha:1)
        title.frame = NSRect(x:19,y:48,width:274,height:41)
        paper.addSubview(title)
        let note = NSTextField(wrappingLabelWithString:HolidayRelease.note)
        note.font = .systemFont(ofSize:12.6)
        note.textColor = NSColor(srgbRed:0.24,green:0.28,blue:0.24,alpha:1)
        note.frame = NSRect(x:20,y:13,width:270,height:33)
        paper.addSubview(note)
        card.contentView = paper
        postcard = card
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        card.alphaValue = reduceMotion ? 1 : 0
        card.setFrame(reduceMotion ? frame : frame.offsetBy(dx:0,dy:-10),display:true)
        card.orderFrontRegardless()
        if !reduceMotion {
            NSAnimationContext.runAnimationGroup { anim in
                anim.duration = 0.29
                card.animator().setFrame(frame,display:true)
                card.animator().alphaValue = 1
            }
        }
        UserDefaults.standard.set(HolidayRelease.id,forKey:"lastChristmasCard")
        let ready = URL(fileURLWithPath:NSTemporaryDirectory()).appendingPathComponent("local.jess.christmas-lights-postcard")
        try? HolidayRelease.id.write(to:ready,atomically:true,encoding:.utf8)
        postcardTimer = Timer.scheduledTimer(withTimeInterval:32,repeats:false) { [weak self] _ in
            self?.dismissPostcard(nil)
        }
    }
    @objc private func dismissPostcard(_ sender:Any?) {
        postcardTimer?.invalidate()
        postcardTimer = nil
        postcard?.orderOut(nil)
        postcard = nil
    }
    @objc func changeSlider(_ sender: NSSlider) {
        let value = sender.doubleValue
        switch sender.tag {
        case 0:
            size = value
            labels[0]?.stringValue = "Bulb size: \(Int((size * 100).rounded()))%"
            UserDefaults.standard.set(value,forKey:"bulbSize")
            views.forEach { $0.bulbSize = size }
        case 1:
            speed = value
            labels[1]?.stringValue = String(format:"Twinkle speed: %.2f×",speed)
            UserDefaults.standard.set(value,forKey:"twinkleSpeed")
        case 2:
            intensity = value
            labels[2]?.stringValue = "Twinkle intensity: \(Int((intensity * 100).rounded()))%"
            UserDefaults.standard.set(value,forKey:"twinkleIntensity")
            views.forEach { $0.intensity = intensity }
        case 3:
            eraserRadius = value
            labels[3]?.stringValue = "Cord push size: \(Int(value.rounded())) pt"
            UserDefaults.standard.set(value,forKey:"eraserRadius")
            views.forEach { $0.eraserRadius = value }
        case 4:
            eraserDelay = value
            labels[4]?.stringValue = String(format:"Cord return delay: %.1f s",value)
            UserDefaults.standard.set(value,forKey:"eraserDelay")
            views.forEach { $0.eraserDelay = value }
        case 30...35:
            let i = sender.tag-30
            snowSettings.values[i] = value
            UserDefaults.standard.set(value,forKey:SnowSettings.sliders[i].1)
            labels[sender.tag]?.stringValue = snowSettings.caption(i)
        default: break
        }
    }
    @objc func changeShape(_ sender: NSButton) {
        let raw = sender.title
        guard let selected = BulbShape(rawValue:raw) else { return }
        shape = selected
        UserDefaults.standard.set(raw,forKey:"bulbShape")
        for row in shapeRows { row.state = (row === sender) ? .on : .off }
        views.forEach { $0.shape = selected }
    }
    @objc func toggleEdge(_ sender:NSButton) {
        guard let edge = ScreenEdge(rawValue:sender.tag) else { return }
        edgeMask ^= edge.bit
        sender.state = edge.isEnabled(in:edgeMask) ? .on : .off
        UserDefaults.standard.set(edgeMask,forKey:"lightsEdgeMask")
        views.forEach { $0.setEdges(edgeMask,animated:!power.stowed) }
    }
    @objc func toggleEraser(_ sender:NSButton) {
        eraserEnabled.toggle()
        previousPointer = nil
        sender.state = eraserEnabled ? .on : .off
        UserDefaults.standard.set(eraserEnabled,forKey:"eraserEnabled")
        views.forEach { $0.resetEraser() }
    }
    private func refreshPowerControl() {
        let isOn = power.on
        item?.button?.image = NSImage(size:NSSize(width:60,height:20),flipped:false) { _ in
            CandyLever.icon(on:isOn).draw(in:NSRect(x:2,y:0,width:30,height:20))
            ("🎄" as NSString).draw(at:NSPoint(x:39,y:0.2),withAttributes:[.font:NSFont.systemFont(ofSize:16)])
            return true
        }
        item?.button?.toolTip = isOn ? "Lights on. Lever: turn off. Tree: settings." : "Lights off. Lever: turn on. Tree: settings."
        item?.button?.setAccessibilityLabel("Christmas Lights settings")
        powerMenuRow?.title = isOn ? "Turn Lights Off" : "Turn Lights On"
    }
    @objc private func pressStatusItem(_ sender:NSStatusBarButton) {
        if let event = NSApp.currentEvent, event.type == .leftMouseUp, let window = sender.window {
            let point = sender.convert(window.convertPoint(fromScreen:NSEvent.mouseLocation),from:nil)
            if point.x < sender.bounds.midX + 3 {
                toggleLights(sender)
                return
            }
        }
        if preferences.isShown { preferences.performClose(sender); return }
        let anchor = NSRect(x:sender.bounds.maxX-24,y:sender.bounds.minY,width:22,height:sender.bounds.height)
        preferences.show(relativeTo:anchor,of:sender,preferredEdge:.minY)
        preferences.contentViewController?.view.window?.makeKey()
    }
    @objc func toggleLights(_ sender:Any?) {
        let needsReveal = power.stowed
        power.on.toggle()
        UserDefaults.standard.set(power.on,forKey:"lightsPowered")
        refreshPowerControl()
        if needsReveal && power.on {
            for (panel,view) in zip(panels,views) {
                view.switchSlide = power.slide
                view.electricity = power.warmth
                view.redrawBorder()
                panel.orderFrontRegardless()
            }
        }
    }
    @objc func toggleSteady(_ sender:NSButton) {
        steady.toggle(); sender.state = steady ? .on : .off
        views.forEach { $0.paused = steady }
    }
    @objc func quit(_ sender:NSButton) { NSApp.terminate(nil) }
}
if CommandLine.arguments.contains("--test-screen-saver-button") {
    let _ = NSApplication.shared
    let controller = Controller()
    var launched: URL?
    controller.launchScreenSaver = { url, completion in
        launched = url
        completion(nil)
    }
    controller.buildPreferencesForTest()
    func buttons(_ view: NSView) -> [NSButton] {
        (view as? NSButton).map { [$0] } ?? view.subviews.flatMap(buttons)
    }
    let view = controller.preferences.contentViewController!.view
    let matches = buttons(view).filter { $0.title == "Start Screen Saver" }
    precondition(matches.count == 1 && matches[0].isEnabled)
    let button = matches[0]
    precondition(button.superview!.bounds.contains(button.frame))
    let neighbors = button.superview!.subviews.filter { $0 is NSButton && $0 !== button }
    precondition(!neighbors.contains { $0.frame.intersects(button.frame) })
    button.performClick(nil)
    precondition(launched == Controller.screenSaverEngine)
    let engine = Controller.screenSaverEngine.appendingPathComponent("Contents/MacOS/ScreenSaverEngine")
    precondition(FileManager.default.isExecutableFile(atPath: engine.path))
    print("Passed: actual popover button opens the native screen saver engine; no idle preferences changed.")
    exit(0)
}
if CommandLine.arguments.contains("--self-test") {
    let range = (0..<860).map { Lights.heat(time:Double($0) / 20, bulb:7, side:0) }
    let other = (0..<860).map { Lights.heat(time:Double($0) / 20, bulb:8, side:0) }
    precondition(range.min()! > 0 && range.min()! < 0.45 && range.max()! > 0.99)
    precondition(zip(range, other).filter { abs($0 - $1) > 0.25 }.count > 40)
    let silhouettes = BulbShape.allCases.map { $0.path().boundingBox }
    precondition(Set(silhouettes.map { $0.height }).count == 3)
    precondition(BulbShape.allCases.allSatisfy { !$0.path().isEmpty })
    var cord = CordPhysics(hold:0.50)
    cord.layout(CGRect(x:0,y:0,width:800,height:600))
    let radius:CGFloat = 76, travel:CGFloat = 45
    let pointer = CGPoint(x:400,y:590)
    for frame in 0..<30 {
        _ = cord.tick(previous:pointer,current:pointer,now:Double(frame)/60,radius:radius,travel:travel)
    }
    let displaced = cord.displacement(side:0,fraction:0.5)
    precondition(displaced.dy > 40 && abs(displaced.dx) < 0.01)
    precondition(abs(cord.displacement(side:0,fraction:0.05).dy) < 0.1)
    for frame in 30..<55 {
        _ = cord.tick(previous:nil,current:nil,now:Double(frame)/60,radius:radius,travel:travel)
    }
    precondition(cord.displacement(side:0,fraction:0.5).dy > 40)
    for frame in 55..<150 {
        _ = cord.tick(previous:nil,current:nil,now:Double(frame)/60,radius:radius,travel:travel)
    }
    precondition(abs(cord.displacement(side:0,fraction:0.5).dy) < 0.02)
    let corner = CGPoint(x:790,y:591)
    for frame in 150..<175 {
        _ = cord.tick(previous:nil,current:corner,now:Double(frame)/60,radius:radius,travel:travel)
    }
    let fromTop = cord.displacement(side:0,fraction:1)
    let fromRight = cord.displacement(side:1,fraction:0)
    precondition(fromTop == fromRight && fromTop.dx > 20 && fromTop.dy > 20)
    var swiftSwipe = CordPhysics()
    swiftSwipe.layout(CGRect(x:0,y:0,width:800,height:600))
    _ = swiftSwipe.tick(previous:CGPoint(x:200,y:500),current:CGPoint(x:600,y:680),now:1,radius:24,travel:45)
    precondition(swiftSwipe.displacement(side:0,fraction:0.5).dy > 0)
    let noTop = ScreenEdge.allMask ^ ScreenEdge.top.bit
    precondition(!ScreenEdge.top.isEnabled(in:noTop))
    precondition([ScreenEdge.left,.bottom,.right].allSatisfy { $0.isEnabled(in:noTop) })
    precondition(!ScreenEdge.menuOrder.contains { $0.isEnabled(in:0) })
    for mask in 0...ScreenEdge.allMask {
        for edge in ScreenEdge.menuOrder {
            let toggled = mask ^ edge.bit
            precondition(edge.isEnabled(in:mask) != edge.isEnabled(in:toggled))
            precondition(ScreenEdge.menuOrder.filter { $0 != edge }.allSatisfy {
                $0.isEnabled(in:mask) == $0.isEnabled(in:toggled)
            })
        }
    }
    var sides = EdgeMotion()
    sides.set(noTop,animated:true)
    sides.step(1.0/60)
    precondition(sides.powers[0].warmth < 1 && sides.powers[0].slide == 0)
    precondition(sides.powers[1].warmth == 1 && sides.powers[1].slide == 0)
    for _ in 0..<60 { _ = sides.step(1.0/60) }
    precondition(sides.powers[0].stowed && !sides.powers[1].stowed)
    let shifts = sides.shifts(global:0,travel:65)
    let topRightFromTop = EdgeMotion.offset(side:0,fraction:1,length:780,shifts:shifts)
    let topRightFromSide = EdgeMotion.offset(side:1,fraction:0,length:580,shifts:shifts)
    precondition(topRightFromTop == topRightFromSide && topRightFromSide.dy == 65 && topRightFromSide.dx == 0)
    let topLeftFromSide = EdgeMotion.offset(side:3,fraction:1,length:580,shifts:shifts)
    precondition(topLeftFromSide.dy == 65)
    precondition(EdgeMotion.offset(side:1,fraction:0.5,length:580,shifts:shifts) == .zero)
    for mask in 0...15 {
        sides.set(mask,animated:false)
        for global:CGFloat in [0,0.4,1] {
            let d = sides.shifts(global:global,travel:65)
            for side in 0..<4 {
                precondition(EdgeMotion.offset(side:side,fraction:1,length:780,shifts:d) ==
                             EdgeMotion.offset(side:(side+1)%4,fraction:0,length:580,shifts:d))
            }
        }
    }
    sides.set(noTop,animated:false)
    sides.set(ScreenEdge.allMask,animated:true)
    while sides.powers[0].retraction > 0 {
        _ = sides.step(1.0/60)
        precondition(sides.powers[0].warmth == 0)
    }
    for _ in 0..<12 { _ = sides.step(1.0/60) }
    precondition(sides.powers[0].warmth == 1)
    var power = StrandPower(on:true)
    power.on = false
    for _ in 0..<4 { power.step(1.0/60); precondition(power.retraction == 0) }
    precondition(power.warmth > 0 && power.warmth < 1)
    while power.warmth > 0 { power.step(1.0/60); precondition(power.retraction == 0) }
    for _ in 0..<40 { power.step(1.0/60); precondition(power.warmth == 0) }
    precondition(power.stowed && power.slide == 1)
    power.on = true
    while power.retraction > 0 { power.step(1.0/60); precondition(power.warmth == 0) }
    for _ in 0..<20 { power.step(1.0/60) }
    precondition(power.slide == 0 && power.warmth == 1 && !power.stowed)
    power.on = false
    for _ in 0..<17 { power.step(1.0/60) }
    let middle = power.retraction
    precondition(middle > 0 && middle < 1)
    power.on = true
    power.step(1.0/60)
    precondition(power.retraction < middle && power.warmth == 0)
    var settings = SnowSettings()
    settings.values = SnowSettings.sliders.map { $0.3 }
    var snow = SnowField()
    snow.layout(CGSize(width:480,height:300))
    let center = snow.column(240)
    for _ in 0..<25 { precondition(snow.add(2,to:center,cap:SnowField.rows)) }
    for _ in 0..<90 { snow.settle() }
    precondition(snow.mass == 25 && snow.heights[center] < 25 && snow.heights.filter{$0 > 0}.count > 3)
    snow.clear()
    for _ in 0..<3000 { snow.tick(1.0/30,settings:settings,pointer:nil,prior:nil) }
    precondition(snow.mass > 200 && snow.heights.max()! <= Int(settings.values[4]/Double(SnowField.cell)))
    snow.clear()
    for x in (center-40)...(center+40) { for _ in 0..<10 { _ = snow.add(2,to:x,cap:48) } }
    let baseline = snow.mass
    for tool in [SnowTool.shovel,.blower,.broom,.melt] {
        var copy = snow
        copy.work(tool,at:CGPoint(x:270,y:24),from:CGPoint(x:210,y:24),radius:45,dt:0.06)
        precondition(copy.heights != snow.heights)
        if tool == .melt { precondition(copy.mass < baseline && copy.airborne.isEmpty) }
        else {
            precondition(copy.mass == baseline && !copy.airborne.isEmpty)
            if tool == .blower { precondition(copy.airborne.allSatisfy { $0.vx >= 165 }) }
            if tool == .broom { precondition(copy.airborne.allSatisfy { $0.vy <= 45 }) }
        }
    }
    snow.clear()
    settings.values[4] = 0
    for _ in 0..<800 { snow.tick(1.0/30,settings:settings,pointer:nil,prior:nil) }
    precondition(snow.mass == 0 && !snow.flakes.isEmpty)
    precondition(LightsTheme.elicit.palette != LightsTheme.classic.palette)
    print("Passed: connected edge motion, power order, snow accumulation and shoveling, and distinct palettes.")
    exit(0)
}
let app = NSApplication.shared
let controller = Controller()
app.setActivationPolicy(.accessory)
app.delegate = controller
app.run()
