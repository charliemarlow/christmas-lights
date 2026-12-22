import AppKit

final class ElfVisit {
    let layer=CALayer()
    let index:Int
    private let start:Double
    private let pine=CALayer(),axe=CALayer()
    let elves=[CALayer(),CALayer()]
    private let chutes=[CALayer(),CALayer()]
    private static let suits:[UInt32]=[0xDB2435,0x008555]
    private static let poses=suits.map { color in (0..<6).map { elf(color,$0) } }
    static let canopies=suits.map(canopy)
    private(set) var finished=false

    static let runSpeed:CGFloat=162
    static func pose(_ index:Int,airborne:Bool,run:Double)->CGImage {
        let stride=run>0 ? 1+Int(run*15+Double(index))%4:0
        return poses[index][airborne ? 5:stride]
    }

    init(index:Int,start:Double) {
        self.index=index
        self.start=start
        layer.addSublayer(pine)
        for i in elves.indices {
            let body=elves[i],chute=chutes[i]
            body.bounds=CGRect(x:0,y:0,width:32,height:40)
            body.anchorPoint=CGPoint(x:0.5,y:0)
            layer.addSublayer(body)
            chute.bounds=CGRect(x:0,y:0,width:70,height:60)
            chute.anchorPoint=CGPoint(x:0.5,y:0)
            chute.contents=Self.canopies[i]
            body.addSublayer(chute)
        }
        axe.bounds=CGRect(x:0,y:0,width:23,height:14)
        axe.anchorPoint=CGPoint(x:0,y:0.5)
        axe.position=CGPoint(x:19,y:15)
        axe.contents=Ink.bitmap(23,14) { p in
            p.line([(1,7),(20,7)],p.rgb(0x552D20),4)
            p.line([(1,7),(20,7)],p.rgb(0xDA8C42),2)
            p.poly([(13,11),(20,11),(23,1),(11,1)],p.rgb(0x344055))
            p.line([(12,2),(21,2)],p.rgb(0xE6F9FF),2)
            p.dot(4,7,3,p.rgb(0x163E36))
        }
        elves[0].addSublayer(axe)
    }

    // Signal the cut once, while the detached crown falls independently.
    func step(field:SnowField,tree:Hillside.Tree,bounds:CGRect?=nil,surface:((CGFloat)->CGFloat?)?=nil)->Bool {
        let t=field.clock-start
        let width=field.size.width
        let exit:CGFloat=tree.x<width/2 ? -1:1
        let ground=field.surface(tree.x,radius:3)
        let fall=t-7
        let cut=fall>=0 && pine.contents==nil && !tree.layer.isHidden
        if cut {
            pine.contents=tree.layer.contents
            pine.bounds=tree.layer.bounds.applying(CGAffineTransform(scaleX:tree.growth,y:tree.growth))
            pine.anchorPoint=CGPoint(x:0.5,y:0)
        }
        if fall>=0 {
            let tilt=min(1,fall*fall)
            pine.position=CGPoint(x:tree.x,y:ground-2.8)
            pine.setAffineTransform(CGAffineTransform(rotationAngle:exit*tilt*1.54))
            pine.opacity=Float(max(0,min(1,2.2-fall)))
        }
        let run=max(0,fall-0.7)
        for i in elves.indices {
            let body=elves[i],chute=chutes[i]
            let landing=t-3.6-Double(i)*0.48
            let air=max(0,-landing/3.6)
            let offset=23+Double(i)*33
            let sway=sin(t*2.6+Double(i))*min(1,air*4)
            let x=tree.x+exit*(offset+run*Self.runSpeed+air*Double(i)*38)+sway*18
            let y=surface?(x) ?? field.surface(x)
            let bounce=run>0 ? abs(sin(run*16+Double(i)))*4:0
            body.position=CGPoint(x:x,y:y-2+air*(field.size.height-y)+bounce)
            let facing=run>0 ? exit : -exit
            body.setAffineTransform(CGAffineTransform(rotationAngle:sway*0.16).scaledBy(x:facing,y:1))
            body.contents=Self.pose(i,airborne:landing<0,run:run)
            chute.isHidden=landing>0.38
            if !chute.isHidden {
                let open=min(1,max(0.01,1-landing/0.38))
                chute.position=CGPoint(x:16,y:20*open)
                chute.setAffineTransform(CGAffineTransform(scaleX:open,y:open))
                chute.opacity=Float(open)
            }
            if i==0 && run>0 && (x < (bounds?.minX ?? 0)-40 || x > (bounds?.maxX ?? width)+40) && fall>2.2 { finished=true }
        }
        axe.isHidden=t<4.2 || run>0
        let swing=(t-4.2)*2*Double.pi/0.7
        axe.setAffineTransform(CGAffineTransform(rotationAngle:fall>=0 ? -0.36:0.51-0.92*cos(swing)))
        return cut
    }

    private static func canopy(_ color:UInt32)->CGImage {
        Ink.bitmap(70,60) { p in
            p.ellipse(35,32,34,27,p.rgb(color))
            p.ellipse(35,32,20,27,p.rgb(0xFFF4DA))
            p.ellipse(35,32,9,27,p.rgb(color))
            p.c.clear(CGRect(x:0,y:0,width:70,height:32))
            for x:CGFloat in [12,35,58] {
                p.ellipse(x,32,11,4,p.rgb(0xFFD45C))
                p.dot(x,45,2,p.rgb(0xFFF9D8))
            }
            for x:CGFloat in [2,24,46,68] {
                p.line([(x,32),(x<35 ? 25:45,0)],p.rgb(0x574D43),1.2)
            }
        }
    }

    private static func elf(_ color:UInt32,_ pose:Int)->CGImage {
        Ink.bitmap(32,40) { p in
            let coat=p.rgb(color),fur=p.rgb(0xFFF5DD),boot=p.rgb(0x44283A)
            let stride:CGFloat=[2,7,2,-6,-1,4][pose]
            for side:CGFloat in [-1,1] {
                let foot=16+side*stride
                let lift:CGFloat=(pose==2 && side<0 || pose==4 && side>0) ? 4:0
                p.line([(16+side*2,11),(foot,3+lift)],fur,4)
                p.rect(foot-2,lift,7,4,boot,2)
                p.line([(16,16),(16+side*10,pose==5 ? 21:12)],coat,5)
            }
            p.rect(9,8,15,13,coat,3)
            p.rect(9,10,15,3,boot)
            p.rect(17,10,4,3,p.rgb(0xFFD438))
            p.rect(9,17,16,4,fur,2)
            p.dot(17,24,8,p.rgb(0xFFBD80))
            p.poly([(11,20),(5,26),(12,25)],p.rgb(0xFFA771))
            p.dot(24,23,2.4,p.rgb(0xEF7656))
            p.dot(20,25,1.4,boot)
            p.poly([(8,29),(11,34),(5,36),(15,39),(22,35),(25,29)],coat)
            p.rect(7,27,19,4,fur,2)
            p.dot(5,36,3,p.rgb(0xFFD94D))
        }
    }
}
