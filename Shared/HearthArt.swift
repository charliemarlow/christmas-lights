import AppKit

enum HearthArt {
    static let width: CGFloat = 266, height: CGFloat = 212
    static let opening = CGRect(x:57,y:26,width:152,height:93)

    static func masonry(_ look:Look)->CGImage {
        Ink.bitmap(Int(width),Int(height)) { p in
            let c = p.c
            let stone = look.color("hearthStone",.brown).usingColorSpace(.sRGB) ?? .brown
            var rng = WinterRandom(102)
            func brick(_ lum:CGFloat)->CGColor {
                CGColor(srgbRed:min(1,stone.redComponent*lum),green:min(1,stone.greenComponent*lum),
                        blue:min(1,stone.blueComponent*lum),alpha:1)
            }
            p.ellipse(133,11,129,10,p.rgb(0x14203B,0.3))
            p.rect(18,14,230,134,p.rgb(0x402435),6)
            p.rect(21,18,224,126,p.rgb(0xBD8870),4)
            c.saveGState()
            c.clip(to:CGRect(x:21,y:18,width:224,height:126))
            for row in 0..<10 {
                let y = CGFloat(row)*13+18
                for col in -1..<7 {
                    let x = CGFloat(col)*34+21+(row%2 == 1 ? 17 : 0)
                    let k = rng.range(0.76,1.15)
                    p.rect(x,y,32.7,11.9,brick(k),1.8)
                    p.rect(x,y,32,2.6,p.rgb(0x310E1E,0.38),1)
                    p.rect(x+1,y+9.8,30,1.6,p.rgb(0xFFCD94,0.25),0.8)
                    for _ in 0..<13 {
                        p.dot(x+rng.range(1,31),y+rng.range(1.5,9.7),rng.range(0.25,1),p.rgb(0xFFDFC5,rng.range(0.03,0.15)))
                    }
                }
            }
            c.restoreGState()
            p.rect(21,18,6,122,p.rgb(0xFFE49A,0.19))
            p.rect(235,18,10,124,p.rgb(0x431A2E,0.4))
            p.rect(43,17,180,116,p.rgb(0x381D2F),9)
            p.rect(46,17,174,113,p.rgb(0xC7956A),8)
            for i in 0..<7 {
                let y = CGFloat(i)*14+20
                for x:CGFloat in [46,209] {
                    p.rect(x,y,11,13,brick(i%2 == 0 ? 1.26 : 1.08),1.5)
                    p.line([(x+1,y+12),(x+9,y+12)],p.rgb(0xFFDA8C,0.5),1)
                }
            }
            for col in 0..<9 {
                let x = CGFloat(col)*19+48
                p.poly([(x,129),(x+17,129),(x+16,116),(x+2,116)],brick(col%2==0 ? 1.3 : 1.1))
                p.line([(x,128),(x+16,128)],p.rgb(0xF6C996,0.6),1.1)
            }
            p.rect(56,19,154,100,p.rgb(0x190E20),5)
            p.rect(60,19,146,97,p.rgb(0x2C1321),4)
            for row in 0..<6 {
                for col in 0..<5 {
                    p.rect(61+CGFloat(col)*29,22+CGFloat(row)*15.5,27.9,14,
                           p.rgb(row%2==0 ? 0x200F1A : 0x21111B),1)
                }
            }
            p.glow(133,38,90,p.rgb(0xE5431F,0.75))
            p.glow(133,38,54,p.rgb(0xFFB541,0.74))
            p.rect(8,9,250,13,p.rgb(0x361F31),5)
            p.rect(6,17,254,8,p.rgb(0xC28761),4)
            p.rect(8,22,250,2,p.rgb(0xFFE5AE),1)
            for x in stride(from:CGFloat(34),to:248,by:34) {
                p.line([(x,10),(x,17),(x+4,23)],p.rgb(0x241023,0.5),1.5)
            }
            p.rect(25,126,216,14,p.rgb(0x341429,0.6),4)
            p.rect(16,134,234,12,p.rgb(0x502336),4)
            p.rect(9,141,248,12,p.rgb(0x7B382A),4)
            p.rect(12,147,242,4,p.rgb(0xBB6942),2)
            p.rect(11,150,244,3,p.rgb(0xFFE0A4),1.5)
            // A pair of brass candlesticks and bottlebrush trees.
            for (x,h): (CGFloat,CGFloat) in [(37,27),(50,18),(222,21),(232,32)] {
                p.ellipse(x,154,8,2.1,p.rgb(0xCE8448))
                p.rect(x-1.4,153,2.8,8,p.rgb(0xE8B358),1)
                p.rect(x-4,158,8,h-4,p.rgb(0xF9E6C5),2)
                p.rect(x-4,158,2,h-4,p.rgb(0xD9906F),1)
                p.line([(x,154+h),(x,158+h)],p.rgb(0x2A1629),1.5)
                p.glow(x,159+h,14,p.rgb(0xFFBD53,0.57))
                p.ellipse(x,159+h,1.9,4.2,p.rgb(0xFFFBD7))
            }
            for (x,h):(CGFloat,CGFloat) in [(70,38),(85,27),(189,34),(201,20)] {
                p.rect(x-4,153,8,7,p.rgb(0xBE6532),1)
                for row in 0..<5 {
                    let a = 1-CGFloat(row)*0.15
                    let y = 157+CGFloat(row)*h*0.16
                    let r = h*0.31*a
                    p.poly([(x-r,y),(x+r,y),(x,y+h*0.37)],p.rgb(row%2==0 ? 0x175343 : 0x22705C))
                    p.line([(x-r,y+1),(x-1,y+2),(x+r,y+1)],p.rgb(0xB6DCCD,0.85),1.2)
                }
                p.star(x,158+h,3,p.rgb(0xFFD985))
            }
            // Enamel pendulum clock with a moon dial.
            p.rect(102,152,62,12,p.rgb(0x422737),4)
            p.rect(106,157,54,17,p.rgb(0x8A4036),3)
            p.dot(133,176,25,p.rgb(0x502232))
            p.dot(133,176,22.1,p.rgb(0xCD8E50))
            p.dot(133,176,19.6,p.rgb(0x253244))
            p.dot(133,176,17.6,p.rgb(0xFFE7B4))
            for i in 0..<12 {
                let a = Double(i)*Double.pi/6
                p.dot(133+cos(a)*14.8,176+sin(a)*14.8,i%3==0 ? 1.5 : 0.83,p.rgb(0x4B292C))
            }
            p.line([(125,181),(133,176),(141,185)],p.rgb(0x682834),2.1)
            p.dot(133,176,2,p.rgb(0xD89438))
            p.rect(99,152,68,5,p.rgb(0xCD8E50),2)
        }
    }

