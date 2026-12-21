import AppKit

struct DesktopWeather {
    var snow:SnowSettings
    private let eastbound:Bool
    func frontDelay(x:Double,width:Double,screen:Double)->Double {
        let distance=eastbound ? -x:width+x-screen
        return min(12,max(0,distance/360))
    }

    init(_ base:SnowSettings, time:Double, automatic:Bool, manualStart:Double?) {
        // One continuous forecast for all displays, independent of frame rate and sleep.
        let period=90.0*60
        var random=WinterRandom(Int(time/period))
        let center=random.range(21*60,69*60)
        func envelope(_ age:Double)->Double {
            let t=max(0,min(1,min(age/10,(48-age)/16)))
            return t*t*(3-2*t)
        }
        eastbound=random.next()>=0.5
        let scheduled=automatic ? envelope(time.truncatingRemainder(dividingBy:period)-center) : 0
        let storm=max(scheduled,manualStart.map { envelope(time-$0) } ?? 0)
        var s=base
        s.storm=storm
        if automatic {
            let front=0.55*sin(time/653)+0.3*sin(time/173)+0.15*cos(time/53)
            s.values[0]=min(3,base.values[0]*(0.9+0.76*front))
            s.values[1]=min(2.5,base.values[1]*(0.93+0.31*front))
            s.values[3]+=36*sin(time/417)+15*cos(time/93)+5*sin(time/7)
            s.gust+=15*(1+front)
            s.spindrift=max(s.spindrift,0.34*abs(front))
        }
        if storm>0 {
            let wind=(eastbound ? 1.0:-1.0)*(256+38*sin(time*1.7))
            s.values[0]+=(19-s.values[0])*storm
            s.values[1]+=(3.3-s.values[1])*storm
            s.values[3]+=(wind-s.values[3])*storm
            s.streaks+=(1-s.streaks)*storm
            s.gust+=(80-s.gust)*storm
            s.spindrift+=(1-s.spindrift)*storm
        }
        snow=s
    }
}
