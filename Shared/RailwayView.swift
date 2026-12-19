import AppKit
import QuartzCore

final class RailwayView:NSView {
    private struct Axle {
        let image:CALayer
        let radius:Double
    }
    private struct Vehicle {
        let body:CALayer
        let axles:[Axle]
        let rod:CALayer?
    }
    private struct Puff {
        let steam:CALayer
        var position:CGPoint
        let vx,vy,life,scale:Double
        var age=0.0
    }
    private var cars=[Vehicle]()
    private var plumes=[Puff]()
    private var plumeTime=0.0
    private var rng=WinterRandom(44)
    private var signal:CALayer?
    private var trail:CGImage?
    private var stamp=""
    private var configured=CGSize.zero
    private var look=Look()
    private(set) var route:RailRoute?
    private(set) var run:TrainRun?
    private(set) var state:TrainRun.State?
    private(set) var elapsed=0.0
    private(set) var trip=0
    var vehicles:Int { cars.count }
    var steamCount:Int { plumes.count }
    var centers:[CGPoint] { cars.map{$0.body.position} }
    var wheelAngle:Double {
        guard let axle=cars.first?.axles.first else { return 0 }
        let m=axle.image.affineTransform()
        return atan2(m.b,m.a)
    }
    var canLeave:Bool { state?.atStation==true }
    private static let fields=Catalog.items.filter{ $0.group=="Railway" }.map(\.key)
        + ["lightsTheme","bulbPalette","windowColor"]
    override init(frame:NSRect) {
        super.init(frame:frame)
        wantsLayer=true
        isHidden=true
        layer?.masksToBounds=true
    }
    required init?(coder:NSCoder) { fatalError("not used") }
    override func hitTest(_ point:NSPoint)->NSView? { nil }
    func apply(_ current:Look) {
        look=current
        if !look.flag("railway") {
            if !isHidden { reset() }
            isHidden=true
            return
        }
        isHidden=false
        let key=jsonString(Self.fields.map{look.values[$0]!})
        if stamp != key { reset();stamp=key }
    }
    func reset() {
        layer?.sublayers?.forEach { $0.removeFromSuperlayer() }
        cars.removeAll()
        plumes.removeAll()
        trail=nil
        plumeTime=0
        rng=WinterRandom(44)
        signal=nil
        run=nil
        route=nil
        state=nil
        configured = .zero
        elapsed=0
        trip=0
    }
    private func sprite(_ name:String,_ image:CGImage?,_ w:Double,_ h:Double,
                        x:Double=0,y:Double=0,z:Double=0,parent:CALayer?=nil)->CALayer {
        let item=CALayer()
        item.name=name
        item.bounds=CGRect(x:0,y:0,width:w,height:h)
        item.position=CGPoint(x:x,y:y)
        item.contents=image
        item.zPosition=z
        (parent ?? layer)?.addSublayer(item)
        return item
    }
    private func build() {
        reset()
        configured=bounds.size
        let rail=RailRoute(configured,look),z=rail.scale
        route=rail
        let timetable=TrainRun(rail,look,trip:trip)
        run=timetable
        let bridge=TrainArt.bridge(rail,look)
        let bh=Double(bridge.height)/(min(16384,ceil(rail.width))<=2048 ? 2:1)
        _=sprite("Snowbound viaduct",bridge,rail.width,bh,x:rail.width/2,y:bh/2,z:1)
        if look.flag("trainStation") {
            let p=rail.point(rail.platform)
            _=sprite("Clock station",TrainArt.depot(look,rail),132*z,124*z,x:p.x,y:p.y+47*z)
            let x=min(rail.width-8*z,max(8*z,p.x+(p.x>rail.width*0.5 ? -73:73)*z))
            let base=rail.point(x).y
            let mast=Ink.bitmap(22,80) { p in
                p.rect(9,0,4,74,p.rgb(0x172839),1)
                for y:CGFloat in [6,14,22,30,38,46,54] {
                    p.line([(9,y),(13,y+3)],p.rgb(0xF9D9AF),1.7)
                }
                p.rect(4,58,14,18,p.rgb(0x252D3B),5)
                p.rect(2,74,18,4,p.rgb(0xFFFFFF),2)
            }
            _=sprite("Signal mast",mast,22*z,80*z,x:x,y:base+40*z,z:1.4)
            let lens=sprite("Platform signal",nil,8*z,8*z,x:x,y:base+67*z,z:1.5)
            lens.cornerRadius=4*z
            lens.shadowOffset = .zero
            lens.shadowOpacity=0.94
            lens.shadowRadius=5*z
            signal=lens
        }
        let engine=TrainArt.locomotive(look)
        let wheel=TrainArt.wheel(look)
        var cache=[String:CGImage]()
        for index in 0...timetable.cars {
            let head=index==0
            let width:Double=head ? 120:86
            let image:CGImage
            if head { image=engine }
            else {
                let kind=timetable.cargoKind(index,look)
                let last=index==timetable.cars
                let key=kind+(last ? "-tail":"")
                if let existing=cache[key] { image=existing }
                else { image=TrainArt.wagon(look,kind:kind,last:last);cache[key]=image }
            }
            let group=sprite(head ? "Steam locomotive":"Holiday car \(index)",image,width,68,z:head ? 4:3)
            group.anchorPoint=CGPoint(x:0.5,y:0)
            var axles=[Axle]()
            let points:[Double]=head ? [25,44,63,88]:[19,67]
            for (number,x) in points.enumerated() {
                let r:Double=head && number<3 ? 9:6
                let disk=sprite("Spoked wheel",wheel,r*2,r*2,x:x,y:r+0.6,z:2,parent:group)
                axles.append(Axle(image:disk,radius:r))
            }
            var rod:CALayer?
            if head {
                let arm=Ink.bitmap(46,8,scale:3) { p in
                    p.rect(4,2.1,38,3.8,p.rgb(0x152638),1)
                    p.rect(4,3.1,38,2,TrainArt.trim(look),0.8)
                    for x:CGFloat in [4,23,42] {
                        p.dot(x,4,3.1,p.rgb(0x1F2937))
                        p.dot(x,4,1.9,TrainArt.trim(look))
                    }
                }
                rod=sprite("Coupling rod",arm,46,8,x:44,y:10,z:3,parent:group)
                if look.number("trainGlow")>0 {
                    let beam=sprite("Headlight",TrainArt.beam(look),148,92,x:165,y:35,z:0.2,parent:group)
                    beam.opacity=Float(min(1,look.number("trainGlow")))
                    beam.anchorPoint=CGPoint(x:11.0/148.0,y:0.5)
                    beam.position=CGPoint(x:102,y:35)
                    beam.setAffineTransform(CGAffineTransform(rotationAngle:-0.10))
                }
            }
            cars.append(Vehicle(body:group,axles:axles,rod:rod))
        }
        if look.number("trainSteam")>0 {
            trail=Ink.bitmap(48,48) { p in
                p.glow(24,24,23,p.rgb(0xFFF8F3,0.88))
                p.glow(27,30,16,p.rgb(0xEBF8FF,0.58))
            }
        }
    }
    #if !SAVER
    func callTrain() {
        if !isHidden && (route==nil || configured != bounds.size) { step(0) }
        guard !isHidden,let rail=route,var plan=run else { return }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        if canLeave {
            elapsed=plan.departure
        } else {
            if elapsed>plan.departure {
                trip+=1
                plan=TrainRun(rail,look,trip:trip)
                run=plan
            }
            elapsed=plan.arrival
            plumes.forEach { $0.steam.removeFromSuperlayer() }
            plumes.removeAll()
            plumeTime=0
        }
        step(0)
    }
    #endif

