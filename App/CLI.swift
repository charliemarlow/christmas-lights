import AppKit
import Foundation

struct CLI {
    static let version = HolidayResources.bundle.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "dev"
    static let commands = [
        "inspect", "doctor [--prefix ABSOLUTE_HOME]", "schema [pack]", "get KEY", "set KEY VALUE [KEY VALUE ...]", "validate FILE",
        "export [NEW_FILE]", "import FILE --if-match REV", "reset --if-match REV", "history", "rollback [ID] --if-match REV",
        "preset list", "preset save ID", "preset show ID", "preset apply ID --if-match REV", "preset remove ID",
        "pack list", "pack validate FILE", "pack install FILE", "pack show ID", "pack apply ID [--pack-revision PACK_REV]", "pack remove ID",
        "pack inspect ID", "pack export ID NEW.json", "pack replace FILE --if-match PACK_REV [--dry-run]",
        "pack restore ID SNAPSHOT --if-match PACK_REV [--dry-run]",
        "preview NEW.png [--pack ID | --file FILE | --preset ID] [--at SECONDS] [--width W --height H --scale 1|2] [KEY VALUE ...]",
        "film NEW.png [--pack ID | --file FILE | --preset ID] [--at START --duration SECONDS --fps FPS --width W --height H] [KEY VALUE ...]",
        "filmstrip NEW.png [--pack ID | --file FILE | --preset ID] [--at START --duration SECONDS] [KEY VALUE ...]",
        "compatibility list",
        "compatibility inspect VERSION [--preset ID | --pack ID | --file SETTINGS.json]",
        "compatibility export VERSION NEW.json [--preset ID | --pack ID | --file SETTINGS.json]",
        "compatibility proof VERSION NEW.png [--preset ID | --pack ID | --file SETTINGS.json]",
        "compatibility prepare VERSION --if-match REV [--dry-run]",
        "compatibility restore BACKUP --if-match REV [--keep-changes] [--allow-sound] [--dry-run]",
        "railway sample [--pack ID | --file FILE | --preset ID] [--at SECONDS] [--width N --height N] [KEY VALUE ...]",
        "mix layers","mix new ID NEW.json LAYER=PACK ... [--name TITLE] [--set KEY VALUE ...]",
        "mix inspect RECIPE","mix validate RECIPE","mix preview RECIPE NEW.png [--at SECONDS]",
        "mix build RECIPE NEW.json [--if-match PLAN_REV]","mix refresh RECIPE NEW.json --if-match PLAN_REV",
        "plugin schema mix/1","plugin new mix/1 ID NEW.json",
        "glass list", "glass new DESIGN ID NEW.json", "glass inspect [--pack ID | --file FILE | --shape DESIGN]",
        "glass proof NEW.png [--pack ID | --file FILE | --shape DESIGN]",
        "glass move FILE ROW PAIR X Y NEW.json", "glass split FILE ROW FRACTION NEW.json",
        "glass curve FILE ROW DEGREE NEW.json", "glass remove FILE ROW NEW.json", "glass mirror FILE NEW.json",
        "plugin list", "plugin schema glass/1", "plugin new glass/1 ID NEW.json", "plugin schema paper/1", "plugin new paper/1 ID NEW.json", "plugin sample FILE [--at SECONDS]",
        "album list", "album card VERSION NEW.png", "album sheet NEW.png [--page NUMBER]", "album spread VERSION NEW.png", "mcp [--allow-edits]", "mcp config [--allow-edits]"
    ]
    let store: WorkshopStore
    var args: [String]
    var expected: String?
    var dry = false
    init(_ args: [String], store: WorkshopStore = WorkshopStore()) {
        self.args = args
        self.store = store
    }

