import AppKit

typealias GlassPath = [[Double]]

/// The same command rows used by bulbPath, including its explicit start
/// point and implicit closing segment. Coordinates point away from the cord.
struct GlassOutline:Equatable {
    struct Point:Equatable { var segment:Int;var pair:Int }
    var parts:GlassPath
    init(_ parts:GlassPath) throws {
        try Catalog.check(["bulbPath":parts])
        guard !parts.isEmpty else { throw LightError("no_glass","Choose an outline first.") }
        self.parts=parts
    }
    init(look:Look) throws {
        if let raw=look.values["bulbPath"] as? [[NSNumber]], !raw.isEmpty {
            try self.init(raw.map { $0.map(\.doubleValue) })
        } else { try self.init(Self.encode(look.shape.path())) }
    }
    static func encode(_ path:CGPath) -> GlassPath {
        var parts=GlassPath()
        path.applyWithBlock { raw in
            let element=raw.pointee
            let count:Int
            switch element.type {
            case .moveToPoint,.addLineToPoint: count=1
            case .addQuadCurveToPoint: count=2
            case .addCurveToPoint: count=3
            default:return
            }
            var command=[Double]()
            for i in 0..<count {
                command.append(Double(element.points[i].x))
                command.append(Double(element.points[i].y))
            }
            parts.append(command)
        }
        return parts
    }
    var refs:[Point] { parts.indices.flatMap { i in (0..<(parts[i].count/2)).map { Point(segment:i,pair:$0) } } }
    func contains(_ ref:Point) ->Bool {
        parts.indices.contains(ref.segment) && (0..<(parts[ref.segment].count/2)).contains(ref.pair)
    }
    func endpoint(_ index:Int)->Point { Point(segment:index,pair:parts[index].count/2-1) }
    func value(_ ref:Point)->CGPoint { CGPoint(x:parts[ref.segment][ref.pair*2],y:parts[ref.segment][ref.pair*2+1]) }
    var path:CGPath { Look(["bulbPath":parts]).glass }
    var info:Object {
        let r=path.boundingBoxOfPath
        let shape=path
        let atBase=[-1.4,-0.7,0,0.7,1.4].contains { x in
            [-2.05,-2.5,-3.1,-4.0,-5.1].contains { y in shape.contains(CGPoint(x:x,y:y)) }
        }
        return ["segments":parts.count,"points":refs.count,"bounds":[r.minX,r.minY,r.maxX,r.maxY],
                "sampledSocket":atBase,"coversOrigin":path.contains(.zero),"bulbPath":parts]
    }
    func moving(_ point:Point,to coordinate:CGPoint)throws -> Self {
        guard contains(point) else { throw LightError("invalid_point","Choose a listed segment and point.") }
        var edited=parts
        edited[point.segment][point.pair*2]=Double(coordinate.x)
        edited[point.segment][point.pair*2+1]=Double(coordinate.y)
        return try Self(edited)
    }
    func removing(_ index:Int) throws ->Self {
        guard parts.count>3,parts.indices.contains(index) else { throw LightError("invalid_segment","Keep at least three commands.") }
        var edited=parts
        edited.remove(at:index)
        if index==0 { edited[0]=Array(edited[0].suffix(2)) }
        return try Self(edited)
    }
    static func mix(_ a:CGPoint,_ b:CGPoint,_ t:CGFloat)->CGPoint {
        CGPoint(x:a.x+(b.x-a.x)*t,y:a.y+(b.y-a.y)*t)
    }
    func replacing(_ index:Int,degree:Int) throws ->Self {
        guard index>0, parts.indices.contains(index), (1...3).contains(degree) else {
            throw LightError("invalid_segment","Choose an editable line or curve after the start.")
        }
        if parts[index].count==degree*2 { return self }
        let a=value(endpoint(index-1)),b=value(endpoint(index))
        var points=[CGPoint]()
        switch degree {
        case 2:
            if parts[index].count==6 {
                points.append(Self.mix(value(Point(segment:index,pair:0)),value(Point(segment:index,pair:1)),0.5))
            } else { points.append(Self.mix(a,b,0.5)) }
        case 3:
            if parts[index].count==4 {
                let p=value(Point(segment:index,pair:0))
                points=[Self.mix(a,p,2/3),Self.mix(b,p,2/3)]
            } else { points=[Self.mix(a,b,1/3),Self.mix(a,b,2/3)] }
        default: break
        }
        var edited=parts
        edited[index]=Self.row(points+[b])
        return try Self(edited)
    }
    static func row(_ points:[CGPoint]) ->[Double] { points.flatMap { [Double($0.x),Double($0.y)] } }

