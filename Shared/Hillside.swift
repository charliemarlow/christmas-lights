import AppKit
import QuartzCore

// Low-frequency scenery, a separate set of animated sprites and the full-rate
// snow layer share the same physical height field.
final class Hillside {
    struct Tree {
        let layer: CALayer
        let x, size, phase: CGFloat
        var growth: CGFloat
        var cutUntil=0.0
    }
    let boughs=Boughs()
    let background = CALayer(), foreground = CALayer()
    private let snowRim = CAShapeLayer(), shadow = CAShapeLayer()
    private let cold = CAGradientLayer(), edge = CAShapeLayer()
    private let flecks = CAShapeLayer(), undercut = CAShapeLayer()
    private var glitter: [CGPoint] = []
    private let lines = (0..<4).map { _ in CAShapeLayer() }
    private let spray = CAShapeLayer()
    private var trees = [Tree]()
    private var visit:ElfVisit?
    private var fires=[Int:(fire:Burn,start:Double)]()
    var visiting:Bool { visit != nil }
    private var figures = [CALayer]()
    private var poses = [Int:CGImage]()
    private var lastSurface = -1.0
    private var lastConfiguration = ""
    private(set) var visibleTrees = 0
    var visibleRiders: Int { figures.filter { !$0.isHidden }.count }
    var tallest: CGFloat { trees.map { $0.size*$0.growth }.max() ?? 0 }

