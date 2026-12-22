import AppKit

final class Conductor {
    private let figure=CALayer(),arm=CALayer(),bubble=CALayer()
    private let wrench=CALayer(),shovel=CALayer()
    static let scoopsNeeded=4
    private var digging=0.0
    var scoops:Int { min(Self.scoopsNeeded,Int(digging/0.75)) }
    private let legs=[CALayer(),CALayer()]
    private let engine:CALayer
    private let occupied:Any?
    private let empty:CGImage
    private var progress=0.0
    var outside:Bool { progress>0 }

    init(scene:CALayer,engine:CALayer,look:Look) {
        self.engine=engine
        occupied=engine.contents
        empty=TrainArt.locomotive(look,occupied:false)
        scene.addSublayer(figure)
        figure.name="Conductor"
        figure.zPosition=8
        figure.isHidden=true
        let navy=Ink.rgb(0x152538),blue=Ink.rgb(0x305988),gold=Ink.rgb(0xFFD358)
        let red=Ink.rgb(0xD82439),skin=Ink.rgb(0xFFBF8C),white=Ink.rgb(0xFFF9E4)
        func part(_ layer:CALayer,_ w:Int,_ h:Int,_ x:Double,_ y:Double,_ paint:(Ink)->Void) {
            figure.addSublayer(layer)
            layer.bounds=CGRect(x:0,y:0,width:w,height:h)
            layer.position=CGPoint(x:x,y:y)
            layer.contents=Ink.bitmap(w,h,scale:3,paint:paint)
        }
        for (index,leg) in legs.enumerated() {
            part(leg,10,14,index==0 ? -3:3,13) { p in
                p.rect(1,1,5,13,navy,2)
                p.rect(1,0,9,4,p.rgb(0x301F27),1.6)
                p.rect(2,3,4,1,gold)
            }
            leg.anchorPoint=CGPoint(x:0.35,y:0.94)
        }
        part(CALayer(),32,36,0,27) { p in
            p.line([(10,13),(4,7),(6,3)],navy,5)
            p.dot(6,3,3,white)
            p.rect(8,0,16,16,blue,4)
            p.rect(8,1,16,3,navy,1)
            for y:CGFloat in [6,10] { p.dot(17,y,1.2,gold) }
            p.dot(16,21,9,skin)
            p.dot(25,20,2.6,p.rgb(0xF17A56))
            p.dot(21,22,1.3,navy)
            p.line([(17,25),(23,23)],navy,1.8)
            p.ellipse(21,16,3,2,navy)
            p.ellipse(19,18.6,4.4,1.6,p.rgb(0x793E2A))
            p.rect(6,26,21,9,blue,3)
            p.rect(6,26,24,2,navy,1)
            p.rect(6,28,21,1.5,gold)
            p.dot(19,32,2,gold)
            p.line([(6,9),(11,14),(22,13)],red,3.6)
        }
        part(arm,20,25,5,20) { p in
            p.line([(3,3),(12,7),(13,17)],navy,6)
            p.rect(10,13,6,2,gold)
            p.rect(7,15,13,10,navy,3)
            p.rect(8,16,11,8,white,3)
            p.dot(9,19,2.8,white)
            for x:CGFloat in [12,15] { p.rect(x,22,0.8,3,p.rgb(0xCCAA94)) }
        }
        arm.anchorPoint=CGPoint(x:0.15,y:0.12)
        wrench.name="Spanner"
        wrench.bounds=CGRect(x:0,y:0,width:14,height:26)
        wrench.position=CGPoint(x:14,y:20)
        wrench.anchorPoint=CGPoint(x:0.5,y:0.15)
        wrench.contents=Ink.bitmap(14,26,scale:3) { p in
            p.line([(7,3),(7,18)],navy,6)
            p.line([(7,3),(7,18)],p.rgb(0xBECEDA),3)
            p.line([(2,24),(2,19),(7,16),(12,19),(12,24)],navy,4)
            p.line([(2,24),(2,19),(7,16),(12,19),(12,24)],p.rgb(0xEBF6FF),2)
        }
        arm.addSublayer(wrench)
        shovel.name="Snow shovel"
        shovel.bounds=CGRect(x:0,y:0,width:39,height:16)
        shovel.position=CGPoint(x:13,y:20)
        shovel.anchorPoint=CGPoint(x:0.26,y:0.5)
        shovel.contents=Ink.bitmap(39,16,scale:3) { p in
            p.line([(6,8),(29,8)],navy,4)
            p.line([(6,8),(29,8)],p.rgb(0xEDAD57),2)
            p.line([(6,8),(2,12),(2,4),(6,8)],red,2)
            p.rect(24,1,14,14,navy,3)
            p.rect(25,2,12,12,red,2)
            p.rect(35,2,3,12,white,1)
            for y:CGFloat in [5,11] { p.line([(27,y),(33,y)],gold,1) }
        }
        arm.addSublayer(shovel)
        part(bubble,66,37,12,66) { p in
            p.poly([(17,13),(12,0),(34,11)],navy)
            p.rect(0,7,66,30,navy,10)
            p.rect(2,9,62,26,white,8)
            p.poly([(20,13),(16,4),(32,12)],white)
            for x:CGFloat in [12,26,40] {
                for a in [0.0,Double.pi/3,-Double.pi/3] {
                    let dx=5*sin(a),dy=5*cos(a)
                    p.line([(x-dx,22-dy),(x+dx,22+dy)],red,2.6)
                }
            }
            p.rect(52,20,4,10,red,1.5)
            p.dot(54,16,2,red)
        }
        bubble.name="Outburst"
    }

