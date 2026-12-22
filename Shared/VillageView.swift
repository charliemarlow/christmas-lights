import AppKit
import QuartzCore

final class VillageView: NSView {
    // The houses tuck behind the bank. Keep boots and lanterns above its lip.
    final class Street: NSView {
        override func hitTest(_ point:NSPoint) -> NSView? { nil }
    }
    let street: Street
    private let tracks = [CAShapeLayer(), CAShapeLayer(), CAShapeLayer()]
    private var prints = [(x:CGFloat, y:CGFloat, made:CGFloat)]()
    private var nextTracks:CGFloat = 0
    var stepsInSnow:Int { prints.count }
    private struct Plot {
        let cottage: CALayer, glow: CALayer
        let lantern: CALayer?
        let chimney: [CALayer]
        let x: CGFloat, scale: CGFloat, chimneyY: CGFloat
        var foundation: CGFloat
    }
    private struct Walker {
        let layer: CALayer, frames: [CGImage], pace: CGFloat
        var x: CGFloat, direction:CGFloat, step:Int
    }
    private var plots = [Plot]()
    private var walkers = [Walker]()
    private var stamp = ""
    private var scene = Look()
    private var road = CGFloat.zero...CGFloat(1)
    private var time:CGFloat = 0
    private var streetScale:CGFloat = 1
    private var configuredSize = CGSize.zero
    private var damaged=[Int:Double]()
    var liveWind:CGFloat?
    var daylight=0.0
    var houseCount: Int { plots.count }
    var foundations: [CGFloat] { plots.map(\.foundation) }
    var positions: [CGFloat] { walkers.map(\.x) }
    var smokeCount: Int { plots.reduce(0) { $0+$1.chimney.count } }

