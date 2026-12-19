import AppKit
import QuartzCore

enum NightSkyArt {
    static func moon(_ phase:Double,tint:CGColor)->CGImage {
        Ink.bitmap(240,240,scale:2) { ink in
            let c=ink.c
            let glow=tint.copy(alpha:0.22+0.2*sin(Double.pi*phase))!
            ink.glow(120,120,120,glow)
            ink.glow(120,120,58,tint.copy(alpha:0.42)!)
            ink.dot(120,120,35.5,Ink.rgb(0x1D3158,0.87))
            ink.withTransform(x:120,y:120,angle:-0.24) {
                let r=35.5
                let side:Double=phase<=0.5 ? 1:-1
                let terminator=cos(Double.pi*2*phase)
                let rim=CGMutablePath()
                for i in 0...96 {
                    let a=Double(i)*Double.pi/96-Double.pi/2
                    let p=CGPoint(x:side*r*cos(a),y:r*sin(a))
                    if i==0 { rim.move(to:p) } else { rim.addLine(to:p) }
                }
                for i in (0...96).reversed() {
                    let a=Double(i)*Double.pi/96-Double.pi/2
                    rim.addLine(to:CGPoint(x:side*r*cos(a)*terminator,y:r*sin(a)))
                }
                rim.closeSubpath()
                c.saveGState()
                c.addPath(rim)
                c.clip()
                ink.dot(0,0,r+1,tint)
                ink.glow(12,18,53,Ink.rgb(0xFFFFFF,0.7))
                let shadows:[(Double,Double,Double)]=[(-13,14,10),(16,15,7),(11,22,4),(20,-6,6),
                         (3,-23,4),(-13,-15,5),(-20,-9,3),(22,2,3),(-4,13,4),(-26,10,2.5)]
                for (x,y,d) in shadows {
                    ink.dot(x,y-d*0.15,d*1.02,Ink.rgb(0xFFFFFF,0.28))
                    ink.dot(x,y,d,Ink.rgb(0xAF7555,0.16))
                }
                c.restoreGState()
                c.setStrokeColor(tint.copy(alpha:0.39)!)
                c.setLineWidth(0.85)
                c.strokeEllipse(in:CGRect(x:-r,y:-r,width:r*2,height:r*2))
            }
        }
    }
    static func meteor(_ tint:CGColor)->CGImage {
        Ink.bitmap(180,36) { ink in
            let c=ink.c
            let colors=[tint.copy(alpha:0)!,tint.copy(alpha:0.55)!,Ink.rgb(0xFFFFF6)] as CFArray
            let gradient=CGGradient(colorsSpace:CGColorSpace(name:CGColorSpace.sRGB),colors:colors,locations:[0,0.76,1])!
            for (k,w) in [(0.13,5.0),(0.26,2.7),(0.95,1.0)] {
                c.saveGState()
                c.setAlpha(k)
                ink.path([(1,18),(161,18+w),(161,18-w)])
                c.closePath()
                c.clip()
                c.drawLinearGradient(gradient,start:CGPoint(x:0,y:18),end:CGPoint(x:161,y:18),options:[])
                c.restoreGState()
            }
            ink.glow(161,18,17,tint.copy(alpha:0.45)!)
            ink.glow(161,18,7,tint)
            ink.star(161,18,4,Ink.rgb(0xFFFFFD))
            var noise=WinterRandom(76)
            for _ in 0..<20 {
                let x=noise.range(51,153)
                let y=noise.range(-1,1)*(161-x)*0.062
                ink.dot(x,18+y,noise.range(0.24,0.86),tint.copy(alpha:noise.range(0.12,0.8))!)
            }
        }
    }
}
