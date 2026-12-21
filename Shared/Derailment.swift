import AppKit

// The same starting positions and impulses on each panel keep debris continuous at a seam.
final class Derailment {
    private struct Flight {
        let layer:CALayer
        let start:CGPoint
        let vx,vy,spin,delay,scale:Double
    }
    private let cloud=CALayer()
    private var flights=[Flight]()
    private(set) var age=0.0
    private let direction:Double
    init(in scene:CALayer,at impact:CGPoint,bodies:[CALayer],direction:Double,scale:Double) {
        self.direction=direction
        cloud.zPosition=12
        cloud.position=impact
        scene.addSublayer(cloud)
        var rng=WinterRandom(726)
        let fuseInterval=0.115
        for (i,body) in bodies.enumerated() {
            let delay=Double(i)*fuseInterval
            let sign=i%2==0 ? 1.0:-1.0
            flights.append(Flight(layer:body,start:body.position,vx:direction*rng.range(50,175),
                                  vy:rng.range(390,640),spin:sign*rng.range(3,6),delay:delay,scale:scale))
            for load in body.sublayers ?? [] where load.name=="Freight" {
                let start=body.convert(load.position,to:scene)
                scene.addSublayer(load)
                load.position=start
                load.zPosition=14
                flights.append(Flight(layer:load,start:start,vx:rng.range(-280,340),vy:rng.range(495,790),
                                      spin:rng.range(-10,10),delay:delay,scale:scale))
            }
        }
        for (i,body) in bodies.enumerated() {
            let origin=CGPoint(x:body.position.x-impact.x,y:body.position.y-bodies[0].position.y)
            let delay=Double(i)*fuseInterval
            let size=i==0 ? 790.0:330.0
            let burst=CALayer()
            burst.contents=Self.flash
            burst.bounds=CGRect(x:0,y:0,width:size,height:size)
            burst.position=origin
            burst.opacity=0
            cloud.addSublayer(burst)
            animate(burst,"transform.scale",[0.05,1,1.12,1.2],delay,0.45)
            animate(burst,"opacity",[1,1,0.7,0],delay,0.45)
            if i>0 {
                for _ in 0..<5 {
                    let end=CGPoint(x:origin.x+rng.range(-90,90),y:origin.y+rng.range(90,225))
                    flame(from:origin,to:end,size:160,start:delay+rng.range(0,0.2))
                }
            }
        }
        for i in 0..<185 {
            let a=rng.range(-0.18,Double.pi+0.18)
            let speed=rng.range(165,875)
            let delay=rng.range(0,0.24)
            if (14..<44).contains(i) {
                let reach=rng.range(90,275)
                let end=CGPoint(x:cos(a)*reach,y:sin(a)*reach+115)
                flame(from:.zero,to:end,size:rng.range(180,295),start:delay)
                continue
            }
            let particle=CALayer()
            cloud.addSublayer(particle)
            if i<14 {
                particle.contents=Self.smoke
                let size=210.0
                particle.bounds=CGRect(x:0,y:0,width:size,height:size)
                let reach=rng.range(42,152)
                let end=CGPoint(x:cos(a)*reach,y:sin(a)*reach+315)
                let start=delay+0.65
                let lifetime=3.8
                animate(particle,"position",[CGPoint.zero,end],start,lifetime)
                animate(particle,"transform.scale",[0.06,1.15,1.7],start,lifetime)
                animate(particle,"opacity",[0,1,0.87,0],start,lifetime)
            } else {
                particle.backgroundColor=Ink.rgb(i%3==0 ? 0xFF6D20:0xFFE887)
                particle.bounds=CGRect(x:0,y:0,width:rng.range(5,21),height:2.6)
                particle.cornerRadius=1.3
                particle.setAffineTransform(CGAffineTransform(rotationAngle:a))
                let path=(0...16).map { j -> CGPoint in
                    let t=Double(j)/12
                    return CGPoint(x:t*cos(a)*speed,y:t*sin(a)*speed-365*t*t)
                }
                animate(particle,"position",path,delay,4.0/3)
                animate(particle,"opacity",[1,1,0],delay,4.0/3)
            }
            particle.opacity=0
        }
    }
    private static let flash=Ink.bitmap(360,360) { p in
        for (radius,color) in [(178.0,0xFF4200 as UInt32),(148.0,0xFFCE22),(112.0,0xFFFFDF)] {
            var rays=[Ink.Point]()
            for i in 0..<48 {
                let angle=Double(i)*Double.pi/24
                let r=radius*(i%2==1 ? 0.32 : (i%4==0 ? 1:0.7))
                rays.append((180+cos(angle)*r,180+sin(angle)*r))
            }
            p.poly(rays,p.rgb(color))
        }
    }
    private static let fire=Ink.bitmap(120,120) { p in
        p.glow(60,60,60,p.rgb(0xFF3300))
        p.dot(60,60,39,p.rgb(0xEC2800,0.84))
        p.dot(60,57,34,p.rgb(0xFF7100))
        p.dot(60,52,27,p.rgb(0xFFCA19))
        p.glow(60,48,25,p.rgb(0xFFFFED))
    }
    private static let smoke=Ink.bitmap(100,100) { p in
        p.glow(50,50,50,p.rgb(0x362633,0.86));p.glow(50,61,38,p.rgb(0x917979,0.63))
    }
    private func flame(from origin:CGPoint,to end:CGPoint,size:Double,start:Double) {
        let puff=CALayer()
        puff.contents=Self.fire
        puff.bounds=CGRect(x:0,y:0,width:size,height:size)
        puff.opacity=0
        cloud.addSublayer(puff)
        let mid=CGPoint(x:origin.x+0.85*(end.x-origin.x),y:origin.y+0.55*(end.y-origin.y))
        animate(puff,"position",[origin,mid,end],start,1.85)
        animate(puff,"transform.scale",[0.08,1,1.14,0.9,0.25],start,1.85)
        animate(puff,"opacity",[0,1,1,0.88,0],start,1.85)
    }
    private func animate(_ target:CALayer,_ key:String,_ values:[Any],_ delay:Double,_ duration:Double) {
        let animation=CAKeyframeAnimation(keyPath:key)
        animation.values=values
        animation.beginTime=CACurrentMediaTime()+delay
        animation.duration=duration
        target.add(animation,forKey:key)
    }
    // Keep the route and vehicles mounted. Only the ejected cargo and effects are temporary.
    func clear() {
        cloud.removeFromSuperlayer()
        for flight in flights {
            if flight.layer.name=="Freight" { flight.layer.removeFromSuperlayer() }
            else { flight.layer.opacity=1 }
        }
    }
    func step(_ dt:Double) {
        age+=dt
        for f in flights {
            let t=max(0,age-f.delay)
            let fall=(f.vy+sqrt(f.vy*f.vy+2*550*max(0,f.start.y-12)))/550
            let travel=min(t,fall)
            let bounce=max(0,t-fall)
            let y=f.start.y+travel*(f.vy-275*travel)+max(0,bounce*(76-275*bounce))
            f.layer.position=CGPoint(x:f.start.x+f.vx*travel,y:y)
            let rotation=f.spin*travel
            f.layer.setAffineTransform(CGAffineTransform(rotationAngle:rotation).scaledBy(x:direction*f.scale,y:f.scale))
            f.layer.opacity=Float(max(0,min(1,(4.8-t)/1.5)))
        }
    }
}
