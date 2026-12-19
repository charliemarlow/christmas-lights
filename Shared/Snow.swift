import AppKit
import QuartzCore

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
    var values = SnowSettings.sliders.map { $0.3 }
    var tool = SnowTool.shovel
    var holdShift = true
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
