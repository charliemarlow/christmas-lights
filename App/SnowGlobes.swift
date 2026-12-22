import AppKit

final class SnowGlobes:NSView {
    private struct Globe {
        let body:CALayer
        let dust:[CALayer]
        let scale:CGFloat
        var shake=0.0
        var phase:Double
    }
    private var globe:Globe?
    private var anchor:CGPoint?
    private var motion=CGVector.zero
    private var lastMove=0.0
    var shaking:Bool { (globe?.shake ?? 0)>0.1 }

    func track(_ cursor:CGPoint?,now:Double) {
        guard let cursor,let body=globe?.body,let layer,
              abs(cursor.x-body.position.x)<85 else { anchor=nil;return }
        let point=body.convert(cursor,from:layer)
        guard hypot(point.x-66,point.y-86)<=66 else { anchor=nil;return }
        // Measure in screen points so a rocking globe can't shake itself.
        guard let start=anchor,now-lastMove<0.4 else {
            anchor=cursor
            motion = .zero
            lastMove=now
            return
        }
        let delta=CGVector(dx:cursor.x-start.x,dy:cursor.y-start.y)
        guard hypot(delta.dx,delta.dy)>=10 else { return }
        if delta.dx*motion.dx+delta.dy*motion.dy < -50 { shake() }
        motion=delta
        anchor=cursor
        lastMove=now
    }

    func configure(size:CGSize,seed:Int) {
        wantsLayer=true
        var rng=WinterRandom(seed)
        let body=CALayer()
        let scale=rng.range(0.77,0.88)
        let x=size.width*(seed==0 ? 0.18:0.28)
        body.bounds=CGRect(x:0,y:0,width:132,height:152)
        body.anchorPoint=CGPoint(x:0.5,y:0)
        body.position=CGPoint(x:x,y:-14*scale)
        body.contents=Self.scene(Int(rng.range(0,2))+(seed==0 ? 0:2))
        body.setAffineTransform(CGAffineTransform(scaleX:scale,y:scale))
        layer?.addSublayer(body)
        var dust=[CALayer]()
        for _ in 0..<2 {
            let snow=CALayer()
            snow.frame=CGRect(x:8,y:28,width:116,height:116)
            snow.contents=Ink.bitmap(116,116) { p in
                for _ in 0..<30 {
                    let a=rng.range(0,6.283),r=sqrt(rng.next())*55
                    p.dot(58+r*cos(a),58+r*sin(a),rng.range(0.45,1.45),p.rgb(0xFFFFFF,rng.range(0.38,1)))
                }
            }
            body.addSublayer(snow)
            dust.append(snow)
        }
        globe=Globe(body:body,dust:dust,scale:scale,phase:rng.range(0,6))
    }
    func shake() { globe?.shake=1 }
    func shake(near x:CGFloat) {
        if let body=globe?.body,abs(body.position.x-x)<550 { globe?.shake=1 }
    }
    func step(_ dt:Double,field:SnowField?,storm:Double) {
        guard var g=globe else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        g.shake*=exp(-dt*1.4)
        g.phase+=dt*(0.18+g.shake*12+storm)
        let x=g.body.position.x
        let depth=field?.surface(x,radius:12) ?? 0
        let slope=field?.gradient(x) ?? 0
        let tilt=max(-0.14,min(0.14,atan(slope)))+g.shake*0.22*sin(g.phase*4)
        // The artwork starts 14 points above its image edge. Sink the foot slightly into the bank.
        g.body.position=CGPoint(x:x,y:max(0,depth-4)-14*g.scale)
        g.body.setAffineTransform(CGAffineTransform(rotationAngle:tilt).scaledBy(x:g.scale,y:g.scale))
        g.dust[0].setAffineTransform(CGAffineTransform(rotationAngle:g.phase))
        g.dust[1].setAffineTransform(CGAffineTransform(rotationAngle:-0.61*g.phase))
        globe=g
    }