    init() {
        cold.colors = [Ink.rgb(0x4B74AE,0.64),Ink.rgb(0x84AEDD,0.23),Ink.rgb(0xE7FAFF,0.09)]
        cold.mask = edge
        foreground.addSublayer(cold)
        undercut.fillColor = nil
        undercut.strokeColor = Ink.rgb(0xFFFFFF,0.47)
        undercut.lineCap = .round
        undercut.lineWidth = 1.75
        foreground.addSublayer(undercut)
        flecks.fillColor = Ink.rgb(0xFFFFFF,0.83)
        foreground.addSublayer(flecks)
        foreground.addSublayer(shadow)
        foreground.addSublayer(snowRim)
        for layer in [shadow,snowRim]+lines {
            layer.fillColor = nil
            layer.lineCap = .round
            layer.lineJoin = .round
        }
        shadow.strokeColor = Ink.rgb(0x5A8AAF,0.50)
        shadow.lineWidth = 2.8
        snowRim.strokeColor = Ink.rgb(0xF6FCFF,0.96)
        snowRim.lineWidth = 2.6
        for (i,layer) in lines.enumerated() {
            layer.strokeColor = Ink.rgb(0x457FA9,Double(i+1)*0.195)
            layer.lineWidth = 1.8
            foreground.addSublayer(layer)
        }
        spray.fillColor = Ink.rgb(0xF1FCFF,0.94)
        foreground.addSublayer(spray)
    }
    private func endVisit() {
        visit?.layer.removeFromSuperlayer()
        visit=nil
    }
    func reset() {
        endVisit()
        fires.removeAll()
        boughs.reset()
        background.sublayers = nil
        trees.removeAll()
        for figure in figures { figure.removeFromSuperlayer() }
        figures.removeAll()
        for path in [edge,undercut,flecks,shadow,snowRim,spray]+lines { path.path = nil }
        visibleTrees = 0
        lastConfiguration = ""
        lastSurface = -1
    }
    func setup(size:CGSize,look:Look) {
        if !look.flag("snowfall") { endVisit() }
        let keys = ["branchSnow","forest","forestDensity","terrainSeed","treeHeight","treeColor","treeLights","bulbPalette","lightsTheme","riders","riderStyle","riderScale","terrain"]
        let signature = "\(size.width).\(size.height)." + jsonString(keys.map { look.values[$0]! })
        guard signature != lastConfiguration else { return }
        reset()
        lastConfiguration = signature
        let bounds = CGRect(x:0,y:0,width:size.width,height:min(size.height,280))
        background.frame = bounds; foreground.frame = bounds
        for layer in [shadow,snowRim,spray]+lines { layer.frame = bounds }
        let shape = CGRect(x:0,y:0,width:size.width,height:122)
        cold.frame = shape; edge.frame = shape; undercut.frame = shape; flecks.frame = shape
        var frost = WinterRandom(look.int("terrainSeed")+45)
        glitter = (0..<min(1900,Int(size.width*0.36))).map { _ in CGPoint(x:frost.range(0,size.width),y:frost.range(0,119)) }
        let active = look.flag("terrain") || look.flag("forest") || look.int("riders") > 0
        background.isHidden = !active; foreground.isHidden = !active
        guard active && size.width > 1 else { return }
        let seed = look.int("terrainSeed")
        if look.flag("forest") {
            let count = max(1,min(170,Int(size.width/1000 * look.number("forestDensity"))))
            let base = look.color("treeColor",.systemGreen)
            let colors = look.palette
            let variants = (0..<9).map { i in
                HillsideArt.spruce(seed:seed+i*23,color:base,palette:colors,lights:look.flag("treeLights") && (i%3 == 1 || i == 6),activeSnow:look.flag("branchSnow"))
            }
            var random = WinterRandom(seed)
            let clusters = max(1,Int(size.width/190))
            var anchors = [CGFloat]()
            for i in 0..<clusters { anchors.append((CGFloat(i)+random.range(0.24,0.76))*size.width/CGFloat(clusters)) }
            let peak = look.number("treeHeight")
            for i in 0..<count {
                // Leave breaks for a ski run. The nearer row grows broader.
                let back = i < count*5/9
                let center = anchors[i%clusters]
                let x = min(size.width-4,max(4,center+random.range(-0.48,0.48)*min(220,size.width/CGFloat(clusters))))
                let scale = random.range(back ? 0.35 : 0.72,back ? 0.73 : 1.23)
                let height = peak * scale
                let pine = CALayer()
                pine.anchorPoint = CGPoint(x:0.5,y:0)
                pine.bounds = CGRect(x:0,y:0,width:height*80/116,height:height)
                pine.contents = variants[(i*7+seed)%variants.count]
                pine.contentsGravity = .resize
                pine.minificationFilter = .trilinear
                pine.opacity = back ? 0.73 : 1
                pine.isHidden = true
                background.addSublayer(pine)
                trees.append(Tree(layer:pine,x:x,size:height,phase:random.range(0,6.28),growth:0))
            }
        }
        if look.flag("branchSnow") { boughs.setup(trees,width:size.width) }
        for _ in 0..<look.int("riders") {
            let figure = CALayer()
            let scale = look.number("riderScale")
            figure.bounds = CGRect(x:0,y:0,width:58*scale,height:44*scale)
            figure.anchorPoint = CGPoint(x:0.5,y:4.0/44)
            figure.isHidden = true; figure.minificationFilter = .trilinear
            foreground.addSublayer(figure)
            figures.append(figure)
        }
    }

    func ignite(_ jet:FlameJet,time:Double) {
        for i in trees.indices where fires[i]==nil && visit?.index != i {
            let tree=trees[i]
            guard !tree.layer.isHidden,tree.growth>0.3 else { continue }
            let center=CGPoint(x:tree.x,y:tree.layer.position.y+tree.size*tree.growth*0.5)
            if jet.contains(center) {
                boughs.shake(near:tree.x)
                fires[i]=(Burn(on:tree.layer),time)
            }
        }
    }

