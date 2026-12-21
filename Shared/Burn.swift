import AppKit

final class Burn {
    static let duration=2.4
    private let flames=[CALayer(),CALayer(),CALayer()]

    init(on item:CALayer) {
        for (i,flame) in flames.enumerated() {
            let size=item.bounds
            flame.name="Burning"
            flame.contents=Self.fire
            flame.anchorPoint=CGPoint(x:0.5,y:0)
            flame.bounds=CGRect(x:0,y:0,width:size.width*0.78,height:size.height*(i==1 ? 1.32:0.88))
            flame.position=CGPoint(x:size.width*(0.23+0.27*Double(i)),y:0)
            item.addSublayer(flame)
        }
        update(0)
    }

    func update(_ fraction:Double) {
        let height=min(1,0.42+fraction*3,(1-fraction)*3)
        for (i,flame) in flames.enumerated() {
            let phase=fraction*54+Double(i)*2.1
            flame.setAffineTransform(CGAffineTransform(rotationAngle:0.16*sin(phase))
                .scaledBy(x:1+0.12*cos(phase),y:height*(1+0.24*sin(phase*1.4))))
        }
    }

    func remove() {
        for flame in flames { flame.removeFromSuperlayer() }
    }

    static let fire=Ink.bitmap(27,35) { p in
        p.glow(14,14,14,p.rgb(0xFF6500))
        p.poly([(2,16),(1,28),(9,20),(13,35),(18,18),(26,26),(23,7),(14,1),(5,6)],p.rgb(0xFF470A))
        p.poly([(7,9),(10,21),(13,13),(18,24),(20,9),(14,3)],p.rgb(0xFFDB38))
    }
}
