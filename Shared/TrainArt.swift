import AppKit

// All vehicle drawings face right. A transform places the rigid vehicle
// parallel to the rails. The axles, rod and steam have independent motion.
enum TrainArt {
    static func trim(_ look:Look,_ gain:CGFloat=1)->CGColor {
        VillageArt.color(look.color("trainTrim",.orange),gain)
    }
    static func paint(_ look:Look,_ gain:CGFloat=1)->CGColor {
        VillageArt.color(look.color("trainPaint",.red),gain)
    }
    static func swag(_ p:Ink,_ look:Look,_ x:CGFloat,_ y:CGFloat,_ span:CGFloat,_ bulbs:Int) {
        guard look.flag("trainLights") else { return }
        let palette=look.palette
        func point(_ i:Int)->Ink.Point {
            let f=CGFloat(i)/CGFloat(bulbs)
            return (x+f*span,y-2.2*abs(sin(f*Double.pi*2)))
        }
        p.line((0...bulbs).map(point),p.rgb(0x1F4A3C),1)
        for i in 0...bulbs {
            let q=point(i)
            let color=VillageArt.color(palette[i%palette.count],1.25)
            p.glow(q.0,q.1,4.2,color.copy(alpha:0.55)!)
            p.dot(q.0,q.1,1.3,color)
            p.dot(q.0,q.1+0.4,0.48,p.rgb(0xFFFCDB))
        }
    }
    static func locomotive(_ look:Look,occupied:Bool=true)->CGImage {
        Ink.bitmap(120,68,scale:3) { p in
            let dark=p.rgb(0x14283A),navy=p.rgb(0x233E50),snow=p.rgb(0xFCFEFF),gold=trim(look)
            let red=paint(look),low=paint(look,0.65),light=paint(look,1.28)
            // Drawbar, pilot and slatted snowplow.
            p.rect(1,10,111,4,dark,1.5)
            p.poly([(98,18),(107,17),(118,3),(100,3)],low)
            p.line([(101,4),(117,4),(106,17)],light,2.1)
            for i in 0..<4 {
                let x=100+CGFloat(i)*3
                p.line([(x,14),(x+4,5)],gold,1)
            }
            p.rect(9,13,99,6,low,2)
            p.rect(10,17,98,2.4,gold,1.2)
            p.rect(12,14,90,1.2,light)
            // Curved boiler shell and brass rings.
            p.rect(36,19,65,25,dark,9)
            p.rect(39,22,60,21,p.rgb(0x145249),8)
            p.rect(40,32,60,9,p.rgb(0x1B7863),4)
            p.rect(41,37,56,2.2,p.rgb(0xB9E3C9,0.5),1.1)
            for x:CGFloat in [47,69,84,95] {
                p.rect(x,20,3.4,23,trim(look,0.72),1.2)
                p.rect(x,29,3.4,13,gold,1.2)
            }
            p.rect(96,19,5,25,navy,2)
            p.rect(99,24,4,15,dark,1.5)
            p.rect(99,31,4,8,gold,1)
            p.dot(102,35,3.2,p.rgb(0xFFF9BF))
            p.glow(102,35,12,p.rgb(0xFFDB76,0.68))
            // Chimney, whistle and dome.
            p.rect(84,43,9,11,dark,2)
            p.poly([(83,48),(94,48),(98,57),(79,57)],navy)
            p.rect(78,56,21,3.5,dark,1.5)
            p.rect(80,53,17,1.8,gold,0.8)
            p.rect(83,44,11,2,gold,1)
            p.rect(56,41,10,9,trim(look,0.85),4)
            p.rect(54,42,14,2,gold,1)
            p.dot(60,48,2.2,trim(look,1.2))
            p.rect(71,43,3,8,gold,0.6)
            p.rect(69,49,7,1.6,trim(look,1.18),0.8)
            // Cab, conductor and ribboned wreath.
            p.rect(12,19,34,37,low,3)
            p.rect(14,22,30,33,red,2)
            p.rect(17,34,24,18,dark,3)
            p.rect(19,35,20,15,p.rgb(0xFFB554),2)
            p.glow(26,43,14,p.rgb(0xFFE995,0.76))
            if occupied {
                p.rect(27,36,11,5,navy,2)
                p.dot(32.5,43.6,3.6,p.rgb(0xFFCF9C))
                p.dot(35.9,43.2,1.1,p.rgb(0xEF9871))
                p.rect(28.5,46,9,2.4,navy,1)
                p.rect(29,45.1,10,1,dark,0.4)
                p.rect(28,39,10,1.7,p.rgb(0xBA2B37),0.7)
            }
            p.rect(23,34,1.5,17,trim(look,0.84))
            p.rect(15,32,28,2,gold,0.6)
            p.rect(8,54,42,4,dark,2)
            p.poly([(9,58),(17,63),(43,63),(49,58)],navy)
            p.line([(8,59),(17,63),(40,63),(49,59)],snow,3.6)
            p.rect(14,20,3,13,light,0.8)
            p.rect(39,20,3,13,light,0.8)
            p.dot(28.5,26.8,5.1,trim(look,0.77))
            p.star(28.5,26.8,4.3,snow)
            for i in 0..<16 {
                let a=Double(i)*Double.pi/8
                p.dot(59+6.5*cos(a),31+6.5*sin(a),2,p.rgb(i%2==0 ? 0x2D9464:0x51BB79))
            }
            p.line([(55,40),(59,37),(63,40)],red,3.5)
            for x:CGFloat in [20,43,53,67,83,93] { p.dot(x,14.8,1,gold) }
            swag(p,look,48,42.8,49,8)
            swag(p,look,12,54.3,34,6)
        }
    }
    static func wagon(_ look:Look,kind:String,last:Bool,liveRiders:Bool=false)->CGImage {
        Ink.bitmap(86,68,scale:3) { p in
            let dark=p.rgb(0x162538),line=p.rgb(0x322738),snow=p.rgb(0xFAFFFF),gold=trim(look)
            let red=paint(look),low=paint(look,0.67),green=p.rgb(0x186052)
            let palette=look.palette
            let lit=VillageArt.color(look.color("windowColor",.orange))
            p.rect(0,7,86,3,dark,1.2)
            p.rect(3,10,80,5,line,1.8)
            p.rect(5,13,76,2,gold)
            for x:CGFloat in [13,58] { p.rect(x,6,14,6,dark,1) }
            switch kind {
            case "Flatbed": break
            case "Passengers":
                p.rect(7,14,72,27,low,1.4)
                p.rect(8,15,70,7,red)
                p.rect(8,21,70,2,gold)
                for i in 0..<6 {
                    let x=10+CGFloat(i)*11.3
                    p.rect(x,23,9.8,14,line,1.4)
                    p.rect(x+0.7,23.6,8.4,12.8,lit,0.9)
                    p.rect(x+0.7,31,8.4,5.2,p.rgb(0xFFF1AE),0.9)
                    p.glow(x+4.6,30,9,p.rgb(0xFFE695,0.52))
                    if !liveRiders && i%3 != 1 {
                        let skin=p.rgb(i%2==0 ? 0xA75834:0xEFAE7D)
                        p.dot(x+5,27.9,2.65,skin)
                        p.dot(x+5,29.5,2.5,i==3 ? red:green)
                        p.rect(x+1.6,28.6,6.8,1.6,snow,0.7)
                        p.rect(x+1.5,23.1,6.6,2.9,i==3 ? green:dark,1)
                        p.dot(x+6.6,27,0.4,line)
                    }
                    p.rect(x,32,10,0.8,low)
                }
                p.rect(4,38,78,5,dark,2.5)
                p.line([(5,43),(11,46),(74,46),(80,43)],snow,3.6)
                p.line([(8,16),(78,16)],gold,0.9)
                swag(p,look,6,40,74,12)
            case "Tree farm":
                for (i,x) in [21.0,43,64].enumerated() {
                    let h:CGFloat=i==1 ? 41:31
                    p.rect(x-2,14,4,16,p.rgb(0x765430))
                    for j in 0..<3 {
                        let base=20+CGFloat(j)*(h/4)
                        let w=15-CGFloat(j)*3
                        let top=base+h*0.48
                        p.poly([(x-w,base),(x,top),(x+w,base),(x,base+2)],p.rgb(j==1 ? 0x19604F:0x0C473F))
                        p.line([(x-w+1,base+2),(x,top),(x+w-1,base+2)],snow,2.5)
                        if look.flag("trainLights") {
                            for b in -1...1 {
                                let tint=VillageArt.color(palette[(i+j+b+1)%palette.count],1.22)
                                let cx=x+Double(b)*w*0.44,cy=base+5-Double(abs(b))*0.9
                                p.glow(cx,cy,4,tint.copy(alpha:0.65)!)
                                p.dot(cx,cy,1.25,tint)
                            }
                        }
                    }
                    p.star(x,20+h,3.6,gold)
                }
            default:
                let parcels:[(Double,Double,Double,Double)]=[(9,18,21,17),(29,18,23,21),(50,18,25,13),(46,31,20,16),(17,35,17,12)]
                for (i,b) in parcels.enumerated() {
                    let (x,y,w,h)=b
                    let box=[green,red,p.rgb(0x438DA0),p.rgb(0xB83957),p.rgb(0x8163BF)][i]
                    let ribbon=i%2==1 ? gold:snow
                    p.rect(x,y,w,h,line,1.5)
                    p.rect(x+1,y+1,w-2,h-2,box,1)
                    p.rect(x-0.7,y+h-3,w+1.4,3.3,box,0.7)
                    p.rect(x+w/2-1.4,y,2.8,h,ribbon)
                    p.rect(x,y+h-6,w,1,ribbon)
                    for sign:CGFloat in [-1,1] {
                        let mid=x+w/2
                        p.line([(mid,y+h),(mid+sign*4,y+h+3),(mid+sign*5,y+h+1.4),(mid,y+h)],ribbon,1.4)
                    }
                }
            }
            if kind != "Passengers" {
                p.rect(5,14,76,8,green,1)
                for i in 0...5 { p.rect(6+CGFloat(i)*14.5,14,1.6,9,gold) }
                p.rect(4,22,78,2,snow,0.8)
                swag(p,look,7,21,72,9)
            }
            if last {
                p.rect(2,16,4.5,8,line,1)
                p.dot(3,21,2.1,p.rgb(0xFF524C))
                p.glow(3,21,8,p.rgb(0xFF7357,0.63))
            }
        }
    }
    static func wheel(_ look:Look)->CGImage {
        Ink.bitmap(24,24,scale:3) { p in
            let ring=trim(look)
            p.dot(12,12,12,p.rgb(0x142231))
            p.dot(12,12,10.1,ring)
            p.dot(12,12,8.8,p.rgb(0x6B202A))
            for i in 0..<8 {
                let a=Double(i)*Double.pi/4
                p.line([(12,12),(12+cos(a)*8.8,12+sin(a)*8.8)],ring,1.5)
            }
            p.dot(12,12,3.5,p.rgb(0x192337))
            p.dot(12,12,1.6,p.rgb(0xEBDDB9))
            p.dot(12,17,1.2,p.rgb(0xFFF2AA))
        }
    }
    static func beam(_ look:Look)->CGImage {
        Ink.bitmap(148,92) { p in
            let c=p.c
            p.path([(11,46),(147,2),(147,90)])
            c.closePath()
            c.clip()
            let colors=[p.rgb(0xFFF5B8,0.76),p.rgb(0xFFE494,0.19),p.rgb(0xFFEB95,0)] as CFArray
            let wash=CGGradient(colorsSpace:CGColorSpace(name:CGColorSpace.sRGB),colors:colors,locations:[0,0.43,1])!
            c.drawRadialGradient(wash,startCenter:CGPoint(x:11,y:46),startRadius:1,
                                 endCenter:CGPoint(x:11,y:46),endRadius:136,options:[])
        }
    }
    static func depot(_ look:Look,_ route:RailRoute,platform:Double)->CGImage {
        Ink.bitmap(132,124,scale:3) { p in
            p.c.translateBy(x:0,y:22)
            let navy=p.rgb(0x183044),green=p.rgb(0x1F6359),wood=p.rgb(0x713D35)
            let snow=p.rgb(0xFBFDFF),gold=trim(look)
            let lit=VillageArt.color(look.color("windowColor",.orange),1.15)
            let center=route.point(platform)
            p.c.saveGState()
            p.c.move(to:CGPoint(x:0,y:4))
            for i in 0...44 {
                let x=Double(i*3)
                let y=(route.point(center.x+(x-66)*route.scale).y-center.y)/route.scale
                p.c.addLine(to:CGPoint(x:x,y:y-7))
            }
            p.c.addLine(to:CGPoint(x:132,y:4))
            p.c.closePath()
            p.c.clip()
            p.rect(6,-22,120,26,navy,1.2)
            for i in 0...8 {
                let x=8+Double(i)*13.15
                p.rect(x,-22,11.35,24,p.rgb(0x485D76),1)
                p.rect(x,-2,11.35,3,p.rgb(0x90A7B4),0.5)
            }
            p.c.restoreGState()
            p.rect(4,3,124,6,wood,1.2)
            p.rect(3,7,126,2,snow,1)
            p.rect(21,9,90,36,p.rgb(0x9E4435),1)
            for i in 0..<8 { p.rect(22,11+Double(i)*4,88,1,p.rgb(0x54232A,0.32)) }
            for x:CGFloat in [13,22,109,118] {
                p.rect(x,9,4,35,wood,0.8)
                p.rect(x+1,9,1.2,35,snow,0.5)
            }
            for x:CGFloat in [29,83] {
                p.rect(x,16,21,22,navy,1.4)
                p.rect(x+2,18,17,18,lit,0.8)
                p.rect(x+2,28,17,8,p.rgb(0xFFF6BC))
                p.line([(x+11,18),(x+11,36)],wood,1.4)
                p.line([(x,27),(x+21,27)],wood,1.4)
                p.rect(x-2,15,25,2,snow,1.0)
                p.glow(x+10,26,15,p.rgb(0xFFDB86,0.35))
            }
            p.rect(56,9,20,29,navy,1.5)
            p.rect(58,10,16,26,green,1.1)
            p.rect(60,21,12,12,lit,1)
            p.dot(71,17,1.3,gold)
            p.rect(22,52,9,18,wood,1)
            p.rect(20,69,13,4,snow,1.6)
            p.poly([(5,43),(30,62),(102,62),(127,43)],green)
            p.line([(5,46),(31,63),(101,63),(127,46)],snow,5.4)
            p.rect(4,41,124,4,navy,1.6)
            p.rect(5,44,122,2,gold,0.8)
            p.rect(46,47,40,25,wood,1.7)
            p.poly([(44,72),(66,89),(88,72)],wood)
            p.line([(42,71),(66,92),(90,71)],navy,5.5)
            p.line([(41,73),(66,94),(91,73)],snow,3.7)
            p.dot(66,65,15,navy)
            p.dot(66,65,13.5,gold)
            p.dot(66,65,11.5,p.rgb(0xFFFAE4))
            for i in 0..<12 {
                let a=Double(i)*Double.pi/6
                p.dot(66+cos(a)*9.7,65+sin(a)*9.7,0.73,navy)
            }
            p.line([(59.7,69.4),(66,65),(74,69.6)],navy,1.7)
            p.dot(66,65,1.2,paint(look))
            p.star(66,96,5.5,gold)
            swag(p,look,7,41,118,18)
        }
    }
    static func bridge(_ route:RailRoute,_ look:Look)->CGImage {
        let w=Int(min(16384,ceil(route.width)))
        let h=Int(ceil(route.peak+6))
        let factor=route.width/Double(w)
        let z=route.scale
        let count=max(1,min(240,Int(round(route.width/(85*z)))))
        let span=route.width/Double(count)
        return Ink.bitmap(w,h,scale:w<=2048 ? 2:1) { p in
            p.c.scaleBy(x:1/factor,y:1)
            let dark=p.rgb(0x263449),shadow=p.rgb(0x34465C),stone=p.rgb(0x54627A)
            let ice=p.rgb(0xEEF9FF),timber=p.rgb(0x624246)
            if look.flag("railBridge") {
                for i in 0..<count {
                    let l=Double(i)*span,r=l+span,m=(l+r)/2
                    let a=route.point(l).y,b=route.point(r).y
                    let top=max(0,route.point(m).y-10*z)
                    let inset=min(span/4,7*z)
                    let arc=CGMutablePath()
                    arc.move(to:CGPoint(x:l-0.3,y:0))
                    arc.addLine(to:CGPoint(x:l+inset,y:0))
                    arc.addCurve(to:CGPoint(x:r-inset,y:0),control1:CGPoint(x:l+inset,y:top*1.30),control2:CGPoint(x:r-inset,y:top*1.30))
                    arc.addLine(to:CGPoint(x:r+0.3,y:0))
                    arc.addLine(to:CGPoint(x:r+0.3,y:b-2))
                    for k in 1...16 { arc.addLine(to:route.point(r-span*Double(k)/16)) }
                    arc.closeSubpath()
                    p.c.addPath(arc);p.c.setFillColor(stone);p.c.fillPath()
                    p.c.setLineWidth(3*z);p.c.setStrokeColor(shadow)
                    p.c.move(to:CGPoint(x:l+inset,y:0))
                    p.c.addCurve(to:CGPoint(x:r-inset,y:0),control1:CGPoint(x:l+inset,y:top*1.30),control2:CGPoint(x:r-inset,y:top*1.30))
                    p.c.strokePath()
                    p.rect(l-4*z,0,8*z,max(0,a-3*z),shadow,1)
                    p.rect(l-1*z,0,3*z,max(0,a-3*z),p.rgb(0xA2B8C8,0.52),0.7)
                    for y in stride(from:5*z,to:a-8*z,by:6*z) {
                        p.line([(l-inset,y),(l+inset,y)],dark,0.85*z)
                    }
                    p.rect(m-3.5*z,top-1.4*z,7*z,6*z,p.rgb(0x8B9AAA),1.1*z)
                }
            } else {
                for i in 0..<count {
                    let l=Double(i)*span,r=l+span
                    let a=route.point(l).y,b=route.point(r).y
                    p.line([(l,0),(l,a),(r,0),(r,b),(l,0)],timber,3.5*z)
                    p.line([(l+1,0),(l+1,a)],p.rgb(0xE7AF71),z)
                }
            }
            let nodes=max(40,min(2500,Int(route.width/3)))
            let path=(0...nodes).map{ route.point(route.width*Double($0)/Double(nodes)) }
            for (dy,width,color) in [(-3.5,6.0,dark),(-2.5,3.2,timber),(-1.6,1.8,ice),(0.0,1.7,dark),(0.8,0.6,ice)] {
                p.line(path.map{ ($0.x,$0.y+dy*z) },color,width*z)
            }
            for x in stride(from:0.0,to:route.width,by:max(4,7.0*z)) {
                let y=route.point(x).y
                p.rect(x,y-5.8*z,3.6*z,3.2*z,timber,0.9*z)
                p.rect(x,y-3.2*z,3.6*z,z,ice,0.4*z)
            }
        }
    }
}
