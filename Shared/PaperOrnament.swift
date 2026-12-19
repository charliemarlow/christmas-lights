import AppKit
import QuartzCore

// A declarative plugin contract. No comparison language, URLs, user code,
// font lookup, external asset references, commands or event hooks.
struct PaperOrnament {
    struct Shape {
        let color: NSColor
        let coordinates: [[CGFloat]]
    }
    struct Pose {
        let time: CGFloat, x: CGFloat, y: CGFloat, scale: CGFloat, angle: CGFloat, alpha: CGFloat
        init(_ data: [CGFloat]) {
            time=data[0]; x=data[1]; y=data[2]; scale=data[3]; angle=data[4]; alpha=data[5]
        }
    }
    let name:String
    let layers:[Shape]
    let frames:[Pose]
    let copies:Int
    let size:CGFloat
    let seconds:CGFloat
    let driftAnchor:Bool
    let ease:Bool

    static var schema:Object {
        func number(_ a:Double,_ b:Double)->Object {
            ["type":"number","minimum":a,"maximum":b]
        }
        func array(_ fields:[Object])->Object {
            ["type":"array","minItems":fields.count,"maxItems":fields.count,"prefixItems":fields,"items":false]
        }
        let pt = number(-1,1)
        let part: Object = ["oneOf":[array([pt,pt]),array([pt,pt,pt,pt]),array([pt,pt,pt,pt,pt,pt])]]
        let line: Object = ["type":"array","minItems":3,"maxItems":32,"prefixItems":[array([pt,pt])],"items":part]
        let layer: Object = ["type":"object","additionalProperties":false,"required":["fill","path"],
                             "properties":["fill":["type":"string","pattern":Knob.colorRule] as Object,"path":line]]
        let row = array([number(0,1),number(-0.25,1.25),number(-0.25,1.25),number(0.1,2),number(-1080,1080),number(0,1)])
        let fields: Object = [
            "plugin":["const":"paper/1"],"name":["type":"string","minLength":1,"maxLength":40] as Object,
            "size":number(8,144),"seconds":number(2,300),
            "anchor":["enum":["screen","snow"]],"interpolation":["enum":["linear","smooth"]],
            "copies":["type":"integer","minimum":1,"maximum":12] as Object,
            "layers":["type":"array","minItems":1,"maxItems":12,"items":layer] as Object,
            "frames":["type":"array","minItems":2,"maxItems":16,"items":row] as Object
        ]
        let item: Object = ["type":"object","properties":fields,"required":fields.keys.sorted(),"additionalProperties":false]
        return ["type":"array","maxItems":8,"items":item,
                "description":"At most 8 designs, 48 copies, 384 path segments and 48 KiB. Each timeline starts at 0 and ends at 1 with strictly increasing frame times."]
    }

