import AppKit

enum SkyChecks {
    static func run(_ w:WorkshopWindow,store:WorkshopStore,capture:(NSView,String)throws->Void) throws {
        func expect(_ ok:Bool,_ why:String)throws { if !ok { throw LightError("test",why) } }
        let stage=w.stage,sky=stage.northern
        let root=w.window!.contentView!
        func play(_ count:Int) {
            for _ in 0..<count { autoreleasepool { stage.frame(1/60) } }
        }
        func field(_ key:String)throws {
            w.groups.selectItem(withTitle:"Northern lights")
            w.groups.sendAction(w.groups.action,to:w.groups.target)
            guard let row=w.fields.itemArray.first(where:{ $0.representedObject as? String==key }) else {
                throw LightError("test","Missing northern sky field \(key).")
            }
            w.fields.select(row)
            w.fields.sendAction(w.fields.action,to:w.fields.target)
        }
        func change(_ key:String,_ value:String)throws {
            try field(key)
            w.value.stringValue=value
            w.editValue.performClick(nil)
        }
        func image(_ layer:CALayer)throws->CGImage {
            guard let raw=layer.contents,CFGetTypeID(raw as CFTypeRef)==CGImage.typeID else {
                throw LightError("test","Missing live sky image.")
            }
            return raw as! CGImage
        }
        func pixels(_ layer:CALayer)throws->Data {
            guard let data=try image(layer).dataProvider?.data else { throw LightError("test","Missing image data.") }
            return data as Data
        }
        w.discardDraft()
        let before=try store.read()
        w.choose("borealis")
        stage.reset()
        try field("aurora")
        try expect(w.toggle.state == .on && !w.wishButton.isHidden && w.shakeButton.isHidden && !sky.isHidden,"Missing sky actions.")
        play(1)
        let first=try pixels(sky.curtain)
        let originalMoon=try pixels(sky.moon)
        let tick=sky.painter.draws
        play(13)
        try expect(try pixels(sky.curtain) != first && sky.painter.draws>tick && sky.painter.draws<=tick+5,"Aurora did not move on the intended clock.")
        try expect(sky.hitTest(NSPoint(x:200,y:100))==nil,"Sky intercepted a click.")
        play(75)
        try expect(sky.visibleStars==1 && sky.launched==1,"First shooting star did not appear.")
        let start=sky.shower.sublayers!.first!.position
        play(19)
        try expect(sky.shower.sublayers!.first!.position != start,"Shooting star stood still.")
        try capture(root,"borealis")
        try change("auroraSpeed","0")
        let still=try pixels(sky.curtain)
        let pauseAt=sky.painter.draws
        play(16)
        try expect(try pixels(sky.curtain)==still && sky.painter.draws==pauseAt,"Stationary ribbons are being redrawn.")
        try change("moonPhase","0.5")
        try expect(try pixels(sky.moon) != originalMoon,"Lunar phase failed to change.")
        try change("meteorRate","0")
        w.wishButton.performClick(nil)
        play(12)
        try expect(sky.visibleStars==1 && !sky.shower.sublayers!.isEmpty,"The Workshop wish did not launch a meteor.")
        for _ in 0..<15 { sky.wish() }
        try expect(sky.visibleStars==6 && sky.shower.sublayers?.count==6,"The meteor limit failed.")
        play(99)
        try expect(sky.visibleStars==0 && (sky.shower.sublayers ?? []).isEmpty,"Meteor cleanup failed.")
        try field("aurora")
        w.toggle.performClick(nil)
        try expect(sky.curtain.contents==nil && !sky.moon.isHidden && sky.painter.size == .zero,"Switching off the curtains did not release their backing store.")
        try field("moon")
        w.toggle.performClick(nil)
        try expect(sky.isHidden && sky.moon.contents==nil && w.wishButton.isHidden,"Sky did not switch off.")
        try change("meteorRate","16")
        try expect(!sky.isHidden && sky.curtain.isHidden && sky.moon.isHidden,"Meteor-only mode failed.")
        play(90)
        try expect(sky.visibleStars>0,"Missing automatic meteor.")
        w.choose("foxglove-moon")
        stage.reset()
        try field("meteorColor")
        play(111)
        try capture(root,"foxglove-moon")
        let desk=HolidayStage(frame:CGRect(x:0,y:0,width:420,height:225),desktop:true)
        desk.apply(w.pending)
        desk.frame(0.02)
        try expect(desk.northern.isHidden && desk.night.superview==nil && desk.northern.painter.draws==0,"A pack enabled desktop sky.")
        try change("skyOverlay","0.22")
        let preview=w.pending
        desk.apply(preview)
        desk.frame(0.02)
        func finishPaint()throws {
            let deadline=ProcessInfo.processInfo.systemUptime+4
            while desk.northern.busy && ProcessInfo.processInfo.systemUptime<deadline {
                RunLoop.main.run(until:Date(timeIntervalSinceNow:0.005))
            }
            try expect(!desk.northern.busy,"Sky worker did not finish.")
            desk.frame(0)
        }
        try expect(desk.northern.busy,"Desktop blocked on a synchronous paint.")
        try finishPaint()
        try expect(!desk.northern.isHidden && abs(desk.northern.alphaValue-0.22)<0.001 && desk.northern.curtain.contents != nil && desk.night.superview==nil,"Opt-in translucent sky failed.")
        desk.fadeScenery(0.5)
        try expect(abs(desk.northern.alphaValue-0.11)<0.001,"Desktop sky did not fade with the switch.")
        desk.frame(0.10)
        try expect(desk.northern.busy,"Could not start sky work before disabling it.")
        desk.apply(Look())
        try finishPaint()
        try expect(desk.northern.isHidden && desk.northern.moon.contents==nil && desk.northern.curtain.contents==nil,"Desktop retained the old sky.")
        let snapshot=try store.read()
        try expect(snapshot.revision==before.revision,"Wish or preview edited the profile.")
        w.apply.performClick(nil)
        let after=try store.read()
        try expect(after.look.flag("aurora") && after.look.number("skyOverlay")==0.22 && after.look.flag("moon"),"Sky did not reach the fixture profile.")
        w.undo.performClick(nil)
        let restored=try store.read()
        try expect(jsonString(restored.look.values)==jsonString(before.look.values),"Sky undo changed the original profile.")
        let plain=Look(["aurora":true,"auroraGlow":1.25,"auroraSeed":57,"moon":true,"meteorRate":14])
        let export=Recording(look:plain,width:504,height:262)
        export.advance(1.85)
        let live=Recording(look:plain,width:504,height:262)
        live.stage.northern.postponePaint=false
        live.advance(1.85)
        let saved=try Studio.snapshot(export.stage,scale:1)
        let moving=try Studio.snapshot(live.stage,scale:1)
        try expect(moving==saved && export.stage.northern.painter.draws==1,"On-demand export differs from the matching live scene.")
        let raw=try image(live.stage.northern.curtain)
        let data=try pixels(live.stage.northern.curtain)
        var seams=0,lit=0
        data.withUnsafeBytes { buf in
            let bytes=buf.bindMemory(to:UInt8.self)
            for y in 0..<raw.height {
                for x in 1..<(raw.width-1) {
                    let n=raw.bytesPerRow*y+4*x+3
                    if bytes[n]>=15 { lit+=1 }
                    if bytes[n]==0 && bytes[n-4]>12 && bytes[n+4]>12 { seams+=1 }
                }
            }
        }
        try expect(seams==0 && lit>raw.width*raw.height/7,"Disconnected rays or no illuminated sky.")
        let curtain=live.stage.northern
        curtain.frame.size=CGSize(width:4096,height:2160)
        curtain.step(0)
        try expect(curtain.painter.size==CGSize(width:1080,height:390) && curtain.curtain.bounds.size==curtain.bounds.size,"Aurora exceeded its memory bound or did not resize.")
        print("PASS northern sky, phase, manual and automatic meteors, 6-star cap, stale worker cancellation, transparent desktop opt-in, Apply and Undo, 4K size bound, \(lit) lit pixels and \(seams) seams, live/export identity")
    }
}
