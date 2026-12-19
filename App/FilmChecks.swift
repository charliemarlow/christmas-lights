import AppKit
import ImageIO

enum FilmChecks {
    static func run(_ studio:WorkshopWindow,store:WorkshopStore,capture:(NSView,String)throws->Void) throws {
        func check(_ ok:Bool,_ message:String)throws {
            if !ok { throw LightError("test",message) }
        }
        let old=try store.read().revision
        let before=jsonString(studio.pending.document)
        studio.filmButton.performClick(nil)
        guard let desk=studio.filmWindow,let root=desk.window?.contentView else { throw LightError("test","No movie sheet.") }
        try check(!desk.save.isEnabled && !desk.play.isEnabled && desk.frameView.image != nil,"Empty or editable movie before render.")
        func change(_ control:NSPopUpButton,_ index:Int) {
            control.selectItem(at:index)
            control.sendAction(control.action,to:control.target)
        }
        func wait(_ seconds:Double,until done:()->Bool) {
            let limit=Date().addingTimeInterval(seconds)
            while !done() && Date()<limit { RunLoop.main.run(until:Date().addingTimeInterval(0.025)) }
        }
        change(desk.size,3)
        change(desk.fps,6)
        change(desk.duration,7)
        try check(!desk.make.isEnabled,"An oversized clip was allowed.")
        change(desk.fps,2);change(desk.size,1);change(desk.duration,2)
        desk.make.performClick(nil)
        guard let cancelled=desk.workingFolder else { throw LightError("test","Worker did not start.") }
        try check(desk.busy && !desk.duration.isEnabled,"Worker does not lock its inputs.")
        let scene=try Documents.settings(Documents.load(cancelled.appendingPathComponent("settings.json")))
        try check(scene["fireSound"]==nil && scene["showCards"]==nil && scene["snowTool"]==nil && scene["lightsPowered"] != nil,"Unrelated preferences copied.")
        desk.make.performClick(nil)
        try check(!desk.busy && !desk.still.isEnabled && desk.start.isEnabled,"Stop button did not reset the sheet.")
        wait(6) { !FileManager.default.fileExists(atPath:cancelled.path) }
        try check(!FileManager.default.fileExists(atPath:cancelled.path),"Cancelled worker kept its temporary copy.")
        change(desk.start,6);change(desk.duration,1);change(desk.size,0);change(desk.fps,3)
        desk.make.performClick(nil)
        guard let temp=desk.workingFolder else { throw LightError("test","Restart failed.") }
        wait(30) { !desk.busy }
        guard let reel=desk.reel else { throw LightError("test","Worker failed. "+desk.status.stringValue) }
        try check(!FileManager.default.fileExists(atPath:temp.path),"Temporary settings outlived the finished movie.")
        try check(reel.spec.count==30 && reel.spec.start==6 && desk.save.isEnabled,"Unexpected frame count or scene time.")
        if !desk.playing { desk.play.performClick(nil) }
        let initial=desk.position
        wait(2) { desk.position != initial }
        try check(desk.position != initial,"Player did not advance.")
        desk.play.performClick(nil)
        try check(!desk.playing && desk.play.title=="Play","Player did not pause.")
        desk.scrub.doubleValue=15
        desk.scrub.sendAction(desk.scrub.action,to:desk.scrub.target)
        try check(desk.position==15 && desk.marker.stringValue=="16 / 30","Timeline did not seek.")
        try capture(root,"postcard-studio")
        let movie=store.root.appendingPathComponent("loop.png")
        let still=store.root.appendingPathComponent("frame.png")
        try desk.write(to:movie,frameOnly:false)
        try desk.write(to:still,frameOnly:true)
        let movieBytes=try Data(contentsOf:movie)
        let frameBytes=try Data(contentsOf:still)
        let expected=try reel.framePNG(15)
        try check(movieBytes==reel.bytes && frameBytes==expected,"Saved pictures differ from the preview.")
        let frames=try [0,4,9,15,23,29].map { Documents.digest(try reel.framePNG($0)) }
        try check(Set(frames).count==6,"Decoded motion frames repeat.")
        do { try desk.write(to:movie,frameOnly:true);throw LightError("test","Existing file replaced.") }
        catch let e as LightError where e.code=="cannot_create" {}
        change(desk.start,7)
        try check(desk.reel==nil && !desk.save.isEnabled && !desk.still.isEnabled,"Stale export enabled.")
        desk.closeButton.performClick(nil)
        let latest=try store.read().revision
        try check(old==latest && before==jsonString(studio.pending.document),"Export changed the preview or desktop.")
        print("PASS native Postcard button, limits, cancellation, worker cleanup, 30-frame loop, playback, scrub, still, collisions and draft isolation")
    }
}