    func board() {
        progress=0
        digging=0
        figure.isHidden=true
        engine.contents=occupied
    }

    func step(_ dt:Double,wait:Double,clearing:Bool,breakdown:EngineBreakdown?,rail:RailRoute,plan:TrainRun,state:TrainRun.State) {
        let repairing=breakdown != nil
        let returning = !(breakdown?.sendConductor ?? (wait >= (clearing ? 0.5:3)))
        if !clearing { digging=0 }
        let climb=0.55,walk=1.45
        let wasOutside=outside
        progress=min(climb+walk,max(0,progress+(returning ? -1.6:1)*dt))
        guard outside else {
            if wasOutside { board() }
            return
        }
        if !wasOutside {
            figure.isHidden=false
            engine.contents=empty
        }
        let down=min(1,progress/climb)
        let stride=max(0,(progress-climb)/walk)
        let atWork=progress>=climb+walk
        let swing=sin(stride*(repairing ? 4:10)*Double.pi)
        let shake=sin(breakdown.map { $0.age*9 } ?? (wait*24))
        let distance=plan.distance(0,at:state)+plan.direction*(-28+(repairing ? 26:95)*stride)*rail.scale
        let foot=rail.sample(distance).point
        let z=rail.scale
        let lift=34*(1-down)+2*abs(swing)
        figure.position=CGPoint(x:foot.x,y:foot.y+lift*z)
        let size=z*(0.33+0.67*down)
        let facing=returning ? -plan.direction:plan.direction
        figure.setAffineTransform(CGAffineTransform(scaleX:facing*size,y:size))
        for (i,leg) in legs.enumerated() {
            leg.setAffineTransform(CGAffineTransform(rotationAngle:(i==0 ? 1:-1)*0.65*swing))
        }
        wrench.isHidden = !repairing
        shovel.isHidden = !clearing
        if clearing && atWork { digging+=dt }
        let liftShovel=pow(max(0,-sin(digging*2*Double.pi/0.75)),2)
        var angle=repairing ? -1.55+0.45*shake : -0.39+0.32*shake
        if clearing {
            angle = -1.88+0.95*liftShovel
            shovel.setAffineTransform(CGAffineTransform(rotationAngle:1.62+0.26*liftShovel))
        }
        arm.setAffineTransform(CGAffineTransform(rotationAngle:atWork ? angle : -1.9+0.45*swing))
        bubble.isHidden = clearing || repairing || !atWork
        bubble.setAffineTransform(CGAffineTransform(scaleX:plan.direction,y:1).rotated(by:0.06*shake))
    }
}
