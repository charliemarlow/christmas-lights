import AppKit

enum KeepsakePrint {
    static func photo(_ look:Look)throws->CGImage {
        let scene=Recording(look:look,width:396,height:228)
        scene.advance(6.25)
        return try Studio.still(scene.stage,scale:2)
    }
    static func compare(_ before:Look,_ after:Look,label:String)throws->Data {
        try mount(photo(before),photo(after),left:"Workshop",right:label+" controls")
    }
    static func mount(_ before:CGImage,_ after:CGImage,left:String,right:String)throws->Data {
        try Studio.bitmap(width:604,height:266,scale:2) { c in
            let cream=FamilyAlbum.parchment
            let green=FamilyAlbum.evergreen
            c.setFillColor(green.cgColor)
            c.fill(CGRect(x:0,y:0,width:604,height:266))
            // Dark tartan cloth behind a pair of small album prints.
            for axis in 0..<2 {
                c.saveGState()
                if axis>0 { c.rotate(by:.pi/2);c.translateBy(x:0,y:-604) }
                for i in -1...11 {
                    let x=CGFloat(i)*61
                    c.setFillColor(Ink.rgb(0x021B25,0.35))
                    c.fill(CGRect(x:x,y:0,width:21,height:604))
                    c.setFillColor(Ink.rgb(0xCCA56D,0.27))
                    c.fill(CGRect(x:x+35,y:0,width:0.7,height:604))
                    c.setFillColor(Ink.rgb(0xB6403A,0.32))
                    for dx:CGFloat in [6,10] { c.fill(CGRect(x:x+dx,y:0,width:1.2,height:604)) }
                }
                c.restoreGState()
            }
            FamilyAlbum.sprig(c,52,240,1)
            FamilyAlbum.sprig(c,552,240,-1)
            FamilyAlbum.text("THE KEEPSAKE BOX",.monospacedSystemFont(ofSize:13,weight:.semibold),cream,
                             at:CGPoint(x:302,y:240),w:290,tracking:2.5)
            for index in 0...1 {
                let first=index==0
                c.saveGState()
                c.translateBy(x:first ? 158:446,y:117)
                c.rotate(by:first ? 0.032 : -0.029)
                c.setShadow(offset:CGSize(width:1,height:-3),blur:5,color:Ink.rgb(0x000000,0.36))
                c.setFillColor(cream.cgColor)
                c.fill(CGRect(x:-135,y:-94,width:270,height:188))
                c.setShadow(offset:.zero,blur:0,color:nil)
                c.interpolationQuality = .high
                c.draw(first ? before:after,in:CGRect(x:-128,y:-60,width:256,height:147))
                FamilyAlbum.text(first ? left:right,NSFont(name:"Georgia-Italic",size:14) ?? .systemFont(ofSize:14),
                                 green,at:CGPoint(x:0,y:-76),w:245)
                c.restoreGState()
            }
        }
    }
}
