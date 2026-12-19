import AppKit

enum SleighArt {
    static func sleigh(_ look:Look,wave:Int)->CGImage {
        Ink.bitmap(148,98) { p in
            let ink = p.rgb(0x2A1B31), gold = p.rgb(0xF5B53D)
            let trim = p.rgb(0xFFE69D), ivory = p.rgb(0xFFF7DE)
            let tint = look.color("santaPaint",.systemRed).usingColorSpace(.sRGB) ?? .red
            let satin = tint.cgColor, coat = p.rgb(0xC03A36)
            // Upturned brass runners, with two cut-out supports.
            for i in [0.0,5.0] {
                p.line([(14,8+i),(112,8+i),(122,10+i),(130,15+i),(133,21+i),(131,25+i),(126,25+i),(124,22+i)],ink,5)
                p.line([(14,8+i),(112,8+i),(122,10+i),(130,15+i),(133,21+i),(131,25+i),(126,25+i),(124,22+i)],gold,2.9)
            }
            for x:CGFloat in [40,94] {
                p.line([(x-7,10),(x,21),(x+8,10)],gold,4.3)
                p.line([(x-10,21),(x+10,21)],trim,3.5)
            }
            p.line([(17,8),(115,8)],trim,1.2)
            p.poly([(12,53),(22,48),(31,42),(107,39),(115,45),(124,45),(116,25),(104,20),(38,21),(23,31)],ink)
            p.ellipse(43,56,25,22,p.rgb(0x603033))
            p.ellipse(42,56,23,21,p.rgb(0x925137))
            p.ellipse(36,63,14,10,p.rgb(0xAA6543))
            p.poly([(35,73),(29,82),(45,85),(43,74)],p.rgb(0x9D5D3B))
            p.line([(34,76),(43,74)],gold,3)
            func gift(_ x:CGFloat,_ y:CGFloat,_ a:CGFloat,_ color:UInt32) {
                p.withTransform(x:x,y:y,angle:a) {
                    p.rect(-9,-7,18,15,p.rgb(color),1)
                    p.rect(-10,5,20,4,p.rgb(color),1)
                    p.rect(-1.5,-7,3,16,trim)
                    p.line([(-1,9),(-5,13),(-6,10),(0,9),(5,12),(6,10),(0,9)],trim,1.6)
                }
            }
            gift(26,53,0.21,0x2B8C70)
            gift(53,53,-0.21,0x4F6BBA)
            gift(54,68,0.17,0xDE5D4A)
            // Santa's mittens, face, soft hat and snow-white moustache.
            p.ellipse(80,47,17,20,ink)
            p.ellipse(80,48,15.6,18,coat)
            p.rect(65,40,32,5,ink,2)
            p.rect(82,40,7,6,gold,1)
            p.rect(84,41.5,3,3,ink,0.8)
            p.line([(89,56),(100,48),(111,53)],coat,8)
            p.line([(107,49),(110,54)],ivory,4)
            p.dot(113,53,4.2,p.rgb(0x225449))
            p.dot(81,69,14,ivory)
            p.ellipse(85,69,11.8,10.1,p.rgb(0xF5B98A))
            p.dot(92,69,3.1,p.rgb(0xEE8A62))
            p.dot(86,71,1.3,ink)
            p.line([(82,74),(86,75)],ivory,2)
            p.dot(77,64,6,ivory)
            p.dot(82,58,6.8,p.rgb(0xD3E0DD))
            p.dot(89,59,6.5,ivory)
            p.dot(94,63,4.3,ivory)
            p.ellipse(88,63,2.5,1.6,ink)
            p.ellipse(85,65,4.5,1.9,ivory)
            p.ellipse(92,65,3.7,1.9,ivory)
            p.poly([(66,73),(64,81),(58,83),(65,88),(77,90),(87,85),(93,77)],coat)
            p.line([(67,74),(77,78),(93,77)],ivory,5.6)
            p.dot(58,82,4.2,ivory)
            let angle = CGFloat([0.07,-0.26,-0.4,-0.22,0.1,0.29,0.32,0.24][wave%8])
            p.withTransform(x:68,y:55,angle:angle) {
                p.line([(2,0),(-6,5),(-9,15)],ink,9)
                p.line([(2,0),(-6,5),(-9,15)],coat,7.5)
                p.line([(-12,13),(-6,14)],ivory,4.2)
                p.ellipse(-10,19,4.3,5,p.rgb(0x1A584F))
                p.dot(-6,18,2,p.rgb(0x1A584F))
            }
            // Lacquered body, gilded curl and pierced star.
            p.poly([(9,54),(18,53),(31,42),(44,36),(96,36),(110,41),(118,48),(125,48),(119,31),(112,23),(104,20),(40,20),(25,25),(19,35)],satin)
            p.poly([(23,34),(37,28),(110,28),(104,21),(43,21),(29,25)],p.rgb(0x4C1028,0.51))
            p.line([(9,54),(19,53),(31,42),(44,36),(96,36),(110,41),(118,48),(125,48)],ink,5)
            p.line([(9,54),(19,53),(31,42),(44,36),(96,36),(110,41),(118,48),(125,48)],trim,2.9)
            p.line([(30,25),(41,21),(103,21),(113,25),(119,33)],gold,2.2)
            p.dot(12,53,5,gold); p.dot(12,53,2.8,ink)
            p.dot(123,48,4.5,gold); p.dot(123,48,2.1,satin)
            for x:CGFloat in [43,55,82,94] { p.dot(x,29,1.6,gold) }
            p.star(69,29,6.7,trim)
            p.line([(111,53),(117,45),(133,41)],p.rgb(0x9A5733),1.8)
            p.dot(133,41,1.7,gold)
        }
    }