    static func main(_ arguments: [String]) -> Never {
        do {
            if arguments == ["mcp","config"] || arguments == ["mcp","config","--allow-edits"] {
                let url = HolidayResources.bundle.bundleURL.appendingPathComponent("Contents/MacOS/lights")
                let command: Object = ["command":url.path, "args":arguments.count == 3 ? ["mcp","--allow-edits"] : ["mcp"]]
                try emit(["mcpServers":["christmas-lights":command]])
                exit(0)
            }
            if arguments == ["mcp"] || arguments == ["mcp","--allow-edits"] {
                try LightsServer(edits:arguments.count == 2).serve()
                exit(0)
            }
            var cli = CLI(arguments)
            if arguments.isEmpty || ["help","-h","--help"].contains(arguments[0]) || arguments.contains("--help") {
                var topic = arguments.filter { !["help","-h","--help","--json"].contains($0) }.joined(separator: " ")
                if topic == "lights" { topic = "" }
                let matches = commands.filter { topic.isEmpty || $0.hasPrefix(topic) }
                guard !matches.isEmpty else { throw LightError("usage","No help topic \(topic). Try lights help.") }
                if arguments.contains("--json") { try emit(["ok":true,"version":version,"commands":matches,"flags":["--dry-run","--if-match REV","--json"]]) }
                else {
                    print("Christmas Lights \(version)   ✶   local workshop\n")
                    matches.forEach { print("  lights " + $0) }
                    print("""

                    Reads and edits return JSON. Errors go to stderr with a nonzero exit.
                    Use --dry-run with settings mutations. Use --if-match REV to guard
                    an edit against stale state. Replacements and rollback require it.
                    Get REV from inspect. Preview writes one new PNG and changes nothing.
                    Railway sample uses the same defaults as preview (880 × 456 at 3 s).
                    Film makes a silent looping animated PNG. Filmstrip prints three frames.
                    Start at 0–30 seconds, choose 1–8 whole seconds and 6–30 fps.
                    Limit 120 frames and 40 million total pixels, up to 1024 × 624.
                    Pass strings literally, booleans as true or false and arrays as JSON.
                    Use CHRISTMAS_LIGHTS_HOME=/absolute/folder for isolated settings.
                    Pack replacement and restore use the PACK_REV from pack inspect.
                    They change installed data only. Applying a look is a separate step.
                    mcp serves local JSON-RPC on stdio. It is read-only by default.
                    --allow-edits adds preview-bound apply and undo for appearance settings.
                    mcp config prints a local mcpServers JSON entry without editing other apps.
                    """)
                }
                exit(0)
            }
            if arguments == ["--version"] || arguments == ["version"] {
                try emit(["ok":true,"version":version]); exit(0)
            }
            try cli.checkEnvironment()
            let result = try cli.run()
            try emit(result)
            exit(0)
        } catch {
            let problem = (error as? LightError) ?? LightError("io", error.localizedDescription)
            FileHandle.standardError.write(Data((jsonString(problem.json) + "\n").utf8))
            exit(problem.code == "conflict" || problem.code == "busy" ? 3 : 2)
        }
    }
    private static func emit(_ object: Object) throws {
        var bytes = try jsonData(object)
        bytes.append(10)
        FileHandle.standardOutput.write(bytes)
    }
    func checkEnvironment() throws {
        if ProcessInfo.processInfo.environment["CHRISTMAS_LIGHTS_HOME"] != nil && !store.fixture {
            throw LightError("home","Use an absolute isolated directory for CHRISTMAS_LIGHTS_HOME.")
        }
    }
    func usage(_ msg: String = "Check lights help for command syntax.") -> LightError { LightError("usage",msg) }
    mutating func option(_ name: String) throws -> String? {
        guard let i = args.firstIndex(of:name) else { return nil }
        guard i+1 < args.count else { throw usage("Missing value for \(name).") }
        let value = args[i+1]
        args.removeSubrange(i...i+1)
        return value
    }
    mutating func flag(_ name: String) -> Bool {
        guard let i = args.firstIndex(of:name) else { return false }
        args.remove(at:i)
        return true
    }
    mutating func next() throws -> String {
        guard !args.isEmpty else { throw usage("Missing argument. Check lights help.") }
        return args.removeFirst()
    }
    mutating func only() throws -> String {
        let one = try next()
        try finished()
        return one
    }
    func finished() throws {
        guard args.isEmpty else { throw usage("Unexpected argument \(args[0]).") }
    }
    mutating func previewSource() throws -> (look:Look, revision:String) {
        let packID = try option("--pack"), path = try option("--file"), preset = try option("--preset")
        guard [packID,path,preset].compactMap({$0}).count <= 1 else { throw usage("Choose one preview source.") }
        let state = try store.read()
        var look = state.look
        if let packID { look = Look(look.values.merging(try store.pack(packID).settings) { _, new in new }) }
        if let preset { look = Look(try store.preset(preset)) }
        if let path {
            let doc = try Documents.load(file(path))
            if doc["format"] as? String == SceneRecipe.identifier {
                let item=try SceneRecipe(doc).resolve(store).pack
                look=Look(look.values.merging(item.settings){ _,v in v })
            } else if doc["id"] != nil { look = Look(look.values.merging(try Pack(doc).settings) { _, new in new }) }
            else { look = Look(try Documents.settings(doc)) }
        }
        return (look,state.revision)
    }
    mutating func patch() throws -> Object {
        var edit: Object = [:]
        while !args.isEmpty {
            let pair = try next().split(separator:"=",maxSplits:1,omittingEmptySubsequences:false)
            let key = String(pair[0])
            guard let spec = Catalog.byKey[key] else { throw LightError("unknown_key","Unknown setting \(key). See lights schema.",key) }
            guard edit[key] == nil else { throw LightError("duplicate_key","Duplicate setting \(key).",key) }
            let text = try pair.count == 2 ? String(pair[1]) : next()
            edit[key] = try spec.parse(text)
        }
        return edit
    }
    func apply(_ values: Object, replacing: Bool = false) throws -> Object {
        let now = try store.read()
        if replacing && !dry && expected == nil { throw LightError("revision_required","Run inspect, then use --if-match with that revision.") }
        if let expected, expected != now.revision { throw LightError("conflict","Settings changed. Inspect again.") }
        let desired = Look(replacing ? values : now.look.values.merging(values) { _,b in b })
        let keys = desired.values.keys.sorted().filter { jsonString(desired.values[$0]!) != jsonString(now.look.values[$0]!) }
        var result: Object = ["ok":true,"changed":keys,"dryRun":dry,"revision":now.revision]
        if dry {
            _ = try Documents.encoded(desired.document)
            result["settings"] = desired.values
        }
        else {
            let written = try store.save(values,replacing:replacing,expected:now.revision)
            result["revision"] = written.revision
        }
        return result
    }
    func file(_ path: String) -> URL { URL(fileURLWithPath:path).standardizedFileURL }
    mutating func run() throws -> Object {
        _ = flag("--json")
        let command = try next()
        if ["set","import","reset","rollback"].contains(command) || (["preset","pack"].contains(command) && args.first == "apply") {
            dry = flag("--dry-run")
            expected = try option("--if-match")
        }
        switch command {
        case "compatibility": return try compatibilityCommand()
        case "railway": return try railway()
        case "mix": return try mixCommand()
        case "glass": return try glass()
        case "plugin": return try plugin()
        case "doctor":
            let path = try option("--prefix") ?? FileManager.default.homeDirectoryForCurrentUser.path
            try finished()
            guard path.hasPrefix("/") && path != "/" else { throw usage("Use the absolute prefix from install.sh.") }
            return LocalDoctor.report(store:store,prefix:file(path))
        case "inspect":
            try finished()
            let state = try store.read()
            return ["ok":true,"version":Self.version,"revision":state.revision,"file":store.location.path,
                    "source":state.exists ? "file" : store.fixture ? "defaults" : "defaults + legacy preferences",
                    "settings":state.look.values,"format":1,"features":["preview","film","filmstrip","packs","presets","history","album","mcp","hearth","village","sleigh","paper/1","glass/1","weather","compatibility","keepsakes","mix/1","northern-lights","railway"]]
        case "schema":
            let forPack = args == ["pack"]
            if !forPack { try finished() }
            return Catalog.schema(pack:forPack)
        case "get":
            let key = try only(), current = try store.read()
            guard let value = current.look.values[key] else { throw LightError("unknown_key","Unknown setting \(key).",key) }
            return ["ok":true,"key":key,"value":value,"revision":current.revision]
        case "set":
            guard !args.isEmpty else { throw usage("Supply one or more KEY VALUE pairs.") }
            return try apply(patch())
        case "validate","import":
            let data = try Documents.settings(Documents.load(file(only())))
            if command == "validate" { return ["ok":true,"format":1,"keys":data.keys.sorted()] }
            return try apply(data,replacing:true)
        case "export":
            let current = try store.read()
            if args.isEmpty { return current.look.document }
            let path = try only()
            try Documents.create(current.look.document,file(path))
            return ["ok":true,"file":path,"revision":current.revision]
        case "reset":
            try finished()
            return try apply([:],replacing:true)
        case "history":
            try finished()
            return ["ok":true,"history":Array(try store.historyIDs().reversed()),"revision":try store.read().revision]
        case "rollback":
            let id = try args.isEmpty ? store.historyIDs().last : only()
            guard let id else { throw LightError("empty_history","No snapshots yet.") }
            return try apply(store.preset(id,history:true),replacing:true)
        case "preset":
            let op = try next()
            if op == "list" { try finished(); return ["ok":true,"presets":try store.names(in:store.presets)] }
            let id = try only()
            switch op {
            case "show": return ["ok":true,"id":id,"settings":try store.preset(id)]
            case "save": try store.savePreset(id)
            case "apply": return try apply(store.preset(id),replacing:true)
            case "remove": try store.remove(id,isPack:false)
            default: throw usage()
            }
            return ["ok":true,"id":id]
        case "pack":
            let op = try next()
            if op == "list" {
                try finished()
                let list: [Object] = try store.packIDs().map { id in
                    do {
                        var details = try store.pack(id).summary
                        details["builtIn"] = store.builtin(id)
                        return details
                    } catch { return ["id":id,"error":String(describing:error)] }
                }
                return ["ok":true,"packs":list]
            }
            if op == "replace" || op == "restore" {
                let dryRun=flag("--dry-run")
                let revision=try option("--if-match")
                let target:PackFile
                if op=="replace" {
                    let path=try only()
                    target=try PackFile(file(path))
                } else {
                    let id=try next()
                    let name=try only()
                    target=try store.snapshot(id,name)
                }
                return try store.replacePack(target,expected:revision,dry:dryRun)
            }
            if op == "export" {
                let id=try next()
                let path=try only()
                let item=try store.packFile(id)
                try Documents.createBytes(item.data,file(path))
                return ["ok":true,"id":id,"revision":item.revision,"file":path]
            }
            let packRevision = op=="apply" ? try option("--pack-revision") : nil
            let value = try only()
            switch op {
            case "inspect": return try store.packInfo(value)
            case "validate","install":
                let pack = try Pack(Documents.load(file(value)))
                if op == "install" { try store.install(pack) }
                return ["ok":true,"pack":pack.summary,"installed":op == "install"]
            case "show": return try store.pack(value).document
            case "apply":
                let file=try store.packFile(value)
                if let packRevision, file.revision != packRevision {
                    throw LightError("conflict","Pack changed since preview. Inspect it again.")
                }
                return try apply(file.item.settings)
            case "remove": try store.remove(value,isPack:true); return ["ok":true,"id":value]
            default: throw usage()
            }
        case "preview","film","filmstrip":
            let out = try onlyPath()
            let state=try previewSource()
            var look=state.look
            if command != "preview" {
                guard let start=Double(try option("--at") ?? "3"),
                      let duration=Int(try option("--duration") ?? "3") else { throw usage("Supply a start and whole-second duration.") }
                var info:Object=["ok":true,"file":out.path,"revision":state.revision]
                guard !FileManager.default.fileExists(atPath:out.path) else { throw LightError("cannot_create","Choose a new PNG file.") }
                if command=="filmstrip" {
                    let spec=try Filmstrip(start:start,duration:duration)
                    look=Look(look.values.merging(try patch()){ _,v in v })
                    try Studio.write(spec.render(look:look),to:out)
                    info.merge(["times":spec.times,"format":"png","width":1208,"height":532]) { _,v in v }
                } else {
                    guard let fps=Int(try option("--fps") ?? "12"),
                          let width=Int(try option("--width") ?? "480"),
                          let height=Int(try option("--height") ?? "270") else { throw usage("Choose integer width, height and fps.") }
                    let spec=try Film(start:start,duration:duration,fps:fps,width:width,height:height)
                    look=Look(look.values.merging(try patch()){ _,v in v })
                    try Studio.write(spec.render(look:look),to:out)
                    info.merge(spec.info) { _,v in v }
                }
                return info
            }
            guard let t = Double(try option("--at") ?? "3"), t.isFinite, (0...120).contains(t),
                  let w = Int(try option("--width") ?? "880"), (260...1920).contains(w),
                  let h = Int(try option("--height") ?? "456"), (160...1080).contains(h),
                  let scale = Int(try option("--scale") ?? "2"), (1...2).contains(scale) else {
                throw usage("Use 0–120 seconds, 260–1920 × 160–1080 points and scale 1 or 2.")
            }
            look = Look(look.values.merging(try patch()) { _, new in new })
            try Studio.render(look:look,width:w,height:h,time:t,scale:scale,to:out)
            return ["ok":true,"file":out.path,"width":w*scale,"height":h*scale,"time":t,"revision":state.revision]
        case "album":
            switch try next() {
            case "list": try finished(); return ["ok":true,"cards":Album.entries.map(\.json),"pages":FamilyAlbum.pages,"pageSize":FamilyAlbum.perPage]
            case "spread":
                let version=try next(), url=try onlyPath()
                try finished()
                try Studio.write(FamilyAlbum.spread(through:version),to:url)
                return ["ok":true,"file":url.path,"through":version]
            case "sheet":
                let url=try onlyPath()
                guard let number=Int(try option("--page") ?? "1") else { throw usage("Page numbers start at 1.") }
                try finished()
                try Studio.write(FamilyAlbum.indexPNG(page:number),to:url)
                let cards=FamilyAlbum.slots(number-1).map { Album.entries[$0.0].version }
                return ["ok":true,"file":url.path,"page":number,"versions":cards]
            case "card":
                let version = try next(), url = try onlyPath()
                try finished()
                try Album.render(version:version,to:url)
                return ["ok":true,"file":url.path,"version":version]
            default: throw usage()
            }
        default: throw usage("Unknown command \(command). Use lights help.")
        }
    }
    mutating func onlyPath() throws -> URL {
        let url = file(try next())
        guard url.pathExtension.lowercased() == "png" else { throw usage("Use a new file ending in .png.") }
        return url
    }
}
