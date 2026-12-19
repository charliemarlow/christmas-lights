import AppKit
import UniformTypeIdentifiers

struct AlbumEntry: Codable {
    let version: String
    let date: String
    let title: String
    let note: String
    let caption: String
    let pack: String?
    var imageURL: URL? { HolidayResources.bundle.resourceURL?.appendingPathComponent("Album/\(version).png") }
    var image: NSImage? { imageURL.flatMap { NSImage(contentsOf:$0) } }
    var json: Object {
        var result: Object = ["version":version,"date":date,"title":title,"note":note,"caption":caption]
        if let pack { result["pack"] = pack }
        return result
    }
}

enum Album {
    static let entries: [AlbumEntry] = {
        guard let url = HolidayResources.bundle.resourceURL?.appendingPathComponent("Album/Entries.json"),
              let data = try? Data(contentsOf:url),
              let cards = try? JSONDecoder().decode([AlbumEntry].self,from:data), !cards.isEmpty else { return [] }
        return cards
    }()
    static func render(version: String, to url: URL) throws {
        Studio.start()
        guard let index = entries.firstIndex(where:{ $0.version == version }) else {
            throw LightError("no_card","Find a version with lights album list.")
        }
        let card = Letterpress(index:index)
        guard card.photo != nil else { throw LightError("no_picture","The release picture is missing.") }
        let bytes = try Studio.bitmap(width:680,height:504,scale:2) { _ in card.draw(card.bounds) }
        try Studio.write(bytes,to:url)
    }
}

final class Letterpress: NSView {
    var index: Int {
        didSet { photo = Album.entries[index].image; needsDisplay = true; setAccessibilityLabel(alt) }
    }
    private(set) var photo: NSImage?
    var alt: String { let e = Album.entries[index]; return "\(e.date). \(e.title). \(e.note) \(e.caption)" }
    init(index: Int) {
        self.index = index
        photo = Album.entries[index].image
        super.init(frame:NSRect(x:0,y:0,width:680,height:504))
        setAccessibilityElement(true)
        setAccessibilityRole(.image)
        setAccessibilityLabel(alt)
    }
    required init?(coder:NSCoder) { fatalError("not used") }
    override func draw(_ dirtyRect:NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext else { return }
        let entry = Album.entries[index]
        c.saveGState()
        defer { c.restoreGState() }
        c.scaleBy(x:bounds.width/680,y:bounds.height/504)
        let cream = NSColor.holiday("#FCF5E6")!, red = NSColor.holiday("#9F3432")!, gold = NSColor.holiday("#BB9258")!
        let spruce = NSColor.holiday("#123E35")!, ink = NSColor.holiday("#3B5047")!
        cream.setFill()
        NSRect(x:0,y:0,width:680,height:504).fill()
        for (inset,color,line): (CGFloat,NSColor,CGFloat) in [(7,spruce,1.6),(11,gold,0.6),(14,red,0.5)] {
            color.setStroke()
            let frame = NSBezierPath(roundedRect:NSRect(x:inset,y:inset,width:680-2*inset,height:504-2*inset),xRadius:7,yRadius:7)
            frame.lineWidth = line
            frame.stroke()
        }
        func label(_ s:String, _ font:NSFont, _ color:NSColor, _ rect:NSRect, _ alignment:NSTextAlignment = .left, _ spacing:CGFloat = 0) {
            let style = NSMutableParagraphStyle()
            style.alignment = alignment
            style.lineBreakMode = .byWordWrapping
            style.lineSpacing = 2
            (s as NSString).draw(with:rect,options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:[
                .font:font,.foregroundColor:color,.paragraphStyle:style,.kern:spacing])
        }
        let small = NSFont.monospacedSystemFont(ofSize:11,weight:.medium)
        label("CHRISTMAS LIGHTS   /   \(entry.version)",small,red,NSRect(x:34,y:458,width:292,height:17),.left,1.4)
        label(entry.date.uppercased(),small,red,NSRect(x:352,y:458,width:294,height:17),.right,1.4)
        for x in [318,340,362] {
            let r:CGFloat = x == 340 ? 8 : 3
            c.setFillColor(gold.cgColor)
            let center:CGFloat = 468
            for i in 0..<8 {
                let angle = Double(i) * .pi / 4, length = i%2 == 0 ? r : 0.28*r
                let point = CGPoint(x:Double(x)+cos(angle)*length,y:center+sin(angle)*length)
                if i == 0 { c.move(to:point) } else { c.addLine(to:point) }
            }
            c.closePath(); c.fillPath()
        }
        let mat = NSRect(x:32,y:169,width:616,height:278)
        c.saveGState()
        c.setShadow(offset:CGSize(width:0,height:-2),blur:5,color:spruce.withAlphaComponent(0.19).cgColor)
        NSColor.white.setFill(); mat.fill()
        c.restoreGState()
        let window = mat.insetBy(dx:6,dy:6)
        spruce.setFill(); window.fill()
        if let photo {
            c.saveGState()
            c.clip(to:window)
            let factor = min(window.width/photo.size.width,window.height/photo.size.height)
            let w = photo.size.width*factor, h = photo.size.height*factor
            photo.draw(in:NSRect(x:window.midX-w/2,y:window.midY-h/2,width:w,height:h))
            c.restoreGState()
        }
        label(entry.caption,NSFont(name:"Georgia-Italic",size:13) ?? .systemFont(ofSize:13),ink,NSRect(x:26,y:140,width:628,height:19),.center)
        label(entry.title,NSFont(name:"Baskerville-SemiBold",size:36) ?? .systemFont(ofSize:32,weight:.semibold),spruce,NSRect(x:26,y:87,width:628,height:48),.center)
        label(entry.note,.systemFont(ofSize:14),ink,NSRect(x:55,y:37,width:570,height:48),.center)
        label(String(format:"✳   %02d   ✳",index+1),small,red,NSRect(x:220,y:20,width:240,height:15),.center,1.6)
    }
}

