import AppKit

// There are no native libraries or script entry points in a scene file.
// The public identifier selects one of the drawing engines compiled into the app.
enum PaperLibrary {
    static let identifier = "paper/1"
    static let examples = ["Kite","Cardinal","Moon","Shooting star"]
    static var description:Object {
        ["id":identifier,"setting":"ornaments","type":"declarative","packFormat":1,
         "entryPoints":["Workshop","preview","desktop","saver"],
         "permissions":[String](),"limits":["bytes":49152,"designs":8,"copies":48,"segments":384],
         "examples":["red-visitor","honeymoon"],"template":"lights plugin new paper/1 ID NEW.json"]
    }
    static func template() throws -> Object {
        guard let base = HolidayResources.bundle.resourceURL else { throw LightError("missing_example","Example unavailable.") }
        return try Documents.load(base.appendingPathComponent("Examples/kite.json"))
    }
    static func sample(_ choice:Int,store:WorkshopStore) throws -> Object {
        let values:Object
        switch choice {
        case 0: values = try Pack(template()).settings
        case 1: values = try store.pack("red-visitor").settings
        case 2,3: values = try store.pack("honeymoon").settings
        default: throw LightError("missing_example","Choose a listed design.")
        }
        let index = choice == 3 ? 1 : 0
        guard let array=values["ornaments"] as? [Object], array.indices.contains(index) else {
            throw LightError("missing_example","Missing paper drawing.")
        }
        return array[index]
    }
    static func newPack(id:String,to url:URL) throws -> Object {
        try Pack.validateID(id)
        var document = try template()
        document["id"] = id
        document["name"] = id.replacingOccurrences(of:"-",with:" ").capitalized
        let item = try Pack(document)
        try Documents.create(item.document,url)
        return ["ok":true,"file":url.path,"pack":item.summary,"plugin":identifier]
    }
    static func timeline(file:URL,at time:Double) throws -> Object {
        guard time.isFinite && (0...86400).contains(time) else { throw LightError("usage","Use a time from 0 to 86400 seconds.") }
        let file = try Pack(Documents.load(file))
        guard let raw = file.settings["ornaments"] else { throw LightError("no_plugin","This pack has no ornaments.") }
        let designs = try PaperOrnament.decode(raw)
        var samples = [Object]()
        for d in designs {
            for j in 0..<d.copies {
                let p = d.pose(time,copy:j)
                samples.append(["name":d.name,"copy":j,"anchor":d.driftAnchor ? "snow":"screen",
                                "phase":p.time,"x":p.x,"y":p.y,"scale":p.scale,"degrees":p.angle,"opacity":p.alpha])
            }
        }
        return ["ok":true,"plugin":identifier,"seconds":time,"id":file.id,"poses":samples,
                "coordinates":"Normalized from the lower left before the snow-height offset."]
    }
}

extension CLI {
    mutating func plugin() throws -> Object {
        switch try next() {
        case "list": try finished(); return ["ok":true,"plugins":[PaperLibrary.description,GlassLibrary.description,SceneRecipe.description]]
        case "schema":
            let kind = try only()
            if kind==SceneRecipe.identifier { return SceneRecipe.schema }
            if kind==GlassLibrary.id {
                var schema=Catalog.byKey["bulbPath"]!.schema
                schema["$schema"]="https://json-schema.org/draft/2020-12/schema"
                return schema
            }
            try requirePaper(kind)
            var shape = PaperOrnament.schema
            shape["$schema"] = "https://json-schema.org/draft/2020-12/schema"
            shape["title"] = "Animated paper cutouts"
            return shape
        case "new":
            let kind = try next()
            if kind==SceneRecipe.identifier {
                let id=try next(),out=try file(only())
                return try SceneRecipe.start(id:id,store:store,to:out)
            }
            if kind==GlassLibrary.id {
                let id=try next(), path=try only()
                return try GlassLibrary.newPack(shape:"bell",id:id,to:file(path))
            }
            try requirePaper(kind)
            let id = try next()
            let path = try only()
            return try PaperLibrary.newPack(id:id,to:file(path))
        case "sample":
            guard let seconds = Double(try option("--at") ?? "0") else { throw usage("Expected seconds after --at.") }
            let path = try only()
            return try PaperLibrary.timeline(file:file(path),at:seconds)
        default: throw usage("Try lights help plugin.")
        }
    }
    private func requirePaper(_ id:String) throws {
        guard id == PaperLibrary.identifier else {
            throw LightError("unknown_plugin","Choose an engine from lights plugin list.","plugin")
        }
    }
}
