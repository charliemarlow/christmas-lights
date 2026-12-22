import AppKit

// A repair belongs to a platform, not the train that caused it.
final class StationRepair {
    private let damage=CALayer()
    private var crew=[(elf:CALayer,hammer:CALayer)]()
    private var age=0.0
    private let duration:Double
    func remove() { damage.removeFromSuperlayer() }

    init(cleanup:Bool=false) {
        duration=cleanup ? 9:45
        damage.name=cleanup ? "Window cleanup":"Station repairs"
        damage.bounds=CGRect(x:0,y:0,width:132,height:124)
        damage.position=CGPoint(x:66,y:62)
        damage.contents=Ink.bitmap(132,124,scale:3) { p in
            if cleanup {
                for x:CGFloat in [39,93] {
                    for i in 0...6 { p.dot(x+CGFloat(i*7%17)-8,44+CGFloat(i%3)*4,6,p.rgb(0xF2FAFF)) }
                }
                return
            }
            let coal=p.rgb(0x251B24),wood=p.rgb(0xCD8343)
            p.glow(60,77,46,p.rgb(0x21141B,0.96))
            p.line([(61,112),(66,100),(59,94),(71,83),(64,75),(77,63)],coal,3)
            for x:CGFloat in [39,93] {
                p.rect(x-10,39,20,20,coal,2)
                for sign:CGFloat in [-1,1] {
                    p.line([(x-12,49-8*sign),(x+12,49+8*sign)],wood,5)
                    for i:CGFloat in [-1,1] { p.dot(x+i*9,49+i*6*sign,1,coal) }
                }
            }
            p.rect(39,57,54,11,coal,2)
            for x:CGFloat in [41,53,65,77] {
                p.poly([(x,58),(x+6,58),(x+13,67),(x+7,67)],p.rgb(0xFFC542))
            }
        }
        let elf=FestiveCargo.elf.art()
        let hammer=Ink.bitmap(16,22,scale:3) { p in
            p.rect(6,0,4,19,p.rgb(0xA35927),1)
            p.rect(0,14,16,8,p.rgb(0x182D40),1)
            p.rect(1,16,14,5,p.rgb(0xC7D9E2),1)
        }
        let broom=Ink.bitmap(16,24,scale:3) { p in
            p.line([(8,1),(8,23)],p.rgb(0xA35927),2.5)
            p.poly([(1,1),(15,1),(12,8),(4,8)],p.rgb(0xE1B64D))
            for x:CGFloat in [3,6,9,12] { p.line([(x,1),(x+1,7)],p.rgb(0x8B5D2C),1) }
        }
        for _ in 0..<(cleanup ? 1:2) {
            let worker=CALayer(),tool=CALayer()
            worker.name=cleanup ? "Annoyed broom elf":"Repair elf"
            worker.bounds=CGRect(x:0,y:0,width:26,height:33)
            worker.contents=elf
            worker.isHidden=true
            tool.bounds=CGRect(x:0,y:0,width:12,height:17)
            tool.contents=cleanup ? broom:hammer
            tool.anchorPoint=CGPoint(x:0.5,y:0)
            tool.position=CGPoint(x:24,y:11)
            worker.addSublayer(tool)
            damage.addSublayer(worker)
            crew.append((worker,tool))
        }
    }

    func attach(to depot:CALayer) {
        damage.setAffineTransform(CGAffineTransform(scaleX:depot.bounds.width/132,y:depot.bounds.height/124))
        damage.position=CGPoint(x:depot.bounds.midX,y:depot.bounds.midY)
        depot.addSublayer(damage)
    }

    func step(_ dt:Double)->Bool {
        age+=dt
        if age>=duration {
            damage.removeFromSuperlayer()
            return true
        }
        for (i,member) in crew.enumerated() {
            let approach=min(1,(age-(duration==9 ? 1:6)-Double(i)*0.6)/1.5,(duration-age)/1.5)
            member.elf.isHidden=approach<=0
            guard approach>0 else { continue }
            let side:Double=i==0 ? -1:1
            let swing=sin(10*age+Double(i)*2)
            member.elf.position=CGPoint(x:66+side*41*approach,y:49+abs(swing)*2)
            member.elf.setAffineTransform(CGAffineTransform(scaleX:-side*approach,y:approach))
            member.hammer.setAffineTransform(CGAffineTransform(rotationAngle:-0.48+0.9*swing))
        }
        return false
    }
}