    static let wire: [CGPoint] = {
        var pts = [CGPoint]()
        for i in 0..<91 {
            let u = CGFloat(i)/90
            let y = 144 - sin(u*2*CGFloat.pi).magnitude*15 + sin(4*CGFloat.pi*u)*1.5
            pts.append(CGPoint(x:14+238*u,y:y))
        }
        return pts
    }()
    static var sockets: [CGPoint] {
        stride(from:1,through:89,by:4).map { i in
            CGPoint(x:wire[i].x, y:wire[i].y - (i%8 == 1 ? 6 : 9))
        }
    }
    static func details(_ look:Look)->CGImage {
        Ink.bitmap(Int(width),Int(height)) { p in
            var rng = WinterRandom(341)
            // Fire dogs, charred bark and hot seams.
            for _ in 0..<116 {
                let x = rng.range(65,199), y = rng.range(23,33)
                let ember: UInt32 = [0x661E1C,0xFF6619,0xE6411A,0xFFC340][Int(rng.range(0,4))]
                p.ellipse(x,y,rng.range(1,5),rng.range(0.7,3),p.rgb(ember))
            }
            for (x,y,angle):(CGFloat,CGFloat,CGFloat) in [(130,37,-0.09),(124,34,0.13),(155,35,0.03)] {
                p.withTransform(x:x,y:y,angle:angle) {
                    p.rect(-42,-6,85,13,p.rgb(0x391B22),5)
                    p.rect(-39,3.2,80,4.5,p.rgb(0xA53B18),2)
                    p.rect(-39,5.2,80,2,p.rgb(0xFF8E32),1)
                    for _ in 0..<14 {
                        let a = rng.range(-36,33)
                        p.line([(a,-3),(a+2,0),(a+1,4),(a+5,6)],p.rgb(0xFF5824,rng.range(0.4,1)),rng.range(0.6,1.5))
                    }
                    p.ellipse(-41,0,5,6.6,p.rgb(0xAD5129))
                    p.ellipse(-41,0,3.3,4.2,p.rgb(0x56222A))
                    p.ellipse(-41,0,1.8,2.5,p.rgb(0xC55720))
                }
            }
            for x:CGFloat in [75,191] {
                p.rect(x-3,23,6,20,p.rgb(0x261525),2)
                p.dot(x,44,4,p.rgb(0x542A2A)); p.dot(x-1,45,1.6,p.rgb(0xE79E57))
            }
            p.line([(71,27),(195,27)],p.rgb(0x2F1724),3.4)
            if look.flag("hearthStockings") {
                for i in 0...3 {
                    let x = [35.0,63,203,231][i]
                    let y = i == 0 || i == 3 ? 121.0 : 114
                    let k:UInt32 = i%2 == 0 ? 0xC53139 : 0x096253
                    p.withTransform(x:x,y:y,scaleX:i<2 ? 1 : -1,angle:i<2 ? -0.14 : 0.14) {
                        p.line([(-5,1),(-6,16)],p.rgb(0xFFD686),1.8)
                        p.rect(-9,-32,18,32,p.rgb(k),6)
                        p.rect(-18,-34,27,14,p.rgb(k),7)
                        p.ellipse(-15,-27.5,5.2,6.15,p.rgb(0xFFEAC8))
                        p.rect(-11,-5,22,9,p.rgb(0xFFEDD5),3)
                        p.rect(-9,-11,18,2,p.rgb(0xFFD99A),1)
                        p.rect(-9,-21,18,2,p.rgb(0xFFD99A),1)
                        p.star(0,-15,4,p.rgb(0xFFE9C9))
                    }
                }
            }
            if look.flag("hearthGarland") {
                for pt in wire {
                    let x = pt.x,y = pt.y
                    p.dot(x,y,6.4,p.rgb(0x12382D))
                    for _ in 0..<8 {
                        let a = rng.range(0,CGFloat.pi*2), r = rng.range(4,10)
                        let shade: UInt32 = [0x10533A,0x286F52,0x388C61,0x1D6951][Int(rng.range(0,4))]
                        p.line([(x,y),(x+cos(a)*r,y+sin(a)*r)],p.rgb(shade),1.7)
                    }
                    if rng.next() < 0.19 { p.dot(x,y+1,2.2,p.rgb(0xF2353A)) }
                }
            }
            if look.flag("hearthLights") {
                p.line(wire.map { ($0.x,$0.y-2) },p.rgb(0x162D30),1.8)
                for pt in sockets {
                    p.rect(pt.x-1.5,pt.y,3,6,p.rgb(0x17292F),1)
                }
            }
        }
    }

