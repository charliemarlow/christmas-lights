import AppKit

enum MixerChecks {
    static func run(_ w:WorkshopWindow,store:WorkshopStore,capture:(NSView,String)throws->Void)throws {
        func check(_ ok:Bool,_ why:String)throws { if !ok { throw LightError("test",why) } }
        let before=try store.read()
        let tempDir=store.root
        let ink: Object=["format":1,"name":"Night ink","id":"sky-ink","settings":["skyTop":"#132447"]]
        try store.install(Pack(ink))
        let source=store.packs.appendingPathComponent("sky-ink.json")
        w.discardDraft()
        w.choose("powder-day")
        let savedDraft=jsonString(w.pending.document)
        w.mixerButton.performClick(nil)
        guard let box=w.mixerWindow,let root=box.window?.contentView else {
            throw LightError("test","The Scene mixer did not open.")
        }
        func choose(_ layer:String,_ source:String)throws {
            guard let menu=box.menus[layer],let row=menu.itemArray.first(where:{ $0.representedObject as? String==source }) else {
                throw LightError("test","Missing source \(source) for \(layer).")
            }
            menu.select(row)
            menu.sendAction(menu.action,to:menu.target)
        }
        try check(box.menus.count==SceneRecipe.layers.count && !box.accept.isEnabled && box.animating,"Missing mixer controls.")
        box.example.performClick(nil)
        let example=try store.pack("sugarplum-crossing")
        try check(example.settings.keys.allSatisfy { Catalog.byKey[$0]?.keepsake == true },"The mixer included a personal control.")
        guard let result=box.result else { throw LightError("test","The example did not resolve.") }
        try check(jsonString(result.pack.settings)==jsonString(example.settings) && box.accept.isEnabled,"Mixer example and standalone pack differed.")
        for _ in 0..<441 { autoreleasepool { box.stage.frame(1/60) } }
        try check(!box.stage.village.isHidden && box.stage.sleigh.inFlight,"Scene did not animate.")
        try capture(root,"scene-mixer")
        let output=tempDir.appendingPathComponent("My Sleepy Village.json")
        let recipe=tempDir.appendingPathComponent("My Snow Mix.json")
        let bad=tempDir.appendingPathComponent("Should Not Exist.json")
        try box.write(recipe,recipeOnly:true)
        try box.write(output,recipeOnly:false)
        let portable=try Pack(Documents.load(output))
        try check(jsonString(portable.settings)==jsonString(example.settings),"Saving changed the mix.")
        try store.install(portable)
        try store.remove(portable.id,isPack:true)
        let original=try SceneRecipe(Documents.load(recipe))
        try check(original.pins==result.pins && original.sources.count==result.pins.count,"Missing revisions in saved recipe.")
        try choose("railway","holly-line")
        box.stage.frame(0.05)
        try check(box.stage.rail.vehicles==4 && box.result?.origins["trainCars"]=="holly-line","Mixer lost the railway source.")
        try choose("railway","@off")
        try check(box.stage.rail.isHidden && box.stage.rail.vehicles==0,"The train stayed in the mixer.")
        try choose("railway","")
        try choose("riders","@off")
        try check(box.result?.pack.settings["riders"] as? Int==0 && box.overrides["riders"]==nil && box.overrides["santaTeam"] != nil,"An override cancelled Turn off or removed unrelated settings.")
        try choose("glass","")
        try check(box.result?.pack.settings["bulbPath"]==nil && box.overrides["bulbSize"]==nil,"Keep preview retained overrides.")
        box.dropOverrides.performClick(nil)
        try check(box.overrides.isEmpty && box.dropOverrides.isHidden,"Clear overrides failed.")
        try choose("sleigh","@off")
        try choose("glass","tinsel-trees")
        try check(box.result?.pack.settings["santa"] as? Bool==false && box.result?.origins["bulbPath"]=="tinsel-trees","Source picker did not change layer.")
        box.reset.performClick(nil)
        try check(box.layers.isEmpty && !box.accept.isEnabled && !box.buildButton.isEnabled && box.result==nil,"Mixer reset failed.")
        try box.read(recipe)
        try check(box.savedPins==result.pins && box.overrides.count==original.overrides.count && box.menus["glass"]?.title=="Carillon","Loading a recipe changed the selection.")
        try choose("sky","sky-ink")
        let local=tempDir.appendingPathComponent("Local Mix.json")
        try box.write(local,recipeOnly:true)
        var edit=ink
        edit["settings"]=["skyTop":"#492352"]
        try Documents.encoded(edit).write(to:source,options:.atomic)
        box.accept.performClick(nil)
        try check(box.problem != nil && jsonString(w.pending.document)==savedDraft,"A changed source overwrote the draft.")
        do {
            try box.write(bad,recipeOnly:false)
            throw LightError("test","Wrote an unreviewed change.")
        } catch let e as LightError where e.code=="source_changed" {}
        try box.read(local)
        try check(!box.accept.isEnabled && box.problem != nil,"Stale file was accepted.")
        try capture(root,"mixer-source-changed")
        box.refresh.performClick(nil)
        try check(box.result?.pack.settings["skyTop"] as? String=="#492352" && box.accept.isEnabled,"Refresh did not load the edit.")
        try store.remove("sky-ink",isPack:true)
        box.refresh.performClick(nil)
        try check(!box.buildButton.isEnabled && box.problem != nil && !FileManager.default.fileExists(atPath:bad.path),"Missing source was ignored.")
        try choose("sky","@default")
        try check(box.problem==nil && box.accept.isEnabled,"Could not repair a missing layer.")
        try box.read(recipe)
        box.accept.performClick(nil)
        try check(!box.animating && w.pending.flag("santa") && w.pending.flag("branchSnow") && w.pending.int("santaTeam")==3,"Preview did not return to the Workshop.")
        try check(try store.read().revision==before.revision,"Opening the mixer changed the desktop.")
        w.apply.performClick(nil)
        let applied=try store.read()
        try check(applied.look.flag("village") && applied.look.flag("santa") && !applied.look.flag("fireSound"),"Mixed scene failed to apply.")
        w.undo.performClick(nil)
        let end=try store.read()
        try check(jsonString(end.look.values)==jsonString(before.look.values),"Undo did not restore the desktop.")
        print("PASS native Scene mixer, preview, export, revisions, reinstall, edits, missing source, repair, Apply and Undo")
    }
}
