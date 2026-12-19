import AppKit

enum VillageArt {
    static func color(_ swatch:NSColor,_ scale:CGFloat = 1,_ opacity:CGFloat = 1) -> CGColor {
        guard let col = swatch.usingColorSpace(.sRGB) else { return Ink.rgb(0x693D54) }
        return CGColor(srgbRed:min(1,col.redComponent*scale),green:min(1,col.greenComponent*scale),
                       blue:min(1,col.blueComponent*scale),alpha:opacity)
    }

    // The 108 x 132 point sprite includes room for a steeple and the icicles.
    // A foundation below the sill lets a house straddle a changing snowbank.
    static func cottage(_ look:Look,paint:NSColor,tower:Bool,seed:Int) -> CGImage {
        Ink.bitmap(108,132) { p in
            let roof = look.color("villageRoof",.darkGray)
            let windows = look.color("windowColor",.orange)
            let snow = look.color("snowColor",NSColor.holiday("#E7F6FF")!)
            let white = p.rgb(0xFFFBF6), icy = color(snow,0.88)
            let wood = p.rgb(0x382539)
            let bulbs = look.palette
            var rng = WinterRandom(seed)
            let eaves:CGFloat = tower ? 54 : rng.range(46,58)
            let peak = eaves+(tower ? 30 : rng.range(19,32))
            func timber(_ a:Ink.Point,_ b:Ink.Point,_ k:CGFloat = 2) {
                p.line([a,b],wood,k)
            }
            func wreath(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat) {
                for i in 0..<18 {
                    let a = Double(i)*Double.pi/9
                    p.dot(x+r*cos(a),y+r*sin(a),r*0.42,p.rgb(i%2==0 ? 0x215545 : 0x207462))
                }
                p.line([(x-2,y+r+1),(x,y+r),(x+2,y+r+1)],p.rgb(0xD63646),2.2)
                p.dot(x,y+r,1.3,p.rgb(0xFFB13E))
            }
            func window(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat) {
                let f = rng.range(0.55,1)
                p.rect(x-w/2-2,y-2,w+4,h+4,wood,1.9)
                p.rect(x-w/2-1,y-1,w+2,h+2,p.rgb(0xF9DEC0),1.4)
                p.rect(x-w/2,y,w,h,color(windows,0.67+f*0.6),0.7)
                p.rect(x-w/2,y+h*0.53,w,h*0.47,p.rgb(0xFFED99,0.89))
                p.line([(x,y),(x,y+h)],wood,1.1)
                p.line([(x-w/2,y+h*0.49),(x+w/2,y+h*0.49)],wood,1.1)
                p.line([(x-w/2-2,y-1),(x+w/2+2,y-1)],white,2)
                p.glow(x,y+h*0.45,w*1.4,color(windows,1,0.28*CGFloat(look.number("windowGlow"))))
            }
            p.ellipse(53,11,49,7.5,p.rgb(0x203553,0.31))
            p.rect(13,6,82,18,p.rgb(0x55435A),2)
            for i in 0...7 {
                p.rect(14+CGFloat(i)*10,8,9,9,p.rgb(i%2==1 ? 0x60546A : 0x786177),1)
            }
            p.rect(14,16,80,eaves-16,color(paint,0.76),1)
            p.rect(16,17,74,eaves-18,color(paint),0.6)
            for y in stride(from:CGFloat(21),to:eaves,by:4) {
                p.line([(16,y),(90,y)],p.rgb(0x331C26,0.23),0.9)
                p.line([(16,y+1.1),(90,y+1.1)],p.rgb(0xFFF9CA,0.11),0.7)
            }
            p.poly([(13,eaves-1),(54,peak),(95,eaves-1)],color(paint,0.96))
            p.rect(15,16,3,eaves-16,p.rgb(0xEED8BD),0.3)
            p.rect(89,16,3,eaves-16,p.rgb(0xDFC9B0),0.3)
            p.rect(43,16,22,24,wood,2)
            p.rect(45,16,18,22,p.rgb(tower ? 0x824035 : 0x194C45),2)
            p.rect(47,20,14,7,p.rgb(0x201B31,0.28),1)
            p.dot(60,24,1.4,p.rgb(0xFFD86C))
            wreath(54,32,3.8)
            p.rect(41,37,26,3,wood,0.5)
            p.rect(40,39,28,2.2,white,1.1)
            p.rect(41,13,26,4,p.rgb(0x695366),1)
            p.rect(37,10,34,4,p.rgb(0x96838A),1)
            p.rect(37,13,34,1.8,white,1)
            for x:CGFloat in [30,77] {
                window(x,24,12,tower ? 19 : 12)
                if !tower {
                    for j:CGFloat in [-10,10] { p.rect(x+j-1.5,22,3,16,color(roof,1.24),0.5) }
                }
            }
            if !tower {
                p.rect(73,eaves,12,peak-eaves+4,p.rgb(0x84453A),1)
                for y in stride(from:eaves,to:peak+5,by:4.5) {
                    p.line([(74,y),(85,y)],p.rgb(0xECA689,0.7),1)
                }
                p.rect(71,peak,16,5,wood,0.7)
                p.rect(70,peak+3,18,4,white,2)
            }

            p.line([(8,eaves),(54,peak),(100,eaves)],color(roof,0.66),10)
            p.line([(8,eaves+2.5),(54,peak+2.5),(100,eaves+2.5)],color(roof,1.1),8)
            for side:CGFloat in [-1,1] {
                for j in 0..<16 {
                    let t = CGFloat(j)/15
                    let x = 54+side*46*t, y = peak + (eaves-peak)*t
                    p.dot(x,y+5.4,rng.range(3,4.2),icy)
                    p.dot(x,y+7,rng.range(2.7,3.9),white)
                    if rng.next()<0.25 {
                        p.poly([(x-0.6,y-3),(x+1.3,y-3),(x,y-rng.range(6,10))],icy)
                    }
                    if j%2 == 1 && look.flag("villageLights") {
                        let tint = bulbs[(j+(side<0 ? 1 : 0))%bulbs.count]
                        p.glow(x,y-2,5,color(tint,1,0.74))
                        p.dot(x,y-2,1.55,color(tint,1.55))
                    }
                }
            }
            if tower {
                p.rect(41,67,26,33,wood,2)
                p.rect(43,69,22,30,p.rgb(0xF4DBC4),1.5)
                p.poly([(38,97),(54,120),(70,97)],color(roof))
                p.line([(37,97),(54,121),(71,97)],white,3)
                p.star(54,123,6,p.rgb(0xFFDB78))
                p.dot(54,83,10.4,wood)
                p.dot(54,83,9.0,p.rgb(0xFFCE68))
                for j in 0..<12 {
                    let t = Double(j)*Double.pi/6
                    p.dot(54+cos(t)*7.2,83+sin(t)*7.2,0.62,wood)
                }
                timber((54,89),(54,83),1.26)
                timber((54,83),(50,80),1.26)
                p.line([(40,68),(68,68)],white,2.2)
                window(54,49,10,11)
            } else {
                window(54,eaves-0.5,11,9)
            }
            for _ in 0..<19 {
                let x = rng.range(5,102)
                guard abs(x-54)>17 else { continue }
                p.ellipse(x,11,rng.range(6,10),rng.range(3.5,7),icy)
                p.ellipse(x,13,rng.range(5,8),rng.range(2.5,5),white)
            }
        }
    }
    static func lamp(_ tint:NSColor)->CGImage {
        Ink.bitmap(52,80) { p in
            let metal = p.rgb(0x1A2537)
            p.ellipse(26,8,11,3,p.rgb(0x3D5469,0.45))
            p.rect(20,8,12,6,metal,1)
            p.rect(22,12,8,11,metal,3)
            p.rect(24,16,4,33,metal,1.4)
            p.rect(25,17,1,32,p.rgb(0x6A6460),0.5)
            p.line([(18,32),(26,36),(34,32)],p.rgb(0xCD3046),2.4)
            p.dot(26,35,2.1,p.rgb(0xF3A64A))
            p.poly([(19,46),(33,46),(36,62),(16,62)],metal)
            p.poly([(21,48),(31,48),(33,60),(19,60)],color(tint))
            p.rect(25,48,1.7,12,metal,0.6)
            p.poly([(14,62),(26,71),(38,62)],metal)
            p.line([(14,62),(26,71),(38,62)],p.rgb(0xE9F4FF),2.8)
            p.dot(26,71,2.4,metal)
            p.glow(26,54,25,color(tint,1,0.56))
            p.glow(26,54,11,p.rgb(0xFFF8D8,0.77))
        }
    }

