import AppKit

// Arc-length parametrisation keeps the couplers and wheel rotation tied
// to distance travelled even on a curved bridge.
struct RailRoute {
    let width,height,lift,scale,platform:Double
    private let map:[Double]
    private let dx:Double
    var length:Double { map.last! }
    init(_ size:CGSize,_ look:Look) {
        let w=max(1,size.width)
        width=w
        let z=max(0.1,min(look.number("trainScale"),size.height/118))
        scale=z
        let y=min(look.number("railHeight"),max(2,size.height-113*z))
        height=y
        let delta=look.number("railRise")*min(w*0.046,30*z)
        let hump=min(max(-y+3,delta),max(0,size.height-y-111*z))
        lift=hump
        platform=look.number("stationPosition")*w
        let n=max(96,min(1024,Int(ceil(w/5))))
        let step=w/Double(n)
        dx=step
        var distance=0.0,previous=y
        var samples=[0.0]
        for i in 1...n {
            let next=y+hump*pow(sin(Double.pi*Double(i)/Double(n)),2)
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
        return CGPoint(x:x,y:height+lift*pow(sin(Double.pi*f),2))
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
        return (point(x),atan(slope))
    }
}

struct TrainRun {
    struct State {
        let travel,speed:Double
        let phase:String
        var atStation:Bool { phase=="boarding" }
    }
    let direction:Double
    let start,stop,total,speed:Double
    let brake,arrival,departure,ends,period:Double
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
        let target=route.distance(at:route.platform)
        let dx=max(front,min(length-back,(target-a)*d+55*z))
        let dwell=look.flag("trainStation") ? look.number("stationWait"):0
        let ramp=dwell>0 ? min(2.5,max(0.65,v/68),dx/v,(length-dx)/v):0
        direction=d
        scale=z
        cars=look.int("trainCars")
        start=a
        speed=v
        total=length
        stop=dx
        stops=dwell>0
        brake=ramp
        arrival=dx/v+ramp/2
        departure=arrival+dwell
        ends=length/v+ramp+dwell
        period=ends+look.number("trainInterval")
    }
    func cargoKind(_ car:Int,_ look:Look)->String {
        let kinds=["Passengers","Parcels","Tree farm"]
        let kind=look.string("trainCargo")
        return kind=="Mixed" ? kinds[(car-1)%kinds.count]:kind
    }
    func pose(_ t:Double)->State {
        if t>=ends { return State(travel:total,speed:0,phase:"waiting") }
        if !stops || t<arrival-brake { return State(travel:max(0,t)*speed,speed:speed,phase:"rolling") }
        if t<arrival {
            let f=(arrival-t)/brake
            return State(travel:stop-speed*brake*f*f/2,speed:speed*f,phase:"braking")
        }
        if t<departure { return State(travel:stop,speed:0,phase:"boarding") }
        if t<departure+brake {
            let f=(t-departure)/brake
            return State(travel:stop+speed*brake*f*f/2,speed:speed*f,phase:"departing")
        }
        return State(travel:stop+speed*(t-departure-brake/2),speed:speed,phase:"rolling")
    }
    func distance(_ car:Int,at state:State)->Double {
        start+direction*(state.travel-Self.offset(car)*scale)
    }
}
