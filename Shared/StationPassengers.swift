import AppKit

// Each ticket follows one rider through the station window, platform and coach.
final class StationPassengers {
    private struct Visit {
        let window:CALayer
        let seat:CALayer
        let walker:CALayer
        let boarding:Bool
        let slot:Int
    }
    private var visits=[[Visit]]()
    private var layers=[CALayer]()
    private var current:Int?

    init(scene:CALayer,depots:[CALayer],coach:CALayer?,plan:TrainRun,seed:Int,demo:Bool) {
        visits=Array(repeating:[],count:depots.count)
        var rng=WinterRandom(seed)
        for slot in 0..<2 {
            var aboard=coach != nil && (demo ? slot==1:rng.next()<0.35)
            let art=Self.people[slot]
            let seat=coach.map { sprite(art,on:$0,name:"Coach passenger",x:26+Double(slot)*34,y:24,scale:0.37) }
            seat?.isHidden = !aboard
            for i in depots.indices {
                let platform=plan.direction>0 ? i:depots.count-1-i
                if !demo && rng.next()>(slot==0 ? 0.65:0.38) { continue }
                let depot=depots[platform]
                let z=plan.scale
                let window=sprite(art,on:depot,name:"Waiting passenger",x:(39+54*Double(slot))*z,y:40*z,scale:0.62*z)
                window.isHidden=aboard
                guard let seat,plan.stops else { continue }
                let walker=sprite(art,on:scene,name:"Boarding passenger",x:0,y:0,scale:z)
                walker.zPosition=7
                walker.isHidden=true
                visits[platform].append(Visit(window:window,seat:seat,walker:walker,boarding:!aboard,slot:slot))
                aboard.toggle()
            }
        }
    }

    private func sprite(_ art:CGImage,on parent:CALayer,name:String,x:Double,y:Double,scale:Double)->CALayer {
        let layer=CALayer()
        layer.name=name
        layer.contents=art
        layer.anchorPoint=CGPoint(x:0.5,y:0)
        layer.bounds=CGRect(x:0,y:0,width:18*scale,height:30*scale)
        layer.position=CGPoint(x:x,y:y)
        parent.addSublayer(layer)
        layers.append(layer)
        return layer
    }
    func clear() { for layer in layers { layer.removeFromSuperlayer() } }

    func step(_ now:TrainRun.State,elapsed:Double,plan:TrainRun,rail:RailRoute,closed:some Collection<Int>) {
        guard now.atStation,let index=plan.stopsAt.firstIndex(of:now.travel) else {
            if let current {
                for v in visits[current] {
                    v.walker.isHidden=true
                    v.window.isHidden=v.boarding
                    v.seat.isHidden = !v.boarding
                }
                self.current=nil
            }
            return
        }
        let platform=plan.direction>0 ? index:plan.stopsAt.count-1-index
        guard visits.indices.contains(platform) else { return }
        if closed.contains(platform) {
            for v in visits[platform] { v.walker.isHidden=true;v.window.isHidden=true }
            current=nil
            return
        }
        if current != platform {
            // A bypassed stop may have left a seat empty or still occupied.
            visits[platform].removeAll { $0.seat.isHidden != $0.boarding }
        }
        current=platform
        let dwell=plan.departure-plan.arrival
        let arrival=plan.arrivalTime(at:index)
        let fraction=(elapsed-arrival)/dwell
        for v in visits[platform] {
            let progress=max(0,min(1,(fraction-0.2*Double(v.slot))/0.78))
            let t=v.boarding ? progress:1-progress
            v.window.isHidden=t>0.04
            v.seat.isHidden=t<0.96
            v.walker.isHidden = !v.window.isHidden || !v.seat.isHidden
            let z=plan.scale
            let start=rail.distance(at:rail.platforms[platform])
            let door=plan.distance(1,at:now)-plan.direction*28*z
            let point=rail.sample(start+(door-start)*t).point
            let lift=abs(sin(8*Double.pi*t))*2+max(0,t-0.8)*65
            v.walker.position=CGPoint(x:point.x,y:point.y+(3+lift)*z)
            let facing=v.boarding ? -plan.direction:plan.direction
            v.walker.setAffineTransform(CGAffineTransform(scaleX:facing,y:1).rotated(by:0.09*sin(8*Double.pi*t)))
        }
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