    override init(frame:NSRect) {
        street = Street(frame:frame)
        super.init(frame:frame)
        street.wantsLayer = true
        street.isHidden = true
        street.layer?.masksToBounds = true
        for (i,track) in tracks.enumerated() {
            track.fillColor = Ink.rgb(0x4C7391,0.46-Double(i)*0.12)
            street.layer?.addSublayer(track)
        }
        wantsLayer = true
        layer?.masksToBounds = true
        isHidden = true
    }
    required init?(coder:NSCoder) { fatalError("not used") }
    override func hitTest(_ point:NSPoint) -> NSView? { nil }
    func apply(_ look: Look) {
        scene = look
        isHidden = !look.flag("village")
        street.isHidden = isHidden
        guard !isHidden else { if !plots.isEmpty { reset() }; return }
        let keys = Catalog.items.filter { $0.group == "Village" }.map(\.key) + ["snowColor","lightsTheme","bulbPalette"]
        let key = keys.map { jsonString(look.values[$0]!) }.joined(separator:"/")
        if stamp != key { reset(); stamp = key }
    }
    func reset() {
        layer?.sublayers?.forEach { $0.removeFromSuperlayer() }
        plots.removeAll()
        walkers.forEach { $0.layer.removeFromSuperlayer() }
        walkers.removeAll()
        prints.removeAll()
        tracks.forEach { $0.path = nil }
        nextTracks = 0
        configuredSize = .zero
        time = 0
        damaged.removeAll()
    }
    private func sprite(_ image:CGImage,_ w:CGFloat,_ h:CGFloat,_ z:CGFloat) -> CALayer {
        let part = CALayer()
        part.bounds = CGRect(x:0,y:0,width:w,height:h)
        part.contents = image
        part.zPosition = z
        (z == 4 ? street.layer : layer)?.addSublayer(part)
        return part
    }
    private func build(surface:(CGFloat)->CGFloat) {
        reset()
        configuredSize = bounds.size
        let seed = scene.int("villageSeed")
        var rng = WinterRandom(seed)
        var colors = (scene.values["villageWalls"] as! [String]).compactMap(NSColor.holiday)
        if colors.isEmpty { colors = [.systemRed,.systemTeal,.systemBrown] }
        let light = scene.color("windowColor",.orange)
        let lamp = VillageArt.lamp(light)
        let glow = Ink.bitmap(90,60) { p in
            for x:CGFloat in [21,68] { p.glow(x,32,20,VillageArt.color(light,1,0.63)) }
        }
        let puff = Ink.bitmap(36,36) { p in
            p.glow(18,18,17,p.rgb(0xFFE9E1,0.8))
        }
        let length = min(bounds.width,max(68,bounds.width*scene.number("villageSpan")))
        let left = min(bounds.width-length,max(0,bounds.width*scene.number("villageCenter")-length/2))
        let size = min(scene.number("villageScale"),bounds.height/190,length/80)
        let count = max(1,min(scene.int("villageCount"),Int(length/(85*size))))
        let stride = length/CGFloat(count)
        streetScale = min(size*0.85,stride/113)
        road = (left+8)...(left+length-8)
        for i in 0..<count {
            let tower = scene.flag("villageChapel") && i == count/2
            let s = streetScale*(tower ? 1.11 : rng.range(0.84,1.0))
            let x = left + (CGFloat(i)+rng.range(0.46,0.54))*stride
            let id = seed+i*31
            let paint = tower ? NSColor.holiday("#A56A47")! : colors[(seed+i)%colors.count]
            let drawing = VillageArt.cottage(scene,paint:paint,tower:tower,seed:id)
            let house = sprite(drawing,s*108,s*132,2)
            let gleam = sprite(glow,s*90,s*60,3)
            let lantern = scene.flag("streetLamps") && i%2 == 0 ? sprite(lamp,s*37,s*56,3.5) : nil
            var smoke = [CALayer]()
            if !tower && scene.number("chimneySmoke") > 0 {
                for _ in 0..<7 { smoke.append(sprite(puff,s*32,s*32,0)) }
            }
            var local = WinterRandom(id)
            let chimneyY = local.range(46,58)+local.range(19,32)+6
            plots.append(Plot(cottage:house,glow:gleam,lantern:lantern,chimney:smoke,x:x,scale:s,
                              chimneyY:chimneyY,foundation:surface(x)))
        }
        for i in 0..<scene.int("carolers") {
            let color:UInt32 = [0xDF3739,0x18715E,0x87457A,0xCA752C][i%4]
            let frames = (0...3).map { VillageArt.walker(color,phase:$0) }
            let s = streetScale*rng.range(0.85,1.12)
            let person = sprite(frames[0],36*s,40*s,4)
            let x = left + length*(CGFloat(i)+0.45)/CGFloat(max(1,scene.int("carolers")))
            walkers.append(Walker(layer:person,frames:frames,pace:rng.range(10,19),x:x,direction:i%2 == 0 ? 1 : -1,step:0))
        }
    }

