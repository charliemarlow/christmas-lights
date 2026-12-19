import AppKit

enum WeatherChecks {
    static func run(_ w:WorkshopWindow,store:WorkshopStore,capture:(NSView,String)throws->Void) throws {
        func check(_ value:Bool,_ message:String) throws {
            guard value else { throw LightError("test",message) }
        }
        let scene=w.stage
        let snow=scene.snow
        let grove=snow.hillside.boughs
        let root=w.window!.contentView!
        let source=try store.read()
        func play(_ frames:Int) {
            for i in 0..<frames {
                autoreleasepool { scene.frame(1/60);if i%60==0 { CATransaction.flush() } }
            }
        }
        func field(_ name:String)throws {
            w.groups.selectItem(withTitle:"Winter weather")
            w.refreshFields()
            guard let item=w.fields.itemArray.first(where:{ $0.representedObject as? String == name }) else {
                throw LightError("test","Missing weather control \(name).")
            }
            w.fields.select(item)
            w.refreshField()
        }
        w.choose("powder-day")
        scene.reset()
        try field("branchSnow")
        try check(!w.shakeButton.isHidden && !w.toggle.isHidden && w.toggle.state == .on,"No native powder controls.")
        play(500)
        try check(grove.holds>12 && grove.liveCaps>2 && grove.caught==grove.shed+grove.holds,"No accountable branch loads.")
        try check(snow.weather.count>0 && snow.weather.streaks.path == nil,"Crystal-only mode failed.")
        let held=grove.holds
        try capture(root,"powder-day-workshop")
        let before=grove.shed
        let stored=grove.holds
        w.shakeButton.performClick(nil)
        play(1)
        try check(grove.shed>=before+stored && !snow.model.airborne.isEmpty,"Workshop shake did not return powder to the simulation.")
        play(22)
        try capture(root,"powder-puff")
        try check(grove.caught==grove.holds+grove.shed,"Shake lost flakes.")
        try field("branchCapacity")
        w.value.stringValue="14"
        w.editValue.performClick(nil)
        try check(scene.snowSettings.branchCapacity==14,"No live capacity change.")
        play(440)
        guard let spot=grove.loaded else { throw LightError("test","No powder for heat lamp.") }
        var custom=w.pending.values
        custom["snowTool"]=SnowTool.melt.rawValue
        scene.apply(Look(custom))
        scene.frame(1/60,pointer:spot)
        try check(grove.melted>0 && grove.caught==grove.holds+grove.shed+grove.melted,"Heat lamp did not reach snow on the pine.")
        play(180)
        guard let branch=grove.loaded else { throw LightError("test","No catch for blower.") }
        custom["snowTool"]=SnowTool.blower.rawValue
        scene.apply(Look(custom))
        let was=grove.shed
        scene.frame(1/60,pointer:branch)
        try check(grove.shed>was && grove.caught==grove.holds+grove.shed+grove.melted,"Blower did not dislodge snow.")
        try field("branchSnow")
        w.toggle.performClick(nil)
        try check(!grove.enabled && w.shakeButton.isHidden && w.toggle.state == .off,"Toggling tree snow did not remove layers.")
        w.toggle.performClick(nil)
        try check(grove.enabled && !w.shakeButton.isHidden,"Cannot reenable tree snow.")
        print("PASS Workshop collected \(held) flakes, shook \(stored), adjusted capacity and used the heat lamp and blower")
        w.choose("winter-gale")
        scene.reset()
        try field("snowStreaks")
        play(640)
        try check(snow.model.lifted>8 && grove.caught>0 && grove.shed>0 && abs(grove.flex(0))>0.001,"Wind, recoil or erosion failed.")
        try check(snow.weather.count>1 && snow.weather.streaks.path?.isEmpty==false,"No crystal paths in gale.")
        try capture(root,"winter-gale-workshop")
        print("PASS gusts caught \(grove.caught), dropped \(grove.shed), lifted \(snow.model.lifted) and drew \(snow.weather.count) rotating crystals")
        snow.clearSnow()
        try check(snow.model.mass==0 && grove.holds==0 && grove.liveCaps==0,"Clear left powder behind.")
        w.discardDraft()
        let unchanged=try store.read().revision==source.revision
        try check(unchanged,"Weather preview changed the saved settings.")
        try physics(try store.pack("winter-gale").settings)
    }

    static func physics(_ values:Object) throws {
        func check(_ ok:Bool,_ why:String) throws { if !ok { throw LightError("test",why) } }
        var config=Look(values).snow
        config.gust=0
        config.branchCapacity=8
        config.branchCatch=0
        let pine=CALayer()
        pine.position=CGPoint(x:170,y:12)
        pine.bounds=CGRect(x:0,y:0,width:80,height:116)
        let t=Hillside.Tree(layer:pine,x:170,size:116,phase:0,growth:1)
        let wood=Boughs()
        wood.setup([t],width:360)
        wood.position(index:0,tree:t,angle:0,capacity:8)
        let flake=SnowField.Flake(x:170,y:10,speed:130,radius:1,phase:0,drift:0)
        func catchOne()->Bool { wood.capture(flake,from:CGPoint(x:170,y:155),at:0,settings:config) }
        try check(!catchOne(),"Zero catch probability still absorbed a flake.")
        config.branchCatch=1
        for _ in 0..<48 { try check(catchOne(),"Missed a branch in a swept collision.") }
        try check(!catchOne() && wood.holds==48,"Overloaded a branch.")
        let dummy=SnowField.Grain(x:0,y:0,vx:0,vy:0,shade:1,life:5)
        var air=Array(repeating:dummy,count:1800)
        func advance(_ wind:CGFloat,_ when:Double) {
            wood.advance(1/60,time:when,wind:wind,pointer:nil,settings:config,into:&air)
        }
        wood.jostle()
        advance(0,0.01)
        try check(wood.holds==48 && air.count==1800,"Full particle pool lost held snow.")
        air.removeLast(11)
        advance(0,0.02)
        try check(wood.holds==37 && air.count==1800,"Shake did not consume precisely the free slots.")
        air.removeAll()
        advance(0,0.03)
        try check(wood.holds==0 && air.count==37 && wood.caught==wood.shed,"Release was not conserved after a blocked frame.")
        wood.clear()
        wood.position(index:0,tree:t,angle:0,capacity:8)
        for _ in 0..<8 { _=catchOne() }
        air.removeAll()
        advance(0,0.2)
        try check(wood.holds==8,"A loaded branch did not wait.")
        advance(0,2.1)
        try check(wood.holds==3 && air.count==5,"Full branch did not shed a clump.")
        for i in 0..<240 { advance(143,3+Double(i)/60) }
        try check(wood.shed==8 && wood.holds==0 && air.count==8,"High wind did not unload a branch.")
        var model=SnowField()
        model.layout(CGSize(width:840,height:360))
        model.tick(0,settings:config,pointer:nil,prior:nil)
        let start=model.mass
        for _ in 0..<240 { model.scour(wind:28,amount:1,dt:1/60) }
        try check(model.lifted==0 && model.mass==start,"Erosion below the threshold.")
        for _ in 0..<400 { model.scour(wind:-116,amount:1,dt:1/60) }
        try check(model.lifted>120 && model.mass==start && model.airborne.count<=1800 && model.airborne.allSatisfy{$0.vx<0},"Non-conservative or misdirected erosion.")
        print("PASS six tier collision, capacity, overload, deferred release at 1,800, gusts and conservative takeoff for \(model.lifted) grains")
    }
}
