import AppKit
import QuartzCore

final class RailwayView:NSView {
    private enum Hazard { case deer,tree,plow,robbers,gold }
    private struct RailEvent {
        let kind:Hazard,layer:CALayer
        var age:Double
        let x:CGFloat
        var stopped=0.0
    }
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
        let soot:Bool
        var age=0.0
    }
    var festive=false
    var docks=[CGRect]() { didSet { if docks != oldValue { configured = .zero } } }
    private(set) var breakdown:EngineBreakdown?
    private var wreck:Derailment?
    private static let seed=Int.random(in:0...100000)
    private var cars=[Vehicle]()
    private var plumes=[Puff]()
    private var plumeTime=0.0
    private var rng=WinterRandom(44)
    private var signals=[CALayer]()
    var segments=[CGRect]()
    private var signs=[CALayer]()
    private var depots=[CALayer]()
    private let passengers=StationPassengers()
    private var commuterService=false
    private let wagonHeat=WagonHeat()
    private var firstWagon:CGImage?
    private var manualHold=0.0
    private var repairs=[Int:StationRepair]()
    private var railEvent:RailEvent?
    var rushHour=false
    var hasStations:Bool { !depots.isEmpty }
    var visibleEngineX:CGFloat? { guard impactCar==0 else { return nil };return cars[0].body.position.x }
    var availableForEncounter:Bool { railEvent==nil && !isHidden && wreck==nil && breakdown==nil && conductor?.outside != true }
    private var cleaners=[Int:StationRepair]()
    private var plowed=Set<Int>()
    private var specialPaint:CALayer?
    private var hiddenLoads=[CALayer]()
    private(set) var plowDirection=1.0
    private(set) var plowPosition:CGFloat?
    var forecastImage:CGImage? {
        didSet {
            guard oldValue !== forecastImage else { return }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            for sign in signs { sign.contents=forecastImage }
            CATransaction.commit()
        }
    }
    var trackPointer:CGPoint?
    var snowmen=[CGFloat]()
    private(set) var shoveling:(x:CGFloat,scoops:Int)?
    private var pace=1.0
    private var blockedTime=0.0
    private var conductor:Conductor?
    private var warningLight:CALayer?
    private var hotMetal:CALayer?
    private(set) var engineHeat=0.0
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
        pace=1
        blockedTime=0
        conductor=nil
        warningLight=nil
        hotMetal=nil
        engineHeat=0
        breakdown=nil
        wreck=nil
        wagonHeat.clear()
        cars.removeAll()
        plumes.removeAll()
        trail=nil
        plumeTime=0
        rng=WinterRandom(44)
        signals.removeAll()
        signs.removeAll()
        firstWagon=nil
        manualHold=0
        depots.removeAll()
        repairs.removeAll()
        railEvent?.layer.removeFromSuperlayer();railEvent=nil;plowPosition=nil
        cleaners.removeAll();plowed.removeAll();specialPaint=nil;hiddenLoads.removeAll()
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
        let previousTrip=trip,previousTime=elapsed
        let ongoing=repairs
        let previousRun=run
        reset()
        if festive {
            trip=previousTrip
            elapsed=previousTime
            repairs=ongoing
        }
        configured=bounds.size
        let rail=RailRoute(configured,look,docks:docks,segments:segments),z=rail.scale
        route=rail
        let timetable=TrainRun(rail,look,trip:trip)
        run=timetable
        if let previousRun,!previousRun.skipped.isEmpty {
            let passed=previousRun.skipped.map { previousRun.direction>0 ? $0:previousRun.stopsAt.count-1-$0 }
            run?.bypassClosedStations(at:.infinity,closed:passed)
        }
        let bridge=TrainArt.bridge(rail,look)
        let bh=Double(bridge.height)/(min(16384,ceil(rail.width))<=2048 ? 2:1)
        _=sprite("Snowbound viaduct",bridge,rail.width,bh,x:rail.width/2,y:bh/2,z:1)
        for platform in rail.platforms where look.flag("trainStation") {
            let p=rail.point(platform)
            let depot=sprite("Clock station",TrainArt.depot(look,rail,platform:platform),132*z,124*z,x:p.x,y:p.y+47*z)
            repairs[depots.count]?.attach(to:depot)
            depots.append(depot)
            let signalSide:Double=p.x>rail.width*0.5 ? -1:1
            if festive {
                let sign=sprite("Station forecast",forecastImage,56*z,40*z,x:p.x-signalSide*44*z,y:p.y+77*z,z:-0.1)
                signs.append(sign)
            }
            let x=min(rail.width-8*z,max(8*z,p.x+signalSide*73*z))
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
            signals.append(lens)
        }
        let engine=TrainArt.locomotive(look)
        let wheel=TrainArt.wheel(look)
        var cache=[String:CGImage]()
        let flatbeds=festive && look.string("trainCargo") != "Passengers"
        for index in 0...timetable.cars {
            let head=index==0
            let width:Double=head ? 120:86
            let image:CGImage
            if head { image=engine }
            else {
                let kind=flatbeds ? "Flatbed":timetable.cargoKind(index,look)
                let last=index==timetable.cars
                let key=kind+(last ? "-tail":"")
                if let existing=cache[key] { image=existing }
                else { image=TrainArt.wagon(look,kind:kind,last:last,liveRiders:festive);cache[key]=image }
            }
            if index==1 { firstWagon=image }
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
                if festive {
                    if let layer { conductor=Conductor(scene:layer,engine:group,look:look) }
                    let flare=Ink.bitmap(80,80) { p in
                        p.glow(40,40,40,p.rgb(0xFFD43D))
                        p.star(40,40,24,p.rgb(0xFFF59D))
                        p.dot(40,40,8,p.rgb(0xFFFFFF))
                    }
                    warningLight=sprite("Warning light",flare,80,80,x:102,y:35,z:4,parent:group)
                    warningLight?.opacity=0
                }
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
        if festive {
            let cargo=look.string("trainCargo")
            commuterService=timetable.stops && timetable.cars>0 && (cargo=="Mixed" || cargo=="Passengers")
            passengers.mount(depots,scale:z,seed:Self.seed)
            loadFreight(rebuilding:previousRun != nil)
        }
        if look.number("trainSteam")>0 {
            trail=Ink.bitmap(48,48) { p in
                p.glow(24,24,23,p.rgb(0xFFF8F3,0.88))
                p.glow(27,30,16,p.rgb(0xEBF8FF,0.58))
            }
        }
    }
    private func loadFreight(demo:Bool=false,rebuilding:Bool=false,storyAt:Int?=nil) {
        guard festive,let layer,let plan=run else { return }
        finishEncounter()
        coolEngine()
        let mixed=look.string("trainCargo")=="Mixed"
        let seed=Self.seed+trip*197
        var rng=WinterRandom(seed)
        let selected=demo || look.string("trainCargo")=="Passengers" || (mixed && plan.stops && rng.next()<(rushHour ? 0.78:0.45))
        let coach=cars.count>1 && (rebuilding ? passengers.hasCoach:selected)
        if cars.count>1 {
            if coach && look.string("trainCargo") != "Passengers" {
                cars[1].body.contents=TrainArt.wagon(look,kind:"Passengers",last:cars.count==2,liveRiders:true)
            } else { cars[1].body.contents=firstWagon }
        }
        passengers.load(scene:layer,depots:depots,coach:coach ? cars[1].body:nil,
                        plan:plan,seed:seed+37,demo:demo,rebuilding:rebuilding,storyAt:storyAt)
        wagonHeat.clear()
        passengers.registerSeats(wagonHeat)
        let cargo=look.string("trainCargo")
        let manifest=FestiveCargo.manifest(trip:trip,seed:Self.seed)
        for (index,car) in cars.dropFirst().enumerated() {
            let group=car.body
            for load in group.sublayers ?? [] where load.name=="Freight" || load.name=="Through passenger" { load.removeFromSuperlayer() }
            if (index==0 && coach) || cargo=="Passengers" {
                passengers.fillCoach(group,heat:wagonHeat)
                continue
            }
            let kind:FestiveCargo
            switch cargo {
            case "Parcels": kind = .gifts
            case "Tree farm": kind = .fir
            default: kind=manifest[index%manifest.count]
            }
            let art=kind.art()
            for side:CGFloat in [-1,1] {
                let load=sprite("Freight",art,35,45,x:43+side*17,y:45,z:1,parent:group)
                wagonHeat.register(load,cargo:kind)
                if kind == .elf {
                    let hand=sprite("Waving mitten",Ink.bitmap(9,16) { p in
                        p.line([(4,1),(4,11)],p.rgb(0x087958),4)
                        p.dot(4,12,4,p.rgb(0xE02842))
                    },9,16,x:29,y:14,z:2,parent:load)
                    hand.anchorPoint=CGPoint(x:0.5,y:0)
                    let wave=CABasicAnimation(keyPath:"transform.rotation.z")
                    wave.fromValue = -0.65
                    wave.toValue=0.35
                    wave.duration=0.37
                    wave.autoreverses=true
                    wave.repeatCount = .infinity
                    hand.add(wave,forKey:"wave")
                }
            }
        }
    }
    #if !SAVER
    func trigger(_ event:DesktopEvent,storyX:CGFloat?=nil) {
        guard !isHidden,wreck==nil else { return }
        step(0)
        guard let plan=run,let rail=route else { return }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        let x=cars.first?.body.position.x ?? 0
        if event == .repairs {
            if let i=depots.indices.filter({ repairs[$0]==nil }).min(by:{
                abs(depots[$0].position.x-x)<abs(depots[$1].position.x-x)
            }) { damageStation(i) }
            return
        }
        finishEncounter()
        if event == .deer { start(.deer);return }
        if event == .fallenTree { start(.tree);return }
        if event == .plow { start(.plow);return }
        if event == .robbers { start(.robbers);return }
        if event == .goldTrain { start(.gold);return }
        conductor?.board()
        breakdown=nil
        manualHold=0
        pace=1
        blockedTime=0
        if event == .story {
            let target=storyX ?? rail.platforms[0]
            let open=rail.platforms.indices.filter { repairs[$0]==nil }
            guard let station=open.min(by:{ abs(rail.platforms[$0]-target)<abs(rail.platforms[$1]-target) }) else { return }
            trip+=1
            let preview=Look(look.values.merging(["stationWait":7.0]) { _,new in new })
            let next=TrainRun(rail,preview,trip:trip)
            run=next
            let index=next.direction>0 ? station:next.stopsAt.count-1-station
            elapsed=max(0,next.arrivalTime(at:index)-min(1.5,next.brake))
            loadFreight(demo:true,storyAt:station)
        } else if event == .train || event == .passengers {
            if elapsed>=plan.arrival { trip+=1 }
            let next=TrainRun(rail,look,trip:trip)
            run=next
            elapsed=max(0,next.arrival-next.brake-0.8)
            loadFreight(demo:event == .passengers)
        } else {
            let end=rail.sample(plan.distance(0,at:plan.pose(elapsed+2))).point.x
            if x<70 || x>rail.width-70 || end<70 || end>rail.width-70 || state?.phase=="waiting" {
                elapsed=plan.arrival
            }
            if event == .breakdown {
                breakdown=EngineBreakdown()
                plumeTime=0
            } else if event == .conductor { manualHold=10 }
        }
        step(0)
    }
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
            coolEngine()
            plumes.forEach { $0.steam.removeFromSuperlayer() }
            plumes.removeAll()
            plumeTime=0
        }
        step(0)
    }
    #endif

    private func finishEncounter() {
        railEvent?.layer.removeFromSuperlayer()
        railEvent=nil
        specialPaint?.removeFromSuperlayer()
        specialPaint=nil
        for load in hiddenLoads { load.isHidden=false }
        hiddenLoads.removeAll()
        plowPosition=nil
        plowed.removeAll()
    }

    private func start(_ kind:Hazard) {
        guard let rail=route,let plan=run,let scene=layer,let engine=cars.first?.body else { return }
        let direction=plan.direction
        let center=engine.position.x
        if impactCar != 0 || (kind != .plow && (direction>0 ? rail.width-center:center)<300) {
            elapsed=max(0,plan.arrival-plan.brake-1.5)
            step(0)
        }
        let x=min(rail.width-70,max(70,engine.position.x+direction*min(225,rail.width*0.23)))
        let event=CALayer()
        event.name="Railway event"
        event.anchorPoint=CGPoint(x:0.5,y:0)
        event.zPosition=9
        event.position=CGPoint(x:x,y:rail.point(x).y)
        scene.addSublayer(event)
        switch kind {
        case .deer:
            event.contents=Self.deerFamily
            event.bounds=CGRect(x:0,y:0,width:92,height:58)
            if frame.minX==0 { NSSound(named:"Blow")?.play() }
        case .tree:
            event.contents=Self.fallenTree
            event.bounds=CGRect(x:0,y:0,width:142,height:54)
            for side:CGFloat in [-1,1] {
                let elf=sprite("Tree crew",FestiveCargo.elf.art(),29,38,x:71+side*28,y:200,z:2,parent:event)
                _=sprite("Canopy",ElfVisit.canopies[side<0 ? 0:1],62,52,x:14,y:44,z:1,parent:elf)
            }
        case .plow:
            plowDirection=direction
            engine.addSublayer(event)
            event.position=CGPoint(x:115,y:2)
            event.contents=Self.plowBlade
            event.bounds=CGRect(x:0,y:0,width:42,height:33)
            for _ in 0..<16 {
                _=sprite("Snow spray",nil,4,4,parent:event)
                event.sublayers?.last?.backgroundColor=Ink.rgb(0xE5F9FF)
                event.sublayers?.last?.cornerRadius=2
            }
        case .robbers,.gold:
            let car=cars.last!.body
            car.addSublayer(event)
            event.position=CGPoint(x:car.bounds.midX,y:27)
            hiddenLoads=(car.sublayers ?? []).filter { $0.name=="Freight" && !$0.isHidden }
            for load in hiddenLoads { load.isHidden=true }
            if kind == .gold {
                let gold=Look(look.values.merging(["trainPaint":"#FFAC0E","trainTrim":"#FFEE77"]) { _,new in new })
                specialPaint=sprite("Golden locomotive",TrainArt.locomotive(gold),120,68,x:60,y:34,z:0.5,parent:engine)
                event.bounds=CGRect(x:0,y:0,width:99,height:151)
                event.contents=Self.goldTree
            } else {
                event.bounds=CGRect(x:0,y:0,width:104,height:112)
                event.contents=Self.robbers
                _=sprite("Gift crate",FestiveCargo.gifts.art(),48,49,x:52,y:18,z:2,parent:event)
                _=sprite("Escape chute",ElfVisit.canopies[0],125,103,x:52,y:124,z:3,parent:event)
            }
        }
        railEvent=RailEvent(kind:kind,layer:event,age:0,x:x)
    }

    private func updateEncounter(_ dt:Double,rail:RailRoute) {
        guard var event=railEvent else { return }
        event.age+=dt
        if pace==0 || event.age>22 { event.stopped+=dt }
        railEvent=event
        let t=event.age,body=event.layer
        switch event.kind {
        case .deer:
            let cross=min(1,event.stopped/3)
            body.position.x=event.x+cross*74
            body.position.y=rail.point(event.x).y+abs(sin(t*6))*4+cross*38
            body.opacity=Float(max(0,min(1,4-event.stopped)))
            if event.stopped>=4 { finishEncounter() }
        case .tree:
            for (i,worker) in (body.sublayers ?? []).enumerated() {
                let air=max(0,1-(t-Double(i)*0.4)/4)
                worker.position.y=27+air*bounds.height+abs(sin(t*9))*4
                worker.sublayers?.first?.isHidden=air<=0
            }
            if event.stopped>2 { body.contents=Self.treeClearance }
            body.opacity=Float(min(1,max(0,5-event.stopped)))
            if event.stopped>5 { finishEncounter() }
        case .plow:
            guard let x=visibleEngineX else { plowPosition=nil;return }
            let blade=x+plowDirection*60*rail.scale
            plowPosition=(state?.speed ?? 0)>0 ? blade:nil
            for (i,flake) in (body.sublayers ?? []).enumerated() {
                let f=(t*2.1+Double(i)/16).truncatingRemainder(dividingBy:1)
                flake.position=CGPoint(x:34+f*52,y:8+sin(f*3.14)*Double(30+i%5*9))
                flake.opacity=plowPosition==nil ? 0:Float(1-f)
            }
            for (i,depot) in depots.enumerated() where abs(depot.position.x-blade)<28 && repairs[i]==nil && plowed.insert(i).inserted {
                let cleanup=StationRepair(cleanup:true)
                cleanup.attach(to:depot)
                cleaners[i]=cleanup
            }
        case .robbers:
            guard let parts=body.sublayers,parts.count==2 else { return }
            let drop=max(0,1-t/2)*180
            parts[0].position.y=18-drop
            parts[1].isHidden=t<3.2
            if t<3.2 { body.position.y=27+drop }
            else if let layer {
                if let car=body.superlayer,car !== layer {
                    let release=car.convert(body.position,to:layer)
                    layer.addSublayer(body)
                    body.position=release
                }
                body.position.x-=dt*42
                body.position.y+=dt*(t<5.6 ? 79:-47)
                body.opacity=Float(min(1,max(0,9-t)))
                if t>9 { hiddenLoads.removeAll();finishEncounter() }
            }
        case .gold:
            body.opacity=Float(0.87+0.13*sin(t*8))
        }
    }

    // Measure the gap in timetable seconds so station ramps and curved track still apply.
    private func timeToObstacle(_ rail:RailRoute,_ plan:TrainRun)->Double? {
        var remaining=trackPointer.flatMap { timeTo(point:$0,rail:rail,plan:plan) }
        if let event=railEvent,event.kind == .deer || event.kind == .tree {
            let hazard=CGPoint(x:event.x,y:rail.point(event.x).y+10)
            if let obstacle=timeTo(point:hazard,rail:rail,plan:plan) {
                remaining=min(remaining ?? obstacle,obstacle)
            }
        }
        if let snowman=snowmanAhead(rail,plan) {
            remaining=min(remaining ?? snowman.time,snowman.time)
        }
        return remaining
    }

    private func snowmanAhead(_ rail:RailRoute,_ plan:TrainRun)->(x:CGFloat,time:Double)? {
        guard !snowmen.isEmpty,conductor != nil,breakdown==nil,manualHold==0 else { return nil }
        let engine=plan.distance(0,at:plan.pose(elapsed))
        var nearest:(x:CGFloat,time:Double)?
        for x in snowmen {
            let ahead=plan.direction*(rail.distance(at:x)-engine)
            guard ahead>=60*rail.scale, ahead<=plan.speed+104*rail.scale else { continue }
            if let time=timeTo(point:rail.point(x),rail:rail,plan:plan,gap:44*rail.scale),
               time < (nearest?.time ?? .infinity) { nearest=(x,time) }
        }
        return nearest
    }

    private func timeTo(point cursor:CGPoint,rail:RailRoute,plan:TrainRun,gap:CGFloat=16)->Double? {
        guard cursor.x>=0,cursor.x<=rail.width else { return nil }
        let height=cursor.y-rail.point(cursor.x).y
        guard height >= -10,height<=60*rail.scale+10 else { return nil }
        let now=plan.pose(elapsed)
        guard !now.atStation,now.phase != "waiting" else { return nil }
        let ahead=plan.direction*(rail.distance(at:cursor.x)-plan.distance(0,at:now))
        guard ahead>=0 else { return nil }
        let target=now.travel+ahead-60*rail.scale-gap
        if target<=now.travel+0.05 { return 0 }
        var low=0.0,high=1.0
        guard plan.pose(elapsed+high).travel>=target else { return nil }
        for _ in 0..<18 {
            let mid=(low+high)/2
            if plan.pose(elapsed+mid).travel<target { low=mid } else { high=mid }
        }
        return high
    }

    private func advance(_ dt:Double,rail:RailRoute,plan:TrainRun) {
        let previous=pace
        if let remaining=timeToObstacle(rail,plan) {
            // Constant deceleration from the current speed, even for a late obstruction.
            let stopTime=2*remaining/max(previous,0.001)
            if remaining==0 || stopTime<=dt {
                elapsed+=remaining
                pace=0
            } else {
                let safePace=sqrt(remaining)
                if previous<safePace {
                    pace=min(safePace,previous+dt/1.8)
                } else {
                    pace=previous*(1-dt/stopTime)
                }
                elapsed+=dt*(previous+pace)/2
            }
        } else {
            pace=min(1,previous+dt/1.8)
            elapsed+=dt*(previous+pace)/2
        }
    }
    var canBreakDown:Bool {
        guard festive,readyForCrash,pace==1,let plan=run,let rail=route else { return false }
        let ahead=plan.pose(elapsed+2)
        let x=rail.sample(plan.distance(0,at:ahead)).point.x
        return ahead.phase=="rolling" && x>70*rail.scale && x<rail.width-70*rail.scale
    }
    func breakDown() {
        guard canBreakDown else { return }
        breakdown=EngineBreakdown()
        plumeTime=0
    }
    func heatWagons(_ jet:FlameJet,dt:Double,screen:CGRect) {
        guard festive,!isHidden,wreck==nil,state?.phase != "waiting",let layer else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        wagonHeat.apply(jet,dt:dt,in:layer,screen:screen,passengers:passengers)
    }

    func hitByFlame(_ jet:FlameJet,within screen:CGRect)->Bool {
        guard impactCar==0,let engine=cars.first?.body,let layer else { return false }
        let origin=frame.origin
        // Sample the cab, boiler and running gear in the same coordinates as the snow tool.
        for x in stride(from:16,through:100,by:12) {
            for y in stride(from:10,through:42,by:8) {
                var point=engine.convert(CGPoint(x:x,y:y),to:layer)
                point.x+=origin.x
                point.y+=origin.y
                if screen.contains(point) && jet.contains(point) { return true }
            }
        }
        return false
    }

    private func coolEngine() {
        hotMetal?.removeFromSuperlayer()
        hotMetal=nil
        engineHeat=0
    }

    func heatEngine(_ dt:Double,heating:Bool) {
        guard heating || engineHeat>0 else { return }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        guard impactCar==0,let engine=cars.first?.body else { coolEngine();return }
        engineHeat=min(1,max(0,engineHeat+dt*(heating ? 1.0/3 : -0.75)))
        if engineHeat==0 { coolEngine();return }
        if hotMetal==nil {
            hotMetal=sprite("Red hot boiler",Self.boilerGlow,164,112,x:60,y:34,z:1,parent:engine)
        }
        hotMetal?.opacity=Float(min(1,engineHeat*1.35))
    }

    private static let boilerGlow=Ink.bitmap(164,112) { p in
        for x:CGFloat in [47,84,110] { p.glow(x,52,54,p.rgb(0xFF2600,0.95)) }
        p.rect(59,42,64,24,p.rgb(0xFF2400),9)
        p.rect(63,54,55,7,p.rgb(0xFFAA38),3)
        for x:CGFloat in [69,91,106,117] { p.rect(x,42,3,24,p.rgb(0xFFDA65),1) }
    }

    var readyForCrash:Bool {
        guard manualHold==0,breakdown==nil,wreck==nil,conductor?.outside != true,blockedTime==0,let x=centers.first?.x,state?.phase=="rolling" else { return false }
        return x>bounds.width*0.18 && x<bounds.width*0.82
    }
    var crashing:Bool { wreck != nil }
    var impactCar:Int? {
        guard !isHidden,wreck==nil,let rail=route,state?.phase != "waiting" else { return nil }
        return cars.indices.first { i in
            let body=cars[i].body
            let halfWidth=body.bounds.width*rail.scale/2
            return !body.isHidden && body.position.x > -halfWidth && body.position.x < rail.width+halfWidth
        }
    }
    private func damageStation(_ index:Int) {
        let repair=StationRepair()
        repair.attach(to:depots[index])
        repairs[index]=repair
    }
    func derail()->CGPoint? {
        guard let index=impactCar,let layer,let plan=run,let rail=route else { return nil }
        var impact=cars[index].body.position
        impact.y+=26*rail.scale
        CATransaction.begin(); CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        coolEngine()
        plumes.forEach { $0.steam.removeFromSuperlayer() }
        plumes.removeAll()
        breakdown=nil
        manualHold=0
        finishEncounter()
        for cleaner in cleaners.values { cleaner.remove() }
        cleaners.removeAll()
        wagonHeat.clear()
        passengers.endTrip()
        conductor?.board()
        warningLight?.opacity=0
        for (i,depot) in depots.enumerated() where abs(depot.position.x-impact.x)<245 && repairs[i]==nil {
            damageStation(i)
        }
        var bodies=cars.map(\.body)
        bodies.swapAt(0,index)
        wreck=Derailment(in:layer,at:impact,bodies:bodies,direction:plan.direction,scale:rail.scale)
        return impact
    }
    func step(_ dt:Double,snow:SnowField?=nil) {
        guard !isHidden,bounds.width>8,bounds.height>8 else { return }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        shoveling=nil
        for (i,repair) in repairs where repair.step(dt) {
            repairs.removeValue(forKey:i)
        }
        if let wreck {
            wreck.step(dt)
            if wreck.age<5.5 { return }
            wreck.clear()
            self.wreck=nil
            elapsed=0
            pace=1
            blockedTime=0
            trip+=1
            if let route { run=TrainRun(route,look,trip:trip) }
            loadFreight()
        }
        if bounds.size != configured && breakdown==nil && manualHold==0 { build() }
        guard let rail=route,var plan=run else { return }
        for (i,cleaner) in cleaners where cleaner.step(dt) { cleaners.removeValue(forKey:i) }
        updateEncounter(dt,rail:rail)
        let previousTime=elapsed
        if var fault=breakdown {
            let before=fault.pace
            fault.step(dt)
            pace=fault.pace
            elapsed+=min(0.15,dt)*(before+pace)/2
            breakdown=fault.finished ? nil:fault
        } else if manualHold>0 {
            manualHold=max(0,manualHold-dt)
            let before=pace
            pace=max(0,pace-dt/1.5)
            elapsed+=dt*(before+pace)/2
            if pace==0 { blockedTime+=dt }
        } else if conductor?.outside == true {
            // Keep the brakes on until the conductor is back aboard.
            blockedTime=timeToObstacle(rail,plan)==0 ? blockedTime+dt:0
        } else {
            advance(min(0.15,max(0,dt)),rail:rail,plan:plan)
            blockedTime=pace==0 ? blockedTime+dt:0
        }
        let blink=(blockedTime-0.75).truncatingRemainder(dividingBy:1.6)
        let flashing=blink>=0 && (blink<0.18 || (blink>=0.34 && blink<0.52))
        warningLight?.opacity=flashing ? 1:0
        if elapsed>=plan.period {
            elapsed-=plan.period
            trip+=1
            plan=TrainRun(rail,look,trip:trip)
            run=plan
            loadFreight()
        }
        if !repairs.isEmpty {
            plan.bypassClosedStations(from:previousTime,at:elapsed,closed:repairs.keys)
            run=plan
        }
        var now=plan.pose(elapsed)
        if pace<1 { now=TrainRun.State(travel:now.travel,speed:now.speed*pace,phase:now.phase) }
        state=now
        let obstacle=pace==0 ? snowmanAhead(rail,plan):nil
        let clearing=obstacle?.time==0
        let waitingForEvent=railEvent?.kind == .deer || railEvent?.kind == .tree
        conductor?.step(dt,wait:waitingForEvent && !clearing ? 0:blockedTime,clearing:clearing,
                        breakdown:breakdown,rail:rail,plan:plan,state:now)
        if clearing,let obstacle,let conductor { shoveling=(obstacle.x,conductor.scoops) }
        let d=plan.direction,z=rail.scale
        let halt=now.atStation || now.phase=="braking"
        for (i,signal) in signals.enumerated() {
            let stop=plan.stopsAt[d>0 ? i:signals.count-1-i]
            let red=halt && abs(stop-now.travel)<=plan.speed*plan.brake/2+0.01
            let color=Ink.rgb(repairs[i] != nil ? 0xFFA525 : (red ? 0xFF4F4D:0x64FFD4))
            signal.backgroundColor=color
            signal.shadowColor=color
        }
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
        wagonHeat.step(dt,rail:rail,direction:d,snow:snow,offset:frame.minX)
        if commuterService {
            passengers.updateCommuter(dt,elapsed:elapsed,plan:plan,rail:rail,closed:repairs.keys)
        }
        passengers.step(now,elapsed:elapsed,plan:plan,rail:rail,closed:repairs.keys)
        let smoking=breakdown?.smoking == true
        let puff=smoking ? EngineBreakdown.soot:trail
        guard puff != nil || !plumes.isEmpty else { return }
        let level=look.number("trainSteam")
        plumeTime-=dt
        if let puff,breakdown==nil || smoking,now.phase != "waiting",plumeTime<=0,plumes.count<48 {
            let engine=rail.sample(plan.distance(0,at:now))
            let a=engine.angle
            let x=engine.point.x+(28.5*d*cos(a)-59*sin(a))*z
            let y=engine.point.y+(28.5*d*sin(a)+59*cos(a))*z
            let throttle=now.speed/plan.speed
            if x > -50*z && x<bounds.width+50*z {
                let cloud=sprite(smoking ? "Soot":"Steam",puff,10*z,10*z,x:x,y:y,z:5)
                let wind=max(-65,min(65,look.number("snowWind")))
                plumes.append(Puff(steam:cloud,position:CGPoint(x:x,y:y),
                                   vx:wind*0.43+rng.range(-7,7)+d*now.speed*0.09,
                                   vy:rng.range(24,45)*z,life:rng.range(1.5,2.4),scale:z*rng.range(0.8,1.2),soot:smoking))
            }
            plumeTime=smoking ? 0.045:(0.135-0.078*throttle)/(0.3+level)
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
            let size=(12+44*f)*p.scale*(p.soot ? 1.4:1)
            p.steam.bounds=CGRect(x:0,y:0,width:size,height:size)
            p.steam.opacity=Float((p.soot ? 1:level)*pow(1-f,1.45))
            plumes[i]=p
        }
    }

    private static let deerFamily=Ink.bitmap(92,58,scale:3) { p in
        for (i,x): (Int,CGFloat) in [18,48,72].enumerated() { let s:CGFloat=i==1 ? 1:0.72;p.ellipse(x,21,16*s,8*s,p.rgb(0x9B6038));p.line([(x+8*s,24),(x+14*s,39)],p.rgb(0x714129),4*s);p.dot(x+15*s,42,6*s,p.rgb(0x9B6038));p.line([(x-8*s,16),(x-10*s,3)],p.rgb(0x533526),2*s);p.line([(x+5*s,16),(x+8*s,3)],p.rgb(0x533526),2*s);p.line([(x+15*s,46),(x+10*s,55)],p.rgb(0x533526),1.5*s);p.line([(x+15*s,46),(x+20*s,55)],p.rgb(0x533526),1.5*s) }
    }
    private static let fallenTree=Ink.bitmap(142,54,scale:3) { p in p.line([(8,10),(132,30)],p.rgb(0x64402C),13);for x:CGFloat in [28,55,82,108]{p.line([(x,18),(x-18,43)],p.rgb(0x17593F),14);p.line([(x,18),(x+13,48)],p.rgb(0x247153),11)} }
    private static let treeClearance=Ink.bitmap(142,54,scale:3) { p in p.line([(6,9),(56,17)],p.rgb(0x64402C),10);p.line([(92,26),(137,33)],p.rgb(0x64402C),10);for x:CGFloat in [67,82]{p.poly([(x-8,8),(x,32),(x+8,8)],p.rgb(0x16805B));p.dot(x,35,5,p.rgb(0xF0C29A));p.line([(x,24),(71,19)],p.rgb(0xF4C445),2)} }
    private static let plowBlade=Ink.bitmap(42,33,scale:3) { p in
        p.poly([(1,2),(14,31),(41,1)],p.rgb(0xCC1724))
        p.line([(2,2),(40,2),(14,31)],p.rgb(0xFFE096),3)
        for x:CGFloat in [9,16,23] { p.line([(x,5),(x+3,12)],p.rgb(0xFFCA34),3) }
    }
    private static let robbers=Ink.bitmap(104,112,scale:3) { p in p.poly([(5,107),(52,82),(99,107)],p.rgb(0xD94A58));p.line([(5,107),(52,82),(99,107)],p.rgb(0xFFF4D5),3);for x:CGFloat in [28,72]{p.line([(x,110),(x,57)],p.rgb(0xD8E6ED),1.5);p.poly([(x-12,35),(x,68),(x+12,35)],p.rgb(0x2D3244));p.dot(x,73,7,p.rgb(0xE6B48D));p.rect(x-8,68,16,5,p.rgb(0x202536),2);p.rect(x-10,18,20,16,p.rgb(0xC83C4D),4)} }
    private static let goldTree=Ink.bitmap(82,126,scale:3) { p in p.glow(41,68,38,p.rgb(0xFFD65B,0.48));for i in 0..<4{let y:CGFloat=18+CGFloat(i)*20,r:CGFloat=36-CGFloat(i)*7;p.poly([(41-r,y),(41,y+46),(41+r,y)],p.rgb(i%2==0 ? 0x176A4E:0x1D805A))};p.star(41,116,10,p.rgb(0xFFE278));for i in 0..<18{p.dot(18+CGFloat(i*23%48),28+CGFloat(i*31%72),2.4,p.rgb(i%2==0 ? 0xFFD65B:0xFF5561))} }
}