    func sendElves(on field:SnowField)->Bool {
        guard visit == nil else { return false }
        let candidates=trees.indices.filter { i in
            let tree=trees[i]
            return fires[i]==nil && !tree.layer.isHidden && tree.growth>0.6 && tree.x>75 && tree.x<foreground.bounds.width-75
        }
        // Prefer a level landing above the tracks, with room for both elves.
        let clear=candidates.filter { i in
            let tree=trees[i]
            let side:CGFloat=tree.x<field.size.width/2 ? -1:1
            let base=field.surface(tree.x)
            return tree.size*tree.growth>45 && base>55 &&
                abs(field.surface(tree.x+side*23)-base)<9 && abs(field.surface(tree.x+side*56)-base)<22
        }
        guard let i=clear.randomElement() ?? candidates.randomElement() else { return false }
        let crew=ElfVisit(index:i,start:field.clock)
        background.addSublayer(crew.layer)
        visit=crew
        return true
    }

    func perch(near x:CGFloat)->CGPoint? {
        guard let tree=trees.filter({ !$0.layer.isHidden && $0.growth*$0.size>45 }).min(by:{ abs($0.x-x)<abs($1.x-x) }) else { return nil }
        return CGPoint(x:tree.x,y:tree.layer.position.y+tree.size*tree.growth*0.86)
    }

    func impact(at x:CGFloat,radius:CGFloat) {
        for i in trees.indices where abs(trees[i].x-x)<radius {
            let strength=1-abs(trees[i].x-x)/radius
            if strength>0.48 {
                trees[i].cutUntil=max(trees[i].cutUntil,lastSurface+18+Double(strength)*22)
                trees[i].growth*=max(0.12,1-strength)
                trees[i].layer.setAffineTransform(CGAffineTransform(rotationAngle:(trees[i].x<x ? -1:1)*strength*0.55))
            }
        }
        lastSurface = -1
    }

