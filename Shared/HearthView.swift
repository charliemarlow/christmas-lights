import AppKit
import QuartzCore

final class HearthView: NSView {
    private let house = CALayer(), stone = CALayer(), flame = CALayer(), spill = CALayer()
    private let iron = CALayer(), decor = CALayer(), wreath = CALayer()
    private(set) var fire: FireBox?
    private var scene = Look()
    private var stamp = ""
    private var bulbs = [CALayer]()
    private var previous: CGPoint?
    private var elapsed: Double = 0
    private(set) var fireplace = CGRect.zero
    private(set) var poking = false
    private(set) var fireLight: CGFloat = 0
    private var scale: CGFloat = 1
    var opening: CGRect {
        let area = HearthArt.opening
        return CGRect(x:fireplace.minX+scale*area.minX, y:fireplace.minY+scale*area.minY,
                      width:area.width*scale, height:area.height*scale)
    }
    override init(frame: NSRect) {
        super.init(frame:frame)
        wantsLayer = true
        isHidden = true
        layer?.masksToBounds = true
        house.anchorPoint = .zero
        house.bounds = CGRect(x:0,y:0,width:HearthArt.width,height:HearthArt.height)
        layer?.addSublayer(house)
        for part in [stone,flame,spill,decor,wreath,iron] {
            part.frame = house.bounds
            house.addSublayer(part)
        }
        flame.frame = HearthArt.opening
        iron.isHidden = true
        iron.frame = CGRect(x:0,y:0,width:89,height:75)
        spill.frame = CGRect(x:-16,y:-32,width:298,height:210)
    }
    required init?(coder:NSCoder) { fatalError("not used") }
    override func hitTest(_ point:NSPoint) -> NSView? { nil }
    override func layout() {
        super.layout()
        if !isHidden { place() }
    }
    private func place() {
        let pad = min(scene.number("hearthInset"),max(0,(bounds.width-150)/2),max(0,(bounds.height-120)/2))
        let w = min(bounds.width-2*pad, (bounds.height-pad-4)*HearthArt.width/HearthArt.height,scene.number("hearthWidth"))
        scale = max(0.1,w/HearthArt.width)
        let x = scene.string("hearthSide") == "Left" ? pad : bounds.width-pad-w
        fireplace = CGRect(x:x,y:pad,width:scale*HearthArt.width,height:scale*HearthArt.height)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        house.position = fireplace.origin
        house.setAffineTransform(CGAffineTransform(scaleX:scale,y:scale))
        CATransaction.commit()
    }

    func apply(_ look: Look) {
        scene = look
        isHidden = !look.flag("hearth")
        guard !isHidden else {
            previous = nil; poking = false; fire = nil
            return
        }
        place()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        let keys = ["hearthStone","hearthStockings","hearthLights","hearthGarland","lightsTheme","bulbPalette"]
        let nextStamp = keys.map { jsonString(look.values[$0]!) }.joined(separator:"/")
        if nextStamp != stamp {
            stamp = nextStamp
            stone.contents = HearthArt.masonry(look)
            decor.contents = HearthArt.details(look)
            iron.contents = HearthArt.poker()
            spill.contents = Ink.bitmap(298,210) { p in
                p.glow(149,79,118,p.rgb(0xFF7538,0.57))
                p.glow(149,82,77,p.rgb(0xFFD160,0.29))
            }
            bulbs.forEach { $0.removeFromSuperlayer() }
            bulbs = []
            if look.flag("hearthLights") {
                let images = look.palette.map(HearthArt.fairy)
                for (i,q) in HearthArt.sockets.enumerated() {
                    let b = CALayer()
                    b.bounds = CGRect(x:0,y:0,width:29,height:29)
                    b.position = q
                    b.contents = images[i%images.count]
                    wreath.addSublayer(b)
                    bulbs.append(b)
                }
            }
        }
        if fire == nil { reset() }
        fire?.configure(look)
        if !look.flag("poker") { iron.isHidden = true; previous = nil; poking = false }
    }

    func reset() {
        elapsed = 0
        previous = nil
        poking = false
        iron.isHidden = true
        fire = nil
        guard !isHidden else { return }
        let simulation = FireBox(scene)
        for _ in 0..<8 { simulation.advance(0.1) }
        fire = simulation
        step(0,pointer:nil)
    }

    func stoke() {
        guard !isHidden else { return }
        fire?.stoke()
    }
    func containsFire(_ point:CGPoint?) -> Bool {
        guard let point, !isHidden, scene.flag("poker") else { return false }
        return opening.insetBy(dx:-5,dy:-4).contains(point)
    }

    func step(_ dt:Double, pointer:CGPoint?) {
        guard let fire, !isHidden else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        elapsed += dt
        #if !SAVER
        poking = containsFire(pointer)
        iron.isHidden = !poking
        if poking, let pt = pointer {
            let whereX = (pt.x-fireplace.minX)/scale, whereY = (pt.y-fireplace.minY)/scale
            let other = scene.string("hearthSide") == "Right"
            iron.setAffineTransform(CGAffineTransform(scaleX:other ? -1 : 1,y:1))
            iron.position = CGPoint(x:whereX+(other ? -41.5 : 41.5),y:whereY+34.5)
            let movement = previous.map { hypot(pt.x-$0.x,pt.y-$0.y)/scale } ?? 15
            if movement > 0.35 { fire.stoke(at:(pt.x-opening.minX)/opening.width,amount:Float(min(0.42,movement/52))) }
            previous = pt
        } else { previous = nil }
        #endif
        if fire.advance(dt) || dt == 0 {
            flame.contents = fire.image()
            fireLight = CGFloat(fire.luminance)
            spill.opacity = Float(min(1,scene.number("fireGlow")*(0.08+fireLight*1.44)))
            let phase = elapsed * scene.number("twinkleSpeed")
            let lit = scene.flag("steady")
            let strength = scene.number("twinkleIntensity")
            for (i,bulb) in bulbs.enumerated() {
                let heat = lit ? 1.0 : Lights.heat(time:phase,bulb:i,side:0)
                let intensity = 1.0 - strength*(1.0-Double(heat))
                bulb.opacity = Float(min(1,max(0,scene.number("bulbBrightness")*intensity)))
            }
        }
    }
}
