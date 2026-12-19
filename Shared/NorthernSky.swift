import AppKit
import QuartzCore

/// One transparent layer behind the trees. The background gradient is a
/// separate view and is never mounted on the live desktop.
final class NorthernSky:NSView {
    private struct Meteor {
        let layer:CALayer
        let t0,length,x,y,direction,slope:Double
    }
    private(set) var painter=AuroraPainter()
    // A live display can have one calculation in flight. Only its next
    // display tick publishes a completed image. A reset invalidates old jobs.
    private let worker=DispatchQueue(label:"local.christmas.aurora",qos:.userInitiated)
    private(set) var busy=false
    private var generation:UInt64=0
    private var ready:CGImage?
    private var background:Bool {
        #if SAVER
        return true
        #else
        return desktop
        #endif
    }
    let curtain=CALayer()
    let moon=CALayer()
    let shower=CALayer()
    private let desktop:Bool
    private var look=Look()
    private var signature=""
    private var seen=CGSize.zero
    private var clock=0.0
    private var lastLight = -1.0
    private var nextStar=1.4
    private var gain:CGFloat=1
    private var fade:CGFloat=1
    private var image:CGImage?
    private var stars=[Meteor]()
    private var rng=WinterRandom(0)
    private(set) var launched=0
    private(set) var enabled=false
    private static let ids=Catalog.items.filter{ $0.group=="Northern lights" }.map(\.key)
    var visibleStars:Int { stars.count }

    init(frame:NSRect,desktop:Bool) {
        self.desktop=desktop
        super.init(frame:frame)
        wantsLayer=true
        layer?.masksToBounds=true
        curtain.name="Aurora curtains"
        moon.name="Winter moon"
        shower.name="Meteor shower"
        curtain.magnificationFilter = .linear
        for item in [curtain,moon,shower] { layer?.addSublayer(item) }
        isHidden=true
    }
    required init?(coder:NSCoder) { fatalError("not used") }
    override func hitTest(_ point:NSPoint)->NSView? { nil }
    func fade(to value:CGFloat) {
        fade=value
        alphaValue=gain*value
    }
    func apply(_ current:Look) {
        let keys=Self.ids.map{ current.values[$0]! }
        let digest=jsonString(keys)
        if digest==signature { return }
        signature=digest
        look=current
        gain=desktop ? look.number("skyOverlay"):1.0
        enabled=gain>0 && (look.flag("moon") || (look.flag("aurora") && look.number("auroraGlow")>0) || look.int("meteorRate")>0)
        isHidden = !enabled
        alphaValue=fade*gain
        CATransaction.begin(); CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        curtain.isHidden = !enabled || !look.flag("aurora") || look.number("auroraGlow")==0
        painter=AuroraPainter()
        curtain.contents=nil
        if !curtain.isHidden { painter.configure(look) }
        moon.isHidden = !enabled || !look.flag("moon")
        if moon.isHidden { moon.contents=nil }
        else {
            let tint=look.color("moonColor",NSColor.holiday("#FFF1BC")!).cgColor
            moon.contents=NightSkyArt.moon(look.number("moonPhase"),tint:tint)
        }
        image=nil
        reset()
    }
    func reset() {
        clock=0
        invalidateFrames()
        nextStar=1.4
        rng=WinterRandom(look.int("auroraSeed")+726)
        launched=0
        for star in stars { star.layer.removeFromSuperlayer() }
        stars.removeAll()
        seen = .zero
    }
    private func layoutSky() {
        seen=bounds.size
        curtain.frame=bounds
        shower.frame=bounds
        let r=min(look.number("moonRadius"),0.22*min(bounds.width,bounds.height))
        let side=r*240/35.5
        moon.bounds=CGRect(x:0,y:0,width:side,height:side)
        moon.position=CGPoint(x:look.number("moonX")*bounds.width,y:look.number("moonY")*bounds.height)
        invalidateFrames()
    }
    private func invalidateFrames() {
        generation &+= 1
        lastLight = -1
        ready=nil
    }
    private func addStar(at when:Double) {
        guard stars.count<6 else { return }
        if image==nil {
            image=NightSkyArt.meteor(look.color("meteorColor",NSColor.holiday("#FFEFB3")!).cgColor)
        }
        let dot=CALayer()
        dot.name="Shooting star"
        dot.contents=image
        dot.anchorPoint=CGPoint(x:161.0/180.0,y:0.5)
        let left=rng.next()<0.77
        let angle=rng.range(0.23,0.53)
        let length=rng.range(0.64,1.02)/look.number("meteorSpeed")
        let x=rng.range(0.57,0.96)
        let meteor=Meteor(layer:dot,t0:when,length:length,x:left ? x:1-x,y:rng.range(0.75,0.94),
                          direction:left ? -1:1,slope:angle)
        dot.setAffineTransform(CGAffineTransform(rotationAngle:left ? Double.pi+angle : -angle))
        dot.opacity=0
        shower.addSublayer(dot)
        stars.append(meteor)
        launched+=1
    }
    #if !SAVER
    func wish() {
        guard enabled,!desktop else { return }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        addStar(at:clock)
        CATransaction.commit()
    }
    #endif
    // A still image needs only the last curtain surface. Snow and meteors
    // continue through every intervening simulation step during export.
    var postponePaint=false
    func paintIfNeeded() {
        guard enabled,!curtain.isHidden else { return }
        let speed=look.number("auroraSpeed")
        let mark=speed>0 ? floor(clock*20+0.000001)/20:0
        if let frame=ready {
            curtain.contents=frame
            ready=nil
        }
        guard mark != lastLight,!busy else { return }
        lastLight=mark
        if !background {
            curtain.contents=painter.render(bounds.size,mark*speed)
            return
        }
        let brush=painter,id=generation,size=bounds.size
        busy=true
        worker.async {
            let image=autoreleasepool { brush.render(size,mark*speed) }
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.busy=false
                if id==self.generation { self.ready=image }
            }
        }
    }
    func step(_ dt:Double) {
        guard enabled,bounds.width>1,bounds.height>1 else { return }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        if seen != bounds.size { layoutSky() }
        clock+=max(0,dt)
        if !postponePaint { paintIfNeeded() }
        let rate=look.int("meteorRate")
        if rate>0 && clock>=nextStar {
            addStar(at:nextStar)
            nextStar=clock+(60/Double(rate))*rng.range(0.70,1.30)
        }
        let length=min(bounds.width*0.41,bounds.height*0.77)
        for i in stars.indices.reversed() {
            let star=stars[i]
            let f=(clock-star.t0)/star.length
            if f>=1 {
                star.layer.removeFromSuperlayer()
                stars.remove(at:i)
                continue
            }
            let arc=(0.89*f+0.11*f*f)*length
            let w=min(210,max(45,length*0.63))*(0.63+min(0.37,1.4*f))
            star.layer.bounds=CGRect(x:0,y:0,width:w,height:w*0.2)
            star.layer.position=CGPoint(x:star.x*bounds.width+star.direction*arc*cos(star.slope),
                                        y:star.y*bounds.height-arc*sin(star.slope))
            star.layer.opacity=Float(min(1,max(0,min(f*6,(1-f)*2.8))))
        }
    }
}
