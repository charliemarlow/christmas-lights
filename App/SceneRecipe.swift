import Foundation

/// A recipe resolves data already installed on this Mac. The output is an
/// ordinary format-1 pack with no dependencies on its sources.
struct SceneRecipe {
    struct Layer {
        let id,title:String
        let off:Object?
        init(_ id:String,_ title:String,_ off:Object?=nil) { self.id=id;self.title=title;self.off=off }
        var keys:[String] { groups[id] ?? [] }
        var summary:Object { ["id":id,"title":title,"keys":keys,"canTurnOff":off != nil] }
        func select(_ values:Object)->Object {
            var selected=Object()
            for key in keys where values[key] != nil { selected[key]=values[key] }
            return selected
        }
    }
    static let identifier="mix/1"
    static let layers=[
        Layer("glass","Glass & spacing"),
        Layer("lights","Color, glow & cord",["lightsEdgeMask":0]),
        Layer("twinkle","Twinkle",["steady":true]),
        Layer("sky","Night sky"),
        Layer("weather","Snow & weather",["snowfall":false]),
        Layer("landscape","Hills & trees",["terrain":false,"forest":false]),
        Layer("riders","Riders",["riders":0]),
        Layer("hearth","Hearth & fire",["hearth":false]),
        Layer("village","Village",["village":false]),
        Layer("sleigh","Sleigh",["santa":false]),
        Layer("paper","Paper theatre",["ornaments":[]]),
        Layer("celestial","Moon & aurora",["aurora":false,"meteorRate":0,"moon":false]),
        Layer("railway","Railway",["railway":false])
    ]
    static let groups:[String:[String]] = {
        var keys=[String:[String]]()
        for spec in Catalog.items where spec.keepsake {
            let name:String
            switch spec.group {
            case "Lights":
                name=["bulbPath","bulbShape","bulbSpacing","bulbSize"].contains(spec.key) ? "glass":"lights"
            case "Cord": name="lights"
            case "Animation": name="twinkle"
            case "Night sky": name="sky"
            case "Northern lights": name="celestial"
            case "Railway": name="railway"
            case "Snow","Winter weather","Snow physics":name="weather"
            case "Landscape":name="landscape"
            case "Ski patrol":name="riders"
            case "Hearth","Fire":name="hearth"
            case "Village":name="village"
            case "Sleigh":name="sleigh"
            case "Paper theatre":name="paper"
            default: continue
            }
            keys[name,default:[]].append(spec.key)
        }
        return keys.mapValues { $0.sorted() }
    }()
    static var description:Object {
        ["id":identifier,"title":"Scene mixer","kind":"recipe","code":false,"maxLayers":layers.count,
         "template":"lights plugin new mix/1 ID NEW.json","settings":groups]
    }
    static func layerSchema()->Object {
        var properties=Object()
        for layer in layers {
            let options=layer.off==nil ? ["@default"]:["@default","@off"]
            properties[layer.id]=["title":layer.title,"type":"string",
                                  "oneOf":[["pattern":Pack.idPattern],["enum":options]] as [Object],
                                  "x-keys":layer.keys] as Object
        }
        return ["type":"object","minProperties":1,"maxProperties":layers.count,"additionalProperties":false,"properties":properties]
    }
    static var schema:Object {
        var overrides=Object()
        for key in groups.values.flatMap({$0}) { overrides[key]=Catalog.byKey[key]!.schema }
        let fields:Object=[
            "format":["const":identifier],
            "id":["type":"string","pattern":Pack.idPattern],
            "name":["type":"string","minLength":1,"maxLength":60,"pattern":"^[^\\u0000-\\u001f\\u007f-\\u009f]+$"] as Object,
            "note":["type":"string","maxLength":200,"pattern":"^[^\\u0000-\\u001f\\u007f-\\u009f]*$"] as Object,
            "layers":layerSchema(),
            "settings":["type":"object","additionalProperties":false,"properties":overrides] as Object,
            "pins":["type":"object","maxProperties":layers.count,"propertyNames":["pattern":Pack.idPattern],
                    "additionalProperties":["type":"string","pattern":"^[0-9a-f]{64}$"]] as Object
        ]
        return ["$schema":"https://json-schema.org/draft/2020-12/schema","title":"Christmas Lights scene recipe",
                "type":"object","additionalProperties":false,"properties":fields,"required":["format","id","name","layers"]]
    }
    let id:String,name:String,note:String
    let choices:[String:String],pins:[String:String]
    let overrides:Object
    var sources:Set<String> { Set(choices.values.filter{ !$0.hasPrefix("@") }) }
    init(_ doc:Object)throws {
        let allowed:Set<String>=["format","id","name","note","layers","pins","settings"]
        if let extra=doc.keys.sorted().first(where:{ !allowed.contains($0) }) { throw LightError("unknown_field","Unknown recipe property \(extra).",extra) }
        guard doc["format"] as? String == Self.identifier else { throw LightError("version","Expected mix/1.","format") }
        var base=doc
        for key in ["layers","pins"] { base.removeValue(forKey:key) }
        base["format"]=1
        if base["settings"]==nil { base["settings"]=Object() }
        let parsed=try Pack(base)
        id=parsed.id;name=parsed.name;note=parsed.note;overrides=parsed.settings
        let keys=Set(Self.groups.values.flatMap{$0})
        for key in overrides.keys.sorted() where !keys.contains(key) {
            throw LightError("restricted_setting","Recipes cannot change \(key).",key)
        }
        guard let choices=doc["layers"] as? [String:String],!choices.isEmpty,choices.count<=Self.layers.count else {
            throw LightError("invalid_layers","Choose at least one layer using a local pack ID.","layers")
        }
        for id in choices.keys.sorted() {
            guard let layer=Self.layers.first(where:{$0.id==id}) else { throw LightError("unknown_layer","Unknown layer \(id). Use lights mix layers.",id) }
            let source=choices[id]!
            if source=="@default" || (source=="@off" && layer.off != nil) { continue }
            guard Pack.validID(source) else { throw LightError("invalid_source","Use a local pack ID or a supported reset.",id) }
        }
        self.choices=choices
        guard let pins=(doc["pins"] ?? [String:String]()) as? [String:String] else { throw LightError("invalid_pins","Use a map of pack IDs to revisions.","pins") }
        self.pins=pins
        if doc["pins"] != nil {
            guard Set(pins.keys)==sources, pins.values.allSatisfy({ $0.utf8.count==64 && $0.range(of:"^[a-f0-9]{64}$",options:.regularExpression) != nil }) else {
                throw LightError("invalid_pins","Pin every named pack once or omit pins.","pins")
            }
        }
    }
    init(name:String,id:String,choices:[String:String],settings:Object=[:])throws {
        try self.init(["format":Self.identifier,"name":name,"id":id,"layers":choices,"settings":settings])
    }
    func encoded(pinning revisions:[String:String]?=nil)throws->Object {
        var doc:Object=["format":Self.identifier,"name":name,"id":id,"layers":choices]
        if !note.isEmpty { doc["note"]=note }
        if !overrides.isEmpty { doc["settings"]=overrides }
        if let revisions { doc["pins"]=revisions }
        _=try Documents.encoded(doc)
        return doc
    }
    struct Result {
        let pack:Pack
        let pins:[String:String]
        let origins:[String:String]
        let stale:[String]
        func report(over look:Look)->Object {
            let merged=Look(look.values.merging(pack.settings){ _,v in v })
            let changed=pack.settings.keys.sorted().filter { jsonString(look.values[$0]!) != jsonString(merged.values[$0]!) }
            var notices=[String]()
            if !merged.flag("snowfall") {
                if merged.flag("forest") || merged.flag("terrain") || merged.int("riders")>0 { notices.append("Turn on snowfall for the landscape and riders.") }
            } else if merged.number("snowDriftDepth")<2.5 && (merged.flag("forest") || merged.int("riders")>0) {
                notices.append("Increase drift depth to let trees grow and riders settle.")
            }
            if merged.flag("branchSnow") && !merged.flag("forest") { notices.append("Turn on the forest to catch snow on branches.") }
            if merged.int("lightsEdgeMask")==0 { notices.append("No border lights are selected.") }
            return ["ok":true,"id":pack.id,"settings":pack.settings,"sources":pins,"origins":origins,
                    "stale":stale,"changed":changed,"notices":notices]
        }
    }
    func resolve(_ store:WorkshopStore,reviewChanges:Bool=false)throws->Result {
        var packs=[String:PackFile]()
        for id in sources.sorted() { packs[id]=try store.packFile(id) }
        let revisions=packs.mapValues(\.revision)
        let stale=pins.keys.filter { pins[$0] != revisions[$0] }.sorted()
        if let one=stale.first,!reviewChanges {
            throw LightError("source_changed","Pack \(one) changed. Review it with lights mix inspect before refreshing the recipe.",one)
        }
        var patch=Object()
        var origins=[String:String]()
        for layer in Self.layers {
            guard let source=choices[layer.id] else { continue }
            let part:Object
            switch source {
            case "@default": part=layer.select(Catalog.defaults)
            case "@off": part=layer.off ?? [:]
            default:
                guard let value=packs[source] else { throw LightError("not_found","No source named \(source).",layer.id) }
                part=layer.select(value.item.settings)
            }
            guard !part.isEmpty else { throw LightError("empty_layer","\(source) supplies no \(layer.title.lowercased()) controls.",layer.id) }
            for (key,value) in part {
                patch[key]=value
                origins[key]=source
            }
        }
        for (key,value) in overrides { patch[key]=value;origins[key]="@override" }
        let out=try Pack(["id":id,"name":name,"note":note,"format":1,"settings":patch])
        _=try Documents.encoded(out.document)
        return Result(pack:out,pins:revisions,origins:origins,stale:stale)
    }
    static func options(_ store:WorkshopStore)throws->Object {
        var result=[[String:Any]]()
        for id in try store.packIDs() {
            do {
                let file=try store.packFile(id)
                let parts=layers.filter { !$0.select(file.item.settings).isEmpty }.map(\.id)
                result.append(["id":id,"revision":file.revision,"layers":parts])
            } catch { result.append(["id":id,"error":String(describing:error)]) }
        }
        return ["ok":true,"layers":layers.map(\.summary),"sources":result]
    }
    static func example(id:String)throws->Self {
        try Self(name:"Sugarplum Crossing",id:id,choices:[
            "glass":"carillon","lights":"carillon","twinkle":"carillon","sky":"powder-day",
            "weather":"winter-gale","landscape":"fir-run","riders":"fir-run","village":"bell-street",
            "sleigh":"midnight-mail","hearth":"@off","paper":"@off"
        ],settings:["riders":2,"villageCount":3,"santaTeam":3,"snowWind":26,
                    "hillHeight":0.54,"santaScale":0.88,"santaAltitude":0.735,"forestDensity":25,
                    "bulbSpacing":39,"bulbSize":1.55,"cordSag":2,"snowCrystal":0.47])
    }
    static func start(id:String,store:WorkshopStore,to path:URL)throws->Object {
        let recipe=try example(id:id)
        let resolved=try recipe.resolve(store)
        try Documents.create(recipe.encoded(pinning:resolved.pins),path)
        return ["ok":true,"id":recipe.id,"file":path.path,"sources":resolved.pins]
    }
}