    func update(field:SnowField,configuration:SnowSettings) {
        guard !foreground.isHidden else { return }
        let time = field.clock
        for (i,burn) in fires {
            let fraction=(time-burn.start)/Burn.duration
            if fraction<1 {
                burn.fire.update(fraction)
            } else {
                burn.fire.remove()
                fires.removeValue(forKey:i)
                trees[i].cutUntil=time+60
                trees[i].growth=0
                lastSurface = -1
            }
        }
        if let visit {
            let i=visit.index
            if visit.step(field:field,tree:trees[i]) {
                boughs.shake(near:trees[i].x)
                trees[i].cutUntil=time+60
                trees[i].growth=0
                trees[i].layer.isHidden=true
                lastSurface = -1
            }
            if visit.finished { endVisit() }
        }
        let wind = configuration.values[3]/95
        if lastSurface < 0 || time-lastSurface >= 0.075 {
            let delta = lastSurface < 0 ? 0.08 : min(0.20,time-lastSurface)
            lastSurface = time
            visibleTrees = 0
            if boughs.enabled { boughs.rebuild() }
            for i in trees.indices {
                var tree = trees[i]
                let h = field.surface(tree.x,radius:3)
                let target = time<tree.cutUntil ? 0:min(1,max(0,(h-2)/14))
                tree.growth += min(max(-delta*0.9,target-tree.growth),delta*(0.24+CGFloat(i%5)*0.045))
                let layer = tree.layer
                layer.isHidden = tree.growth < 0.08 || h < 1
                let sway = -wind*0.068-0.015*sin(time*1.25+Double(tree.phase))+boughs.flex(i)
                if !layer.isHidden {
                    visibleTrees += 1
                    layer.position = CGPoint(x:tree.x,y:h-2.8)
                    layer.setAffineTransform(CGAffineTransform(rotationAngle:sway).scaledBy(x:tree.growth,y:tree.growth))
                }
                if boughs.enabled { boughs.position(index:i,tree:tree,angle:sway,capacity:configuration.branchCapacity) }
                trees[i] = tree
            }
            let rim = CGMutablePath()
            var penDown = false
            for i in stride(from:0,to:field.heights.count,by:2) {
                let x = CGFloat(i)*SnowField.cell
                let y = field.surface(x,radius:2)
                if y < 2 { penDown = false; continue }
                let point = CGPoint(x:x,y:y)
                if penDown { rim.addLine(to:point) } else { rim.move(to:point); penDown = true }
            }
            let arctic = CGMutablePath()
            arctic.move(to:.zero)
            for i in stride(from:0,to:field.heights.count,by:2) {
                let x = CGFloat(i)*SnowField.cell
                arctic.addLine(to:CGPoint(x:x,y:max(0,field.surface(x,radius:3)-4.5)))
            }
            arctic.addLine(to:CGPoint(x:field.size.width,y:0))
            arctic.closeSubpath()
            edge.path = arctic
            let sparkles = CGMutablePath()
            for (i,g) in glitter.enumerated() where field.height(field.column(g.x)) > g.y+6 {
                let r:CGFloat = i%13 == 0 ? 1.1 : 0.6
                sparkles.addEllipse(in:CGRect(x:g.x-r,y:g.y-r,width:r*2,height:r*2))
                if i%13 == 0 {
                    sparkles.addEllipse(in:CGRect(x:g.x-2.7,y:g.y-0.45,width:5.4,height:0.9))
                    sparkles.addEllipse(in:CGRect(x:g.x-0.45,y:g.y-2.7,width:0.9,height:5.4))
                }
            }
            flecks.path = sparkles
            let sweeps = CGMutablePath()
            for i in stride(from:10,to:field.heights.count-10,by:20) {
                let x = CGFloat(i)*SnowField.cell
                let h = field.surface(x,radius:5)
                if h < 15 { continue }
                let y = h*0.64
                sweeps.move(to:CGPoint(x:x-9,y:y-1.0))
                sweeps.addQuadCurve(to:CGPoint(x:x+9,y:y+2),control:CGPoint(x:x+2,y:y-2.5))
            }
            undercut.path = sweeps
            snowRim.path = rim
            var drop = CGAffineTransform(translationX:0,y:-3.8)
            shadow.path = rim.copy(using:&drop)
        }
        for i in figures.indices {
            guard field.riders.indices.contains(i), field.riders[i].visible else { figures[i].isHidden = true; continue }
            let rider = field.riders[i]
            let pose = (Int(time*7) + i*3) % 4
            let code = (i%4)*8 + pose + (rider.sled ? 4 : 0)
            if poses[code] == nil { poses[code] = HillsideArt.rider(sled:rider.sled,index:i,pose:pose) }
            let body = figures[i]
            body.isHidden = false
            body.contents = poses[code]
            body.position = CGPoint(x:rider.x,y:rider.y+0.9)
            body.setAffineTransform(CGAffineTransform(rotationAngle:rider.angle).scaledBy(x:rider.heading,y:1))
        }
        if figures.isEmpty { return }
        let paths = (0..<4).map { _ in CGMutablePath() }
        var last = [Int:CGPoint]()
        for mark in field.trails where configuration.trailSeconds > 0 {
            if !mark.start, let prior = last[mark.id] {
                let life = 1-(time-mark.time)/configuration.trailSeconds
                let index = min(3,max(0,Int(life*4)))
                paths[index].move(to:prior)
                paths[index].addLine(to:mark.point)
            }
            last[mark.id] = mark.point
        }
        for i in paths.indices { lines[i].path = paths[i] }
        let dust = CGMutablePath()
        for (i,rider) in field.riders.enumerated() where rider.visible && rider.speed > 18 {
            for j in 0..<7 {
                let age = (time*1.7+Double(i)+Double(j)*0.141).truncatingRemainder(dividingBy:1)
                let x = rider.x-rider.heading*(7+age*(rider.speed*0.14+6))
                let y = rider.y+1.0+sin(age * .pi)*(3+CGFloat(j%4)*1.8)
                let r = 1.15-age*0.8
                dust.addEllipse(in:CGRect(x:x-r,y:y-r,width:r*2,height:r*2))
            }
        }
        spray.path = dust
    }
}