    static func fairy(_ swatch:NSColor) -> CGImage {
        Ink.bitmap(30,30) { p in
            let color = swatch.usingColorSpace(.sRGB) ?? .yellow
            p.glow(15,15,14,color.withAlphaComponent(0.55).cgColor)
            p.glow(15,15,7,color.cgColor)
            p.ellipse(15,15,2.55,3.8,color.cgColor)
            p.ellipse(14.6,15,1.38,2.3,p.rgb(0xFFFBE9,0.88))
        }
    }

    static func poker() -> CGImage {
        Ink.bitmap(102,86) { p in
            p.line([(3,4),(8,5),(64,49)],p.rgb(0x1D1521),4.5)
            p.line([(3,5),(8,6),(64,50)],p.rgb(0xD5B492),1.35)
            p.line([(3,4),(11,10)],p.rgb(0xFF9A34),2)
            p.line([(9,7),(9,15)],p.rgb(0xB76446),2.1)
            p.line([(60,46),(86,66)],p.rgb(0x421E21),9)
            p.line([(60,47),(86,67)],p.rgb(0xBC5B35),5)
            p.line([(60,49),(85,68)],p.rgb(0xF29C48),1.2)
            for pt:Ink.Point in [(59,46),(63,49),(84,64),(88,67)] {
                p.line([(pt.0-2.5,pt.1+3),(pt.0+2.5,pt.1-3)],p.rgb(0xFFD276),2.8)
            }
            p.dot(92,71,5.4,p.rgb(0xFCC16B)); p.dot(92,71,3,p.rgb(0x532317))
        }
    }
}
