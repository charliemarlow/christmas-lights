import AppKit

enum FestiveCargo:CaseIterable {
    case candy, gingerbread, elf, deer, gifts, fir, snowman, ornament, santa

    static func manifest(trip:Int,seed:Int)->[Self] {
        var rng=WinterRandom(seed &+ trip)
        var stock=allCases.filter { $0 != .santa }
        if rng.next()<0.14 { stock.append(.santa) }
        for i in stock.indices.reversed() where i>0 {
            stock.swapAt(i,Int(rng.next()*Double(i+1)))
        }
        return stock
    }

    private static let sprites=Dictionary(uniqueKeysWithValues:allCases.map { ($0,$0.draw()) })
    func art()->CGImage { Self.sprites[self]! }

    private static let browned=Dictionary(uniqueKeysWithValues:[Self.gingerbread,.fir,.gifts].map { kind in
        (kind,(1...4).map { level in
            Ink.bitmap(36,46,scale:3) { p in
                p.c.draw(kind.art(),in:CGRect(x:0,y:0,width:36,height:46))
                p.c.setBlendMode(.sourceAtop)
                p.rect(0,0,36,46,p.rgb(level==4 ? 0x100D11:0x321509,Double(level)*0.24))
            }
        })
    })
    func toasted(_ level:Int)->CGImage {
        guard level>0,let stages=Self.browned[self] else { return art() }
        return stages[min(level,4)-1]
    }

    private func draw()->CGImage {
        Ink.bitmap(36,46,scale:3) { p in
            let red=p.rgb(0xE02842),gold=p.rgb(0xFFCB4A),white=p.rgb(0xFFFFEF)
            let green=p.rgb(0x087958),ink=p.rgb(0x261F38),brown=p.rgb(0xA84C20)
            switch self {
            case .candy:
                let hook=(0...20).map { i -> Ink.Point in
                    let a=Double(i)*Double.pi/20
                    return (20+8*cos(a),32+8*sin(a))
                }
                p.line([(7,1)]+hook.reversed()+[(28,29)],white,8)
                for y in stride(from:4.0,to:32.0,by:8) {
                    let x=7+5*y/32
                    p.line([(x-2,y+2),(x+2,y-1)],red,3.6)
                }
                for i in [2,8,14] { p.line([hook[i],hook[i+2]],red,6) }
                p.poly([(12,18),(25,23),(24,13),(12,18),(1,21),(1,11)],green)
                p.dot(12,18,3,gold)
            case .gingerbread:
                let cookie=p.rgb(0xCE7833)
                for (color,width) in [(brown,11.0),(cookie,8.5)] {
                    p.line([(9,6),(18,18),(27,6)],color,width)
                    p.line([(6,23),(18,18),(30,23)],color,width)
                    p.dot(18,32,width,color)
                }
                p.line([(11,11),(16,12),(19,10),(24,12)],white,1.5)
                p.line([(14,31),(18,29),(22,31)],white,1.6)
                p.dot(15,35,1.5,ink);p.dot(21,35,1.5,ink)
                p.dot(18,21,2,red);p.dot(18,15,2,green)
            case .elf,.santa:
                let coat=self == .elf ? green:red
                p.rect(8,0,20,22,coat,6);p.rect(8,7,20,4,ink);p.rect(16,7,5,4,gold)
                p.line([(3,9),(10,17),(28,13)],coat,5)
                p.poly([(4,28),(18,21),(32,28),(26,20),(9,20)],p.rgb(0xF2A370))
                p.dot(18,24,10,p.rgb(0xFFC78C))
                if self == .santa { p.ellipse(18,17,10,8,white) }
                p.dot(14,25,1.4,ink);p.dot(22,25,1.4,ink)
                p.line([(16,21),(18,20),(21,21)],brown,1.4)
                p.poly([(7,30),(15,42),(30,38),(22,36),(28,30)],coat)
                p.rect(6,29,24,4,white,2);p.dot(30,38,3,gold)
            case .deer:
                for side:CGFloat in [-1,1] {
                    let x=18+side*7
                    p.line([(x,26),(x+side*6,35),(x+side*6,43)],brown,2.7)
                    p.line([(x+side*6,35),(x,39)],brown,2.7)
                    p.ellipse(x+side*5,27,5,3,brown)
                }
                p.ellipse(16,9,10,12,brown)
                p.ellipse(18,21,11,12,p.rgb(0xC57C44))
                p.rect(7,8,20,4,green,2);p.dot(18,9,2,gold)
                p.dot(14,23,1.5,ink);p.dot(23,23,1.5,ink)
                p.ellipse(20,17,8,5,p.rgb(0xF9CA8B))
                p.glow(22,18,11,p.rgb(0xFF2724));p.dot(22,18,3.6,red);p.dot(23,19,1,white)
            case .gifts:
                for (i,y) in [0.0,16.0].enumerated() {
                    let x=4+Double(i)*4
                    p.rect(x,y,36-2*x,16,i==0 ? green:red,2)
                    p.rect(16,y,4,16,gold);p.rect(x,y+10,36-2*x,3,gold)
                }
                p.line([(18,32),(10,38),(12,41),(18,32),(26,40),(26,36),(18,32)],gold,2.8)
            case .fir:
                for i in 0...2 {
                    let y=4+Double(i)*9,r=17-Double(i)*3.5
                    p.poly([(18-r,y),(18,y+19),(18+r,y)],green)
                    p.line([(18-r,y),(18,y+4),(18+r,y)],white,2)
                    p.dot(17+sin(Double(i)*4)*6,y+7,2,red)
                }
                p.star(18,40,5,gold)
            case .snowman:
                p.dot(18,10,12,white);p.dot(18,27,9,white)
                p.rect(8,17,21,4,red,2);p.rect(9,32,20,3,ink);p.rect(12,33,14,9,ink,2)
                p.dot(15,28,1.4,ink);p.dot(21,28,1.4,ink)
                p.poly([(18,27),(30,24),(18,24)],p.rgb(0xFB8024))
                p.dot(18,13,1.6,ink);p.dot(18,7,1.6,ink)
            case .ornament:
                p.rect(13,31,10,7,gold,1);p.dot(18,18,16,p.rgb(0x991637))
                p.glow(14,23,17,red);p.star(18,18,11,gold);p.dot(11,26,3,white)
            }
        }
    }
}
