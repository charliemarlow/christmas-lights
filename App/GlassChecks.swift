import AppKit

enum GlassChecks {
    static func run(_ studio:WorkshopWindow,store:WorkshopStore,capture:(NSView,String)throws->Void) throws {
        func check(_ ok:Bool,_ message:String)throws {
            guard ok else { throw LightError("test",message) }
        }
        var comparisons=0
        for i in GlassOutline.ids.indices {
            let shape=try GlassOutline.example(i)
            for row in shape.parts.indices {
                let edited=try shape.splitting(row,at:0.36)
                for j in 0...20 {
                    let t=Double(j)/20
                    let first=t<=0.36
                    let segment=(row==0 ? (first ? shape.parts.count:0) : (first ? row:row+1))
                    let part=first ? t/0.36:(t-0.36)/0.64
                    let a=shape.sample(row,t),b=edited.sample(segment,part)
                    try check(hypot(a.x-b.x,a.y-b.y)<0.000001,"Curve changed after split.")
                    comparisons+=1
                }
            }
        }
        print("PASS \(comparisons) subdivision samples across all ten outlines")
        studio.discardDraft()
        let prior=try store.read()
        studio.choose("carillon")
        studio.glassButton.performClick(nil)
        guard let desk=studio.glassWindow,let root=desk.window?.contentView else { throw LightError("test","No glass panel.") }
        func choose(_ control:NSPopUpButton,_ i:Int) {
            control.selectItem(at:i);control.sendAction(control.action,to:control.target)
        }
        let grid=desk.grid
        func mouse(_ type:NSEvent.EventType,_ p:CGPoint,_ count:Int=1)throws {
            let point=grid.convert(grid.screen(p),to:nil)
            guard let event=NSEvent.mouseEvent(with:type,location:point,modifierFlags:[],timestamp:ProcessInfo.processInfo.systemUptime,
                                               windowNumber:root.window!.windowNumber,context:nil,eventNumber:4,clickCount:count,pressure:0.8)
            else { throw LightError("test","No pointer event.") }
            switch type {
            case .leftMouseDown: grid.mouseDown(with:event)
            case .leftMouseDragged: grid.mouseDragged(with:event)
            default:grid.mouseUp(with:event)
            }
        }
        let start=desk.art
        try capture(root,"glass-studio")
        desk.templates.selectItem(withTitle:"Balsam fir")
        desk.loadButton.performClick(nil)
        try check(desk.art.outline.parts.count==15,"Tree not loaded.")
        desk.undo.performClick(nil)
        try check(desk.art==start,"Load did not undo.")
        let ref=GlassOutline.Point(segment:1,pair:0)
        let at=start.outline.value(ref)
        desk.snap.performClick(nil)
        try mouse(.leftMouseDown,at)
        try mouse(.leftMouseDragged,CGPoint(x:-4.41,y:-2.67))
        try mouse(.leftMouseDragged,CGPoint(x:-4.03,y:-2.26))
        try mouse(.leftMouseUp,CGPoint(x:-4.03,y:-2.26))
        let shifted=desk.art
        try check(desk.focus==ref && desk.art.outline.value(ref)==CGPoint(x:-4,y:-2.25),"Curve drag or snap failed.")
        desk.undo.performClick(nil)
        try check(desk.art==start,"Drag was not a single undo.")
        desk.redo.performClick(nil)
        try check(desk.art==shifted,"Drag redo failed.")
        guard let key=NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:.shift,timestamp:1,windowNumber:root.window!.windowNumber,
                                       context:nil,characters:"",charactersIgnoringModifiers:"",isARepeat:false,keyCode:123)
        else { throw LightError("test","No nudge event.") }
        grid.keyDown(with:key)
        try check(desk.art.outline.value(ref).x == -3.5,"Shift-arrow nudge failed.")
        desk.xField.stringValue="7.1";desk.move.performClick(nil)
        try check(desk.art.outline.value(ref).x == -3.5 && desk.notice.stringValue.contains("−6"),"Over-limit coordinate accepted.")
        desk.xField.stringValue="-4";desk.yField.stringValue="-2.25";desk.move.performClick(nil)
        try check(desk.art==shifted,"Typed point failed.")
        desk.split.performClick(nil)
        try check(desk.art.outline.parts.count==start.outline.parts.count+1,"Split button failed.")
        desk.undo.performClick(nil)
        let middle=desk.art.outline.sample(1,0.53)
        try mouse(.leftMouseDown,middle,2)
        try check(desk.art.outline.parts.count==start.outline.parts.count+1,"Double-click split missed.")
        choose(desk.kind,1)
        try check(desk.art.outline.parts[1].count==2,"Line conversion failed.")
        choose(desk.kind,2);choose(desk.kind,3)
        try check(desk.art.outline.parts[1].count==6,"Curve controls failed.")
        desk.remove.performClick(nil)
        try check(desk.art.outline.parts.count==start.outline.parts.count,"Delete failed.")
        desk.mirror.performClick(nil)
        desk.mirror.performClick(nil)
        desk.templates.selectItem(withTitle:"Bell")
        desk.loadButton.performClick(nil)
        let n=desk.art.colors.count
        desk.theme.performClick(nil)
        try check(desk.art.palette.isEmpty,"Theme did not remove palette.")
        desk.undo.performClick(nil)
        desk.addColor.performClick(nil)
        try check(desk.art.colors.count==n+1,"Add color failed.")
        desk.dropColor.performClick(nil)
        choose(desk.paints,1)
        desk.well.color=NSColor.holiday("#FF91A3")!
        desk.well.sendAction(desk.well.action,to:desk.well.target)
        try check(desk.art.palette[1]=="#FF91A3","Color well failed.")
        for (item,value) in [(desk.size,1.78),(desk.spacing,31.5)] {
            item.doubleValue=value;item.sendAction(item.action,to:item.target)
        }
        try check(desk.art.size==1.78 && desk.art.spacing==31.5,"Scale or spacing edit failed.")
        choose(desk.points,1)
        try capture(root,"painted-glass")
        let url=store.root.appendingPathComponent("Berry Bells.json")
        try desk.write(to:url)
        let file=try Pack(Documents.load(url))
        try check(file.id=="berry-bells" && file.settings.count==4,"Pack leaked other settings.")
        do { try desk.write(to:url);throw LightError("test","Existing pack replaced.") }
        catch let e as LightError where e.code=="cannot_create" {}
        desk.use.performClick(nil)
        let staged=try store.read()
        try check(staged.revision==prior.revision && studio.pending.number("bulbSpacing")==31.5,"Staging changed desktop.")
        studio.apply.performClick(nil)
        let saved=try store.read()
        try check(saved.revision != prior.revision && saved.look.number("bulbSpacing")==31.5,"Glass apply failed.")
        studio.glassButton.performClick(nil)
        guard let stale=studio.glassWindow else { throw LightError("test","Reopen failed.") }
        let latest=try store.save(["snowWind":18.25],expected:saved.revision)
        stale.mirror.performClick(nil)
        stale.use.performClick(nil)
        let after=try store.read()
        try check(after.revision==latest.revision && stale.notice.stringValue.contains("changed"),"Stale glass edit applied.")
        stale.cancel.performClick(nil)
        studio.discardDraft()
        studio.installFile(url)
        try check(jsonString(studio.draft)==jsonString(file.settings),"Saved glass could not be reinstalled.")
        try store.remove("berry-bells",isPack:true)
        studio.discardDraft()
        print("PASS native glass editing, drag, snap, undo, redo, nudge, typed movement, split, conversion, mirror, paint, export, staged apply, conflict and reinstall")
    }
}
