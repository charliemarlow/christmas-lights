import AppKit
import QuartzCore

final class SleighView: NSView {
    private let train = CALayer()
    private let reins = CAShapeLayer()
    var rigging:CGPath? { reins.path }
    private var bodies = [CALayer]()
    private var frames = [[CGImage]]()
    private var pose = [Int]()
    private var glints = [CALayer]()
    private var stamp = ""
    private var scene = Look()
    var live = false
    var flightSeed: Int?
    private var rng = WinterRandom(1946)
    private var age: Double = 0
    private var altitudeOffset: CGFloat = 0
    private var firstLaunch = true
    private(set) var away: Double = 0
    private(set) var inFlight = false
    private(set) var forwards = true
    private(set) var flights = 0
    private(set) var lead = CGPoint.zero
    var animalCount:Int { max(0,bodies.count-1) }
    var starCount:Int { glints.count }
    private var fullSize:CGFloat { CGFloat(148 + animalCount*100) }

    override init(frame:NSRect) {
        super.init(frame:frame)
        wantsLayer = true
        isHidden = true
        layer?.masksToBounds = true
        reins.fillColor = nil
        reins.strokeColor = Ink.rgb(0xE3A460)
        reins.lineWidth = 1.65
        reins.lineCap = .round
        train.anchorPoint = .zero
        train.isHidden = true
        layer?.addSublayer(train)
    }
    required init?(coder:NSCoder) { fatalError("not used") }
    override func hitTest(_ point:NSPoint)->NSView? { nil }

    func apply(_ look:Look) {
        let enabling = isHidden && look.flag("santa")
        let retime = look.number("santaArrival") != scene.number("santaArrival") || look.number("santaInterval") != scene.number("santaInterval")
        scene = look
        isHidden = !look.flag("santa")
        if isHidden {
            if !frames.isEmpty { clear() }
            inFlight = false
            age = 0
            away = 0
            train.isHidden = true
            stamp = ""
            return
        }
        let plan = ["santaTeam","santaTrail","santaPaint","santaStars"].map { jsonString(look.values[$0]!) }.joined(separator:"/")
        if plan != stamp {
            clear()
            stamp = plan
            train.addSublayer(reins)
            let car = (0..<8).map { SleighArt.sleigh(scene,wave:$0) }
            frames.append(car)
            let count = scene.int("santaTeam")
            for i in 0..<count {
                let sprites = (0..<8).map { SleighArt.deer(count-i-1,phase:$0) }
                frames.append(sprites)
            }
            for i in frames.indices {
                let part = CALayer()
                let area = i==0 ? CGSize(width:148,height:98) : CGSize(width:100,height:86)
                part.bounds = CGRect(origin:.zero,size:area)
                part.contents = frames[i][0]
                train.addSublayer(part)
                bodies.append(part)
                pose.append(0)
            }
            let light = SleighArt.star(scene.color("santaStars",.yellow))
            for _ in 0..<scene.int("santaTrail") {
                let spark = CALayer()
                spark.bounds = CGRect(x:0,y:0,width:26,height:26)
                spark.contents = light
                train.addSublayer(spark)
                glints.append(spark)
            }
        }
        if enabling || firstLaunch || (retime && !inFlight) { reset() }
    }
    private func clear() {
        reins.path = nil
        train.sublayers?.forEach { $0.removeFromSuperlayer() }
        frames = []; bodies = []; glints = []; pose = []
    }
    private func delay() -> Double {
        scene.number("santaInterval") * Double(rng.range(0.55,1.45))
    }
    func reset() {
        age = 0
        inFlight = false
        firstLaunch = false
        flights = 0
        train.isHidden = true
        rng = WinterRandom(flightSeed ?? (live ? Int.random(in:1...99_999_999) : 1946))
        let wait = scene.number("santaArrival")
        away = wait > 0 ? wait : delay()
    }
    func call() {
        guard !isHidden else { return }
        age = 0
        flights += 1
        inFlight = true
        train.isHidden = false
        altitudeOffset = rng.range(-0.04,0.04)
        switch scene.string("santaDirection") {
        case "Left to right": forwards = true
        case "Right to left": forwards = false
        default: forwards = rng.next() > 0.5
        }
    }

