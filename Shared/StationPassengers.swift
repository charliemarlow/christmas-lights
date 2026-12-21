import AppKit

// Window occupants belong to the station. Only seats and tickets change with each train.
final class StationPassengers {
    private struct Transfer {
        let window,seat,walker:CALayer
        let boarding:Bool
        let slot:Int
    }
    private var windows=[[CALayer]]()
    private var seats=[CALayer]()
    private var walkers=[CALayer]()
    private var transfers=[Transfer]()
    private var queue=[CALayer]()
    private var time=0.0
    private var current:Int?
    private var story:PlatformStory?
    private var seed=0
    private var demo=false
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
        queue.removeAll()
        for (i,depot) in depots.enumerated() {
            let person=sprite(i%2,"Commuter")
            person.zPosition=6
            let wrist=CALayer()
            wrist.bounds=CGRect(x:0,y:0,width:13,height:6)
            wrist.anchorPoint=CGPoint(x:0,y:0.5)
            wrist.position=CGPoint(x:9,y:12)
            wrist.contents=Self.watch
            person.addSublayer(wrist)
            depot.superlayer?.addSublayer(person)
            queue.append(person)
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

    func updateQueue(_ dt:Double,depots:[CALayer],rail:RailRoute,rush:Bool,blocked:Double,closed:some Collection<Int>) {
        time+=dt
        for (i,person) in queue.enumerated() where depots.indices.contains(i) {
            let t=(time+Double(i)*14).truncatingRemainder(dividingBy:42)
            let waiting=blocked>0.3
            person.isHidden=closed.contains(i) || (!waiting && (!rush || t>29))
            guard !person.isHidden else { continue }
            let walk=waiting ? 1:min(1,t/4,(29-t)/4)
            let x=depots[i].position.x-(30+95*(1-walk))*rail.scale
            let f=sin(time*(waiting ? 8:3))
            person.position=CGPoint(x:x,y:rail.point(x).y+3+(walk<1 ? abs(f)*3:0))
            person.opacity=Float(min(1,walk*5))
            person.setAffineTransform(CGAffineTransform(scaleX:rail.scale,y:rail.scale).rotated(by:f*0.09))
            person.sublayers?.first?.setAffineTransform(CGAffineTransform(rotationAngle:f*0.85))
        }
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

    func evacuate(_ seat:CALayer) {
        guard let index=transfers.firstIndex(where:{ $0.seat===seat }) else { return }
        let transfer=transfers.remove(at:index)
        transfer.walker.isHidden=true
        transfer.window.isHidden=true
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
            v.window.isHidden = !v.boarding
        }
        for layer in seats+walkers { layer.removeFromSuperlayer() }
        seats.removeAll()
        walkers.removeAll()
        transfers.removeAll()
        current=nil
    }

    func load(scene:CALayer,depots:[CALayer],coach:CALayer?,plan:TrainRun,seed:Int,demo:Bool,rebuilding:Bool) {
        if !rebuilding { endTrip() }
        guard let coach else { return }
        if seats.isEmpty {
            self.seed=seed
            self.demo=demo
            var rng=WinterRandom(seed)
            for slot in 0..<2 {
                let seat=sprite(slot,"Coach passenger")
                seat.position=CGPoint(x:26+Double(slot)*34,y:24)
                seat.setAffineTransform(CGAffineTransform(scaleX:0.37,y:0.37))
                if demo && !depots.isEmpty {
                    let first=plan.direction>0 ? 0:depots.count-1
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
        for slot in seats.indices {
            let seat=seats[slot],window=windows[platform][slot]
            guard seat.isHidden != window.isHidden, demo || rng.next()<0.8 else { continue }
            transfers.append(Transfer(window:window,seat:seat,walker:walkers[slot],boarding:seat.isHidden,slot:slot))
        }
    }

    func step(_ now:TrainRun.State,elapsed:Double,plan:TrainRun,rail:RailRoute,closed:some Collection<Int>) {
        guard hasCoach else { return }
        guard now.atStation,let index=plan.stopsAt.firstIndex(of:now.travel) else {
            if current != nil {
                stopStory()
                for v in transfers {
                    v.walker.isHidden=true
                    v.window.isHidden=v.boarding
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
                                arriving:transfers.first { !$0.boarding }?.walker)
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
            v.window.isHidden=t>0
            v.seat.isHidden=t<1
            v.walker.isHidden=t<=0 || t>=1
            guard !v.walker.isHidden else { continue }
            let z=plan.scale
            let start=rail.distance(at:rail.platforms[platform])
            let door=plan.distance(1,at:now)-plan.direction*28*z
            let walk=max(0,min(1,(t-0.18)/0.64))
            let point=rail.sample(start+(door-start)*walk).point
            var foot=CGPoint(x:point.x,y:point.y+(3+abs(sin(8*Double.pi*walk))*2)*z)
            var size=z
            if t<0.18 || t>0.82 {
                let endpoint=t<0.18 ? v.window:v.seat
                let inside=endpoint.convert(CGPoint(x:9,y:0),to:v.walker.superlayer)
                let blend=max(0,1-min(t,1-t)/0.18)
                foot.x+=(inside.x-foot.x)*blend
                foot.y+=(inside.y-foot.y)*blend
                size*=1-blend*(t<0.18 ? 0.38:0.63)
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
