import AppKit

// Arc-length parametrisation keeps the couplers and wheel rotation tied
// to distance travelled even on a curved bridge.
struct RailRoute {
    let width,height,lift,scale,platform:Double
    let platforms:[Double]
    private let map:[Double]
    private let dx:Double
    private let docks:[CGRect]
    var spanCount:Int { max(1,min(240,Int(round(width/(85*scale))))) }
    var spanWidth:Double { width/Double(spanCount) }
    func archHeight(at x:Double)->Double {
        if docks.contains(where:{ x >= $0.minX-spanWidth/2 && x <= $0.maxX+spanWidth/2 }) { return 0 }
        return max(0,point(x).y-10*scale)
    }
    var peak:Double { height+max(0,lift)+(docks.map(\.height).max() ?? 0) }
    private static func rise(_ x:Double,_ docks:[CGRect],above base:Double)->Double {
        for dock in docks where abs(x-dock.midX)<dock.width/2+190 {
            let gap=max(0,abs(x-dock.midX)-dock.width/2)
            let t=1-gap/190
            return max(0,dock.height+10-base)*t*t*(3-2*t)
        }
        return 0
    }
    var length:Double { map.last! }
    init(_ size:CGSize,_ look:Look,docks:[CGRect]=[],segments:[CGRect]=[]) {
        self.docks=docks
        let w=max(1,size.width)
        width=w
        let z=max(0.1,min(look.number("trainScale"),size.height/118))
        scale=z
        let y=min(look.number("railHeight"),max(2,size.height-113*z))
        height=y
        let delta=look.number("railRise")*min(w*0.046,30*z)
        let hump=min(max(-y+3,delta),max(0,size.height-y-111*z))
        lift=hump
        let fraction=look.number("stationPosition")
        platform=fraction*w
        platforms=segments.isEmpty ? [fraction*w]:segments.map { $0.minX+$0.width*fraction }
        let n=max(96,min(1024,Int(ceil(w/5))))
        let step=w/Double(n)
        dx=step
        var distance=0.0,previous=y
        var samples=[0.0]
        for i in 1...n {
            let base=y+hump*pow(sin(Double.pi*Double(i)/Double(n)),2)
            let next=base+Self.rise(Double(i)*step,docks,above:base)
            distance+=hypot(step,next-previous)
            samples.append(distance)
            previous=next
        }
        map=samples
    }
    func distance(at x:Double)->Double {
        if x<=0 { return x }
        if x>=width { return length+x-width }
        let u=x/dx
        let i=min(map.count-2,Int(u))
        return map[i]+(map[i+1]-map[i])*(u-Double(i))
    }
    func point(_ x:Double)->CGPoint {
        let f=min(1,max(0,x/width))
        let base=height+lift*pow(sin(Double.pi*f),2)
        return CGPoint(x:x,y:base+Self.rise(x,docks,above:base))
    }
    func sample(_ s:Double)->(point:CGPoint,angle:Double) {
        if s<=0 { return (CGPoint(x:s,y:height),0) }
        if s>=length { return (CGPoint(x:width+s-length,y:height),0) }
        var left=0,right=map.count-1
        while left+1<right {
            let mid=(left+right)/2
            if map[mid]<=s { left=mid } else { right=mid }
        }
        let x=(Double(left)+(s-map[left])/(map[right]-map[left]))*dx
        let slope=lift*Double.pi/width*sin(2*Double.pi*x/width)
        let grade=docks.isEmpty ? slope:point(x+0.5).y-point(x-0.5).y
        return (point(x),atan(grade))
    }
}

struct TrainRun {
    struct State {
        let travel,speed:Double
        let phase:String
        var atStation:Bool { phase=="boarding" }
    }
    let direction:Double
    let start,total,speed:Double
    let stopsAt:[Double]
    let brake,arrival,departure:Double
    private(set) var ends,period:Double
    private(set) var skipped=Set<Int>()
    let stops:Bool
    let cars:Int
    let scale:Double
    static func offset(_ car:Int)->Double { car==0 ? 0:98+Double(car-1)*84 }
    init(_ route:RailRoute,_ look:Look,trip:Int) {
        let way=look.string("trainDirection")
        let d:Double=(way=="Westbound" || (way=="Alternate" && trip%2==1)) ? -1:1
        let v=look.number("trainSpeed"),z=route.scale
        let front=70*z
        let back=(Self.offset(look.int("trainCars"))+68)*z
        let length=front+route.length+back
        let a=d>0 ? -front:route.length+front
        let distances=route.platforms.map { x -> Double in
            let target=route.distance(at:x)
            return max(front,min(length-back,(target-a)*d+55*z))
        }.sorted()
        let dx=distances[0]
        stopsAt=distances
        let dwell=look.flag("trainStation") ? look.number("stationWait"):0
        var ramp=dwell>0 ? min(2.5,max(0.65,v/68),dx/v,(length-distances.last!)/v):0
        for (before,after) in zip(distances,distances.dropFirst()) {
            ramp=min(ramp,(after-before)/v)
        }
        direction=d
        scale=z
        cars=look.int("trainCars")
        start=a
        speed=v
        total=length
        stops=dwell>0
        brake=ramp
        arrival=dx/v+ramp/2
        departure=arrival+dwell
        ends=length/v+Double(distances.count)*(ramp+dwell)
        period=ends+look.number("trainInterval")
    }
    func arrivalTime(at index:Int)->Double {
        let prior=index-skipped.filter { $0<index }.count
        return stopsAt[index]/speed+brake/2+Double(prior)*(brake+departure-arrival)
    }
    // Commit to passing through only at the braking point. A repaired station
    // can still take this train if it reopens before the approach.
    mutating func bypassClosedStations(from previous:Double=0,at time:Double,closed:some Sequence<Int>) {
        guard stops else { return }
        let delay=brake+departure-arrival
        for platform in closed {
            let index=direction>0 ? platform:stopsAt.count-1-platform
            guard !skipped.contains(index) else { continue }
            let approach=arrivalTime(at:index)-brake
            if previous<=approach && time>=approach {
                skipped.insert(index)
                ends-=delay
                period-=delay
            }
        }
    }
    func cargoKind(_ car:Int,_ look:Look)->String {
        let kinds=["Passengers","Parcels","Tree farm"]
        let kind=look.string("trainCargo")
        return kind=="Mixed" ? kinds[(car-1)%kinds.count]:kind
    }
    func pose(_ t:Double)->State {
        if t>=ends { return State(travel:total,speed:0,phase:"waiting") }
        var delay=0.0
        if stops {
            let dwell=departure-arrival
            for (index,stop) in stopsAt.enumerated() where !skipped.contains(index) {
                let arrive=stop/speed+brake/2+delay
                let leave=arrive+dwell
                if t<arrive-brake { break }
                if t<arrive {
                    let f=(arrive-t)/brake
                    return State(travel:stop-speed*brake*f*f/2,speed:speed*f,phase:"braking")
                }
                if t<leave { return State(travel:stop,speed:0,phase:"boarding") }
                if t<leave+brake {
                    let f=(t-leave)/brake
                    return State(travel:stop+speed*brake*f*f/2,speed:speed*f,phase:"departing")
                }
                delay+=brake+dwell
            }
        }
        return State(travel:max(0,t-delay)*speed,speed:speed,phase:"rolling")
    }
    func distance(_ car:Int,at state:State)->Double {
        start+direction*(state.travel-Self.offset(car)*scale)
    }
}
