import Foundation
import Darwin

// Keep the original bytes. Reformatting a pack by hand also advances its revision.
struct PackFile {
    let item:Pack
    let data:Data
    var revision:String { Documents.digest(data) }
    init(_ file:URL,id:String?=nil) throws {
        let raw=try Documents.read(file)!
        let parsed=try Pack(Documents.parse(raw))
        if let id, id != parsed.id { throw LightError("id_mismatch","Pack ID must match the requested name.") }
        item=parsed
        data=raw
    }
}

extension WorkshopStore {
    private var revisions:URL { root.appendingPathComponent("Pack History",isDirectory:true) }
    private func records(_ id:String)->URL { revisions.appendingPathComponent(id,isDirectory:true) }
    private func snapshots(_ id:String) throws -> [String] {
        try Pack.validateID(id)
        return try names(in:records(id),limit:1000).filter {
            $0.range(of:"^[0-9]{16,18}-[0-9a-f]{8}$",options:.regularExpression) != nil
        }
    }
    func packFile(_ id:String) throws -> PackFile {
        try Pack.validateID(id)
        let directory=builtin(id) ? catalog! : packs
        return try PackFile(directory.appendingPathComponent(id+".json"),id:id)
    }
    func packInfo(_ id:String) throws -> Object {
        let file=try packFile(id)
        return ["ok":true, "pack":file.item.summary, "builtIn":builtin(id),
                "revision":file.revision, "history":Array(try snapshots(id).reversed())]
    }
    func snapshot(_ id:String,_ entry:String) throws -> PackFile {
        try Pack.validateID(id)
        guard try snapshots(id).contains(entry) else {
            throw LightError("no_snapshot","Choose an entry from pack inspect.", "snapshot")
        }
        return try PackFile(records(id).appendingPathComponent(entry+".json"),id:id)
    }
    func replacePack(_ next:PackFile,expected:String?,dry:Bool) throws -> Object {
        let id=next.item.id
        if !dry && expected==nil { throw LightError("revision_required","Use pack inspect, then pass --if-match with the pack revision.") }
        func checked() throws -> PackFile {
            let current=try packFile(id)
            guard !builtin(id) else { throw LightError("builtin","Built-in packs are read-only.") }
            if let expected, current.revision != expected {
                throw LightError("conflict","The installed pack changed. Inspect it again before replacing.")
            }
            return current
        }
        func result(_ old:PackFile,undo:String?=nil)->Object {
            var r:Object=["ok":true,"id":id,"dryRun":dry,"changed":next.revision != old.revision,
                          "revision":dry ? old.revision:next.revision,"proposedRevision":next.revision]
            if let undo { r["snapshot"]=undo }
            return r
        }
        if dry { return try result(checked()) }
        return try withLock {
            let current=try checked()
            guard current.revision != next.revision else { return result(current) }
            try Documents.privateFolder(packs)
            try Documents.privateFolder(revisions)
            try Documents.privateFolder(records(id))
            let path=packs.appendingPathComponent(id+".json")
            let stage=packs.appendingPathComponent(".\(UUID().uuidString).json")
            try Documents.createBytes(next.data,stage)
            defer { try? Documents.manager.removeItem(at:stage) }
            let entry="\(Int(Date().timeIntervalSince1970*1_000_000))-\(UUID().uuidString.lowercased().prefix(8))"
            let archive=records(id).appendingPathComponent(entry+".json")
            try Documents.createBytes(current.data,archive)
            do {
                _ = try checked()
                guard rename(stage.path,path.path)==0 else { throw LightError("save","Cannot replace this pack.") }
            } catch {
                try? Documents.manager.removeItem(at:archive)
                throw error
            }
            for old in ((try? snapshots(id)) ?? []).reversed().dropFirst(6) {
                try? Documents.manager.removeItem(at:records(id).appendingPathComponent(old+".json"))
            }
            return result(current,undo:entry)
        }
    }
}
