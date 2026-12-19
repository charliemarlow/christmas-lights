import Foundation
import Darwin

// This table records the actual, archived settings schemas. No older binary
// or downloaded program needs to run to make a compatible settings file.
struct Compatibility {
    static let introduced:[String:[String]]=[
        "2.0":[
            "bulbBrightness","bulbPalette","bulbPath","bulbShape","bulbSize","bulbSpacing",
            "cardSeconds","cordBounce","cordColor","cordSag","cordTension","cordWidth",
            "eraserDelay","eraserEnabled","eraserRadius","filamentCool","filamentHeat","glowOpacity",
            "glowRadius","lightsEdgeMask","lightsPowered","lightsTheme","showCards","skyBottom",
            "skyTop","snowColor","snowDensity","snowDriftDepth","snowFallSpeed","snowFlakeSize",
            "snowHoldShift","snowOpacity","snowTool","snowToolSize","snowWind","snowfall",
            "socketColor","starCount","steady","twinkleIntensity","twinkleMode","twinkleSpeed"
        ],
        "2.1":[
            "forest","forestDensity","hillHeight","hillSpan","riderCarve","riderScale",
            "riderSpeed","riderStyle","riders","snowCohesion","snowDrag","snowFlutter",
            "snowGravity","snowGust","snowRestitution","snowSettleRate","terrain","terrainSeed",
            "toolCursor","toolPower","toolScale","trailSeconds","treeColor","treeHeight",
            "treeLights"
        ],
        "2.2":[
            "fireColor","fireCooling","fireDraft","fireFuel","fireGlow","fireLean",
            "fireSound","fireSparks","fireVolume","hearth","hearthGarland","hearthInset",
            "hearthLights","hearthSide","hearthStockings","hearthStone","hearthWidth","poker",
            "pokerPower"
        ],
        "2.3":[
            "carolerPace","carolers","chimneySmoke","footprints","santa","santaAltitude",
            "santaArrival","santaDirection","santaDuration","santaInterval","santaPaint","santaScale",
            "santaStars","santaTeam","santaTrail","streetLamps","village","villageCenter",
            "villageChapel","villageCount","villageLights","villageRoof","villageScale","villageSeed",
            "villageSpan","villageWalls","windowColor","windowGlow"
        ],
        "2.4":["ornaments"],
        "2.5":[],
        "2.6":[],
        "2.7":[],
        "2.8":[
            "branchCapacity","branchCatch","branchRecoil","branchShake","branchSnow","crystalScale",
            "snowCrystal","snowStreaks","spindrift"
        ],
        "2.9":[],
        "3.0":[],
        "3.2":[
            "railway","trainSpeed","trainCars","trainScale","trainDirection","trainCargo",
            "trainPaint","trainTrim","trainLights","trainSteam","trainGlow","trainInterval",
            "railHeight","railRise","railBridge","trainStation","stationPosition","stationWait"
        ],
        "3.1":[
            "aurora","auroraLow","auroraHigh","auroraCurtains","auroraFold",
            "auroraAltitude","auroraHeight","auroraGlow","auroraSpeed","auroraSeed",
            "moon","moonPhase","moonX","moonY","moonRadius",
            "moonColor","meteorRate","meteorSpeed","meteorColor","skyOverlay"
        ]
    ]
    static var releases:[String] {
        introduced.keys.sorted { $0.compare($1,options:.numeric) == .orderedAscending }
    }
    let version:String
    let keys:Set<String>
    init(_ version:String)throws {
        let names=Self.releases
        guard let n=names.firstIndex(of:version) else {
            throw LightError("unsupported_version","Choose a format from lights compatibility list.","version")
        }
        self.version=version
        keys=Set(names[...n].flatMap { Self.introduced[$0] ?? [] })
    }
    var info:Object { ["version":version,"keyCount":keys.count,"keys":keys.sorted()] }
    func projection(_ values:Object)->Object {
        var kept=values.filter { keys.contains($0.key) }
        if version=="2.0",let tool=kept["snowTool"] as? String, ["Plow","Snowmaker"].contains(tool) {
            kept["snowTool"]="None"
        }
        return kept
    }
    func report(_ source:Object)->Object {
        let kept=projection(source)
        let omitted=source.keys.filter { !keys.contains($0) }.sorted()
        let changed=kept.keys.sorted().filter { jsonString(kept[$0]!) != jsonString(source[$0]!) }
        let nondefault=omitted.filter { jsonString(source[$0]!) != jsonString(Catalog.defaults[$0]!) }
        return ["version":version,"kept":kept.count,"omitted":omitted,"nonDefaultOmissions":nondefault,
                "substitutions":kept.filter{ changed.contains($0.key) },
                "compatible":omitted.isEmpty && changed.isEmpty]
    }
    func archiveID(_ bytes:Data)->String {
        "v" + version.replacingOccurrences(of:".",with:"-") + "-" + String(Documents.digest(bytes).prefix(30))
    }
    func projectedBytes(_ source:Object)throws->Data {
        try Documents.encoded(["format":1,"settings":projection(source)])
    }
}