    /// Split a line, quadratic or cubic exactly by de Casteljau subdivision.
    func splitting(_ index:Int,at fraction:Double=0.5) throws ->Self {
        guard (0...1).contains(fraction),fraction>0,fraction<1,parts.indices.contains(index),parts.count<64 else {
            throw LightError("invalid_split","Choose a segment, an interior fraction and fewer than 64 commands.")
        }
        if index==0 {
            let p=Self.mix(value(endpoint(parts.count-1)),value(endpoint(0)),fraction)
            return try Self(parts+[Self.row([p])])
        }
        var level=[value(endpoint(index-1))]+(0..<(parts[index].count/2)).map { value(Point(segment:index,pair:$0)) }
        var first=[CGPoint](),second=[CGPoint]()
        while level.count>1 {
            second.insert(level.last!,at:0)
            level=zip(level,level.dropFirst()).map { Self.mix($0.0,$0.1,fraction) }
            first.append(level.first!)
        }
        var edited=parts
        edited.replaceSubrange(index...index,with:[Self.row(first),Self.row(second)])
        return try Self(edited)
    }
}

extension GlassOutline {
    static let names=["Mini incandescent","C7 strawberry","G40 globe","Bell","Balsam fir","Heart","Ice diamond","Morning star","Stocking","Lantern"]
    static let ids=["mini","c7","globe","bell","balsam","heart","ice","star","stocking","lantern"]
    static func example(_ number:Int)throws -> Self {
        if BulbShape.allCases.indices.contains(number) { return try Self(encode(BulbShape.allCases[number].path())) }
        switch number {
        case 3: return try Self([[-1.35,-2.9],[-3.6,-2.5,-3,-0.2,-3.8,0.9],[-4.9,2.7,-4.0,3.05],[-1.55,3.05],
                                 [-1.45,5.65,1.45,5.65,1.55,3.05],[4,3.05],[4.9,2.7,3.8,0.9],[3,-0.2,3.6,-2.5,1.35,-2.9]])
        case 4: return try Self([[-1.05,-3.65],[1.05,-3.65],[1.05,-2.25],[4.7,-2.25],[2,0.45],[3.7,0.45],[1.35,2.8],
                                 [2.5,2.8],[0,5.85],[-2.5,2.8],[-1.35,2.8],[-3.7,0.45],[-2,0.45],[-4.7,-2.25],[-1.05,-2.25]])
        case 5: return try Self([[0,-1.8],[-2.8,-5.8,-6,-2.6,-4.7,0.1],[-4.2,1.8,-1.1,4.4,0,5.1],
                                 [1.1,4.4,4.2,1.8,4.7,0.1],[6,-2.6,2.8,-5.8,0,-1.8]])
        case 6: return try Self([[-1,-3.1],[-4.15,0],[0,5.9],[4.15,0],[1,-3.1]])
        case 7:
            let points=(0..<12).map { i ->[Double] in
                let a=Double(i)*Double.pi/6, r=i%2==0 ? 5.36:2.15
                return [-sin(a)*r,cos(a)*r+0.44]
            }
            return try Self(points)
        case 8:return try Self([[-2.8,-3.5],[2.4,-3.5],[2.4,0.5],[5.9,1.1,5.4,4.5,3.2,4.9],
                                [0.5,5.35,-2.2,3,-2.3,1.45],[-2.3,-2.0],[-2.8,-2.0]])
        case 9:return try Self([[-1,-3.6],[-4.2,-1.65],[-3.15,3.3],[-1.0,4.35],[-0.45,5.7],[0.45,5.7],
                                [1,4.35],[3.15,3.3],[4.2,-1.65],[1,-3.6]])
        default: throw LightError("no_shape","Choose a design from lights glass list.")
        }
    }
}

