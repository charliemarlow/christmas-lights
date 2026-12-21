import AppKit
import QuartzCore

/// Animated spruces expose six capture shelves in their own coordinates.
/// Updating the small spatial index follows the artwork's growth and angle.
final class Boughs {
    struct Load {
        var center=CGPoint.zero
        var radius:CGFloat=0
        var count=0
        var ready:Double=0
        var visible=false
        var pending=0
        var balance:CGFloat=0
    }
    struct Pine {
        var shelves=Array(repeating:Load(),count:6)
        var recoil:CGFloat=0
        var speed:CGFloat=0
        var last=[Int]()
        let cap=CAShapeLayer()
        var total:Int { shelves.reduce(0){ $0+$1.count } }
    }
    private var pines=[Pine]()
    private var bins=[[Int]]()
    private var seed:UInt64=19
    private var shake=false
    private(set) var caught=0, shed=0, melted=0
    var holds:Int { pines.reduce(0){ $0+$1.total } }
    var liveCaps:Int { pines.filter { $0.cap.path != nil }.count }
    var loaded:CGPoint? { pines.lazy.compactMap { $0.shelves.first { $0.count>0 && $0.visible }?.center }.first }
    var enabled:Bool { !pines.isEmpty }
    private var maxY:CGFloat=0
    private let span:CGFloat=36
    func reset() {
        for tree in pines { tree.cap.removeFromSuperlayer() }
        pines.removeAll()
        bins.removeAll()
        seed=19
        shake=false
        maxY=0
        caught=0;shed=0;melted=0
    }
    func setup(_ trees:[Hillside.Tree],width:CGFloat) {
        reset()
        guard !trees.isEmpty,width>0 else { return }
        bins=Array(repeating:[],count:max(1,Int(ceil(width/span))))
        for tree in trees {
            let pine=Pine()
            let cap=pine.cap
            cap.contentsScale=2
            cap.name="Powder on boughs"
            cap.frame=tree.layer.bounds
            cap.fillColor=Ink.rgb(0xF3FBFF,0.99)
            cap.strokeColor=Ink.rgb(0xAECEE5,0.85)
            cap.lineWidth=0.55
            cap.lineJoin = .round
            tree.layer.addSublayer(cap)
            pines.append(pine)
        }
    }
    func clear() {
        for i in pines.indices {
            pines[i].shelves=Array(repeating:Load(),count:6)
            pines[i].last=[]
            pines[i].cap.path=nil
            pines[i].speed=0;pines[i].recoil=0
        }
        caught=0;shed=0;melted=0
        shake=false
        rebuild()
    }
    func shake(near x:CGFloat) {
        for i in pines.indices {
            guard let branch=pines[i].shelves.first,abs(branch.center.x-x)<310 else { continue }
            pines[i].speed=branch.center.x<x ? 4:-4
            for j in pines[i].shelves.indices {
                pines[i].shelves[j].pending=pines[i].shelves[j].count
            }
        }
    }
    func jostle() { if enabled { shake=true } }
    private func random()->CGFloat {
        seed = seed &* 2862933555777941757 &+ 3037000493
        return CGFloat((seed >> 40) & 0xFFFFFF)/16777216
    }
    private func bin(_ x:CGFloat)->Int { min(bins.count-1,max(0,Int(x/span))) }
    func rebuild() {
        maxY=0
        for i in bins.indices { bins[i].removeAll(keepingCapacity:true) }
    }

