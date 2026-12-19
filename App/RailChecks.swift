import AppKit

enum RailChecks {
    static func run(_ w:WorkshopWindow,store:WorkshopStore,capture:(NSView,String)throws->Void) throws {
        func expect(_ ok:Bool,_ why:String)throws { if !ok { throw LightError("test",why) } }
        let stage=w.stage,rail=stage.rail,root=w.window!.contentView!
        func play(_ count:Int) {
            for _ in 0..<count { autoreleasepool { stage.frame(1/60) } }
            w.syncTrain()
        }
        func field(_ key:String)throws {
            w.groups.selectItem(withTitle:"Railway")
            w.groups.sendAction(w.groups.action,to:w.groups.target)
            guard let row=w.fields.itemArray.first(where:{ $0.representedObject as? String==key }) else {
                throw LightError("test","Missing railway field \(key).")
            }
            w.fields.select(row)
            w.fields.sendAction(w.fields.action,to:w.fields.target)
        }
        func change(_ key:String,_ value:String)throws {
            try field(key)
            w.value.stringValue=value
            w.editValue.performClick(nil)
        }
        func member(_ name:String,_ parent:CALayer?=nil)throws->CALayer {
            guard let layer=(parent ?? rail.layer)?.sublayers?.first(where:{$0.name==name}) else {
                throw LightError("test","Missing \(name).")
            }
            return layer
        }
        w.discardDraft()
        let before=try store.read()
        w.choose("holly-line")
        stage.reset()
        stage.northern.postponePaint=true
        defer { stage.northern.postponePaint=false }
        try field("railway")
        play(95)
        try expect(!rail.isHidden && rail.vehicles==4 && rail.hitTest(.zero)==nil && w.toggle.state == .on,"The holiday train is missing or clickable.")
        try expect(!w.trainButton.isHidden && w.trainButton.title=="Call train" && w.wishButton.isHidden && w.shakeButton.isHidden,"Wrong Workshop railway action.")
        let a=rail.centers[0],start=rail.wheelAngle
        let signal=try member("Platform signal"),green=signal.backgroundColor
        let engine=try member("Steam locomotive")
        let link=try member("Coupling rod",engine)
        let rod=link.position
        play(23)
        try expect(rail.centers[0].x>a.x && abs(rail.wheelAngle-start)>0.1 && rod != link.position,"Train, wheels or piston stopped while rolling.")
        try expect(rail.steamCount>1 && rail.steamCount<=48,"Invalid number of plumes.")
        w.trainButton.performClick(nil)
        guard let route=rail.route,let plan=rail.run,let pose=rail.state else { throw LightError("test","No train timetable.") }
        try expect(rail.canLeave && w.trainButton.title=="All aboard" && signal.backgroundColor != green,"The Call train button did not reach a red signal.")
        try expect(abs(rail.elapsed-plan.arrival)<1e-6 && pose.speed==0,"Incorrect arrival time.")
        let boarding=rail.centers,wheel=rail.wheelAngle
        for (i,point) in boarding.enumerated() {
            let desired=route.sample(plan.distance(i,at:pose)).point
            try expect(point==desired && route.point(point.x).y==point.y,"A car left the route.")
        }
        play(73)
        try expect(rail.centers==boarding && wheel==rail.wheelAngle && rail.steamCount>0,"Parked train slid or stopped steaming.")
        stage.northern.paintIfNeeded()
        try field("stationWait")
        try expect(w.value.stringValue=="4.3","Boarding time did not display the short decimal.")
        try capture(root,"holly-line")
        w.trainButton.performClick(nil)
        play(21)
        try expect(rail.state?.phase=="departing" && signal.backgroundColor==green && rail.centers[0].x>boarding[0].x,"The train never left the platform.")
        w.trainButton.performClick(nil)
        try expect(rail.trip==1 && rail.canLeave && rail.centers[0].x<rail.centers[1].x,"Alternate did not send the westbound train.")
        try change("stationWait","2.3456789")
        try expect(w.value.stringValue=="2.3456789" && w.pending.number("stationWait")==2.3456789,"A precise boarding time changed after an edit.")
        try change("trainCars","7")
        try change("trainSteam","0")
        play(45)
        try expect(rail.vehicles==8 && rail.steamCount==0 && rail.trip==0,"Train length or steam setting ignored.")
        try change("trainCars","0")
        try change("stationWait","0")
        play(1)
        w.trainButton.performClick(nil)
        try expect(!rail.canLeave && rail.vehicles==1 && rail.state?.phase=="rolling","An express train stopped unexpectedly.")
        try field("railway")
        w.toggle.performClick(nil)
        try expect(rail.isHidden && rail.vehicles==0 && rail.steamCount==0 && (rail.layer?.sublayers ?? []).isEmpty && w.trainButton.isHidden,"Disabling the line retained a train or action.")
        w.choose("gingerbread-local")
        stage.reset()
        try field("trainCargo")
        play(380)
        let points=rail.centers
        try expect(rail.vehicles==6 && points[0].x<points[1].x && rail.run?.stops==false,"Unexpected westbound formation.")
        try expect(rail.layer?.sublayers?.contains(where:{$0.name=="Clock station"})==false,"Unexpected clock station in express service.")
        try capture(root,"gingerbread-local")
        let saved=try store.read()
        try expect(saved.revision==before.revision,"Station actions edited the profile.")
        w.apply.performClick(nil)
        let applied=try store.read()
        try expect(applied.look.flag("railway") && applied.look.int("trainCars")==5 && !applied.look.flag("trainStation") && !applied.look.flag("railBridge"),"Train settings did not reach the fixture.")
        w.undo.performClick(nil)
        let restored=try store.read()
        try expect(jsonString(restored.look.values)==jsonString(before.look.values),"Railway undo failed.")
        // Compare CLI subprocess reports to the model layers actually drawn by
        // the export stage. Include the interval with the engine outside the frame.
        let clean=store.root.appendingPathComponent("Timetable")
        var appearance=try store.pack("holly-line").settings
        appearance.merge(["snowfall":false,"lightsEdgeMask":0,"trainSteam":0,"aurora":false,"meteorRate":0,"moon":false]){ _,v in v }
        let render=Recording(look:Look(appearance),width:604,height:266)
        let actual=render.stage.rail
        var last=0.0
        let files=FileManager.default
        try Documents.privateFolder(clean)
        let tool=Bundle.main.executableURL!.deletingLastPathComponent().appendingPathComponent("lights")
        func invoke(_ args:[String])throws->Object {
            let child=Process(),pipe=Pipe()
            child.executableURL=tool
            var env=ProcessInfo.processInfo.environment
            env["CHRISTMAS_LIGHTS_HOME"]=clean.path
            child.environment=env
            child.arguments=args+["--pack","holly-line","--width","604","--height","266","snowfall","false",
                "lightsEdgeMask","0","trainSteam","0","aurora","false","meteorRate","0","moon","false"]
            child.standardOutput=pipe
            try child.run()
            let data=pipe.fileHandleForReading.readDataToEndOfFile()
            child.waitUntilExit()
            try expect(child.terminationStatus==0,"The timetable command failed.")
            return try Documents.parse(data)
        }
        var checked=0
        for t in [0.35,2.8,4.85,6.6,10.35,14.05,16.08,19.2] {
            render.advance(t-last)
            last=t
            let sample=try invoke(["railway","sample","--at",String(t)])
            guard let carInfo=sample["vehicles"] as? [Object],carInfo.count==actual.vehicles,
                  let angle=jsonNumber(carInfo[0]["axleRadians"]) else {
                throw LightError("test","No vehicles in railway sample.")
            }
            try expect(sample["trip"] as? Int==actual.trip+1 && sample["phase"] as? String==actual.state?.phase,"The live train and timetable disagree.")
            try expect(abs(sin(angle)-sin(actual.wheelAngle))<0.00001 && abs(cos(angle)-cos(actual.wheelAngle))<0.00001,"Drive wheel angle differs from timetable.")
            for (point,row) in zip(actual.centers,carInfo) {
                let dx=point.x-(jsonNumber(row["x"]) ?? .infinity)
                let dy=point.y-(jsonNumber(row["y"]) ?? .infinity)
                try expect(hypot(dx,dy)<0.00001,"The actual car position differs from the CLI report.")
                checked+=1
            }
            if t==6.6 {
                let still=clean.appendingPathComponent("boarding.png")
                _=try invoke(["preview",still.path,"--scale","1","--at","6.6"])
                let png=try Data(contentsOf:still)
                try expect(try Studio.snapshot(render.stage,scale:1)==png,"The live stop differed from a CLI preview.")
            }
        }
        try expect(!files.fileExists(atPath:clean.appendingPathComponent("settings.json").path),"Read-only timetable edited its profile.")
        print("PASS \(checked) actual car positions, 8 drive wheel angles, return trip, signal phases and CLI frame identity")
        let compact=Look(["railway":true,"trainCars":7,"trainSteam":1.0,"trainScale":0.48,"railRise":1.0,
                          "stationWait":0.48,"trainSpeed":215.0,"trainInterval":0.0,"stationPosition":0.18])
        let test=RailwayView(frame:NSRect(x:0,y:0,width:320,height:175))
        test.apply(compact)
        test.callTrain()
        try expect(test.canLeave,"Calling a train before its first display tick did nothing.")
        func simulate(_ hz:Int)throws->([CGPoint],Double,Int) {
            test.reset()
            var peak=0
            for _ in 0..<(hz*18) {
                autoreleasepool { test.step(1/Double(hz)) }
                peak=max(peak,test.steamCount)
            }
            try expect(test.trip>2 && peak>12 && peak<=48,"Bad steam count or missing return service.")
            return (test.centers,test.wheelAngle,test.trip)
        }
        let u=try simulate(30)
        for rate in [60,120] {
            let v=try simulate(rate)
            try expect(u.2==v.2 && abs(u.1-v.1)<1e-6 && zip(u.0,v.0).allSatisfy{ hypot($0.x-$1.x,$0.y-$1.y)<1e-6 },"Train motion depends on refresh rate.")
        }
        test.frame.size=NSSize(width:3840,height:2160)
        test.step(0.08)
        let big=try member("Snowbound viaduct",test.layer)
        try expect(big.bounds.size.width==3840 && big.bounds.size.height<220 && test.trip==0,"Unexpected 4K backing or resize error.")
        let desk=HolidayStage(frame:CGRect(x:0,y:0,width:512,height:290),desktop:true)
        desk.apply(compact)
        desk.frame(0.05)
        desk.fadeScenery(0.31)
        try expect(abs(desk.rail.alphaValue-0.31)<0.01 && desk.rail.vehicles==8 && desk.rail.hitTest(.zero)==nil,"Desktop fade or click-through failed.")
        desk.apply(Look())
        try expect(desk.rail.isHidden && desk.rail.vehicles==0 && desk.rail.run==nil,"Desktop retained a disabled train.")
        print("PASS east and westbound trains, Workshop controls, coupling rod, brakes, signal, smoke, early departure, Apply and Undo, 30/60/120 Hz identity and 4K resize")
    }
}