extension WorkshopStore {
    var compatibilityFolder:URL { root.appendingPathComponent("Compatibility",isDirectory:true) }
    func compatibilityIDs() throws->[String] {
        let path=compatibilityFolder
        var statbuf=stat()
        if lstat(path.path,&statbuf) != 0 && errno==ENOENT { return [] }
        guard statbuf.st_mode & S_IFMT == S_IFDIR else { throw LightError("unsafe_directory","Use a real Compatibility folder.") }
        return try names(in:path)
    }
    func compatibilityBackup(_ id:String)throws->(Compatibility,Data,Object) {
        try Pack.validateID(id)
        guard try compatibilityIDs().contains(id),
              let target=Compatibility.releases.first(where:{ id.hasPrefix("v"+$0.replacingOccurrences(of:".",with:"-")+"-") }),
              let original=try Documents.read(compatibilityFolder.appendingPathComponent(id+".json")) else {
            throw LightError("not_found","No such compatibility backup.")
        }
        let format=try Compatibility(target)
        guard format.archiveID(original)==id else {
            throw LightError("modified_backup","The backup changed. Inspect it as a separate file before importing.")
        }
        return (format,original,try Documents.settings(Documents.parse(original)))
    }

    /// Called with the workshop lock held. Preserve the exact bytes displaced
    /// by this edit, including a manually formatted file from an older build.
    private func replaceProfile(_ bytes:Data,old:Data)throws {
        _=try Documents.settings(Documents.parse(bytes))
        guard bytes != old else { return }
        let tmp=root.appendingPathComponent(".\(UUID().uuidString).json")
        try Documents.createBytes(bytes,tmp)
        defer { try? Documents.manager.removeItem(at:tmp) }
        try Documents.privateFolder(history)
        let name="\(Int(Date().timeIntervalSince1970*1_000_000))-\(UUID().uuidString.lowercased().prefix(8)).json"
        let undo=history.appendingPathComponent(name)
        try Documents.createBytes(old,undo)
        do {
            guard try Documents.read(location)==old else { throw LightError("conflict","Another editor saved first. Inspect and retry.") }
            guard rename(tmp.path,location.path)==0 else { throw LightError("save","Could not replace settings.") }
        } catch { try? Documents.manager.removeItem(at:undo); throw error }
        for name in ((try? historyIDs()) ?? []).reversed().dropFirst(20) {
            try? Documents.manager.removeItem(at:history.appendingPathComponent(name+".json"))
        }
    }