extension CLI {
    mutating func mixCommand()throws->Object {
        let op=try next()
        if op=="layers" { try finished();return try SceneRecipe.options(store) }
        if op=="new" {
            let id=try next(),out=try file(next())
            let title=try option("--name") ?? id
            var sources=[String:String]()
            while let part=args.first,part != "--set" {
                let pair=try next().split(separator:"=",maxSplits:1,omittingEmptySubsequences:false)
                guard pair.count==2 else { throw usage("Use layer=pack pairs followed by optional --set KEY VALUE.") }
                let key=String(pair[0])
                guard sources[key]==nil else { throw LightError("duplicate_key","Supply each layer once.",key) }
                sources[key]=String(pair[1])
            }
            if !args.isEmpty { _=try next();if args.isEmpty { throw usage("Choose at least one setting after --set.") } }
            let recipe=try SceneRecipe(name:title,id:id,choices:sources,settings:try patch())
            let result=try recipe.resolve(store)
            let doc=try recipe.encoded(pinning:result.pins)
            try Documents.create(doc,out)
            return ["ok":true,"id":id,"sources":result.pins,"file":out.path]
        }
        guard ["build","preview","refresh","inspect","validate"].contains(op) else { throw usage("Use lights help mix.") }
        let source=try file(next())
        let target=["build","preview","refresh"].contains(op) ? try file(next()):nil
        let time=op=="preview" ? try option("--at") ?? "6.25":"0"
        let expected=try option("--if-match")
        try finished()
        guard let seconds=Double(time),seconds.isFinite,(0...30).contains(seconds) else { throw usage("Choose 0–30 seconds.") }
        guard let bytes=try Documents.read(source) else { throw LightError("not_found","No recipe.") }
        let recipe=try SceneRecipe(Documents.parse(bytes))
        let result=try recipe.resolve(store,reviewChanges:op=="inspect" || op=="refresh")
        let fingerprint=Documents.digest(try jsonData(["recipe":Documents.digest(bytes),"sources":result.pins] as Object,pretty:false))
        if op=="refresh" && expected==nil { throw LightError("revision_required","Review mix inspect and include its planRevision.") }
        if let expected,expected != fingerprint { throw LightError("conflict","Recipe or source changed. Review it again.") }
        let state=try store.read()
        var info=result.report(over:state.look)
        info["planRevision"]=fingerprint
        info["profileRevision"]=state.revision
        info["pinned"]=recipe.pins.count==recipe.sources.count
        if let target {
            if op=="build" { try Documents.create(result.pack.document,target) }
            else if op=="refresh" { try Documents.create(recipe.encoded(pinning:result.pins),target) }
            else {
                let look=Look(state.look.values.merging(result.pack.settings){ _,v in v })
                try Studio.render(look:look,width:604,height:266,time:seconds,scale:2,to:target)
            }
            info["file"]=target.path
        }
        return info
    }
}
