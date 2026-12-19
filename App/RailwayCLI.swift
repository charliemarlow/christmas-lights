import Foundation

extension CLI {
    mutating func railway() throws -> Object {
        guard try next()=="sample" else { throw usage("Use lights help railway.") }
        let state=try previewSource()
        guard let clock=Double(try option("--at") ?? "3"),clock.isFinite,(0...120).contains(clock),
              let width=Int(try option("--width") ?? "880"),(260...1920).contains(width),
              let height=Int(try option("--height") ?? "456"),(160...1080).contains(height) else {
            throw usage("Supply 0–120 seconds, 260–1920 points wide and 160–1080 points tall.")
        }
        let look=Look(state.look.values.merging(try patch()){ _,v in v })
        guard look.flag("railway") else { throw LightError("inactive","Choose a railway scene or set railway true.","railway") }
        let rail=RailRoute(CGSize(width:width,height:height),look)
        var trip=0,t=clock
        var run=TrainRun(rail,look,trip:trip)
        while t>=run.period {
            t-=run.period
            trip+=1
            run=TrainRun(rail,look,trip:trip)
        }
        let stateAtTime=run.pose(t)
        let vehicles=(0...run.cars).map{ i -> Object in
            let s=run.distance(i,at:stateAtTime)
            let position=rail.sample(s)
            return ["index":i,"kind":i==0 ? "engine":run.cargoKind(i,look),
                    "x":position.point.x,"y":position.point.y,"arcDistance":s,
                    "angle":position.angle,"axleRadians":(-stateAtTime.travel/(rail.scale*(i==0 ? 9:6))).truncatingRemainder(dividingBy:2*Double.pi)]
        }
        let base=clock-t
        var report:Object=["ok":true,"revision":state.revision,"width":width,"height":height,"time":clock,
                           "trip":trip+1,"direction":run.direction>0 ? "Eastbound":"Westbound",
                           "phase":stateAtTime.phase,"speed":stateAtTime.speed,"distance":stateAtTime.travel,
                           "scale":run.scale,"stops":run.stops,"vehicles":vehicles,
                           "nextTrain":base+run.period,"ends":base+run.ends,"trackLength":rail.length]
        if run.stops {
            report["braking"]=base+run.arrival-run.brake
            report["arrival"]=base+run.arrival
            report["departure"]=base+run.departure
        }
        if look.flag("trainStation") { report["platform"]=rail.platform }
        return report
    }
}
