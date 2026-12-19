import Foundation
import Darwin
import CryptoKit

// Invoking the binary via ~/.local/bin/lights can leave Bundle.main pointing
// at the link directory. Resolve the actual app before loading cards or packs.
enum HolidayResources {
    static let bundle: Bundle = {
        let executable = URL(fileURLWithPath:CommandLine.arguments[0]).resolvingSymlinksInPath()
        let app = executable.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        if app.pathExtension == "app", let bundle = Bundle(url:app) { return bundle }
        return Bundle.main
    }()
}

enum Documents {
    static let maxBytes = 65536
    static let manager = FileManager.default

    static func digest(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    static func read(_ file: URL, absent: Bool = false) throws -> Data? {
        let fd = open(file.path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK)
        if fd < 0 {
            if absent && errno == ENOENT { return nil }
            throw LightError("unreadable", "Cannot open \(file.lastPathComponent). Use a local, regular file.")
        }
        let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        defer { try? handle.close() }
        var status = stat()
        guard fstat(fd, &status) == 0, (status.st_mode & S_IFMT) == S_IFREG else {
            throw LightError("file_type", "Only regular files are accepted.")
        }
        guard status.st_size <= maxBytes else { throw LightError("too_large", "The JSON limit is 64 KiB.") }
        let data = try handle.read(upToCount: maxBytes + 1) ?? Data()
        guard data.count <= maxBytes else { throw LightError("too_large", "The JSON limit is 64 KiB.") }
        return data
    }

    // Foundation accepts duplicate keys by discarding earlier values. Never silently
    // rewrite such a hand-edited document. Validate UTF-8, depth and decoded keys.
    static func parse(_ data: Data) throws -> Object {
        guard data.count <= maxBytes, String(data:data,encoding:.utf8) != nil else {
            throw LightError("encoding", "Supply a UTF-8 JSON document up to 64 KiB.")
        }
        let bytes = Array(data)
        var levels: [Set<String>] = []
        var i = 0
        while i < bytes.count {
            switch bytes[i] {
            case 123, 91:
                if levels.count >= 12 { throw LightError("depth", "The maximum JSON depth is 12.") }
                levels.append([])
            case 125, 93: _ = levels.popLast()
            case 34:
                let start = i
                i += 1
                while i < bytes.count && bytes[i] != 34 {
                    if bytes[i] == 92 { i += 1 }
                    i += 1
                }
                guard i < bytes.count else { throw LightError("invalid_json", "Unterminated JSON string.") }
                var j = i+1
                while j < bytes.count && [9,10,13,32].contains(bytes[j]) { j += 1 }
                if j < bytes.count, bytes[j] == 58, !levels.isEmpty,
                    let key = try? JSONSerialization.jsonObject(with:Data(bytes[start...i]), options:.fragmentsAllowed) as? String {
                    guard levels[levels.count-1].insert(key).inserted else {
                        throw LightError("duplicate_key", "Duplicate key \(key).", key)
                    }
                }
            default: break
            }
            i += 1
        }
        guard let object = try? JSONSerialization.jsonObject(with: data) as? Object else {
            throw LightError("invalid_json", "Expected a JSON object. Check delimiters, quotes and commas.")
        }
        return object
    }
    static func load(_ file: URL) throws -> Object {
        try parse(read(file)!)
    }
    static func settings(_ document: Object, pack: Bool = false) throws -> Object {
        let allowed = Set(pack ? ["format","settings","name","note","id"] : ["format","settings"])
        if let extra = document.keys.sorted().first(where: { !allowed.contains($0) }) {
            throw LightError("unknown_field", "Unexpected field \(extra).", extra)
        }
        guard jsonNumber(document["format"]) == 1 else { throw LightError("version", "Expected format 1.", "format") }
        guard let settings = document["settings"] as? Object else { throw LightError("document", "Missing settings object.", "settings") }
        try Catalog.check(settings, pack:pack)
        return settings
    }
    static func privateFolder(_ path: URL) throws {
        try manager.createDirectory(at:path,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
        guard try path.resourceValues(forKeys:[.isSymbolicLinkKey,.isDirectoryKey]).isSymbolicLink == false else {
            throw LightError("unsafe_directory", "Use a real directory for \(path.lastPathComponent).")
        }
    }
    // Keep small documents pleasant to hand-edit. Whitespace in a large
    // drawing must not put a valid plugin over the on-disk document limit.
    static func encoded(_ doc: Object) throws -> Data {
        let pretty = try jsonData(doc)
        if pretty.count <= maxBytes { return pretty }
        let compact = try jsonData(doc,pretty:false)
        guard compact.count <= maxBytes else { throw LightError("too_large","Maximum file size is 64 KiB.") }
        return compact
    }
    static func create(_ doc: Object, _ file: URL) throws {
        try createBytes(encoded(doc),file)
    }
    static func createBytes(_ data: Data, _ file: URL) throws {
        guard data.count <= maxBytes else { throw LightError("too_large","Maximum file size is 64 KiB.") }
        let fd = open(file.path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o600)
        guard fd >= 0 else { throw LightError("cannot_create", "Cannot create \(file.lastPathComponent). Choose an unused, writable location.") }
        let handle = FileHandle(fileDescriptor: fd, closeOnDealloc:true)
        defer { try? handle.close() }
        do { try handle.write(contentsOf:data); try handle.synchronize() }
        catch { try? manager.removeItem(at:file); throw error }
    }
}

struct Pack {
    static let idPattern = "^[a-z0-9][a-z0-9-]{0,39}$"
    let id: String
    let name: String
    let note: String
    let settings: Object
    static func validID(_ id: String) -> Bool {
        (1...40).contains(id.utf8.count) && id.first != "-" &&
            id.utf8.allSatisfy { (97...122).contains($0) || (48...57).contains($0) || $0 == 45 }
    }
    static func validateID(_ id: String) throws {
        if !validID(id) { throw LightError("invalid_id", "Use 1–40 lowercase letters, digits and hyphens. Start with a letter or digit.", "id") }
    }
    init(_ doc: Object) throws {
        settings = try Documents.settings(doc,pack:true)
        id = doc["id"] as? String ?? ""
        try Self.validateID(id)
        guard let title = doc["name"] as? String, !title.trimmingCharacters(in:.whitespaces).isEmpty,
              title.unicodeScalars.count <= 60 else { throw LightError("invalid_name", "Supply a short name of 1–60 characters.", "name") }
        name = title
        guard let caption = (doc["note"] ?? "") as? String, caption.unicodeScalars.count <= 200,
              (title + caption).rangeOfCharacter(from:.controlCharacters) == nil else {
            throw LightError("invalid_note", "Use plain labels without control characters. The note limit is 200 characters.", "note")
        }
        note = caption
    }
    var document: Object { ["format":1,"name":name,"note":note,"id":id,"settings":settings] }
    var summary: Object { ["id":id,"name":name,"note":note,"keys":settings.keys.sorted()] }
}

struct Snapshot {
    let look: Look
    let revision: String
    let exists: Bool
}

final class WorkshopStore {
    static let legacyID = "local.jess.christmas-lights"
    let root: URL
    let fixture: Bool
    var location: URL { root.appendingPathComponent("settings.json") }
    var packs: URL { root.appendingPathComponent("Packs",isDirectory:true) }
    var presets: URL { root.appendingPathComponent("Presets",isDirectory:true) }
    var history: URL { root.appendingPathComponent("History",isDirectory:true) }
    var catalog: URL? {
        #if SAVER
        return nil
        #else
        return HolidayResources.bundle.resourceURL?.appendingPathComponent("Packs",isDirectory:true)
        #endif
    }
    init(root: URL? = nil) {
        let override = root ?? ProcessInfo.processInfo.environment["CHRISTMAS_LIGHTS_HOME"].flatMap {
            $0.hasPrefix("/") && $0 != "/" ? URL(fileURLWithPath:$0,isDirectory:true) : nil
        }
        fixture = override != nil
        if let override { self.root = override }
        else {
            let home = (getpwuid(getuid())?.pointee.pw_dir).map { URL(fileURLWithPath:String(cString:$0),isDirectory:true) }
                ?? FileManager.default.homeDirectoryForCurrentUser
            self.root = home.appendingPathComponent("Library/Application Support/Christmas Lights",isDirectory:true)
        }
    }
    private func legacy() -> Look {
        guard !fixture else { return Look() }
        var prefs = UserDefaults.standard.persistentDomain(forName: Self.legacyID) ?? [:]
        if prefs.isEmpty, let home = getpwuid(getuid())?.pointee.pw_dir {
            let url = URL(fileURLWithPath:String(cString:home)).appendingPathComponent("Library/Preferences/\(Self.legacyID).plist")
            if let data = try? Data(contentsOf:url), let parsed = try? PropertyListSerialization.propertyList(from:data, format:nil) as? Object {
                prefs = parsed
            }
        }
        var inherited = Object()
        for spec in Catalog.items {
            if let value = prefs[spec.key], (try? spec.check(value)) != nil { inherited[spec.key] = value }
        }
        return Look(inherited)
    }

    func read() throws -> Snapshot {
        if let bytes = try Documents.read(location,absent:true) {
            let overrides = try Documents.settings(Documents.parse(bytes))
            return Snapshot(look:Look(overrides), revision:Documents.digest(bytes), exists:true)
        }
        let initial = legacy()
        return Snapshot(look:initial,revision:"base-" + Documents.digest(try jsonData(initial.document)),exists:false)
    }
    func withLock<T>(_ body: () throws -> T) throws -> T {
        try Documents.privateFolder(root)
        let fd = open(root.appendingPathComponent(".settings.lock").path,O_RDWR | O_CREAT | O_NOFOLLOW | O_CLOEXEC,0o600)
        guard fd >= 0 else { throw LightError("locked","Cannot open settings lock.") }
        defer { close(fd) }
        guard flock(fd, LOCK_EX | LOCK_NB) == 0 else { throw LightError("busy","Another edit is in progress. Retry shortly.") }
        defer { _ = flock(fd,LOCK_UN) }
        return try body()
    }
    func save(_ values: Object, replacing: Bool = false, expected: String? = nil) throws -> Snapshot {
        try Catalog.check(values)
        return try withLock {
            let old = try read()
            if let expected, expected != old.revision { throw LightError("conflict", "Settings changed. Inspect again before applying this edit.") }
            let next = Look(replacing ? values : old.look.values.merging(values) { _, v in v })
            let bytes = try Documents.encoded(next.document)
            if (old.look.values as NSDictionary).isEqual(to:next.values), old.exists { return old }
            try Documents.privateFolder(history)
            let staged = root.appendingPathComponent(".\(UUID().uuidString).json")
            try Documents.createBytes(bytes, staged)
            defer { try? Documents.manager.removeItem(at:staged) }
            let undo = history.appendingPathComponent("\(Int(Date().timeIntervalSince1970 * 1_000_000))-\(UUID().uuidString.lowercased().prefix(8)).json")
            guard try read().revision == old.revision else { throw LightError("conflict","Settings changed while preparing your edit. Retry.") }
            try Documents.create(old.look.document,undo)
            do {
                guard try read().revision == old.revision else { throw LightError("conflict","Another editor saved first. Inspect and retry.") }
                if old.exists {
                    guard rename(staged.path,location.path) == 0 else { throw LightError("save","Cannot replace settings atomically.") }
                } else {
                    guard link(staged.path,location.path) == 0 else { throw LightError("conflict","Another editor created this file first.") }
                }
            } catch { try? Documents.manager.removeItem(at:undo); throw error }
            for name in ((try? historyIDs()) ?? []).reversed().dropFirst(20) {
                try? Documents.manager.removeItem(at:history.appendingPathComponent(name+".json"))
            }
            return Snapshot(look:next,revision:Documents.digest(bytes),exists:true)
        }
    }
    func names(in folder: URL?, limit: Int = 128) throws -> [String] {
        guard let folder, Documents.manager.fileExists(atPath:folder.path) else { return [] }
        let list = try Documents.manager.contentsOfDirectory(at:folder,includingPropertiesForKeys:nil,options:.skipsHiddenFiles)
        let names = list.filter { $0.pathExtension == "json" }.map { $0.deletingPathExtension().lastPathComponent }.filter(Pack.validID)
        guard names.count <= limit else { throw LightError("limit","Keep at most \(limit) JSON files in \(folder.lastPathComponent).") }
        return names.sorted()
    }
    func packIDs() throws -> [String] {
        try Array(Set(names(in:catalog) + names(in:packs))).sorted()
    }
    func builtin(_ id: String) -> Bool {
        if let file = catalog?.appendingPathComponent(id+".json") { return Documents.manager.fileExists(atPath:file.path) }
        return false
    }
    func pack(_ id: String) throws -> Pack {
        try Pack.validateID(id)
        let url = (builtin(id) ? catalog! : packs).appendingPathComponent(id+".json")
        let item = try Pack(Documents.load(url))
        guard item.id == id else { throw LightError("id_mismatch","Pack ID must match its file name.") }
        return item
    }
    func install(_ item: Pack) throws {
        try withLock {
            try Documents.privateFolder(packs)
            if builtin(item.id) { throw LightError("builtin","Choose a unique ID. Built-in packs cannot be replaced.") }
            guard try names(in:packs).count < 128 else { throw LightError("limit","Remove a pack before installing another.") }
            try Documents.create(item.document,packs.appendingPathComponent(item.id+".json"))
        }
    }
    func preset(_ id: String, history undo: Bool = false) throws -> Object {
        try Pack.validateID(id)
        return try Documents.settings(Documents.load((undo ? history : presets).appendingPathComponent(id+".json")))
    }
    func savePreset(_ id: String) throws {
        try Pack.validateID(id)
        try withLock {
            try Documents.privateFolder(presets)
            guard try names(in:presets).count < 128 else { throw LightError("limit","Remove a preset before saving another.") }
            try Documents.create(try read().look.document,presets.appendingPathComponent(id+".json"))
        }
    }
    func remove(_ id: String, isPack: Bool) throws {
        try Pack.validateID(id)
        try withLock {
            if isPack && builtin(id) { throw LightError("builtin","Built-in packs are read-only.") }
            let file = (isPack ? packs : presets).appendingPathComponent(id+".json")
            var status = stat()
            guard lstat(file.path,&status) == 0, status.st_mode & S_IFMT == S_IFREG, unlink(file.path) == 0 else {
                throw LightError("not_found","No removable file with that ID.")
            }
        }
    }
    func historyIDs() throws -> [String] {
        try names(in:history, limit:1000).filter { $0.range(of:"^[0-9]{16,18}-[a-f0-9]{8}$",options:.regularExpression) != nil }
    }
    func undo(id: String? = nil, expected: String? = nil) throws -> Snapshot {
        guard let target = try id ?? historyIDs().last else { throw LightError("empty_history","No earlier settings are available.") }
        return try save(preset(target,history:true),replacing:true,expected:expected)
    }
}