    func compatibilityEdit(restore id:String?=nil,version:String?=nil,expected:String?,merge:Bool=false,allowSound:Bool=false,dry:Bool)throws->Object {
        if !dry && expected==nil { throw LightError("revision_required","Inspect the current profile and include --if-match REV.") }
        func makeEdit()throws->Object {
            let state=try read()
            if let expected,expected != state.revision { throw LightError("conflict","Settings changed. Inspect again.") }
            var result:Object=["ok":true,"revision":state.revision,"dryRun":dry,"changed":false]
            guard let old=try Documents.read(location,absent:true) else {
                if id != nil { throw LightError("conflict","The older profile is missing. Inspect the backup separately.") }
                guard !state.exists else { throw LightError("conflict","Profile disappeared.") }
                _=try Compatibility(version ?? "")
                result["reason"]="No JSON settings to prepare."
                return result
            }
            guard Documents.digest(old)==state.revision else { throw LightError("conflict","Settings changed while reading.") }
            let values=try Documents.settings(Documents.parse(old))
            let bytes:Data
            if let id {
                let (format,original,saved)=try compatibilityBackup(id)
                result["backup"]=id
                result["version"]=format.version
                let projected=try format.projectedBytes(saved)
                if old==projected || old==original {
                    bytes=original
                    result["exact"]=true
                } else {
                    guard merge else { throw LightError("profile_changed","The older profile changed. Inspect the edits before trying --keep-changes.") }
                    guard format.report(values)["compatible"] as? Bool == true else {
                        throw LightError("profile_changed","This is not a compatible older file. Export both and inspect them separately.")
                    }
                    let baseline=format.projection(Look(saved).values)
                    var restored=saved
                    let edited=baseline.keys.sorted().filter { jsonString(baseline[$0]!) != jsonString(state.look.values[$0]!) }
                    for key in edited { restored[key]=state.look.values[key]! }
                    bytes=try Documents.encoded(["format":1,"settings":restored])
                    result["keptEdits"]=edited
                    result["exact"]=false
                }
                let restored=try Documents.settings(Documents.parse(bytes))
                if restored["fireSound"] as? Bool == true && !state.look.flag("fireSound") {
                    result["restoresSound"]=true
                    if !allowSound && !dry { throw LightError("sound_confirmation","Restoring this profile enables the fire sounds. Review it and pass --allow-sound to opt in.") }
                }
            } else {
                let format=try Compatibility(version ?? "")
                let plan=format.report(values)
                result.merge(plan){ _,n in n }
                if plan["compatible"] as? Bool == true { return result }
                bytes=try format.projectedBytes(values)
                let id=format.archiveID(old)
                result["backup"]=id
                if !dry {
                    try Documents.privateFolder(compatibilityFolder)
                    let url=compatibilityFolder.appendingPathComponent(id+".json")
                    if let present=try Documents.read(url,absent:true) {
                        guard present==old else { throw LightError("modified_backup","Existing backup differs. Keep both versions outside Compatibility before retrying.") }
                    } else {
                        guard try compatibilityIDs().count<128 else { throw LightError("limit","The Compatibility folder holds at most 128 backups. Archive older files first.") }
                        try Documents.createBytes(old,url)
                    }
                    guard try Documents.read(url)==old else { throw LightError("modified_backup","The new backup did not verify. No settings changed.") }
                }
            }
            result["changed"]=bytes != old
            result["nextRevision"]=Documents.digest(bytes)
            if !dry {
                try replaceProfile(bytes,old:old)
                result["revision"]=Documents.digest(bytes)
            }
            return result
        }
        if dry { return try makeEdit() }
        return try withLock(makeEdit)
    }
}

extension CLI {
    mutating func compatibilityCommand()throws->Object {
        let op=try next()
        switch op {
        case "list":
            try finished()
            let versions=try Compatibility.releases.map { try Compatibility($0).info }
            return ["ok":true,"versions":versions,"backups":try store.compatibilityIDs()]
        case "prepare","restore":
            let checksum=try option("--if-match")
            let dry=flag("--dry-run")
            let merge=op=="restore" && flag("--keep-changes")
            let sound=op=="restore" && flag("--allow-sound")
            let arg=try only()
            return try store.compatibilityEdit(restore:op=="restore" ? arg:nil,version:op=="prepare" ? arg:nil,
                                               expected:checksum,merge:merge,allowSound:sound,dry:dry)
        case "inspect","export","proof":
            let format=try Compatibility(next())
            let output=op=="inspect" ? nil : try file(next())
            let packID=try option("--pack"),presetID=try option("--preset"),fileName=try option("--file")
            try finished()
            guard [packID,presetID,fileName].compactMap({$0}).count<=1 else { throw usage("Choose one source.") }
            var source:Object, result:Object=["ok":true]
            if let fileName {
                source=try Documents.settings(Documents.load(file(fileName)))
            } else if let presetID {
                source=try store.preset(presetID)
            } else if let packID {
                source=Look(try store.pack(packID).settings).values
            } else {
                let state=try store.read()
                result["revision"]=state.revision
                if let bytes=try Documents.read(store.location,absent:true) {
                    guard Documents.digest(bytes)==state.revision else { throw LightError("conflict","Profile changed. Inspect again.") }
                    source=try Documents.settings(Documents.parse(bytes))
                } else {
                    guard !state.exists else { throw LightError("conflict","Profile disappeared.") }
                    source=state.look.values
                    result["inherited"]=true
                }
            }
            result.merge(format.report(source)) { _,v in v }
            if let output {
                guard output.resolvingSymlinksInPath() != store.location.resolvingSymlinksInPath() else {
                    throw LightError("live_file","Use prepare with a revision to change the live settings.")
                }
                if op=="proof" {
                    let image=try KeepsakePrint.compare(Look(source),Look(format.projection(source)),label:format.version)
                    try Studio.write(image,to:output)
                } else {
                    try Documents.createBytes(format.projectedBytes(source),output)
                }
                result["file"]=output.path
            }
            return result
        default: throw usage("See lights help compatibility.")
        }
    }
}
