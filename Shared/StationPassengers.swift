import AppKit

// Window occupants belong to the station. Only seats and tickets change with each train.
final class StationPassengers {
    private struct Transfer {
        let origin,seat,walker:CALayer
        let boarding:Bool
        let slot:Int
    }
    private var windows=[[CALayer]]()
    private var seats=[CALayer]()
    private var walkers=[CALayer]()
    private var transfers=[Transfer]()
    private var waitingAt:Int?
    private var waitingSince=0.0
    private var nextVisit=0.0
    private lazy var commuter:CALayer = {
        let person=sprite(0,"Commuter")
        person.zPosition=6
        let wrist=CALayer()
        wrist.bounds=CGRect(x:0,y:0,width:13,height:6)
        wrist.anchorPoint=CGPoint(x:0,y:0.5)
        wrist.position=CGPoint(x:9,y:12)
        wrist.contents=Self.watch
        person.addSublayer(wrist)
        return person
    }()
    private var time=0.0
    private var current:Int?
    private var story:PlatformStory?
    private var seed=0
    private var demo=false
    private var storyAt:Int?
    var hasCoach:Bool { !seats.isEmpty }

    private func sprite(_ slot:Int,_ name:String)->CALayer {
        let layer=CALayer()
        layer.name=name
        layer.contents=Self.people[slot]
        layer.anchorPoint=CGPoint(x:0.5,y:0)
        layer.bounds=CGRect(x:0,y:0,width:18,height:30)
        layer.isHidden=true
        return layer
    }

    func mount(_ depots:[CALayer],scale:Double,seed:Int) {
        if nextVisit==0 { scheduleVisit(seed) }
        commuter.isHidden=true
        depots.first?.superlayer?.addSublayer(commuter)
        for (i,depot) in depots.enumerated() {
            if i==windows.count {
                var rng=WinterRandom(seed+i*71)
                let hour=Calendar.autoupdatingCurrent.component(.hour,from:Date())
                let rush=(7...9).contains(hour) || (16...19).contains(hour)
                windows.append((0..<2).map { slot in
                    let person=sprite(slot,"Waiting passenger")
                    person.isHidden = !rush && rng.next()>(slot==0 ? 0.55:0.32)
                    return person
                })
            }
            for (slot,person) in windows[i].enumerated() {
                person.position=CGPoint(x:(39+54*Double(slot))*scale,y:40*scale)
                person.setAffineTransform(CGAffineTransform(scaleX:0.62*scale,y:0.62*scale))
                depot.addSublayer(person)
            }
        }
    }

    private static let watch=Ink.bitmap(13,6,scale:3) { p in
        p.line([(1,3),(11,3)],p.rgb(0x344568),4)
        p.dot(10,3,3,p.rgb(0xFCD059));p.dot(10,3,2,p.rgb(0xFFFFFF))
        p.line([(10,3),(11,4)],p.rgb(0x1B2740),1)
    }

    private func scheduleVisit(_ seed:Int) {
        var rng=WinterRandom(seed+327)
        nextVisit=time+rng.range(600,900)
        waitingAt=nil
    }

    func updateCommuter(_ dt:Double,elapsed:Double,plan:TrainRun,rail:RailRoute,closed:some Collection<Int>) {
        time+=dt
        if waitingAt==nil, time>=nextVisit, hasCoach, !demo, current==nil, seats.contains(where:{ $0.isHidden }) {
            for index in plan.stopsAt.indices {
                let platform=plan.direction>0 ? index:plan.stopsAt.count-1-index
                let until=plan.arrivalTime(at:index)-elapsed
                guard until>4,until<=10,!closed.contains(platform),!plan.skipped.contains(index) else { continue }
                waitingAt=platform
                waitingSince=time
                break
            }
        }
        guard let i=waitingAt,rail.platforms.indices.contains(i),!closed.contains(i) else {
            commuter.isHidden=true
            return
        }
        if current==i && transfers.contains(where:{ $0.origin===commuter }) { return }
        commuter.isHidden=false
        let age=time-waitingSince
        let walk=min(1,age/4)
        let x=rail.platforms[i]-(30+95*(1-walk))*rail.scale
        let stride=sin(age*7)
        commuter.position=CGPoint(x:x,y:rail.point(x).y+3+(walk<1 ? abs(stride)*3:0))
        commuter.opacity=Float(min(1,walk*5))
        commuter.setAffineTransform(CGAffineTransform(scaleX:rail.scale,y:rail.scale).rotated(by:walk<1 ? stride*0.09:0))
        let check=max(0,sin((age-4)*1.3))
        commuter.sublayers?.first?.setAffineTransform(CGAffineTransform(rotationAngle:walk<1 ? -1.2:check*1.7-1.2))
    }

