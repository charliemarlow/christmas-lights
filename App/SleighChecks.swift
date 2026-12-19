import AppKit

enum SleighChecks {
    static func run(controller:Controller,workshop:WorkshopWindow,store:WorkshopStore) throws {
        func check(_ condition:Bool,_ message:String) throws {
            if !condition { throw LightError("test",message) }
        }
        let folder = store.root.appendingPathComponent("flight")
        try Documents.privateFolder(folder)
        let stage = workshop.stage
        let flight = stage.sleigh
        func advance(_ count:Int) {
            for i in 0..<count {
                autoreleasepool { stage.frame(1/60); if i%60 == 0 { CATransaction.flush() } }
            }
        }
        workshop.choose("midnight-mail")
        stage.reset()
        advance(81)
        try check(!flight.inFlight && flight.flights == 0,"Early takeoff.")
        advance(322)
        try check(flight.inFlight && flight.animalCount == 3 && flight.starCount == 39,"Expected team and trail.")
        let before = flight.lead
        guard let lines = flight.rigging, !lines.isEmpty else { throw LightError("test","Team missing its reins.") }
        let scene = try Studio.snapshot(stage,scale:1)
        try Studio.write(scene,to:folder.appendingPathComponent("mail.png"))
        advance(37)
        try check(lines.boundingBoxOfPath != flight.rigging?.boundingBoxOfPath,"Reins did not follow the team.")
        try check(abs(flight.lead.x-before.x)>20,"Sleigh did not cross the screen.")
        advance(466)
        try check(!flight.inFlight && flight.flights == 1,"Flight never landed.")
        let wait = flight.away
        try check(wait>=70 && wait<=204,"Interval out of range.")
        var test = try store.pack("midnight-mail").settings
        test["santaArrival"] = 0.0
        test["santaDirection"] = "Right to left"
        test["santaTeam"] = 6
        test["santaInterval"] = 10.0
        test["santaDuration"] = 4.0
        test["santaTrail"] = 0
        stage.apply(Look(test))
        stage.reset()
        try check(!flight.inFlight && flight.away >= 5.5 && flight.away <= 14.5,"Random start bounds.")
        workshop.flyButton.performClick(nil)
        advance(110)
        try check(flight.inFlight && !flight.forwards && flight.animalCount == 6 && flight.starCount == 0,"Workshop manual flight.")
        try Studio.write(Studio.snapshot(stage,scale:1),to:folder.appendingPathComponent("westward.png"))
        let x = flight.lead.x
        advance(24)
        try check(flight.lead.x < x,"Wrong direction.")
        for _ in 0..<220 { flight.step(0.1) }
        try check(flight.flights >= 2,"Recurring flight did not begin.")
        test["santaDirection"] = "Left to right"
        test["santaArrival"] = 0.1
        try check(controller.edit(test),"Desktop edit failed.")
        var tick = controller.lastTick
        for _ in 0..<24 {
            tick += 1/60
            controller.tickDesktop(now:tick,cursor:.zero,shift:false)
        }
        guard let live = controller.stages.first?.sleigh else { throw LightError("test","Missing flight view.") }
        try check(live.inFlight && live.forwards,"Desktop flyby didn't start.")
        try check(controller.edit(["santa":false]),"Failed to stop flights.")
        try check(live.isHidden && !live.inFlight && live.animalCount == 0 && live.starCount == 0 && live.rigging == nil,"Disabled sleigh retained active layers.")
        print("PASS timed, manual and repeated sleigh flights, both directions, resize-safe team and starlight controls on rendered scenes")
    }
}
