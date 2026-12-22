import AppKit

// Exercise real AppKit controls and installed CLI in a hidden window. A fresh
// absolute fixture directory is mandatory. Never launch ScreenSaverEngine.
enum AppChecks {
    static func run() throws {
        let store = WorkshopStore()
        guard store.fixture, !FileManager.default.fileExists(atPath:store.root.path) else {
            throw LightError("fixture","Pass an unused absolute CHRISTMAS_LIGHTS_HOME.")
        }
        Studio.start()
        try Documents.privateFolder(store.root)
        func require(_ value: Bool, _ message: String) throws {
            if !value { throw LightError("test",message) }
        }
        func buttons(_ view:NSView) -> [NSButton] {
            (view as? NSButton).map { [$0] } ?? view.subviews.flatMap(buttons)
        }
        func click(_ root:NSView,_ label:String) throws {
            guard let row = buttons(root).first(where: { $0.title == label }), row.isEnabled else {
                throw LightError("test","Missing button \(label).")
            }
            row.performClick(nil)
        }
        func capture(_ view:NSView,_ name:String) throws {
            view.layoutSubtreeIfNeeded()
            view.displayIfNeeded()
            if #available(macOS 14.2,*), CommandLine.arguments.contains("--visible-fixtures"),
               let panel = view.window as? NSPanel, let bytes = try OwnPanelCapture.take(panel) {
                try Studio.write(bytes,to:store.root.appendingPathComponent(name+".png"))
                print("PASS isolated live fixture capture \(name)")
                return
            }
            guard let bitmap = view.bitmapImageRepForCachingDisplay(in:view.bounds) else { throw LightError("test","Cannot cache \(name)") }
            view.cacheDisplay(in:view.bounds,to:bitmap)
            guard let bytes = bitmap.representation(using:.png,properties:[:]) else { throw LightError("test","Missing PNG.") }
            try Studio.write(bytes,to:store.root.appendingPathComponent(name+".png"))
        }
        func cli(_ words:[String]) throws {
            let task = Process()
            task.executableURL = Bundle.main.executableURL!.deletingLastPathComponent().appendingPathComponent("lights")
            task.arguments = words
            task.standardOutput = FileHandle.nullDevice
            try task.run()
            task.waitUntilExit()
            try require(task.terminationStatus == 0,"CLI \(words) failed.")
        }
        let controller = Controller(store:store,testing:true)
        controller.launchScreenSaver = { _,_ in fatalError("No engine launch allowed") }
        controller.buildPreferencesForTest()
        controller.rebuild()
        guard let stage = controller.stages.first, let panel = controller.panels.first, let shell = controller.preferences.contentViewController?.view else {
            throw LightError("test","Missing preview panel or preferences.")
        }
        try require(panel.ignoresMouseEvents && !panel.canBecomeKey && !panel.isVisible,"Overlay is not click-through.")
        let host = NSPanel(contentRect:shell.bounds,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        host.contentView = shell
        guard let close = buttons(shell).first(where:{ $0.toolTip == "Close preferences" }) else { throw LightError("test","Missing close control.") }
        try require(close.imagePosition == .imageOnly && close.image != nil,"Close icon hidden.")
        try capture(shell,"lights")
        try click(shell,"Turn Lights Off")
        var now = controller.lastTick
        func step(_ frames:Int, cursor:CGPoint = CGPoint(x:-100,y:-100), shift:Bool = false) {
            for _ in 0..<frames {
                now += 1.0/60
                controller.tickDesktop(now:now,cursor:cursor,shift:shift)
            }
        }
        step(48)
        try require(controller.power.stowed && !(try store.read()).look.flag("lightsPowered"),"Power did not retract and persist.")
        try click(shell,"Turn Lights On")
        step(60)
        try require(controller.power.warmth == 1,"Power did not recover.")
        for (side,bit) in [("Top",1),("Left",8),("Bottom",4),("Right",2)] {
            try click(shell,side)
            step(45)
            try require(controller.edgeMask == 15-bit,"Wrong \(side) edge.")
            try click(shell,side)
        }
        for shape in BulbShape.allCases {
            try click(shell,shape.rawValue)
            try require(stage.lights.shape == shape,"Glass button failed.")
        }
        try click(shell,"Elicit")
        try require(stage.lights.theme == .elicit,"Palette control failed.")
        try click(shell,"Keep lights steady")
        try require(stage.lights.paused,"Steady failed.")
        try click(shell,"Keep lights steady")
        guard let tabs = shell.subviews.compactMap({$0 as? NSSegmentedControl}).first else { throw LightError("test","Missing tab bar.") }
        try require(tabs.segmentCount==4,"Missing Events tab.")
        for i in 0..<tabs.segmentCount {
            tabs.selectedSegment = i
            tabs.sendAction(tabs.action,to:tabs.target)
            let page = controller.preferencePages[i]
            try require(!page.isHidden,"Cannot select page \(i).")
            for control in page.subviews.compactMap({$0 as? NSSlider}) {
                let value = control.minValue + (control.maxValue-control.minValue) * 0.53
                control.doubleValue = value
                control.sendAction(control.action,to:control.target)
                try require(abs(control.doubleValue-value)<0.001,"Slider failed \(control.tag).")
            }
            try capture(shell,"page-\(i)")
        }
        tabs.selectedSegment = 1; tabs.sendAction(tabs.action,to:tabs.target)
        try click(shell,"Enable snowfall")
        try require(controller.snowEnabled && !stage.snow.isHidden,"Snow checkbox failed.")
        for tool in SnowTool.allCases {
            try click(shell,tool.rawValue)
            try require(stage.snowSettings.tool == tool,"Tool selection failed.")
        }
        try click(shell,"Hold Shift to use tool")
        try require(!stage.snowSettings.holdShift,"Modifier setting failed.")
        try click(shell,"Hold Shift to use tool")
        try click(shell,"Clear drifts")
        try require(stage.snow.model.mass == 0,"Clear drift button failed.")
        print("PASS AppKit power, all edges, bulbs, Elicit, tab controls, sliders, tools and click-through overlay")
        try cli(["set","snowDensity","2.6","bulbSpacing","22","snowWind","-18","twinkleMode","Duet"])
        step(50)
        try require(stage.look.number("bulbSpacing") == 22 && stage.snowSettings.values[0] == 2.6,"CLI did not hot-reload.")
        let good = try Data(contentsOf:store.location)
        try Data("{bad".utf8).write(to:store.location,options:.atomic)
        step(50)
        try require(!controller.warning.stringValue.isEmpty && stage.look.number("bulbSpacing") == 22,"Invalid edits did not retain last good state.")
        try good.write(to:store.location,options:.atomic)
        step(50)
        try click(shell,"Workshop")
        guard let workshop = controller.workshop else { throw LightError("test","No workshop window.") }
        let before = try store.read()
        workshop.choose("peppermint-sky")
        try require(workshop.stage.look.string("twinkleMode") == "Tide","Pack preview did not load.")
        try require(try store.read().revision == before.revision,"Preview touched live settings.")
        for i in 0..<workshop.groups.numberOfItems {
            workshop.groups.selectItem(at:i)
            workshop.groups.sendAction(workshop.groups.action,to:workshop.groups.target)
            for j in 0..<workshop.fields.numberOfItems {
                workshop.fields.selectItem(at:j)
                workshop.fields.sendAction(workshop.fields.action,to:workshop.fields.target)
                try require(!workshop.hint.stringValue.isEmpty,"Empty inspector field.")
            }
        }
        workshop.groups.selectItem(withTitle:"Lights"); workshop.refreshFields()
        workshop.fields.selectItem(withTitle:"Spacing"); workshop.refreshField()
        workshop.value.stringValue = "6"
        workshop.editValue.performClick(nil)
        try require(workshop.status.stringValue.contains("bulbSpacing"),"Invalid inspector edit not rejected.")
        workshop.value.stringValue = "30"
        workshop.editValue.performClick(nil)
        try require(workshop.stage.look.number("bulbSpacing") == 30,"Inspector did not stage spacing.")
        try capture(workshop.window!.contentView!,"workshop")
        try Studio.write(Studio.snapshot(workshop.stage),to:store.root.appendingPathComponent("stage.png"))
        workshop.apply.performClick(nil)
        try require(try store.read().look.number("bulbSpacing") == 30 && stage.look.number("bulbSpacing") == 30,"Apply did not reach desktop.")
        workshop.undo.performClick(nil)
        try require(try store.read().look.number("bulbSpacing") == 22,"Undo did not restore.")
        workshop.choose("candlelight")
        try cli(["set","bulbSpacing","29"])
        step(48)
        try require(!workshop.apply.isEnabled && workshop.status.stringValue.contains("elsewhere"),"Stale preview was not blocked.")
        workshop.revert.performClick(nil)
        try require(workshop.stage.look.number("bulbSpacing") == 29,"Revert did not load newer edit.")
        let sample = store.root.appendingPathComponent("new-pack.json")
        var custom = try store.pack("polar-post").document
        custom["id"] = "local-ice"; custom["name"] = "Local Ice"
        try Documents.create(custom,sample)
        workshop.installFile(sample)
        try require(try store.pack("local-ice").name == "Local Ice","Install failed.")
        try require(try store.read().look.number("bulbSpacing") == 29,"Install affected live settings.")
        workshop.apply.performClick(nil)
        try require(stage.look.int("lightsEdgeMask") == 11,"Pack did not apply.")
        print("PASS native Workshop edit, preview, Apply, Undo, file import, stale conflict, invalid JSON recovery and real CLI hot reload")
        controller.showPostcard()
        guard let card = controller.postcard?.contentView else { throw LightError("test","Missing first-run card.") }
        try capture(card,"announcement")
        try click(card,"Dismiss")
        controller.showPostcard()
        try require(controller.postcard == nil,"Card repeated after dismissal.")
        let restarted = Controller(store:store,testing:true)
        restarted.showPostcard()
        try require(restarted.postcard == nil,"Dismissal did not persist.")
        try "old".write(to:store.root.appendingPathComponent("last-card.txt"),atomically:true,encoding:.utf8)
        restarted.showPostcard()
        guard let update = restarted.postcard?.contentView else { throw LightError("test","Update did not show card.") }
        try click(update,"Open Christmas album")
        try require(restarted.album != nil && restarted.postcard == nil,"Update did not lead to album.")
        try click(shell,"Album")
        guard let album = controller.album else { throw LightError("test","Missing album.") }
        try require(album.card.index == Album.entries.count-1 && album.card.photo != nil,"Last card is wrong.")
        for i in Album.entries.indices.reversed() {
            try require(album.card.index == i && album.card.photo != nil,"Missing photo \(i).")
            if i > 0 { album.previous.performClick(nil) }
        }
        try require(!album.previous.isEnabled,"Album can go below zero.")
        while album.next.isEnabled { album.next.performClick(nil) }
        try AlbumChecks.run(album,store:store,capture:capture)
        album.preview.performClick(nil)
        try require(!workshop.draft.isEmpty && !album.next.isEnabled,"Album preview did not stage look.")
        album.done.performClick(nil)
        try require(!panel.isVisible && !host.isVisible,"Hidden tests raised windows.")
        print("PASS illustrated card, dismissal, restart, upgrade, album pagination and Try this scene")
        try LandscapeChecks.run(controller:controller,workshop:workshop,store:store)
        try HearthChecks.run(controller:controller,workshop:workshop,store:store)
        if let root = workshop.window?.contentView {
            try capture(root,"hearth-workshop")
        }
        try VillageChecks.run(controller:controller,workshop:workshop,store:store)
        try SleighChecks.run(controller:controller,workshop:workshop,store:store)
        try PaperChecks.run(controller:controller,workshop:workshop,store:store)
        if let root = workshop.window?.contentView {
            workshop.choose("red-visitor")
            workshop.groups.selectItem(withTitle:"Paper theatre")
            workshop.refreshFields()
            workshop.stage.reset()
            for _ in 0..<270 { autoreleasepool { workshop.stage.frame(1/60) } }
            try capture(root,"paper-workshop")
            try PaperChecks.edit(workshop,store:store,capture:capture)
        }
        if let root = workshop.window?.contentView {
            workshop.choose("midnight-mail")
            workshop.groups.selectItem(withTitle:"Sleigh")
            workshop.refreshFields()
            try require(!workshop.flyButton.isHidden && workshop.stokeButton.isHidden,"Scene actions did not update.")
            workshop.stage.reset()
            for _ in 0..<453 { autoreleasepool { workshop.stage.frame(1/60) } }
            try capture(root,"midnight-workshop")
            try FilmChecks.run(workshop,store:store,capture:capture)
            workshop.choose("north-pole")
            try require(!workshop.flyButton.isHidden && !workshop.stokeButton.isHidden,"Missing combined scene actions.")
            workshop.flyButton.performClick(nil)
            workshop.stokeButton.performClick(nil)
            try require(workshop.stage.sleigh.inFlight && !workshop.stage.hearth.isHidden,"Failed to animate both layers.")
            for _ in 0..<337 { autoreleasepool { workshop.stage.frame(1/60) } }
            try capture(root,"north-pole-workshop")
            workshop.choose("candlelight")
            try require(workshop.flyButton.isHidden && workshop.stokeButton.isHidden && workshop.stage.village.isHidden,"Stale scene actions.")
            print("PASS combined hearth and sleigh controls and clean scene switching")
            try GlassChecks.run(workshop,store:store,capture:capture)
            try WeatherChecks.run(workshop,store:store,capture:capture)
            try KeepsakeChecks.run(workshop,store:store,capture:capture)
            try MixerChecks.run(workshop,store:store,capture:capture)
            try SkyChecks.run(workshop,store:store,capture:capture)
            try RailChecks.run(workshop,store:store,capture:capture)
            try DesktopChecks.run()
        }
    }
}
