import AppKit

enum KeepsakeChecks {
    static func run(_ w:WorkshopWindow,store:WorkshopStore,capture:(NSView,String)throws->Void)throws {
        func check(_ ok:Bool,_ why:String)throws { if !ok { throw LightError("test",why) } }
        let before=try store.read()
        w.discardDraft()
        w.choose("midnight-mail")
        w.keepsakes.performClick(nil)
        guard let box=w.keepsakeWindow,let root=box.window?.contentView else {
            throw LightError("test","The Keepsake Box did not open.")
        }
        func select(_ key:String)throws {
            guard let row=box.selector.itemArray.first(where:{ $0.representedObject as? String==key }) else {
                throw LightError("test","Missing \(key).")
            }
            box.selector.select(row)
            box.selector.sendAction(box.selector.action,to:box.selector.target)
        }
        try select("version:2.0")
        guard let two=box.comparison else { throw LightError("test","No paired prints.") }
        try check(box.target?["village"]==nil && box.target?["fireSound"]==nil && box.target?["lightsPowered"]==nil,"Older pack leaked settings.")
        try capture(root,"keepsakes-versions")
        let output=store.root.appendingPathComponent("keepsake.png")
        try box.writePhoto(output)
        let image=try Data(contentsOf:output)
        try check(image==two,"Comparison export changed the selected pair.")
        try select("version:2.3")
        try check(box.target?["village"] as? Bool==true && box.comparison != two,"Version switch did not change the picture.")
        box.name.stringValue="❄️"
        box.save.performClick(nil)
        try check(!box.status.stringValue.isEmpty && box.fromPreset==nil,"Accepted an invalid ID.")
        box.name.stringValue="Thé Night Train"
        box.save.performClick(nil)
        let key="the-night-train"
        let saved=try store.preset(key)
        try check(box.fromPreset==key && saved["santa"] as? Bool == true && !box.accept.isEnabled,"Saving the draft did not preserve it.")
        box.name.stringValue=key
        box.save.performClick(nil)
        try check(box.status.stringValue.contains("Cannot create"),"Overwrote a preset.")
        let shelf=store.presets.appendingPathComponent("skilift.json")
        let protected:[String:Any]=["fireSound":true,"lightsPowered":false,"snowTool":"None","showCards":false,"toolPower":2.1,"snowToolSize":112,"eraserRadius":177,"eraserDelay":1.0]
        let sample=Look(try store.pack("powder-day").settings.merging(protected) { _,v in v })
        try Documents.create(sample.document,shelf)
        box.refresh.performClick(nil)
        try select("preset:skilift")
        try capture(root,"keepsakes-presets")
        let pack=store.root.appendingPathComponent("Saved Ski Run.json")
        try box.writePack(pack)
        let reloaded=try Pack(Documents.load(pack))
        try check(reloaded.settings["branchSnow"] as? Bool==true && protected.keys.allSatisfy{ reloaded.settings[$0]==nil },"Private preferences in a pack.")
        try store.install(reloaded)
        try store.remove("saved-ski-run",isPack:true)
        let changed=Look(try store.pack("winter-gale").settings.merging(protected) { _,v in v })
        try Documents.encoded(changed.document).write(to:shelf,options:.atomic)
        box.accept.performClick(nil)
        try check(box.status.stringValue.contains("changed") && w.pending.flag("santa"),"An edited preset applied without review.")
        box.refresh.performClick(nil)
        let original=w.pending
        box.accept.performClick(nil)
        try check(w.pending.flag("branchSnow") && w.pending.number("snowWind")==43 && !w.pending.flag("santa"),"Preset failed to stage.")
        for name in protected.keys {
            try check(jsonString(original.values[name]!)==jsonString(w.pending.values[name]!),"Preset changed \(name).")
        }
        let current=try store.read()
        try check(before.revision==current.revision,"Opening a preset changed the desktop.")
        w.apply.performClick(nil)
        let applied=try store.read()
        try check(applied.look.flag("branchSnow") && !applied.look.flag("fireSound"),"Apply did not keep sound off.")
        w.undo.performClick(nil)
        let end=try store.read()
        try check(jsonString(end.look.values)==jsonString(before.look.values),"Undo did not restore the original look.")
        print("PASS native Keepsakes, version pairs, save, name collision, stale preset detection, private-key filtering, export, reinstall, Apply and Undo")
    }
}
