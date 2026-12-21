import AppKit

enum DesktopEvent:Int,CaseIterable {
    case train,passengers,breakdown,conductor,crash,repairs
    case blizzard,gust,trees,globes
    case santa,star,aurora,fire

    var label:(String,String) {
        switch self {
        case .train: return ("Call train","tram.fill")
        case .passengers: return ("Passenger train","person.2.fill")
        case .breakdown: return ("Breakdown","wrench.fill")
        case .conductor: return ("Angry conductor","exclamationmark.bubble")
        case .crash: return ("Trigger crash","flame.fill")
        case .repairs: return ("Station repairs","hammer.fill")
        case .blizzard: return ("Trigger blizzard","wind.snow")
        case .gust: return ("Wind gust","wind")
        case .trees: return ("Shake trees","leaf.fill")
        case .globes: return ("Shake globes","snowflake")
        case .santa: return ("Santa flyby","gift.fill")
        case .star: return ("Shooting star","sparkles")
        case .aurora: return ("Northern lights","moon.stars.fill")
        case .fire: return ("Stoke fire","flame")
        }
    }

    func available(_ look:Look)->Bool {
        switch self {
        case .train,.breakdown,.conductor,.crash: return look.flag("railway")
        case .repairs: return look.flag("railway") && look.flag("trainStation")
        case .passengers: return look.flag("railway") && look.flag("trainStation") && look.int("trainCars")>0 && look.number("stationWait")>0
        case .blizzard,.gust: return look.flag("snowfall")
        case .trees: return look.flag("snowfall") && look.flag("forest") && look.flag("branchSnow") && look.number("snowDriftDepth")>0
        default: return true
        }
    }
}

// Temporary effects use the current artwork without changing the saved scene.
struct EventPreview {
    private var flight=false
    private var sky=0.0,fire=0.0
    var gust=0.0

    mutating func show(_ event:DesktopEvent,on stages:[HolidayStage]) {
        for stage in stages {
            let look=stage.look
            func preview(_ patch:Object)->Look { Look(look.values.merging(patch) { _,new in new }) }
            switch event {
            case .santa:
                if !look.flag("santa") {
                    stage.sleigh.apply(preview(["santa":true]))
                    flight=true
                }
                stage.sleigh.call()
            case .star:
                if !stage.northern.enabled {
                    stage.northern.apply(preview(["skyOverlay":0.45,"moon":false,"aurora":false,"meteorRate":1]))
                    sky=4
                }
                stage.northern.wish()
            case .aurora:
                stage.northern.apply(preview(["skyOverlay":0.45,"aurora":true,"auroraGlow":1.2]))
                sky=16
            case .fire:
                if !look.flag("hearth") {
                    stage.hearth.apply(preview(["hearth":true]))
                    fire=12
                }
                stage.hearth.stoke()
            case .gust: gust=6
            case .trees: stage.snow.hillside.boughs.jostle()
            case .globes: stage.globes.shake()
            default: break
            }
        }
    }

    mutating func step(_ dt:Double,stages:[HolidayStage]) {
        if gust>0 { gust=max(0,gust-dt) }
        if flight && stages.allSatisfy({ !$0.sleigh.inFlight }) {
            for stage in stages { stage.sleigh.apply(stage.look) }
            flight=false
        }
        if sky>0 {
            sky-=dt
            if sky<=0 { for stage in stages { stage.northern.apply(stage.look) } }
        }
        if fire>0 {
            fire-=dt
            if fire<=0 { for stage in stages { stage.hearth.apply(stage.look) } }
        }
    }
}