    func step(_ dt:Double) {
        guard !isHidden,bounds.width>8,bounds.height>8 else { return }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        if bounds.size != configured { build() }
        guard let rail=route,var plan=run else { return }
        elapsed+=min(0.15,max(0,dt))
        if elapsed>=plan.period {
            elapsed-=plan.period
            trip+=1
            plan=TrainRun(rail,look,trip:trip)
            run=plan
        }
        let now=plan.pose(elapsed)
        state=now
        let d=plan.direction,z=rail.scale
        let halt=now.atStation || now.phase=="braking"
        let color=Ink.rgb(halt ? 0xFF4F4D:0x64FFD4)
        signal?.backgroundColor=color
        signal?.shadowColor=color
        for (i,car) in cars.enumerated() {
            let pose=rail.sample(plan.distance(i,at:now))
            let pt=pose.point
            let a=pose.angle
            car.body.isHidden = pt.x < -210*z || pt.x > rail.width+210*z || now.phase=="waiting"
            car.body.position=pt
            // The engine can be outside the frame while its cars are still visible.
            // Keep all axles at the same travel distance as the CLI timetable.
            car.body.setAffineTransform(CGAffineTransform(a:d*z*cos(a),b:d*z*sin(a),c:-z*sin(a),d:z*cos(a),tx:0,ty:0))
            for axle in car.axles {
                let angle = -now.travel/(z*axle.radius)
                axle.image.setAffineTransform(CGAffineTransform(rotationAngle:angle))
            }
            if let rod=car.rod {
                let angle = -now.travel/(z*9)+Double.pi/2
                rod.position=CGPoint(x:44+4*cos(angle),y:9.6+4*sin(angle))
            }
        }
        guard let puff=trail else { return }
        let level=look.number("trainSteam")
        plumeTime-=dt
        if now.phase != "waiting",plumeTime<=0,plumes.count<48 {
            let engine=rail.sample(plan.distance(0,at:now))
            let a=engine.angle
            let x=engine.point.x+(28.5*d*cos(a)-59*sin(a))*z
            let y=engine.point.y+(28.5*d*sin(a)+59*cos(a))*z
            let throttle=now.speed/plan.speed
            if x > -50*z && x<bounds.width+50*z {
                let cloud=sprite("Steam",puff,10*z,10*z,x:x,y:y,z:5)
                let wind=max(-65,min(65,look.number("snowWind")))
                plumes.append(Puff(steam:cloud,position:CGPoint(x:x,y:y),
                                   vx:wind*0.43+rng.range(-7,7)+d*now.speed*0.09,
                                   vy:rng.range(24,45)*z,life:rng.range(1.5,2.4),scale:z*rng.range(0.8,1.2)))
            }
            plumeTime=(0.135-0.078*throttle)/(0.3+level)
        }
        for i in plumes.indices.reversed() {
            var p=plumes[i]
            p.age+=dt
            if p.age>=p.life {
                p.steam.removeFromSuperlayer();plumes.remove(at:i)
                continue
            }
            let f=p.age/p.life
            p.position.x+=p.vx*dt
            p.position.y+=p.vy*(1.15-f*0.76)*dt
            p.steam.position=p.position
            let size=(12+44*f)*p.scale
            p.steam.bounds=CGRect(x:0,y:0,width:size,height:size)
            p.steam.opacity=Float(level*pow(1-f,1.45))
            plumes[i]=p
        }
    }
}