    static func walker(_ coat:UInt32,phase:Int)->CGImage {
        Ink.bitmap(36,40) { p in
            let shade = p.rgb(0x262136)
            p.ellipse(16,5,9,2,p.rgb(0x24354B,0.32))
            let d:CGFloat = [1,3.6,1,-2.8][phase%4]
            for leg:CGFloat in [-1,1] {
                let x = 14 + (1.4+d)*leg
                p.line([(14,14),(x,7),(x+1.8,7)],shade,2.8)
            }
            p.poly([(7,12),(12,23),(17,23),(22,12)],p.rgb(coat))
            p.line([(9,13),(20,13)],p.rgb(0xFFE5BD),1.7)
            p.line([(15,20),(20,17),(25,19)],p.rgb(coat),3)
            p.dot(24,19,1.6,shade)
            p.rect(23,12,5,6,shade,1)
            p.rect(24,13,3,4,p.rgb(0xFFE08C),1)
            p.glow(25,15,9,p.rgb(0xFFC447,0.74))
            p.dot(14,25,5,shade)
            p.dot(16,25,4,p.rgb(0xF4C6A1))
            p.dot(18,25,0.65,shade)
            p.poly([(8,27),(13,34),(20,27)],p.rgb(coat))
            p.line([(8,27),(20,27)],p.rgb(0xFDF0D2),2.6)
            p.dot(13,34,2,p.rgb(0xFFFBF4))
            p.line([(11,21),(18,21)],p.rgb(0xF2AD4B),2.3)
        }
    }
}
