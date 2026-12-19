import AppKit

enum PaperChecks {
    static func run(controller:Controller,workshop:WorkshopWindow,store:WorkshopStore) throws {
        func check(_ condition:Bool,_ message:String) throws {
            if !condition { throw LightError("test",message) }
        }
        let output = store.root.appendingPathComponent("paper")
        try Documents.privateFolder(output)
        let stage = workshop.stage
        workshop.choose("red-visitor")
        let ornaments = try store.pack("red-visitor").settings["ornaments"]!
        let bird = try PaperOrnament.decode(ornaments)[0]
        let half = bird.pose(4.5,copy:0)
        try check(abs(half.x-0.6)<0.0001 && abs(half.y-0.39)<0.0001,"Cardinal pose disagrees with the authoring helper.")
        stage.reset()
        stage.frame(0)
        try check(stage.theatre.positions.count == 1,"Missing cardinal.")
        let start = stage.theatre.positions[0]
        try check(start.y>stage.bounds.height*0.055,"Snow anchor did not add elevation.")
        let first = try Studio.snapshot(stage,scale:1)
        try Studio.write(first,to:output.appendingPathComponent("bird.png"))
        for i in 0..<270 {
            autoreleasepool { stage.frame(1/60); if i%60==0 { CATransaction.flush() } }
        }
        let center = stage.theatre.positions[0]
        try check(abs(center.x-stage.bounds.width*0.60)<0.6 && center.y>start.y,"Cardinal did not take flight.")
        try Studio.write(Studio.snapshot(stage,scale:1),to:output.appendingPathComponent("aloft.png"))
        stage.apply(Look(try store.pack("honeymoon").settings))
        stage.frame(0)
        let before = stage.theatre.positions
        try check(before.count == 4 && Set(before.map(\.x)).count==4,"Copies did not stagger.")
        try Studio.write(Studio.snapshot(stage,scale:1),to:output.appendingPathComponent("moon.png"))
        stage.apply(Look())
        try check(stage.theatre.positions.isEmpty && stage.theatre.isHidden,"Plugin layers survived removal.")
        try check(controller.edit(["ornaments":ornaments]),"Could not install a validated design in fixture.")
        controller.tickDesktop(now:controller.lastTick+1/60,cursor:.zero,shift:false)
        try check(controller.stages.first?.theatre.positions.count == 1,"No native overlay actor.")
        try check(controller.edit(["ornaments":[Object]()]),"Could not clear fixture artwork.")
        print("PASS rendered paper plugins, terrain-relative poses, staggered copies, desktop apply and removal")
    }
}

extension PaperChecks {
    static func edit(_ workshop:WorkshopWindow,store:WorkshopStore,capture:(NSView,String)throws->Void) throws {
        func check(_ pass:Bool,_ detail:String) throws {
            if !pass { throw LightError("test",detail) }
        }
        let before=try store.read()
        try check(!workshop.paperButton.isHidden,"Missing paper editor.")
        workshop.paperButton.performClick(nil)
        guard let desk=workshop.paperDesk, let root=desk.window?.contentView else {
            throw LightError("test","Could not open paper desk.")
        }
        func send(_ control:NSControl) throws {
            try check(control.sendAction(control.action,to:control.target),"No action on paper control.")
        }
        try check(desk.designs.count==1 && desk.subjects.titleOfSelectedItem=="Rowan","Wrong editor input.")
        desk.time.doubleValue=0.5
        try send(desk.time)
        desk.size.doubleValue=93.5
        try send(desk.size)
        desk.seconds.doubleValue=10.5
        try send(desk.seconds)
        desk.colors.selectItem(at:2)
        try send(desk.colors)
        desk.well.color=NSColor.holiday("#AC2255")!
        try send(desk.well)
        desk.copies.integerValue=2
        try send(desk.copies)
        desk.follow.performClick(nil)
        desk.ease.performClick(nil)
        let result=try PaperOrnament.decode(desk.designs)[0]
        let layers = desk.designs[0]["layers"] as? [Object]
        try check(result.size==93.5 && result.seconds==10.5 && result.copies==2 && !result.driftAnchor,"Control values did not reach the design.")
        try check(layers?[2]["fill"] as? String == "#AC2255","Wrong selected layer color.")
        try capture(root,"paper-desk")
        for i in 0...3 {
            desk.samples.selectItem(at:i)
            desk.add.performClick(nil)
        }
        try check(desk.designs.count==5 && desk.designs[2]["name"] as? String == "Rowan 2","Duplicate label handling.")
        desk.remove.performClick(nil)
        desk.subjects.selectItem(at:0)
        try send(desk.subjects)
        let url=store.root.appendingPathComponent("Two Birds.json")
        try desk.write(to:url)
        let saved=try Pack(Documents.load(url))
        try check(saved.id=="two-birds" && saved.settings.keys.sorted()==["ornaments"],"Export leaked other settings.")
        do { try desk.write(to:url); throw LightError("test","Overwrote a pack.") }
        catch let error as LightError where error.code=="cannot_create" {}
        desk.keep.performClick(nil)
        let preview=try store.read()
        try check(preview.revision==before.revision && workshop.stage.theatre.positions.count==5,"Edit failed to stage or changed the desktop.")
        workshop.apply.performClick(nil)
        let applied=try store.read()
        try check(applied.revision != before.revision,"No changes applied.")
        workshop.paperButton.performClick(nil)
        guard let stale=workshop.paperDesk else { throw LightError("test","Cannot reopen paper desk.") }
        let newer=try store.save(["snowWind":-13.2],expected:applied.revision)
        stale.remove.performClick(nil)
        stale.keep.performClick(nil)
        let final=try store.read()
        try check(stale.note.stringValue.contains("changed") && newer.revision==final.revision,"Silently edited a stale design.")
        stale.cancel.performClick(nil)
        workshop.discardDraft()
        workshop.installFile(url)
        try check(workshop.stage.theatre.positions.count==5 && workshop.pending.values["ornaments"] != nil,"Export was not reusable.")
        try store.remove("two-birds",isPack:true)
        print("PASS native paper editor controls, timeline, protected pack export, apply, conflict and install")
    }
}