final class AlbumWindow: NSWindowController, NSWindowDelegate {
    let card:Letterpress
    let board=IndexBoard(frame:FamilyAlbum.bounds)
    let turn=TurnOverlay(frame:FamilyAlbum.bounds)
    let previous=NSButton(title:"‹ Earlier",target:nil,action:nil)
    let next=NSButton(title:"Later ›",target:nil,action:nil)
    let preview=NSButton(title:"Try this scene",target:nil,action:nil)
    let counter=NSTextField(labelWithString:"")
    let grid=NSButton(title:"Index",target:nil,action:nil)
    let export=NSButton(title:"Save…",target:nil,action:nil)
    let done=NSButton(title:"Done",target:nil,action:nil)
    var tryScene:((String)->Void)?
    var indexing:Bool { !board.isHidden }
    init(index:Int) {
        let panel=AlbumPanel(contentRect:NSRect(x:0,y:0,width:680,height:562),styleMask:[.titled,.closable],backing:.buffered,defer:false)
        panel.title="Christmas album"
        panel.isReleasedWhenClosed=false
        panel.hidesOnDeactivate=false
        card=Letterpress(index:index)
        super.init(window:panel)
        panel.delegate=self
        panel.navigate = { [weak self] shift in self?.move(shift) }
        panel.closeIndex = { [weak self] in
            guard let self,self.indexing else { return false }
            self.showIndex()
            return true
        }
        let root=panel.contentView!
        for view:NSView in [card,board,turn] {
            view.setFrameOrigin(NSPoint(x:0,y:58))
            root.addSubview(view)
        }
        turn.isHidden=true
        board.isHidden=true
        board.didChoose={ [weak self] index in self?.showCard(index) }
        let buttons:[(NSButton,Selector,CGFloat,CGFloat)]=[
            (previous,#selector(back),8,95),(next,#selector(forward),154,93),
            (grid,#selector(showIndex),252,83),(export,#selector(save),334,92),
            (preview,#selector(tryLook),426,150),(done,#selector(dismiss),574,98)]
        for (button,selector,x,w) in buttons {
            button.bezelStyle = .rounded
            button.target=self
            button.action=selector
            button.frame=NSRect(x:x,y:14,width:w,height:31)
            root.addSubview(button)
        }
        done.keyEquivalent="\r"
        grid.keyEquivalent="i"
        grid.keyEquivalentModifierMask=[.command]
        export.keyEquivalent="s"
        export.keyEquivalentModifierMask=[.command]
        grid.toolTip="Choose a card by its photograph (⌘I)"
        export.toolTip="Save the card or index page to a new PNG (⌘S)"
        previous.toolTip="Previous card or page (←)"
        next.toolTip="Next card or page (→)"
        counter.frame=NSRect(x:101,y:20,width:54,height:18)
        counter.alignment = .center
        counter.font = .monospacedDigitSystemFont(ofSize:12,weight:.medium)
        root.addSubview(counter)
        update()
        panel.center()
    }
    required init?(coder:NSCoder) { fatalError("not used") }
    private func update() {
        let n=indexing ? board.page : card.index
        let total=indexing ? FamilyAlbum.pages : Album.entries.count
        previous.isEnabled=n>0
        next.isEnabled=n<total-1
        previous.title=indexing ? "‹ Prev":"‹ Earlier"
        next.title=indexing ? "Next ›":"Later ›"
        grid.title=indexing ? "Card":"Index"
        preview.isHidden=indexing || Album.entries[card.index].pack==nil
        counter.stringValue="\(n+1) / \(total)"
        counter.toolTip=indexing ? "Page \(n+1) of \(total)" : "Card \(n+1) of \(total)"
    }
    private func move(_ delta:Int) {
        if indexing { board.open(board.page+delta); update() }
        else { showCard(card.index+delta) }
    }
    func showCard(_ i:Int) {
        guard Album.entries.indices.contains(i) else { return }
        let previousIndex=card.index
        turn.stop()
        let animate = previousIndex != i && !indexing && window?.isVisible == true &&
                      !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        card.index=i
        card.isHidden=false
        board.isHidden=true
        update()
        if animate, let before=try? FamilyAlbum.card(previousIndex), let after=try? FamilyAlbum.card(i) {
            turn.animate(LeafTurn(first:before,last:after,backwards:i<previousIndex))
        }
    }
    @objc func showIndex() {
        turn.stop()
        if indexing { showCard(card.index); return }
        board.open((Album.entries.count-1-card.index)/FamilyAlbum.perPage)
        board.isHidden=false
        card.isHidden=true
        update()
    }
    @objc func back() { move(-1) }
    @objc func forward() { move(1) }
    @objc func tryLook() {
        guard !indexing,let id=Album.entries[card.index].pack else { return }
        tryScene?(id)
    }
    func write(to url:URL) throws {
        if indexing { try Studio.write(FamilyAlbum.indexPNG(page:board.page+1),to:url) }
        else { try Album.render(version:Album.entries[card.index].version,to:url) }
    }
    @objc func save() {
        guard let window else { return }
        turn.stop()
        let panel=NSSavePanel()
        panel.allowedContentTypes=[.png]
        let tag=indexing ? "Index \(board.page+1)" : "Card \(Album.entries[card.index].version)"
        panel.nameFieldStringValue="Christmas Lights \(tag).png"
        panel.message="Save the illustrated page to a new PNG file."
        panel.beginSheetModal(for:window) { [weak self] answer in
            guard let self,answer == .OK,let url=panel.url else { return }
            do { try self.write(to:url) }
            catch { NSAlert(error:error).beginSheetModal(for:window,completionHandler:nil) }
        }
    }
    func windowWillClose(_ notification:Notification) { turn.stop() }
    @objc func dismiss() { turn.stop(); window?.orderOut(nil) }
}
