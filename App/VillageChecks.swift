import AppKit

enum VillageChecks {
    static func run(controller:Controller, workshop:WorkshopWindow,store:WorkshopStore) throws {
        func check(_ condition:Bool,_ message:String) throws {
            guard condition else { throw LightError("test",message) }
        }
        let folder = store.root.appendingPathComponent("village")
        try Documents.privateFolder(folder)
        let stage = workshop.stage
        func render(_ name:String) throws -> Data {
            let bytes = try Studio.snapshot(stage,scale:1)
            try Studio.write(bytes,to:folder.appendingPathComponent(name+".png"))
            return bytes
        }
        func advance(_ n:Int) {
            for i in 0..<n {
                autoreleasepool { stage.frame(1/60); if i%60==0 { CATransaction.flush() } }
            }
        }
        workshop.choose("bell-street")
        stage.reset()
        advance(30)
        let town = stage.village
        try check(!town.isHidden && town.houseCount > 3 && town.smokeCount>0,"Village sprites missing.")
        let first = try render("porches")
        let walkers = town.positions
        let hills = town.foundations
        try check(walkers.count == 4 && (hills.max() ?? 0) > 8,"Missing walkers or elevated foundations.")
        try check(town.stepsInSnow>0 && town.stepsInSnow<=96 && town.street.hitTest(.zero) == nil,"Boot prints or click-through failed.")
        stage.snow.clearSnow()
        advance(110)
        let second = try render("settled")
        try check(first != second && town.positions != walkers,"Lantern walkers did not advance.")
        try check((town.foundations.max() ?? 0)<(hills.max() ?? 0),"Foundations did not settle after clearing.")
        var village = try store.pack("bell-street").settings
        village["footprints"] = false
        village["villageCount"] = 1
        village["villageChapel"] = false
        village["villageCenter"] = 0
        village["villageSpan"] = 0.23
        village["chimneySmoke"] = 0.0
        village["streetLamps"] = false
        village["carolers"] = 0
        village["villageWalls"] = [String]()
        village["snowfall"] = false
        stage.apply(Look(village))
        advance(30)
        try check(town.houseCount == 1 && town.smokeCount == 0 && town.positions.isEmpty && town.stepsInSnow == 0,"Quiet cottage detail switches failed.")
        _ = try render("cottage")
        try check(controller.edit(village),"Desktop village edit failed.")
        controller.tickDesktop(now:controller.lastTick+1/60,cursor:.zero,shift:false)
        try check(controller.stages.first?.village.houseCount == 1,"No village on live desktop path.")
        try check(controller.edit(["village":false]),"Could not disable village.")
        try check(controller.stages.first?.village.houseCount == 0 && controller.stages.first?.village.street.isHidden == true,"Village sprites not released.")
        print("PASS village pack, chimney and walker layers, settling foundations and lone cottage on the live desktop path")
    }
}
