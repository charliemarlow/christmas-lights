import AppKit
import QuartzCore

// Cursor and desktop badge share the same illustrated tool and working tip.
// Never hide the system pointer globally or intercept other applications' clicks.
enum ToolIllustration {
    static func image(_ tool:SnowTool) -> CGImage {
        Ink.bitmap(48,48) { p in
            let navy = p.rgb(0x12324C), snow = p.rgb(0xF3FAFF), ice = p.rgb(0x73C8E5)
            let berry = p.rgb(0xEF4946), wood = p.rgb(0xD78A43), gold = p.rgb(0xFFCB4E)
            let ink = p.rgb(0x1D364A)
            func handle(_ base:Ink.Point) {
                p.line([base,(38,39)],navy,6.2)
                p.line([base,(38,39)],wood,3.5)
                p.line([(base.0+1,base.1+2),(36,38)],gold,1.0)
            }
            func fork() {
                let loop:[Ink.Point] = [(33,34),(34,43),(43,34),(34,33)]
                p.line(loop,ink,5.6)
                p.line(loop,berry,3.3)
            }
            p.c.setShadow(offset:CGSize(width:0,height:-1.1),blur:2.2,color:p.rgb(0x031322,0.48))
            switch tool {
            case .off: break
            case .shovel:
                handle((14,14))
                fork()
                p.poly([(4,6),(5,19),(12,26),(26,12),(20,5)],navy)
                p.poly([(6,7),(7,18),(12,23),(23,12),(19,7)],ice)
                p.poly([(6,7),(14,9),(20,15),(23,12),(19,7)],p.rgb(0x42779D))
                p.line([(7,8),(18,18)],snow,1.8)
                p.line([(5,6),(6,18)],snow,1.8)
                p.line([(10,23),(23,10)],berry,2.4)
            case .broom:
                handle((15,17))
                p.rect(34,35,7,7,berry,3.5)
                p.poly([(3,7),(11,22),(19,24),(25,17),(22,10),(10,3)],navy)
                p.poly([(5,8),(13,21),(18,22),(23,17),(20,11),(10,5)],gold)
                for n in 0..<4 {
                    let offset = Double(n)*2.5
                    p.line([(7+offset,9-offset*0.35),(15+offset*0.65,20-offset*0.5)],wood,1.2)
                }
                p.line([(12,21),(23,11)],berry,3.3)
                p.line([(16,23),(24,15)],ice,2.0)
            case .blower,.snowmaker:
                let paint = tool == .snowmaker ? ice : berry
                p.line([(9,11),(29,26)],navy,10)
                p.line([(9,11),(29,26)],ice,4)
                p.line([(5,15),(12,6)],navy,4)
                p.line([(22,31),(23,40),(34,40),(38,34)],navy,5)
                p.line([(22,31),(23,40),(34,40),(38,34)],snow,2)
                p.dot(31,27,12,navy); p.dot(31,27,10,paint)
                p.dot(31,27,6,ink); p.dot(31,27,4,gold)
                if tool == .snowmaker {
                    p.star(30,27,5,snow); p.star(4,6,3.5,snow); p.star(4,19,2,snow)
                    p.dot(16,4,1.8,snow)
                } else {
                    p.line([(2,11),(5,9)],snow,1.6)
                    p.line([(4,4),(9,2)],snow,1.6)
                }
            case .flamethrower:
                p.line([(9,9),(29,20),(39,21)],navy,9)
                p.line([(9,9),(29,20)],gold,4)
                p.line([(31,20),(35,11)],navy,6)
                p.rect(22,21,18,22,navy,6)
                p.rect(24,23,14,18,berry,4)
                p.rect(24,29,14,5,gold)
                p.line([(5,15),(12,4)],navy,5)
                p.glow(5,6,9,berry)
                p.dot(5,6,3,gold)
            case .melt:
                p.glow(10,11,14,p.rgb(0xFF6622,0.95))
                p.line([(31,31),(40,40)],navy,8)
                p.line([(31,31),(40,40)],gold,4.5)
                p.poly([(6,23),(26,34),(35,25),(25,6)],navy)
                p.poly([(9,23),(26,31),(32,25),(25,9)],berry)
                p.line([(8,23),(25,7)],navy,5)
                p.line([(9,22),(25,7)],gold,2.6)
                p.line([(12,16),(6,11)],gold,2.3)
                p.line([(17,12),(12,6)],gold,2.3)
                p.star(6,6,4,snow)
            case .plow:
                handle((16,16)); fork()
                p.poly([(3,14),(13,25),(29,14),(17,3),(6,5)],navy)
                p.poly([(5,14),(13,22),(26,14),(17,6),(6,7)],berry)
                p.line([(8,16),(17,9),(21,13)],gold,2.6)
                p.line([(5,14),(6,6),(17,5)],snow,2.7)
            }
        }
    }
}

final class ToolIndicator {
    let layer = CALayer()
    private var cache = [SnowTool:CGImage]()
    var art: CGImage? { cache[active] }
    private var cursors = [SnowTool:NSCursor]()
    private var currentScale:CGFloat = 0
    private(set) var active = SnowTool.off
    private(set) var cursor: NSCursor?
    init() {
        layer.isHidden = true
        layer.anchorPoint = CGPoint(x:6.0/48,y:6.0/48)
        layer.zPosition = 100
    }
    func paint(tool:SnowTool, point:CGPoint?, scale:CGFloat, desktop:Bool) {
        CATransaction.begin(); CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        guard let point, tool != .off else {
            layer.isHidden = true
            active = .off
            cursor = nil
            return
        }
        if cache[tool] == nil { cache[tool] = ToolIllustration.image(tool) }
        let image = cache[tool]!
        let width = 39*scale
        layer.contents = image
        layer.bounds = CGRect(x:0,y:0,width:width,height:width)
        layer.position = CGPoint(x:point.x+2,y:point.y+1)
        // The Workshop owns cursor rectangles. The passive desktop only draws
        // the badge at the hot spot, so other apps retain their native cursors.
        layer.isHidden = !desktop
        active = tool
        if desktop { return }
        if currentScale != scale { cursors.removeAll(); currentScale = scale }
        if cursors[tool] == nil {
            let picture = NSImage(cgImage:image,size:NSSize(width:width,height:width))
            cursors[tool] = NSCursor(image:picture,hotSpot:NSPoint(x:width/8,y:width*7/8))
        }
        cursor = cursors[tool]
    }
}
