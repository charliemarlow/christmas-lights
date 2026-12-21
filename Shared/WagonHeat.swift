import AppKit

// All positions are in the spanning railway's coordinates until a rider jumps.
final class WagonHeat {
    private final class Target {
        let layer:CALayer
        let cargo:FestiveCargo?
        var heat=0.0
        init(_ layer:CALayer,_ cargo:FestiveCargo?) {
            self.layer=layer
            self.cargo=cargo
        }
    }
    private struct Escape {
        let actor,flames,source:CALayer
        let flying,rider:Bool
        let side:CGFloat
        var age=0.0
        var launch:CGPoint?
    }
    private var targets=[Target]()
    private var escapes=[Escape]()
    private var burning=[(target:Target,fire:Burn,age:Double)]()

    func register(_ layer:CALayer,cargo:FestiveCargo?=nil) {
        targets.append(Target(layer,cargo))
    }

    func clear() {
        for escape in escapes { escape.actor.removeFromSuperlayer() }
        for load in burning { load.fire.remove() }
        burning.removeAll()
        escapes.removeAll()
        targets.removeAll()
    }

    func apply(_ jet:FlameJet,dt:Double,in scene:CALayer,screen:CGRect,passengers:StationPassengers) {
        for target in targets {
            let item=target.layer
            guard !item.isHidden,let car=item.superlayer,!car.isHidden,target.heat<1 else { continue }
            let center=item.convert(CGPoint(x:item.bounds.midX,y:item.bounds.midY),to:scene)
            guard screen.contains(center),jet.contains(center) else { continue }
            let rate=target.cargo == .gingerbread ? 0.65:1.45
            target.heat=min(1,target.heat+dt*rate)
            let heat=target.heat
            switch target.cargo {
            case .candy,.ornament,.snowman:
                let height=1-0.89*heat
                item.position.y=22.5+22.5*height
                item.setAffineTransform(CGAffineTransform(a:1+0.17*heat,b:0,c:0.28*heat,d:height,tx:0,ty:0))
            case .gingerbread:
                item.contents=FestiveCargo.gingerbread.toasted(Int(heat*6))
                if heat>=1 { crumble(item) }
            case .fir: continue
            case .gifts:
                if heat>=0.18 {
                    target.heat=1
                    burning.append((target,Burn(on:item),0))
                }
            case .deer,.santa,.elf,nil:
                guard target.cargo == .deer || heat>=0.12 else { continue }
                if target.cargo==nil { passengers.evacuate(item) }
                item.isHidden=true
                target.heat=0
                let actor=CALayer(),flames=CALayer()
                actor.name="Escaping rider"
                actor.contents=item.contents
                actor.bounds=item.bounds
                actor.anchorPoint=CGPoint(x:0.5,y:0)
                actor.zPosition=10
                actor.position=item.convert(CGPoint(x:item.bounds.midX,y:0),to:scene)
                actor.setAffineTransform(CGAffineTransform(scaleX:car.affineTransform().a,y:car.affineTransform().d)
                    .scaledBy(x:item.affineTransform().a,y:item.affineTransform().d))
                scene.addSublayer(actor)
                let flying=target.cargo == .deer
                if !flying {
                    flames.contents=Burn.fire
                    flames.bounds=CGRect(x:0,y:0,width:27,height:35)
                    flames.position=CGPoint(x:item.bounds.midX,y:item.bounds.height*0.72)
                    actor.addSublayer(flames)
                }
                escapes.append(Escape(actor:actor,flames:flames,source:item,flying:flying,rider:target.cargo==nil,side:item.position.x<43 ? -1:1))
            }
        }
    }

    func step(_ dt:Double,rail:RailRoute,direction:CGFloat,snow:SnowField?,offset:CGFloat) {
        for i in burning.indices.reversed() {
            burning[i].age+=dt
            let load=burning[i]
            let fraction=load.age/Burn.duration
            if fraction>=1 {
                load.fire.remove()
                crumble(load.target.layer)
                burning.remove(at:i)
            } else {
                load.fire.update(fraction)
                load.target.layer.contents=load.target.cargo?.toasted(Int(fraction*5))
            }
        }
        guard !escapes.isEmpty else { return }
        let z=rail.scale
        for i in escapes.indices.reversed() {
            var e=escapes[i]
            e.age+=dt
            let t=e.age,actor=e.actor
            let run=e.rider ? 0.85:0.24
            let u=max(0,(t-run)/0.72)
            if u>=1.55 {
                actor.removeFromSuperlayer()
                escapes.remove(at:i)
                continue
            }
            let side=e.side*direction
            var scale:CGFloat=1,angle:CGFloat=0
            if let start=e.launch {
                if e.flying {
                    actor.position=CGPoint(x:start.x+side*180*z*u,y:start.y+z*(75*u+110*u*u+8*sin(14*u)))
                    angle=side*0.42
                    actor.opacity=Float(min(1,(1.55-u)*3))
                } else {
                    let f=min(1,u),x=start.x+side*z*68*f
                    let surface=(snow?.surface(x+offset) ?? 0)-2
                    let ground=max(rail.point(x).y+2,surface)
                    actor.position=CGPoint(x:x,y:start.y+(ground-start.y)*f+z*240*f*(1-f))
                    angle=side*f*Double.pi*2
                    if u>=1 {
                        e.flames.contents=Self.splash
                        e.flames.position=CGPoint(x:actor.bounds.midX,y:8)
                        actor.opacity=Float(min(1,(1.55-u)*3))
                        scale=1-0.65*(u-1)
                    }
                }
            } else if let car=e.source.superlayer {
                var pos=e.source.position
                if e.rider {
                    pos.x+=e.side*(12*sin(13*t)-10)
                    scale=0.38+0.62*min(1,t/run)
                } else { pos.y-=22 }
                pos.y+=abs(sin(t*19))*6
                actor.position=car.convert(pos,to:actor.superlayer)
                angle=0.18*sin(t*22)
                if t>=run { e.launch=actor.position }
            }
            e.flames.setAffineTransform(CGAffineTransform(scaleX:1+0.2*sin(t*37),y:1+0.23*cos(t*29)))
            actor.setAffineTransform(CGAffineTransform(scaleX:side*z*scale,y:z*scale).rotated(by:angle))
            escapes[i]=e
        }
    }

    private func crumble(_ item:CALayer) {
        let collapse=CAKeyframeAnimation(keyPath:"contents")
        collapse.values=Self.ashes
        collapse.duration=0.55
        collapse.calculationMode = .discrete
        item.contents=Self.ashes.last
        item.add(collapse,forKey:"crumble")
    }

    private static let ashes=(0...10).map { frame in
        Ink.bitmap(36,46,scale:3) { p in
            let t=Double(frame)/10
            var rng=WinterRandom(628)
            p.ellipse(18,3,16,3,p.rgb(0x322F36,t))
            for i in 0..<62 {
                let x=rng.range(4,32),y=rng.range(5,40)
                let h=rng.range(2,7)
                let shade:UInt32=[0x1B151A,0x463C3C,0x746B6A,0xA49D91][i%4]
                p.dot(x+sin(Double(i))*t*2,max(h,y-52*t*t),rng.range(0.8,2.5),p.rgb(shade))
            }
        }
    }

    private static let splash=Ink.bitmap(27,35) { p in
        for x:CGFloat in [3,9,14,19,24] {
            p.dot(x,13,6,p.rgb(0xD6F4FF))
            p.dot(x,20+6*sin(x),2,p.rgb(0xFFFFFF))
        }
    }
}