    func step(_ dt:Double) {
        guard !isHidden && !bodies.isEmpty else { return }
        let delta = min(0.1,max(0,dt))
        if !inFlight {
            away -= delta
            guard away <= 0 else { return }
            call()
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        let length = scene.number("santaDuration")
        age += delta
        if age > length {
            inFlight = false
            train.isHidden = true
            away = delay()
            return
        }
        let scale = max(0.16,min(scene.number("santaScale"),bounds.width*0.69/fullSize,bounds.height*0.38/100))
        let p = CGFloat(age/length)
        let total = fullSize*scale
        let spray: CGFloat = glints.isEmpty ? 0 : 130*scale
        let journey = bounds.width+total+spray
        let travel = p*journey-total
        let x = forwards ? travel : bounds.width-travel
        let sign: CGFloat = forwards ? 1 : -1
        let altitude = max(0.16,min(0.95,scene.number("santaAltitude")+altitudeOffset))
        let y = max(54*scale,min(bounds.height-60*scale,bounds.height*altitude))
        let rise = min(32,bounds.height*0.091)
        let dy = rise*(0.76*sin(p*CGFloat.pi*2.9+0.5)+0.21*sin(p*CGFloat.pi*6.6))
        let pathY = max(54*scale,min(bounds.height-60*scale,y+dy))
        train.position = CGPoint(x:x,y:pathY)
        train.setAffineTransform(CGAffineTransform(scaleX:sign*scale,y:scale))
        for i in bodies.indices {
            let t = CGFloat(age)*8+CGFloat(i)*0.81
            let body = bodies[i]
            let dx = i==0 ? 74 : CGFloat(i-1)*100+198
            let dy = i==0 ? 0 : (8+sin(t*0.39)*3)*CGFloat(i)/CGFloat(max(1,animalCount))
            body.position = CGPoint(x:dx,y:dy+cos(t)*2.0)
            let frame = Int(t*(i==0 ? 1.22 : 1.8))%8
            if pose[i] != frame { pose[i] = frame; body.contents = frames[i][frame] }
            if i == bodies.count-1 { lead = CGPoint(x:x+sign*dx*scale,y:pathY+body.position.y*scale) }
        }
        // A single moving trace bridges the runners and each harness. Fixed
        // marks on individual sprites would break apart on every uphill beat.
        let line = CGMutablePath()
        var start = CGPoint(x:133,y:bodies[0].position.y-8)
        for i in 1..<bodies.count {
            let animal = bodies[i].position
            let end = CGPoint(x:animal.x-16,y:animal.y-2)
            let bend = 3.8 + 1.2*sin(CGFloat(age)*5.7+CGFloat(i))
            line.move(to:start)
            line.addQuadCurve(to:end,control:CGPoint(x:(start.x+end.x)/2,y:min(start.y,end.y)-bend))
            start = CGPoint(x:animal.x+9,y:animal.y+4)
        }
        reins.path = line
        for i in glints.indices {
            let g = glints[i]
            let id = CGFloat(i)
            let a = (CGFloat(age)*0.84+id*0.61803).truncatingRemainder(dividingBy:1)
            let burst = sin(a * .pi)
            let k = (0.24+0.56*abs(sin(id+age*4)))*burst
            let offset = sin(id*223.4)*a*16
            g.position = CGPoint(x:22-152*a,y:-30+offset-23*a*a)
            g.setAffineTransform(CGAffineTransform(rotationAngle:a*2+id).scaledBy(x:k,y:k))
            g.opacity = Float(burst)
        }
    }
}
