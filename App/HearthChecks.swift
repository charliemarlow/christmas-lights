import AppKit

enum HearthChecks {
    static func run(controller:Controller,workshop:WorkshopWindow,store:WorkshopStore) throws {
        func check(_ condition: Bool,_ why: String) throws {
            if !condition { throw LightError("test",why) }
        }
        let output = store.root.appendingPathComponent("hearth")
        try Documents.privateFolder(output)
        let settings = try store.pack("hickory-house").settings
        let look = Look(settings)
        var quiet = settings
        quiet["fireFuel"] = 0.0
        let cold = FireBox(Look(quiet))
        for _ in 0..<150 { cold.advance(1/60) }
        try check(cold.luminance == 0,"Cold fireplace self-ignited.")
        cold.stoke()
        for _ in 0..<60 { cold.advance(1/60) }
        try check(cold.luminance > 0 && cold.boost > 0,"Poker added no heat.")
        let simulator = FireBox(look)
        for _ in 0..<150 { simulator.advance(1/60) }
        let twin = FireBox(look)
        for _ in 0..<75 { twin.advance(1/30) }
        try check(abs(simulator.steps-twin.steps) <= 1 && abs(simulator.luminance-twin.luminance) < 0.08,"Frame rate changed burn significantly.")
        try check(simulator.luminance > 0 && simulator.steps > 108 && simulator.sparks.count <= 84,"Invalid heat or particle count.")
        let start = simulator.luminance
        simulator.stoke()
        for _ in 0..<18 { simulator.advance(1/60) }
        try check(simulator.boost > 0.45 && simulator.luminance > 0,"Fire lost its stoke.")
        print("PASS zero fuel, stoking, bounded sparks and fixed steps at 30 and 60 updates/sec. Mean light \(start) → \(simulator.luminance)")

        workshop.choose("hickory-house")
        let scene = workshop.stage
        let fireplace = scene.hearth
        func capture(_ label:String) throws -> Data {
            let png = try Studio.snapshot(scene,scale:1)
            try Studio.write(png,to:output.appendingPathComponent(label+".png"))
            return png
        }
        func frames(_ count:Int) {
            for i in 0..<count {
                autoreleasepool { scene.frame(1/60); if i%60 == 0 { CATransaction.flush() } }
            }
        }
        frames(45)
        try check(!fireplace.isHidden && fireplace.opening.midX > scene.bounds.midX,"Right corner absent.")
        try check(!workshop.stokeButton.isHidden && workshop.stokeButton.isEnabled,"No Stoke button.")
        let calm = try capture("calm")
        workshop.stokeButton.performClick(nil)
        frames(20)
        let hot = try capture("stoked")
        try check(hot != calm && (fireplace.fire?.boost ?? 0) > 0.5,"Workshop Stoke action did not reach the fire.")
        let point = CGPoint(x:fireplace.opening.midX,y:fireplace.opening.minY+12)
        scene.frame(1/60,pointer:point)
        try check(fireplace.poking,"Workshop poker was not visible.")
        _ = try capture("poker")
        scene.frame(1/60)
        try check(!fireplace.poking,"Poker did not disappear.")
        var left = settings
        left["hearthSide"] = "Left"
        left["hearthWidth"] = 500.0
        left["hearthLights"] = false
        left["hearthStockings"] = false
        left["hearthGarland"] = false
        left["fireColor"] = "#2FB8FF"
        scene.apply(Look(left))
        frames(38)
        _ = try capture("left")
        try check(fireplace.opening.midX < scene.bounds.midX && scene.bounds.insetBy(dx:-1,dy:-1).contains(fireplace.fireplace),"Left corner did not fit.")
        left["poker"] = false
        scene.apply(Look(left))
        scene.frame(1/60,pointer:CGPoint(x:fireplace.opening.midX,y:fireplace.opening.midY))
        try check(!fireplace.poking,"Disabled poker remained active.")
        print("PASS Workshop button, tool illustration, independent trim and both corner layouts")

        guard let panel = controller.panels.first, let desktop = controller.stages.first else {
            throw LightError("test","Missing desktop fixture.")
        }
        var state = settings
        state["snowfall"] = false
        state["snowTool"] = SnowTool.off.rawValue
        state["snowHoldShift"] = false
        state["poker"] = true
        state["fireSound"] = false
        try check(controller.edit(state),"Could not configure desktop hearth.")
        let area = desktop.hearth.opening
        let point2 = CGPoint(x:panel.frame.minX+area.midX,y:panel.frame.minY+area.minY+12)
        var now = controller.lastTick
        func send(_ shift:Bool,_ dx:CGFloat) {
            now += 1/60
            controller.tickDesktop(now:now,cursor:CGPoint(x:point2.x+dx,y:point2.y),shift:shift)
        }
        send(false,0)
        try check(!desktop.hearth.poking,"Poker ignored Shift.")
        send(true,0)
        send(true,22)
        try check(desktop.hearth.poking && (desktop.hearth.fire?.boost ?? 0) > 0.43,"Desktop fire did not stoke.")
        try check(desktop.tool.active == .off,"Two tools active together.")
        send(false,22)
        try check(!desktop.hearth.poking && !controller.sound.active,"Unwanted tool or sound.")
        try check(controller.edit(["hearth":false]),"Cannot turn off hearth.")
        try check(desktop.hearth.isHidden && desktop.hearth.fire == nil,"Disabled hearth was still simulating.")
        print("PASS desktop Shift routing with snow disabled, no normal-pointer takeover, release and engine disposal")

        // Exercise the actual setting control, persisted state and desktop
        // audio service, forcing the controller's mixer into manual rendering.
        workshop.discardDraft()
        workshop.choose("hickory-house")
        workshop.groups.selectItem(withTitle:"Sound")
        workshop.refreshFields()
        workshop.fields.selectItem(withTitle:"Fire sounds")
        workshop.refreshField()
        try check(workshop.toggle.state == .off && !workshop.toggle.isHidden,"Missing sound checkbox.")
        workshop.toggle.performClick(nil)
        try check(!controller.sound.active && workshop.stage.look.flag("fireSound"),"Preview played audio or ignored the checkbox.")
        workshop.apply.performClick(nil)
        try check(controller.sound.active,"Apply did not sync the new audio setting.")
        for _ in 0..<14 { send(false,0) }
        let saved = try store.read()
        try check(saved.look.flag("fireSound") && controller.sound.active,"Applied sound didn't start offline graph.")
        let mixed = try controller.sound.measure(blocks:40)
        try check(mixed.rms > 0.00005 && mixed.peak<1,"Unexpected Workshop audio signal.")
        workshop.toggle.performClick(nil)
        workshop.apply.performClick(nil)
        send(false,0)
        try check(!controller.look.flag("fireSound") && !controller.sound.active,"Unchecking sound didn't stop it.")
        print("PASS Workshop checkbox → saved settings → powered mixer → offline PCM → silence")

        // Use AVAudioEngine's offline mode to exercise actual scheduling,
        // mixing and output samples without ever playing through the speakers.
        let audio = CracklingFire(offline:true)
        audio.sync(look,powered:true)
        try check(!audio.active && !look.flag("fireSound"),"Sound must be opt-in.")
        var sound = settings
        sound["fireSound"] = true
        sound["fireVolume"] = 0.6
        let on = Look(sound)
        audio.sync(on,powered:false)
        try check(!audio.active,"Inactive overlay started sound.")
        for _ in 0..<22 { audio.sync(on,powered:true) }
        try check(audio.active,"Manual audio engine did not start.")
        let first = try audio.measure(blocks:96)
        let soft = audio.level
        for _ in 0..<22 { audio.sync(on,powered:true,stir:1.3) }
        try check(audio.level > soft && first.rms > 0.0001 && first.peak < 1,"Invalid offline signal or gain.")
        sound["fireVolume"] = 0
        audio.sync(Look(sound),powered:true)
        try check(!audio.active && audio.level == 0,"Zero volume did not release resources.")
        print("PASS silent defaults and opt-in AVAudioEngine offline output. RMS \(first.rms), peak \(first.peak). No hardware playback.")
    }
}
