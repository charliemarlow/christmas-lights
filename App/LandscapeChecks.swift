import AppKit

enum LandscapeChecks {
    static func run(controller:Controller,workshop:WorkshopWindow,store:WorkshopStore) throws {
        func check(_ value:Bool,_ message:String) throws {
            guard value else { throw LightError("test",message) }
        }
        let base = try store.pack("fir-run").settings
        let look = Look(base)
        var model = SnowField()
        model.layout(CGSize(width:724,height:340))
        var physics = look.snow
        model.tick(0,settings:physics,pointer:nil,prior:nil)
        let initial = model.mass
        let crest = model.heights.max()! - model.heights.min()!
        try check(crest >= 12 && initial > 1200,"Terrain did not seed real grains.")
        let start = model.riders
        for _ in 0..<480 { model.ride(dt:1.0/60,settings:physics) }
        try check(model.mass == initial && model.earthMoved > 20,"Rider carving lost snow or did not transfer it.")
        try check(model.riders.count == 4 && model.riders[0].x != start[0].x && model.trails.count > 24,"Riders left no tracks.")
        try check(model.riders.contains { $0.sled } && model.riders.contains { !$0.sled },"No mixed rider poses.")
        physics.carve = false
        let moved = model.earthMoved
        for _ in 0..<120 { model.ride(dt:1.0/60,settings:physics) }
        try check(model.earthMoved == moved,"Carving toggle failed.")
        var dry = physics
        dry.riderCount = 0
        for tool in [SnowTool.shovel,.broom,.blower,.plow,.melt,.snowmaker] {
            var copy = model
            let p = CGPoint(x:365,y:copy.surface(365))
            copy.work(tool,at:p,from:CGPoint(x:344,y:p.y),radius:46,dt:0.05)
            if tool == .melt { try check(copy.mass < initial,"Heat must remove mass.") }
            else if tool == .snowmaker { try check(copy.mass > initial && !copy.airborne.isEmpty,"Maker must add powder.") }
            else { try check(copy.mass == initial && copy.heights != model.heights,"Tool failed mass check \(tool).") }
        }
        model.clear()
        model.tick(0,settings:dry,pointer:nil,prior:nil)
        try check(model.mass == 0,"Clear drifts immediately reseeded its hill.")
        let output = store.root.appendingPathComponent("terrain")
        try Documents.privateFolder(output)
        let scene = workshop.stage
        scene.reset()
        scene.apply(look)
        func simulate(_ frames:Int) {
            for i in 0..<frames {
                autoreleasepool { scene.frame(1.0/60); if i%60 == 0 { CATransaction.flush() } }
            }
        }
        simulate(45)
        let small = scene.snow.hillside.tallest
        let first = try Studio.snapshot(scene,scale:1)
        try Studio.write(first,to:output.appendingPathComponent("early.png"))
        simulate(315)
        let adult = scene.snow.hillside.tallest
        let late = try Studio.snapshot(scene,scale:1)
        try Studio.write(late,to:output.appendingPathComponent("late.png"))
        try check(first != late && adult > small*1.7 && scene.snow.hillside.visibleTrees > 5,"Trees did not grow.")
        try check(scene.snow.hillside.visibleRiders >= 2 && scene.snow.model.earthMoved > 10,"Live riders missing.")
        let before = scene.snow.model.heights
        scene.apply(Look(base.merging(["bulbPalette":["#FFEEDD"]]) { _,v in v }))
        scene.frame(0)
        try check(scene.snow.model.heights == before,"Cosmetic edits rebuilt the bank.")
        print("PASS growing forest, live skiers and sledders, finite tracks, grain conservation, hill clearing and color edits")
        guard let stage = controller.stages.first, let panel = controller.panels.first else { throw LightError("test","No overlay.") }
        var now = controller.lastTick
        func tick(x:CGFloat,y:CGFloat,shift:Bool) {
            now += 1/60
            controller.tickDesktop(now:now,cursor:CGPoint(x:panel.frame.minX+x,y:panel.frame.minY+y),shift:shift)
        }
        try check(controller.edit(base.merging(["riders":0,"snowHoldShift":true,"snowToolSize":52,"toolCursor":true]) { _,v in v }),"Cannot install Fir Run fixture.")
        var art = Set<String>()
        for (i,tool) in [SnowTool.shovel,.blower,.broom,.melt,.plow,.snowmaker].enumerated() {
            let row = controller.snowToolRows.first { $0.title == tool.rawValue }!
            row.performClick(nil)
            stage.reset()
            tick(x:400,y:32,shift:false)
            let y = stage.snow.model.surface(400)
            let old = stage.snow.model.mass
            try check(stage.tool.active == .off && stage.tool.layer.isHidden,"Passive badge visible.")
            let prior = stage.snow.model.heights
            tick(x:400,y:y,shift:true)
            try check(stage.tool.active == tool && !stage.tool.layer.isHidden && stage.tool.cursor == nil,"Desktop icon failed \(tool.rawValue).")
            try check(stage.snow.model.heights != prior || !stage.snow.model.airborne.isEmpty,"Desktop input did not touch snow.")
            if tool == .melt { try check(stage.snow.model.mass < old,"Live heat did not remove grains.") }
            if tool == .snowmaker { try check(stage.snow.model.mass > old,"Live snowmaker did not add grains.") }
            let image = try Studio.snapshot(stage,scale:1)
            try Studio.write(image,to:output.appendingPathComponent("pointer-\(i).png"))
            tick(x:410,y:y,shift:false)
            try check(stage.tool.active == .off && stage.tool.layer.isHidden,"Shift release did not remove badge.")
            scene.apply(controller.look)
            scene.frame(1/60,pointer:CGPoint(x:356,y:45))
            try check(scene.tool.active == tool && scene.tool.cursor != nil && scene.tool.layer.isHidden,"Missing native cursor.")
            let artImage = NSBitmapImageRep(cgImage:scene.tool.art!).representation(using:.png,properties:[:])!
            art.insert(Documents.digest(artImage))
            try Studio.write(artImage,to:output.appendingPathComponent("tool-\(i).png"))
            scene.frame(1/60,pointer:CGPoint(x:350,y:245))
            try check(scene.tool.cursor == nil,"Workshop cursor escaped the snow zone.")
        }
        try check(art.count == 6,"Expected six distinct tool images.")
        try check(controller.edit(["toolCursor":false]),"Cannot disable images.")
        tick(x:405,y:32,shift:true)
        try check(stage.tool.layer.isHidden && stage.tool.active == .off,"Disabled badge was shown.")
        print("PASS six real tool controls, desktop movement, Shift release, Workshop cursor assets and off switch")
    }
}