    static func decode(_ value: Any) throws -> [PaperOrnament] {
        func fail(_ message:String)->LightError { LightError("invalid_plugin",message,"ornaments") }
        guard let items = value as? [Object], items.count<=8 else { throw fail("Use an array of at most eight paper designs.") }
        guard try jsonData(items,pretty:false).count <= 49152 else { throw fail("The ornament data exceeds 48 KiB.") }
        var totalCopies = 0, totalPaths = 0, names = Set<String>()
        var ornaments = [PaperOrnament]()
        for (index,d) in items.enumerated() {
            let field = "ornaments[\(index)]"
            let keys:Set<String> = ["plugin","name","size","seconds","anchor","interpolation","copies","layers","frames"]
            if let bad = Set(d.keys).subtracting(keys).sorted().first { throw fail("\(field).\(bad) is not supported.") }
            if let missing = keys.subtracting(d.keys).sorted().first { throw fail("\(field).\(missing) is required.") }
            guard d["plugin"] as? String == "paper/1" else { throw fail("Use paper/1 at \(field).plugin.") }
            guard let name = d["name"] as? String, (1...40).contains(name.unicodeScalars.count),
                  !name.unicodeScalars.contains(where:CharacterSet.controlCharacters.contains),
                  names.insert(name).inserted else { throw fail("Give \(field) a unique name of 1–40 printable characters.") }
            guard let anchor = d["anchor"] as? String,["screen","snow"].contains(anchor),
                  let easing = d["interpolation"] as? String,["linear","smooth"].contains(easing) else {
                throw fail("At \(field) choose screen or snow and linear or smooth.")
            }
            func num(_ key:String, _ range: ClosedRange<Double>) throws -> CGFloat {
                guard let x = jsonNumber(d[key]), range.contains(x) else {
                    throw fail("\(field).\(key) needs a number from \(range.lowerBound) to \(range.upperBound).")
                }
                return CGFloat(x)
            }
            let seconds = try num("seconds",2...300), size = try num("size",8...144)
            let copies = try num("copies",1...12)
            totalCopies += Int(copies)
            guard copies.rounded()==copies && totalCopies<=48 else { throw fail("Use whole copies with at most 48 across all designs.") }
            guard let shapes = d["layers"] as? [Object],(1...12).contains(shapes.count) else {
                throw fail("\(field).layers needs 1–12 filled paths.")
            }
            var layers = [Shape]()
            for (j,shape) in shapes.enumerated() {
                let location = "\(field).layers[\(j)]"
                guard shape.count == 2, let hex = shape["fill"] as? String, hex.utf8.count == 7,
                      hex.first == "#", hex.dropFirst().allSatisfy({ $0.isASCII && $0.isHexDigit }),
                      let fill = NSColor.holiday(hex), let lines = shape["path"] as? [[Any]],
                      (3...32).contains(lines.count) else { throw fail("Use only fill (#RRGGBB) and path (3–32 segments) at \(location).") }
                totalPaths += lines.count
                guard totalPaths<=384 else { throw fail("The drawing exceeds 384 path segments across all designs.") }
                let path: [[CGFloat]] = try lines.enumerated().map { k,part in
                    guard (k == 0 ? [2] : [2,4,6]).contains(part.count) else {
                        throw fail("\(location).path[\(k)] needs an initial point or a line, quadratic or cubic segment.")
                    }
                    return try part.map {
                        guard let x = jsonNumber($0), abs(x)<=1 else { throw fail("\(location).path[\(k)] coordinates must be within −1 and 1.") }
                        return CGFloat(x)
                    }
                }
                layers.append(Shape(color:fill,coordinates:path))
            }
            guard let poses = d["frames"] as? [[Any]],(2...16).contains(poses.count) else {
                throw fail("Use 2–16 keyframes at \(field).frames.")
            }
            var frames = [Pose]()
            let limits:[ClosedRange<Double>] = [0...1, -0.25...1.25, -0.25...1.25, 0.1...2, -1080...1080, 0...1]
            for (j,row) in poses.enumerated() {
                guard row.count==6 else { throw fail("\(field).frames[\(j)] needs [time,x,y,scale,degrees,opacity].") }
                let pose = try Pose(row.enumerated().map { k,v in
                    guard let n = jsonNumber(v), limits[k].contains(n) else {
                        throw fail("\(field).frames[\(j)][\(k)] is outside its allowed range.")
                    }
                    return CGFloat(n)
                })
                guard (j == 0 ? pose.time == 0 : pose.time > frames[j-1].time) else {
                    throw fail("\(field).frames times must start at 0 and increase strictly.")
                }
                frames.append(pose)
            }
            guard frames.last?.time == 1 else { throw fail("\(field).frames must finish at time 1.") }
            ornaments.append(PaperOrnament(name:name,layers:layers,frames:frames,copies:Int(copies),size:size,
                                            seconds:seconds,driftAnchor:anchor=="snow",ease:easing=="smooth"))
        }
        return ornaments
    }