    /// Draw the deposits in the tree's local coordinate system. The tree's
    /// own transform also moves the snow without stretching a whole scene.
    func position(index:Int,tree:Hillside.Tree,angle:CGFloat,capacity:Int) {
        guard pines.indices.contains(index) else { return }
        let unit=tree.size/116
        let scale=unit*tree.growth
        let live = !tree.layer.isHidden && scale>0.16
        let c=cos(angle),s=sin(angle)
        let changes=pines[index].shelves.map(\.count)+[capacity]
        let dirty=changes != pines[index].last
        let path=dirty ? CGMutablePath():nil
        for j in 0..<6 {
            let k=CGFloat(j)
            let center=22.0+k*13.6
            let radius=29.0-k*3.85
            let load=pines[index].shelves[j].count
            let lift=4.0+4.8*min(1,CGFloat(load)/CGFloat(capacity))
            let height=(center+lift*0.5)*scale
            let world=CGPoint(x:tree.x-height*s,y:tree.layer.position.y+height*c)
            let r=radius*scale
            pines[index].shelves[j].center=world
            pines[index].shelves[j].radius=r
            pines[index].shelves[j].visible=live
            if live {
                maxY=max(maxY,world.y+6)
                for i in bin(world.x-r)...bin(world.x+r) { bins[i].append(index*6+j) }
            }
            if let path,load>0 {
                let fill=CGFloat(load)/CGFloat(capacity)
                let y=(center-0.6)*unit
                let w=radius*unit*min(1,0.25+0.75*fill)
                let h=lift*unit
                let x=40*unit+pines[index].shelves[j].balance*max(0,radius*unit-w)*0.82
                let tilt=sin(tree.phase+1.9*k)*0.22
                func pt(_ a:CGFloat,_ b:CGFloat)->CGPoint {
                    CGPoint(x:x+w*a,y:y+h*(b+tilt*a))
                }
                // Uneven overhangs grow out from the landing spots.
                path.move(to:pt(-1,0.02))
                path.addQuadCurve(to:pt(-0.59,0.52),control:pt(-0.97,0.37))
                path.addCurve(to:pt(0.28,1.06),control1:pt(-0.26,0.74),control2:pt(-0.16,1.29))
                path.addQuadCurve(to:pt(0.98,-0.01),control:pt(0.68,0.89))
                path.addQuadCurve(to:pt(0.45,-0.08),control:pt(1,-0.54))
                path.addQuadCurve(to:pt(-0.19,-0.24),control:pt(0.14,-0.71))
                path.addQuadCurve(to:pt(-0.68,-0.16),control:pt(-0.46,-0.56))
                path.addQuadCurve(to:pt(-1,0.02),control:pt(-1.02,-0.34))
                path.closeSubpath()
            }
        }
        if let path {
            pines[index].last=changes
            pines[index].cap.path=path.isEmpty ? nil:path
        }
    }
    func capture(_ flake:SnowField.Flake,from previous:CGPoint,at time:Double,settings:SnowSettings)->Bool {
        guard enabled,flake.y<maxY,settings.branchCatch>0,previous.y>flake.y else { return false }
        let dx=abs(flake.x-previous.x)>26 ? 0:previous.x-flake.x
        var selected:Int?
        var highest = -CGFloat.infinity
        let lo=bin(min(flake.x,flake.x+dx)),hi=bin(max(flake.x,flake.x+dx))
        for i in lo...hi {
            for n in bins[i] {
                let shelf=pines[n/6].shelves[n%6]
                let y=shelf.center.y
                guard shelf.visible,y>highest,previous.y>=y,flake.y<y,shelf.count<settings.branchCapacity else { continue }
                let x=flake.x+dx*(y-flake.y)/(previous.y-flake.y)
                if abs(x-shelf.center.x)<shelf.radius {
                    highest=y
                    selected=n
                }
            }
        }
        guard let hit=selected,random()<settings.branchCatch else { return false }
        let i=hit/6,j=hit%6
        let shelf=pines[i].shelves[j]
        let x=flake.x+dx*(shelf.center.y-flake.y)/(previous.y-flake.y)
        let delta=(x-shelf.center.x)/max(0.001,shelf.radius)
        pines[i].shelves[j].balance=(shelf.balance*CGFloat(shelf.count)+delta)/CGFloat(shelf.count+1)
        pines[i].shelves[j].count+=1
        if pines[i].shelves[j].count>=settings.branchCapacity { pines[i].shelves[j].ready=time+0.40+random()*1.4 }
        caught+=1
        return true
    }
    func nearPowder(_ p:CGPoint,radius:CGFloat)->Bool {
        guard enabled,p.y<=maxY+radius else { return false }
        for i in bin(p.x-radius)...bin(p.x+radius) {
            for code in bins[i] {
                let shelf=pines[code/6].shelves[code%6]
                if shelf.count>0 && hypot(shelf.center.x-p.x,shelf.center.y-p.y)<=radius+shelf.radius*0.35 { return true }
            }
        }
        return false
    }
    func flex(_ i:Int)->CGFloat { pines.indices.contains(i) ? pines[i].recoil:0 }

    /// Every released flake becomes one real airborne grain. Saturation
    /// defers release until space is available in the existing particle pool.
    func advance(_ dt:CGFloat,time:Double,wind:CGFloat,pointer:CGPoint?,settings:SnowSettings,into air:inout [SnowField.Grain]) {
        guard enabled,dt>0 else { return }
        let radius=CGFloat(settings.values[5])
        defer { shake=false }
        for i in pines.indices {
            let force=wind+settings.gust*0.20*sin(time*1.5+Double(i)*1.73)
            let target=max(-0.17,min(0.17,-force*0.0014))*settings.branchRecoil
            let acceleration=(target-pines[i].recoil)*55-pines[i].speed*7.6
            pines[i].speed+=acceleration*dt
            let next=pines[i].recoil+pines[i].speed*dt
            pines[i].recoil=max(-0.36,min(0.36,next))
            if pines[i].total==0 { continue }
            for j in 0..<6 where pines[i].shelves[j].count>0 {
                if shake { pines[i].shelves[j].pending=pines[i].shelves[j].count }
                let shelf=pines[i].shelves[j]
                let w=shelf.center
                let touch=pointer.map { hypot(w.x-$0.x,w.y-$0.y) <= radius+shelf.radius*0.35 } ?? false
                let heated=settings.tool == .flamethrower && pointer.map {
                    FlameJet(origin:$0,radius:radius).contains(w)
                } == true
                if heated || (touch && settings.tool == .melt) {
                    melted+=shelf.count
                    pines[i].shelves[j].count=0
                    pines[i].shelves[j].pending=0
                    continue
                }
                let tool=touch && [.blower,.broom,.plow,.shovel].contains(settings.tool)
                let full=shelf.count>=settings.branchCapacity && time>=shelf.ready
                let gust=abs(force)>settings.branchShake && time>=shelf.ready && random()<min(1,dt*2.2)
                let queued=shelf.pending>0
                guard tool || queued || full || gust || !shelf.visible else { continue }
                let desired = tool || !shelf.visible ? shelf.count : (queued ? shelf.pending:max(1,shelf.count*2/3))
                let released=min(desired,max(0,1800-air.count))
                guard released>0 else { continue }
                let direction:CGFloat = tool ? (w.x < (pointer?.x ?? w.x) ? -1:1) : (force<0 ? -1:1)
                pines[i].speed+=min(1.1,CGFloat(released)*0.21)*direction*settings.branchRecoil
                pines[i].shelves[j].count-=released
                pines[i].shelves[j].ready=time+0.6
                pines[i].shelves[j].pending=max(0,shelf.pending-released)
                shed+=released
                for _ in 0..<released {
                    let x=w.x+(2*random()-1)*shelf.radius
                    let vx=force*0.56+random()*direction*(tool ? 165:48)+(random()-0.5)*49
                    let vy=random()*(tool || queued ? 87:29)-6
                    air.append(.init(x:x,y:w.y+random()*2,vx:vx,vy:vy,shade:1,life:5))
                }
            }
        }
    }
}