extension GlassOutline {
    static func paint(_ c:CGContext,look:Look,at point:CGPoint,scale:CGFloat,heat:Double=1,angle:CGFloat=0,index:Int=0) {
        c.saveGState()
        c.translateBy(x:point.x,y:point.y)
        c.rotate(by:angle)
        c.scaleBy(x:scale,y:scale)
        let palette=look.palette
        GlassPainter.draw(c,shell:look.glass,color:palette[index%palette.count],
                           socket:look.color("socketColor",.darkGray),heat:heat,edgeElectricity:1,
                           brightness:look.number("bulbBrightness"),glow:look.number("glowOpacity"),
                           radius:look.number("glowRadius"))
        c.restoreGState()
    }
}

extension GlassOutline {
    static func proof(_ look:Look)throws ->Data {
        Studio.start()
        return try Studio.bitmap(width:604,height:266,scale:2) { c in
            NSGradient(starting:look.color("skyBottom",NSColor.holiday("#254456")!),
                       ending:look.color("skyTop",NSColor.holiday("#08152B")!))?.draw(
                        in:CGRect(x:0,y:0,width:604,height:266),angle:92)
            for i in 0..<min(200,look.int("starCount")) {
                let x=CGFloat((i*811+77)%3037)/3037*604
                let y=CGFloat((i*382+36)%937)/937*266
                let r:CGFloat=i%6==0 ? 1.4:0.74
                c.setFillColor(Ink.rgb(0xE6FAFF,i%4==0 ? 0.50:0.25))
                c.fillEllipse(in:CGRect(x:x-r,y:y-r,width:r*2,height:r*2))
            }
            let scale:CGFloat=10.3
            let wire=look.color("cordColor",look.theme.wire)
            c.setLineWidth(4.4)
            c.setStrokeColor(wire.cgColor)
            func y(_ x:CGFloat)->CGFloat { 184+13*cos(x*0.016+1.3) }
            c.move(to:CGPoint(x:0,y:y(0)))
            for x in 1...604 { c.addLine(to:CGPoint(x:CGFloat(x),y:y(CGFloat(x)))) }
            c.strokePath()
            for i in 0..<5 {
                let x=CGFloat(62+120*i)
                let angle=CGFloat.pi+0.08*sin(CGFloat(i)*2.3)
                paint(c,look:look,at:CGPoint(x:x+sin(angle)*5*scale,y:y(x)+cos(angle)*5*scale),
                      scale:scale,heat:1,angle:angle,index:i)
            }
        }
    }
}

extension GlassOutline {
    func sample(_ segment:Int,_ t:CGFloat) ->CGPoint {
        if segment==0 { return Self.mix(value(endpoint(parts.count-1)),value(endpoint(0)),t) }
        var row=[value(endpoint(segment-1))]+(0..<(parts[segment].count/2)).map { value(Point(segment:segment,pair:$0)) }
        while row.count>1 { row=zip(row,row.dropFirst()).map { Self.mix($0.0,$0.1,t) } }
        return row[0]
    }
}

struct GlassArt:Equatable {
    var outline:GlassOutline
    var palette:[String]
    var stock:String?
    var size:Double
    var spacing:Double
    let fallback:[String]
    var index=0
    static func hex(_ color:NSColor) ->String {
        let c=color.usingColorSpace(.sRGB) ?? .white
        func channel(_ x:CGFloat)->Int { Int((max(0,min(x,1))*255).rounded()) }
        return String(format:"#%02X%02X%02X",channel(c.redComponent),channel(c.greenComponent),channel(c.blueComponent))
    }
    init(_ look:Look) throws {
        outline=try GlassOutline(look:look)
        palette=look.values["bulbPalette"] as! [String]
        fallback=look.theme.palette.map(Self.hex)
        stock=(look.values["bulbPath"] as! [Any]).isEmpty ? look.shape.rawValue:nil
        size=look.number("bulbSize");spacing=look.number("bulbSpacing")
    }
    var colors:[String] { palette.isEmpty ? fallback:palette }
    var color:NSColor { NSColor.holiday(colors[index])! }
    var settings:Object {
        var result:Object=["bulbPath":stock==nil ? outline.parts:GlassPath(),
                           "bulbPalette":palette,"bulbSize":size,"bulbSpacing":spacing]
        if let stock { result["bulbShape"]=stock }
        return result
    }
}