    func draw()->CGImage {
        let extent = Int(ceil(size))
        return Ink.bitmap(extent,extent) { p in
            let radius = CGFloat(extent)/2
            p.withTransform(x:radius,y:radius,scaleX:radius,scaleY:radius) {
                for shape in layers {
                    let line = CGMutablePath()
                    for (index,v) in shape.coordinates.enumerated() {
                        func point(_ j:Int)->CGPoint { CGPoint(x:v[j],y:v[j+1]) }
                        if index == 0 { line.move(to:point(0)) }
                        else if v.count == 2 { line.addLine(to:point(0)) }
                        else if v.count == 4 { line.addQuadCurve(to:point(2),control:point(0)) }
                        else { line.addCurve(to:point(4),control1:point(0),control2:point(2)) }
                    }
                    line.closeSubpath()
                    p.c.addPath(line)
                    p.c.setFillColor(shape.color.cgColor)
                    p.c.fillPath()
                }
            }
        }
    }

    func pose(_ instant:CGFloat,copy:Int)->Pose {
        let u = (instant/seconds + CGFloat(copy)/CGFloat(copies)).truncatingRemainder(dividingBy:1)
        let right = frames.dropFirst().firstIndex { $0.time >= u } ?? (frames.count-1)
        let start = frames[right-1], end = frames[right]
        var a = (u-start.time)/(end.time-start.time)
        if ease { a = a*a*(3-2*a) }
        func mix(_ x:CGFloat,_ y:CGFloat)->CGFloat { x+(y-x)*a }
        return Pose([u,mix(start.x,end.x),mix(start.y,end.y),mix(start.scale,end.scale),
                     mix(start.angle,end.angle),mix(start.alpha,end.alpha)])
    }
}

final class PaperTheatre: NSView {
    private struct Cast {
        let design:PaperOrnament
        let sprites:[CALayer]
    }
    private var elapsed:CGFloat = 0
    private var fingerprint = ""
    private var actors = [Cast]()
    var positions:[CGPoint] { actors.flatMap { $0.sprites.map(\.position) } }
    override init(frame:NSRect) {
        super.init(frame:frame)
        wantsLayer = true
        isHidden = true
        layer?.masksToBounds = true
    }
    required init?(coder:NSCoder) { fatalError("not used") }
    override func hitTest(_ point:NSPoint)->NSView? { nil }

    func apply(_ look:Look) {
        let value = look.values["ornaments"]!
        let next = jsonString(value)
        guard next != fingerprint else { return }
        fingerprint = next
        layer?.sublayers?.forEach { $0.removeFromSuperlayer() }
        actors.removeAll()
        elapsed = 0
        let designs = (try? PaperOrnament.decode(value)) ?? []
        for design in designs {
            let picture = design.draw()
            var sprites = [CALayer]()
            for _ in 0..<design.copies {
                let sprite = CALayer()
                sprite.contents = picture
                sprite.bounds = CGRect(x:0,y:0,width:design.size,height:design.size)
                layer?.addSublayer(sprite)
                sprites.append(sprite)
            }
            actors.append(Cast(design:design,sprites:sprites))
        }
        isHidden = actors.isEmpty
    }
    func reset() { elapsed = 0 }
    func step(_ dt:Double, surface:(CGFloat)->CGFloat) {
        guard !isHidden else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        elapsed += CGFloat(min(0.1,max(0,dt)))
        for actor in actors {
            for (j,sprite) in actor.sprites.enumerated() {
                let p = actor.design.pose(elapsed,copy:j)
                let x = bounds.width*p.x
                let offset = actor.design.driftAnchor ? surface(max(0,min(bounds.width,x))) : 0
                sprite.position = CGPoint(x:x,y:bounds.height*p.y+offset)
                sprite.opacity = Float(p.alpha)
                sprite.setAffineTransform(CGAffineTransform(rotationAngle:p.angle * .pi / 180).scaledBy(x:p.scale,y:p.scale))
            }
        }
    }
}
