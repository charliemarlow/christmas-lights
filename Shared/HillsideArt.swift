import AppKit
import QuartzCore

enum HillsideArt {
    static func spruce(seed:Int, color:NSColor, palette:[NSColor], lights:Bool, activeSnow:Bool=false) -> CGImage {
        Ink.bitmap(80,116) { pen in
            var random = WinterRandom(seed)
            let c = pen.c
            let snow = pen.rgb(0xEDF9FF)
            let rim = pen.rgb(0xBCDCEE)
            let green = color.cgColor
            let outline = pen.rgb(0x062D39)
            let shade = pen.rgb(0x051C32,0.34)
            pen.rect(37,0,6,68,pen.rgb(0x603C3A),1.4)
            pen.rect(37,0,1.7,26,pen.rgb(0xBC8163),1)
            let tip = random.range(-3,3)
            let broad = random.range(0.76,1.0)
            var knots = [(CGFloat,CGFloat)]()
            for tier in 0..<6 {
                let t = CGFloat(tier)
                let h = 12+t*13.6
                let w = (35-t*4.7)*broad
                let center = 40+tip*t/5
                let top = h+38-t*2.7
                let left = center-w, right = center+w
                let lip = random.range(-1.3,1.5)
                let branch: [Ink.Point] = [(center,top),(center-w*0.63,h+13),(left+4,h+9),
                    (left,h+4+lip),(left+w*0.32,h+5),(left+w*0.24,h+1),
                    (center-w*0.30,h+3.5),(center-w*0.21,h-1),(center,h+2.5),
                    (center+w*0.26,h-1.4),(center+w*0.33,h+2.6),(right-w*0.21,h),
                    (right-w*0.28,h+5),(right,h+3-lip),(right-5,h+10)]
                pen.withTransform(y:-1.3) { pen.poly(branch,outline) }
                pen.poly(branch,green)
                pen.poly([(center,top),(right-4,h+10),(right,h+3-lip),(center+w*0.32,h+5),(center+w*0.24,h+2)],shade)
                // Sunlit, scalloped snow rests on each branch.
                c.saveGState()
                if activeSnow { c.setAlpha(0.34) }
                c.setFillColor(rim)
                c.move(to:CGPoint(x:center,y:top+2))
                c.addCurve(to:CGPoint(x:left+0.7,y:h+8+lip),control1:CGPoint(x:center-w*0.33,y:top-8),control2:CGPoint(x:left+6,y:h+14))
                c.addQuadCurve(to:CGPoint(x:center-w*0.39,y:h+9.3),control:CGPoint(x:left+2,y:h+3))
                c.addQuadCurve(to:CGPoint(x:center+w*0.23,y:h+10.3),control:CGPoint(x:center-w*0.18,y:h+3.5))
                c.addQuadCurve(to:CGPoint(x:right-0.6,y:h+7.5-lip),control:CGPoint(x:right-1,y:h+4.2))
                c.addQuadCurve(to:CGPoint(x:center,y:top+2),control:CGPoint(x:center+w*0.69,y:h+15))
                c.closePath(); c.fillPath()
                c.setFillColor(snow)
                c.move(to:CGPoint(x:center,y:top+2.5))
                c.addQuadCurve(to:CGPoint(x:left+1.4,y:h+9+lip),control:CGPoint(x:center-w*0.58,y:h+17))
                c.addQuadCurve(to:CGPoint(x:center-w*0.33,y:h+11.7),control:CGPoint(x:left+4,y:h+7.5))
                c.addQuadCurve(to:CGPoint(x:center+w*0.26,y:h+12),control:CGPoint(x:center,y:h+7))
                c.addLine(to:CGPoint(x:center+w*0.55,y:h+11.0))
                c.closePath(); c.fillPath()
                for _ in 0..<5 {
                    pen.dot(center+random.range(-0.68,0.68)*w,h+random.range(3.0,8.0),random.range(0.45,1.05),snow.copy(alpha:0.64)!)
                }
                c.restoreGState()
                if lights && tier < 5 {
                    for j in 0..<(5-tier/2) {
                        let position = CGFloat(j)/CGFloat(4-tier/2)
                        let x = center+(position-0.5)*w*1.42
                        let y = h+7.7-sin(.pi*position)*3.6 + random.range(-0.8,0.8)
                        knots.append((x,y))
                    }
                }
            }
            if lights {
                for (index,point) in knots.enumerated() {
                    let color = palette[(index+seed)%palette.count].cgColor
                    pen.glow(point.0,point.1,4.7,color.copy(alpha:0.65)!)
                    pen.dot(point.0,point.1,1.39,color)
                    pen.dot(point.0-0.22,point.1+0.30,0.57,pen.rgb(0xFFFDE2,0.94))
                }
                pen.glow(40+tip,105,10,pen.rgb(0xFFBB37,0.56))
                pen.star(40+tip,105,5.6,pen.rgb(0xFFDB73))
                pen.star(40+tip,105,3,pen.rgb(0xFFFBE1))
            }
        }
    }
    static func rider(sled:Bool, index:Int, pose:Int) -> CGImage {
        Ink.bitmap(58,44) { p in
            let navy = p.rgb(0x102E48), brown = p.rgb(0x8C4328)
            let cream = p.rgb(0xFFF8E5), gold = p.rgb(0xFFD169)
            let coat = p.rgb([0xDB3E42,0xF9A543,0x259C9B,0x904EA4][index%4])
            let scarf = p.rgb([0xFFCA58,0xBC3043,0xE5445D,0x79D8E5][index%4])
            let stroke = CGFloat(pose%4)-1.5
            let lift = sin(CGFloat(pose) * .pi/2)
            let base:CGFloat = 5
            p.ellipse(28,4.3,16,1.7,p.rgb(0x406989,0.26))
            p.line([(12,base-1),(39,base-1),(44,base+0.6),(45,base+2.6)],navy,1.9)
            p.line([(13,base+0.4),(39,base+0.4),(43,base+1.4)],sled ? gold : coat,1.2)
            if sled {
                p.line([(21,5),(19,11),(34,11),(37,5)],brown,2.2)
                p.rect(14,10,23,3.1,brown,1.3)
                p.rect(14,12,23,1.0,gold)
                p.line([(26,14),(32,18),(39,13)],navy,4.3)
                p.line([(37,12),(42,13.4)],brown,3)
                p.line([(29,19),(43,8)],brown,0.82)
            } else {
                p.line([(26,18),(33+stroke,13),(25,7)],navy,4.3)
                p.line([(23,6),(30,6)],brown,2.5)
                p.line([(36+stroke,19),(7,2)],navy,1.25)
                p.line([(10,1),(13,5)],gold,1.8)
                p.line([(26,15),(30+stroke,10),(29+stroke,6)],p.rgb(0x395779),2.6)
            }
            let x:CGFloat = sled ? 23 : 28
            let y:CGFloat = sled ? 15 : 17+0.5*lift
            let headX = x+(sled ? -0.5 : 4)
            p.line([(x,y),(headX,y+8)],navy,9.8)
            p.line([(x,y),(headX,y+8)],coat,8.6)
            p.line([(x-2.1,y+0.7),(headX-2,y+6)],p.rgb(0xFFFFFF,0.30),1.2)
            p.line([(headX-1,y+7),(x+4,y+3),(x+9+stroke,y+4)],coat,3.8)
            p.dot(x+9+stroke,y+4,2.3,navy)
            p.line([(headX,y+9),(headX-8,y+9+lift),(headX-16,y+6+2*lift),(headX-21,y+9+lift)],scarf,3.4)
            p.line([(headX-8,y+9),(headX-12,y+8.2)],cream,0.75)
            p.dot(headX,y+13,5.3,navy)
            p.ellipse(headX+1,y+13,4.35,4.1,p.rgb(0xFFCAA1))
            p.ellipse(headX+3.2,y+13.6,3.4,2.1,navy)
            p.ellipse(headX+3.3,y+14,2.3,1.2,p.rgb(0x83E1EE))
            p.rect(headX-5,y+15,10,3.4,coat,1.2)
            p.ellipse(headX-0.4,y+18,4.2,3.2,coat)
            p.line([(headX-5,y+15),(headX+5,y+15.6)],cream,1.8)
            p.dot(headX-2.1,y+21,2.05,cream)
            p.line([(headX-4,y+9.6),(headX+3,y+9.1)],scarf,2.6)
        }
    }
}
