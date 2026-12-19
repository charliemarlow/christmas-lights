import AppKit

enum GlassLibrary {
    static let id="glass/1"
    static var description:Object {
        ["id":id,"setting":"bulbPath","type":"declarative","packFormat":1,
         "entryPoints":["Workshop","preview","desktop","saver","glass proof"],
         "permissions":[String](),"limits":["commands":64,"minimum":-6,"maximum":6],
         "templates":GlassOutline.ids,"template":"lights plugin new glass/1 ID NEW.json"]
    }
    static func newPack(shape:String,id:String,to url:URL)throws ->Object {
        try Pack.validateID(id)
        guard let i=GlassOutline.ids.firstIndex(of:shape) else { throw LightError("no_shape","Choose a design from lights glass list.") }
        let outline=try GlassOutline.example(i)
        let pack=try Pack(["format":1,"id":id,"name":id.replacingOccurrences(of:"-",with:" ").capitalized,
                           "settings":["bulbPath":outline.parts]])
        try Documents.create(pack.document,url)
        return ["ok":true,"plugin":Self.id,"file":url.path,"pack":pack.summary,"glass":outline.info]
    }
}

extension CLI {
    mutating func glass() throws ->Object {
        let operation=try next()
        switch operation {
        case "list":
            try finished()
            let list=zip(GlassOutline.ids,GlassOutline.names).map { ["id":$0.0,"name":$0.1] }
            return ["ok":true,"designs":list,"coordinates":"Rows and point pairs start at 0. The positive y axis points away from the cord."]
        case "new":
            let kind=try next(), id=try next(), output=try only()
            return try GlassLibrary.newPack(shape:kind,id:id,to:file(output))
        case "inspect","proof":
            let destination=operation=="proof" ? try onlyPath():nil
            let path=try option("--file"),pack=try option("--pack"),shape=try option("--shape")
            guard [path,pack,shape].compactMap({ $0 }).count<=1 else { throw usage("Use one source for your glass.") }
            try finished()
            var look=try store.read().look
            if let raw=path {
                let doc=try Documents.load(file(raw))
                if doc["id"] != nil { look=Look(look.values.merging(try Pack(doc).settings) { _,v in v }) }
                else { look=Look(try Documents.settings(doc)) }
            } else if let pack {
                look=Look(look.values.merging(try store.pack(pack).settings){ _,v in v })
            } else if let shape {
                guard let i=GlassOutline.ids.firstIndex(of:shape) else { throw LightError("no_shape","Choose a design from lights glass list.") }
                look=Look(look.values.merging(["bulbPath":try GlassOutline.example(i).parts]){ _,v in v })
            }
            let outline=try GlassOutline(look:look)
            var result:Object=["ok":true,"glass":outline.info,"palette":look.values["bulbPalette"]!]
            if let destination {
                try Studio.write(GlassOutline.proof(look),to:destination)
                result["file"]=destination.path
            }
            return result
        case "move","split","remove","curve","mirror":
            let url=file(try next())
            let pack=try Pack(Documents.load(url))
            guard pack.settings["bulbPath"] != nil || pack.settings["bulbShape"] != nil else {
                throw LightError("no_glass","This pack does not describe a bulb.")
            }
            let current=try GlassOutline(look:Look(pack.settings))
            let edited:GlassOutline
            func numeric(_ word:String)throws ->Double {
                guard let x=Double(word),x.isFinite else { throw LightError("usage","Use finite numbers for outline coordinates.") }
                return x
            }
            func integer(_ word:String)throws ->Int {
                guard let n=Int(word) else { throw LightError("usage","Use a whole number for a point or row.") }
                return n
            }
            switch operation {
            case "mirror": edited=try current.mirrored()
            case "split": edited=try current.splitting(integer(next()),at:numeric(next()))
            case "curve": edited=try current.replacing(integer(next()),degree:integer(next()))
            case "remove": edited=try current.removing(integer(next()))
            default:
                let ref=GlassOutline.Point(segment:try integer(next()),pair:try integer(next()))
                edited=try current.moving(ref,to:CGPoint(x:numeric(next()),y:numeric(next())))
            }
            let output=file(try only())
            var doc=pack.document
            doc["settings"]=pack.settings.merging(["bulbPath":edited.parts]) { _,v in v }
            let valid=try Pack(doc)
            try Documents.create(valid.document,output)
            return ["ok":true,"file":output.path,"pack":valid.summary,"glass":edited.info]
        default: throw usage("Use lights help glass.")
        }
    }
}

extension GlassOutline {
    func mirrored()throws ->Self {
        try Self(parts.map { row in row.enumerated().map { i,n in i%2==0 ? -n:n } })
    }
}