    static func deer(_ index:Int,phase:Int)->CGImage {
        Ink.bitmap(100,86) { p in
            let f = CGFloat(phase)*CGFloat.pi/4
            let coat:UInt32 = [0xAD6443,0xC88853,0x905036][index%3]
            let dark = p.rgb(0x482237), cream = p.rgb(0xFFE7BA)
            let body = p.rgb(coat), belly = p.rgb(0xF6BD84)
            // Bent hind and front legs counter-rotate through eight phases.
            func leg(_ hip:CGFloat,_ front:Bool,_ far:Bool) {
                let a = f + (far ? 0.82 : 0) + (front ? 0 : .pi)
                let sign:CGFloat = front ? 1 : -1
                let reach = sin(a)
                let knee = (hip+sign*(5+8*reach),27+cos(a)*3)
                let hoof = (knee.0+sign*(3+9*reach),knee.1-(10+6*cos(a+0.8)))
                let line:[Ink.Point] = [(hip,39),knee,hoof]
                p.line(line,dark,5.1)
                p.line(line,far ? p.rgb(0x7E4231) : body,3.7)
                p.line([hoof,(hoof.0+sign*3.5,hoof.1+0.5)],dark,4.3)
            }
            leg(29,false,true)
            leg(54,true,true)
            p.ellipse(42,40,22,11,dark)
            p.ellipse(42,41,21,10,body)
            p.ellipse(43,36,16,4,belly)
            p.ellipse(30,40,10,10.5,body)
            p.line([(24,45),(15,51),(12,50)],cream,5)
            leg(29,false,false)
            leg(54,true,false)
            p.line([(54,42),(65,57)],dark,15)
            p.line([(54,42),(65,57)],body,13)
            p.line([(60,40),(69,55)],belly,4.1)
            p.line([(56,51),(66,45)],p.rgb(0xB4163A),4)
            p.dot(66,44,3.6,p.rgb(0xFFB44B)); p.dot(67,45,1.4,cream)
            p.line([(32,50),(35,33)],p.rgb(0x583443),3)
            p.line([(33,50),(36,33)],p.rgb(0xF2A442),1)
            for b:CGFloat in [0,5] {
                p.line([(65+b,60),(58+b,69),(56+b,80)],dark,3.6)
                p.line([(65+b,60),(58+b,69),(56+b,80)],p.rgb(0xE9B470),2.2)
                p.line([(58+b,70),(51+b,72),(47+b,77)],p.rgb(0xE9B470),2.1)
                p.line([(58+b,73),(62+b,78)],p.rgb(0xE9B470),2.1)
            }
            p.ellipse(69,59,11,8.6,dark)
            p.ellipse(70,59,10,7.7,body)
            p.poly([(61,59),(50,64),(56,65),(64,63)],belly)
            p.ellipse(77,56,9,4.6,cream)
            p.ellipse(84,58,3.6,3,dark)
            p.dot(72,61,2.3,dark); p.dot(72.8,62,0.75,cream)
            p.line([(25,42),(34,41),(56,47)],p.rgb(0xDC9856),1.6)
            p.dot(34,41,1.8,p.rgb(0xFFE6A8))
        }
    }

    static func star(_ light:NSColor) -> CGImage {
        Ink.bitmap(28,28) { p in
            p.glow(14,14,13,light.withAlphaComponent(0.58).cgColor)
            p.star(14,14,8.8,light.cgColor)
            p.star(14,14,4.4,p.rgb(0xFFFFE5))
        }
    }
}
