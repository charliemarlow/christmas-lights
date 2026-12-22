import AppKit

final class PlatformStory {
    private let bubble=CALayer()
    private let first:CALayer
    private let second:CALayer?
    private var replied=false

    init?(seed:Int,dwell:Double,boarding:CALayer?,arriving:CALayer?,forced:Bool=false) {
        var rng=WinterRandom(seed+829)
        guard forced || (dwell>=3.5 && rng.next()<0.22),let speaker=arriving ?? boarding else { return nil }
        let line:String
        first=speaker
        if arriving != nil,let boarding,rng.next()<0.55 {
            second=boarding
            line="Will you marry me? 💍"
        } else {
            second=nil
            let lines=arriving == nil ? [
                "One week with my mother-in-law. Send help.",
                "Next stop, Christmas!",
                "I left the oven on.",
                "Nobody tell Mum I'm coming!",
                "The presents! I left them in the taxi!",
                "Finally! A seat and a mince pie."
            ] : [
                "Grandad! Over here!",
                "Is it Christmas yet?!",
                "I survived my mother-in-law's sprouts.",
                "I can smell the cookies!",
                "Wait. This isn't York.",
                "Best present ever. I'm home!"
            ]
            line=lines[Int(rng.next()*Double(lines.count))]
        }
        bubble.name="Platform story"
        bubble.zPosition=11
        show(line)
    }

    private func show(_ words:String) {
        let text=NSAttributedString(string:words,attributes:[
            .font:NSFont.systemFont(ofSize:12,weight:.semibold),.foregroundColor:NSColor(calibratedWhite:0.12,alpha:1)
        ])
        let w=Int(ceil(text.size().width))+20
        bubble.bounds=CGRect(x:0,y:0,width:w,height:32)
        bubble.anchorPoint=CGPoint(x:0.5,y:0)
        bubble.contents=Ink.bitmap(w,32) { p in
            let x=CGFloat(w)/2
            p.rect(0,6,CGFloat(w),26,p.rgb(0x24304B),10)
            p.poly([(x-7,8),(x,0),(x+7,8)],p.rgb(0x24304B))
            p.rect(1.5,7.5,CGFloat(w)-3,23,p.rgb(0xFFFFF5),9)
            p.poly([(x-6,10),(x,2),(x+6,10)],p.rgb(0xFFFFF5))
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current=NSGraphicsContext(cgContext:p.c,flipped:false)
            text.draw(at:CGPoint(x:10,y:12))
            NSGraphicsContext.restoreGraphicsState()
        }
    }

    func update(_ fraction:Double,scale:Double) {
        if fraction>=0.5,second != nil,!replied {
            replied=true
            show("YES! ❤️")
        }
        let speaker=replied ? second ?? first:first
        bubble.isHidden=fraction<0.2 || fraction>0.8 || speaker.isHidden
        guard !bubble.isHidden else { return }
        if bubble.superlayer !== speaker.superlayer { speaker.superlayer?.addSublayer(bubble) }
        bubble.position=CGPoint(x:speaker.position.x,y:speaker.position.y+34*scale)
        bubble.opacity=Float(min(1,(fraction-0.2)*18,(0.8-fraction)*18))
    }

    func remove() { bubble.removeFromSuperlayer() }
}