    func registerSeats(_ heat:WagonHeat) {
        for seat in seats { heat.register(seat) }
    }

    func fillCoach(_ car:CALayer,heat:WagonHeat) {
        for i in [0,2,3,5] {
            let person=sprite(i%2,"Through passenger")
            person.position=CGPoint(x:15+Double(i)*11.3,y:24)
            person.setAffineTransform(CGAffineTransform(scaleX:0.37,y:0.37))
            person.isHidden=false
            car.addSublayer(person)
            heat.register(person)
        }
    }

    private func boarded(_ transfer:Transfer) {
        if transfer.origin===commuter && waitingAt != nil { scheduleVisit(seed) }
    }

    func evacuate(_ seat:CALayer) {
        guard let index=transfers.firstIndex(where:{ $0.seat===seat }) else { return }
        let transfer=transfers.remove(at:index)
        transfer.walker.isHidden=true
        transfer.origin.isHidden=true
        boarded(transfer)
        stopStory()
    }

    private func stopStory() {
        story?.remove()
        story=nil
    }

    func endTrip() {
        stopStory()
        // An interruption returns anyone still walking to their starting point.
        for v in transfers where !v.walker.isHidden {
            v.origin.isHidden = !v.boarding
        }
        for layer in seats+walkers { layer.removeFromSuperlayer() }
        seats.removeAll()
        walkers.removeAll()
        transfers.removeAll()
        current=nil
    }

    func load(scene:CALayer,depots:[CALayer],coach:CALayer?,plan:TrainRun,seed:Int,demo:Bool,rebuilding:Bool,storyAt:Int?=nil) {
        if !rebuilding { endTrip() }
        guard let coach else { return }
        if seats.isEmpty {
            self.seed=seed
            self.demo=demo
            self.storyAt=storyAt
            var rng=WinterRandom(seed)
            for slot in 0..<2 {
                let seat=sprite(slot,"Coach passenger")
                seat.position=CGPoint(x:26+Double(slot)*34,y:24)
                seat.setAffineTransform(CGAffineTransform(scaleX:0.37,y:0.37))
                if demo && !depots.isEmpty {
                    let first=storyAt ?? (plan.direction>0 ? 0:depots.count-1)
                    seat.isHidden = !windows[first][slot].isHidden
                } else {
                    seat.isHidden=rng.next()>=0.35
                }
                seats.append(seat)
                let walker=sprite(slot,"Boarding passenger")
                walker.zPosition=7
                walkers.append(walker)
            }
        }
        for seat in seats { coach.addSublayer(seat) }
        for walker in walkers { scene.addSublayer(walker) }
    }

    private func arrive(_ platform:Int) {
        current=platform
        var rng=WinterRandom(seed+platform*113+19)
        var ready=waitingAt==platform && time-waitingSince>=4
        for slot in seats.indices {
            let seat=seats[slot],walker=walkers[slot]
            var origin=windows[platform][slot]
            if ready && seat.isHidden {
                origin=commuter
                ready=false
            } else {
                guard seat.isHidden != origin.isHidden, demo || rng.next()<0.8 else { continue }
            }
            walker.contents=seat.isHidden ? origin.contents:seat.contents
            if seat.isHidden { seat.contents=walker.contents }
            else { origin.contents=walker.contents }
            transfers.append(Transfer(origin:origin,seat:seat,walker:walker,boarding:seat.isHidden,slot:slot))
        }
    }