    func step(_ dt:Double,surface:(CGFloat)->CGFloat) {
        guard !isHidden, bounds.width>18, bounds.height>4 else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        if configuredSize != bounds.size { build(surface:surface) }
        let delta = CGFloat(min(0.1,max(0,dt)))
        time += delta
        let wind = liveWind ?? CGFloat(scene.number("snowWind"))
        let brightness = scene.number("windowGlow")*(0.42+0.58*(1-daylight))
        let haze = scene.number("chimneySmoke")
        for i in plots.indices {
            var plot = plots[i]
            let x = plot.x, s = plot.scale
            let ground = (surface(x-s*23)+2*surface(x)+surface(x+s*23))/4
            let target = min(bounds.height-132*s,max(0,ground))
            if time <= delta || dt == 0 { plot.foundation = target }
            else { plot.foundation += (target-plot.foundation)*min(1,delta*4.3) }
            let y = plot.foundation
            plot.cottage.position = CGPoint(x:x,y:y+56*s)
            if let until=damaged[i] {
                let remaining=until-Double(time)
                if remaining<=0 {
                    damaged.removeValue(forKey:i)
                    plot.cottage.setAffineTransform(.identity)
                } else {
                    plot.cottage.setAffineTransform(CGAffineTransform(rotationAngle:(i%2==0 ? -1:1)*min(0.18,CGFloat(remaining)*0.012)))
                }
            }
            plot.glow.position = CGPoint(x:x,y:y+21*s)
            plot.glow.opacity = Float(min(1,brightness*(0.4+0.21*sin(time*2+CGFloat(i)*4.8)+0.1*sin(time*5+CGFloat(i)))))
            if let lantern = plot.lantern {
                let poleX = x+54*s
                lantern.position = CGPoint(x:poleX,y:surface(poleX)+s*22)
            }
            for (j,smoke) in plot.chimney.enumerated() {
                let age = (time/(3.4+CGFloat(i%3)*0.4)+CGFloat(j)/7+CGFloat(i)*0.23).truncatingRemainder(dividingBy:1)
                let dx = age*(wind*0.60+sin(age*7+time+CGFloat(i))*6)
                smoke.position = CGPoint(x:x+s*(25+dx),y:y+s*(plot.chimneyY-10+42*age))
                let size = 0.29+age*0.76
                smoke.setAffineTransform(CGAffineTransform(scaleX:size,y:size*1.27))
                smoke.opacity = Float(haze*(1-age)*0.87)
            }
            plots[i] = plot
        }
        let pace = CGFloat(scene.number("carolerPace"))
        for i in walkers.indices {
            var walker = walkers[i]
            walker.x += delta*walker.direction*walker.pace*pace
            if walker.x>road.upperBound { walker.direction = -1; walker.x = road.upperBound }
            if walker.x<road.lowerBound { walker.direction = 1; walker.x = road.lowerBound }
            let pose = Int(time*pace*walker.pace*0.51)%4
            if pose != walker.step {
                walker.layer.contents = walker.frames[pose]
                walker.step = pose
                if pose % 2 == 1 && scene.flag("footprints") && scene.flag("snowfall") {
                    let x = walker.x-2*streetScale*walker.direction
                    let ground = surface(x)
                    if ground > 4 {
                        prints.append((x:x,y:ground-(pose==1 ? 2.0 : 3.5),made:time))
                        if prints.count > 96 { prints.removeFirst() }
                    }
                }
            }
            let ground = surface(walker.x)
            let mid = ground+walker.layer.bounds.height*0.38
            walker.layer.position = CGPoint(x:walker.x,y:mid + (pose%2 == 1 ? 0.9 : 0))
            walker.layer.setAffineTransform(CGAffineTransform(scaleX:walker.direction,y:1))
            walkers[i] = walker
        }
        if time >= nextTracks {
            nextTracks = time + 1/15
            guard !prints.isEmpty else { return }
            let life = min(5.5,4.8/max(0.8,scene.number("snowDensity")))
            prints.removeAll { time-$0.made > life || !scene.flag("snowfall") || abs(surface($0.x)-$0.y)>7 }
            let marks = tracks.map { _ in CGMutablePath() }
            for dot in prints {
                let fade = min(2,Int((time-dot.made)*3/life))
                let width = max(1.8,3.1*streetScale)
                marks[fade].addEllipse(in:CGRect(x:dot.x-width/2,y:dot.y,width:width,height:width*0.40))
            }
            for (track,path) in zip(tracks,marks) { track.path = path }
        }
    }

    func impact(at point:CGPoint,radius:CGFloat) {
        for i in plots.indices where abs(plots[i].x-point.x)<radius {
            damaged[i]=Double(time)+Double(8+radius/30)
        }
        for i in walkers.indices where abs(walkers[i].x-point.x)<radius {
            walkers[i].direction=walkers[i].x<point.x ? -1:1
            walkers[i].x+=walkers[i].direction*min(50,radius*0.25)
        }
    }
}