    private static func scene(_ kind:Int)->CGImage {
        Ink.bitmap(132,152,scale:3) { p in
            let white=p.rgb(0xFAFEFF),gold=p.rgb(0xFFDB83),red=p.rgb(0xBC3047),ink=p.rgb(0x122639)
            p.dot(66,86,61,p.rgb(0xBCDFFE,0.8))
            p.dot(66,86,59,p.rgb([0x18345C,0x12485B,0x3C315C,0x214560][kind]))
            p.glow(72,68,56,p.rgb(0x6DCBFF,0.57))
            p.glow(87,115,22,p.rgb(0xFFDC9B,0.47))
            p.dot(87,115,7,gold)
            for i in 0..<17 { p.star(33+CGFloat(i*13%65),95+CGFloat(i*23%35),i%3==0 ? 2:1,white) }
            p.c.saveGState()
            p.c.addEllipse(in:CGRect(x:8,y:28,width:116,height:116))
            p.c.clip()
            p.ellipse(59,36,76,31,p.rgb(0xB7DCFA))
            p.ellipse(81,28,84,30,white)
            func pine(_ x:CGFloat,_ y:CGFloat,_ h:CGFloat) {
                p.rect(x-2,y,4,12,ink)
                for j in 0...2 {
                    let r=h*(0.34-CGFloat(j)*0.067),b=y+5+CGFloat(j)*h*0.22
                    p.poly([(x-r,b),(x,b+h*0.53),(x+r,b)],p.rgb(j==1 ? 0x18736C:0x0B4C4C))
                    p.line([(x-r,b),(x,b+h*0.53),(x+r,b)],white,2)
                }
            }
            pine(25,57,38);pine(108,54,44)
            switch kind {
            case 0,2:
                for x:CGFloat in (kind==0 ? [62]:[42,75,100]) {
                    let h:CGFloat=kind==0 ? 1:0.61
                    p.withTransform(x:x,y:56,scaleX:h,scaleY:h) {
                        p.rect(-21,0,42,27,p.rgb(0xAC5240),2)
                        p.rect(12,29,6,13,ink)
                        p.poly([(-26,25),(0,45),(26,25)],red)
                        p.line([(-26,25),(0,45),(26,25)],white,5)
                        p.rect(-5,0,10,18,ink,2)
                        for a:CGFloat in [-13,13] {
                            p.glow(a,14,14,p.rgb(0xFFA437,0.9))
                            p.rect(a-4,10,8,9,gold,1)
                            p.rect(a-0.5,10,1,9,ink)
                        }
                    }
                }
            case 1:
                pine(65,55,62)
                p.star(65,118,7,gold)
                for i in 0..<10 { p.dot(65+12*sin(Double(i)*2),68+Double(i)*3.5,2,i%2==0 ? gold:red) }
                p.dot(39,63,10,white);p.dot(39,77,7,white);p.rect(31,71,16,3,red)
                p.dot(41,78,1,ink);p.poly([(44,77),(51,76),(44,75)],p.rgb(0xE88725))
            default:
                p.ellipse(66,56,40,11,p.rgb(0x7BCFEA))
                p.ellipse(66,56,34,8,p.rgb(0xCCF6FF))
                for x:CGFloat in [54,78] {
                    p.line([(x-8,57),(x,70),(x+10,63)],ink,3)
                    p.line([(x-10,76),(x,72),(x+10,79)],red,3)
                    p.rect(x-4,68,9,12,red,3)
                    p.dot(x,83,5,gold);p.rect(x-6,85,12,4,ink,2)
                }
            }
            p.c.restoreGState()
            p.c.addArc(center:CGPoint(x:66,y:86),radius:53,startAngle:1.94,endAngle:2.77,clockwise:false)
            p.c.setStrokeColor(p.rgb(0xFFFFFF,0.68));p.c.setLineWidth(5);p.c.strokePath()
            p.ellipse(112,72,3,10,p.rgb(0xFFFFFF,0.43))
            p.star(28,126,7,white)
            p.rect(27,20,78,16,p.rgb(0x642232),5)
            p.rect(21,14,90,8,ink,4)
            p.rect(24,19,84,3,gold,1)
            p.rect(27,32,78,4,gold,2)
            for x:CGFloat in [46,66,86] { p.star(x,27,4,gold) }
        }
    }
}