    func step(_ now:TrainRun.State,elapsed:Double,plan:TrainRun,rail:RailRoute,closed:some Collection<Int>) {
        guard hasCoach else { return }
        guard now.atStation,let index=plan.stopsAt.firstIndex(of:now.travel) else {
            if current != nil {
                stopStory()
                for v in transfers {
                    v.walker.isHidden=true
                    v.origin.isHidden=v.boarding
                    boarded(v)
                    v.seat.isHidden = !v.boarding
                }
                transfers.removeAll(keepingCapacity:true)
                current=nil
            }
            return
        }
        let platform=plan.direction>0 ? index:plan.stopsAt.count-1-index
        if current==nil {
            guard !closed.contains(platform) else { return }
            arrive(platform)
            story=PlatformStory(seed:seed+platform*113,dwell:plan.departure-plan.arrival,
                                boarding:transfers.first { $0.boarding }?.walker,
                                arriving:transfers.first { !$0.boarding }?.walker,forced:storyAt==platform)
            storyAt=nil
        }
        let fraction=(elapsed-plan.arrivalTime(at:index))/(plan.departure-plan.arrival)
        for (slot,person) in windows[platform].enumerated() where !person.isHidden {
            let impatient=max(0,fraction-0.52-Double(slot)*0.12)
            let z=plan.scale*0.62
            person.setAffineTransform(CGAffineTransform(scaleX:z,y:z).rotated(by:0.07*sin(elapsed*12+Double(slot))*impatient))
        }
        for v in transfers {
            let progress:Double
            if story != nil {
                let meeting=0.5
                progress=meeting*min(1,fraction/0.24)+(1-meeting)*max(0,(fraction-0.76)/0.24)
            } else {
                progress=max(0,min(1,(fraction-0.2*Double(v.slot))/0.78))
            }
            let t=v.boarding ? progress:1-progress
            v.origin.isHidden=t>0
            v.seat.isHidden=t<1
            if t>=1 { boarded(v) }
            v.walker.isHidden=t<=0 || t>=1
            guard !v.walker.isHidden else { continue }
            let z=plan.scale
            let fromPlatform=v.origin===commuter
            let start=rail.distance(at:fromPlatform ? v.origin.position.x:rail.platforms[platform])
            let door=plan.distance(1,at:now)-plan.direction*28*z
            let walk=max(0,min(1,(t-0.18)/0.64))
            let point=rail.sample(start+(door-start)*walk).point
            var foot=CGPoint(x:point.x,y:point.y+(3+abs(sin(8*Double.pi*walk))*2)*z)
            var size=z
            if t<0.18 || t>0.82 {
                let endpoint=t<0.18 ? v.origin:v.seat
                let inside=endpoint.convert(CGPoint(x:9,y:0),to:v.walker.superlayer)
                let blend=max(0,1-min(t,1-t)/0.18)
                foot.x+=(inside.x-foot.x)*blend
                foot.y+=(inside.y-foot.y)*blend
                if !fromPlatform || t>0.82 { size*=1-blend*(t<0.18 ? 0.38:0.63) }
            }
            if story != nil {
                let side:Double=v.slot==0 ? -1:1
                foot.x+=side*12*z*min(1,walk*3,(1-walk)*3)
            }
            v.walker.position=foot
            var facing=v.boarding ? -plan.direction:plan.direction
            if story != nil && (0.24...0.76).contains(fraction) { facing=v.slot==0 ? 1:-1 }
            v.walker.setAffineTransform(CGAffineTransform(scaleX:facing*size,y:size).rotated(by:0.09*sin(8*Double.pi*walk)))
        }
        story?.update(fraction,scale:plan.scale)
    }

    private static let people=[0,1].map { i in
        Ink.bitmap(18,30,scale:3) { p in
            let coat=p.rgb(i==0 ? 0x2370A7:0x9A304A),hat=p.rgb(i==0 ? 0xDC3640:0x12815B)
            let dark=p.rgb(0x192033),cream=p.rgb(0xFFF7D5)
            for x:CGFloat in [4,10] { p.rect(x,0,5,9,dark,1.5) }
            p.rect(2,5,14,12,coat,3)
            p.dot(9,19,6,p.rgb(i==0 ? 0xFFBC7F:0xB96B47))
            p.dot(12,19,0.9,dark)
            p.ellipse(9,23,6,4,hat)
            p.rect(2,21,14,2,cream,1)
            p.dot(8,28,2,cream)
            p.line([(3,15),(14,14),(14,10)],p.rgb(0xFFCC39),2.4)
            p.rect(0,3,6,6,p.rgb(0x713A1B),1)
            p.rect(2,3,1,6,cream)
        }
    }
}
