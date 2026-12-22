import AppKit

struct EngineBreakdown {
    private(set) var age=0.0
    mutating func step(_ dt:Double) { age+=dt }

    // The engine catches briefly between misfires, then runs out of steam.
    var pace:Double {
        let coast=max(0,1-age/4)
        return coast*(1-0.68*pow(sin(age*4.2),4))
    }
    var smoking:Bool { age<5.5 && sin(age*8.4)>0 }
    var sendConductor:Bool { age>=4.5 && age<12 }
    var finished:Bool { age>=13.5 }

    static let soot=Ink.bitmap(48,48) { p in
        p.glow(24,24,24,p.rgb(0x090910))
        p.glow(18,22,17,p.rgb(0x101015))
        p.glow(29,29,16,p.rgb(0x29272E))
    }
}
