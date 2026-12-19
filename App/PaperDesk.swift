import AppKit
import UniformTypeIdentifiers

/// A normalized path and timeline for one design. The main Workshop previews
/// the final composition and adds the height of the falling-sand field.
final class PaperProof:NSView {
    var actor:PaperOrnament? {
        didSet { picture=actor?.draw(); needsDisplay=true }
    }
    var phase:CGFloat = 0.5 { didSet { needsDisplay=true } }
    private var picture:CGImage?
    override func draw(_ dirtyRect:NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        NSBezierPath(roundedRect:bounds,xRadius:11,yRadius:11).addClip()
        NSGradient(starting:NSColor.holiday("#543359")!,ending:NSColor.holiday("#0F203B")!)?.draw(in:bounds,angle:90)
        for i in 0..<88 {
            let x = CGFloat((i*831+17)%937)/937*bounds.width
            let y = CGFloat((i*29+11)%151)/151*bounds.height
            let r:CGFloat = i%9==0 ? 1.4 : 0.75
            ctx.setFillColor(NSColor.white.withAlphaComponent(i%3==0 ? 0.70:0.38).cgColor)
            ctx.fillEllipse(in:CGRect(x:x-r,y:y-r,width:r*2,height:r*2))
        }
        guard let item=actor, let picture else {
            let prompt="Add your first design with the + button"
            let attr:[NSAttributedString.Key:Any] = [.font:NSFont.systemFont(ofSize:14,weight:.medium),.foregroundColor:NSColor.white]
            let size=prompt.size(withAttributes:attr)
            prompt.draw(at:NSPoint(x:bounds.midX-size.width/2,y:bounds.midY-size.height/2),withAttributes:attr)
            return
        }
        let drawing = bounds.insetBy(dx:42,dy:19)
        let base:CGFloat = item.driftAnchor ? 5 : 0
        if item.driftAnchor {
            let y = drawing.minY+base
            ctx.setFillColor(Ink.rgb(0xB8DDF3))
            ctx.fill(CGRect(x:0,y:0,width:bounds.width,height:y))
            ctx.setFillColor(Ink.rgb(0xFBF9FF))
            ctx.fill(CGRect(x:0,y:y-3,width:bounds.width,height:3))
        }
        func point(_ p: PaperOrnament.Pose) -> NSPoint {
            NSPoint(x:drawing.minX+p.x*drawing.width,y:base+drawing.minY+p.y*drawing.height)
        }
        let path = CGMutablePath()
        path.move(to:point(item.frames[0]))
        item.frames.dropFirst().forEach { path.addLine(to:point($0)) }
        ctx.setLineDash(phase:0,lengths:[3,4])
        ctx.setLineWidth(1.3)
        ctx.setStrokeColor(Ink.rgb(0xFFDD95,0.65))
        ctx.addPath(path)
        ctx.strokePath()
        for f in item.frames {
            let center = point(f)
            ctx.setFillColor(Ink.rgb(0xFFE5A1))
            ctx.fillEllipse(in:CGRect(x:center.x-2.1,y:center.y-2.1,width:4.2,height:4.2))
        }
        for i in (0..<item.copies).reversed() {
            let p = item.pose(min(phase,0.999999)*item.seconds,copy:i)
            let center=point(p)
            let width=item.size*p.scale
            ctx.saveGState()
            ctx.translateBy(x:center.x,y:center.y)
            ctx.rotate(by:p.angle * .pi / 180)
            ctx.setAlpha(p.alpha * (i==0 ? 1:0.55))
            ctx.draw(picture,in:CGRect(x:-width/2,y:-width/2,width:width,height:width))
            ctx.restoreGState()
        }
    }
}

final class PaperDesk:NSWindowController,NSWindowDelegate {
    private weak var workshop:WorkshopWindow?
    private let original:String
    private let revision:String
    private(set) var designs:[Object]
    private(set) var focus:Int = 0
    private let proof=PaperProof()
    let subjects=NSPopUpButton(), samples=NSPopUpButton()
    let add=NSButton(title:"+",target:nil,action:nil)
    let remove=NSButton(title:"−",target:nil,action:nil)
    let time=NSSlider(value:0.5,minValue:0,maxValue:1,target:nil,action:nil)
    let size=NSSlider(value:48,minValue:8,maxValue:144,target:nil,action:nil)
    let seconds=NSSlider(value:12,minValue:2,maxValue:300,target:nil,action:nil)
    let copies=NSStepper()
    let colors=NSPopUpButton()
    let well=NSColorWell()
    let follow=NSButton(checkboxWithTitle:"Follow snow",target:nil,action:nil)
    let ease=NSButton(checkboxWithTitle:"Ease at each pose",target:nil,action:nil)
    let keep=NSButton(title:"Use in preview",target:nil,action:nil)
    let cancel=NSButton(title:"Cancel",target:nil,action:nil)
    let export=NSButton(title:"Save pack…",target:nil,action:nil)
    let note=NSTextField(wrappingLabelWithString:"")
    private let sizeText=NSTextField(labelWithString:""), duration=NSTextField(labelWithString:"")
    private let playhead=NSTextField(labelWithString:""), quantity=NSTextField(labelWithString:"")
    private var layerIndex=0
    private var enabled:[NSControl] { [subjects,remove,time,size,seconds,copies,colors,well,follow,ease,export] }

    init(_ workshop:WorkshopWindow) {
        self.workshop=workshop
        revision=workshop.base.revision
        designs=workshop.pending.values["ornaments"] as? [Object] ?? []
        original=jsonString(designs)
        let panel=NSPanel(contentRect:NSRect(x:0,y:0,width:540,height:529),styleMask:[.titled,.closable],backing:.buffered,defer:false)
        panel.title="Paper theatre"
        panel.isReleasedWhenClosed=false
        panel.hidesOnDeactivate=false
        super.init(window:panel)
        panel.delegate=self
        func put(_ view:NSView,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat=25) {
            view.frame=NSRect(x:x,y:y,width:w,height:h)
            panel.contentView!.addSubview(view)
        }
        func wire(_ item:NSControl,_ label:String,_ action:Selector,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat=26) {
            item.target=self
            item.action=action
            item.setAccessibilityLabel(label)
            put(item,x,y,w,h)
        }
        func title(_ name:String,_ x:CGFloat,_ y:CGFloat,_ width:CGFloat) {
            let field=NSTextField(labelWithString:name)
            field.font = .systemFont(ofSize:12,weight:.medium)
            put(field,x,y,width,19)
        }
        wire(subjects,"Edit a cutout",#selector(selectActor),16,481,218)
        wire(remove,"Remove selected cutout",#selector(deleteActor),235,480,40,29)
        remove.toolTip = "Remove this cutout"
        samples.addItems(withTitles:PaperLibrary.examples)
        samples.setAccessibilityLabel("Starter design")
        put(samples,286,481,190,26)
        wire(add,"Add selected design",#selector(addActor),477,480,45,29)
        add.toolTip="Add this design"
        put(proof,20,318,500,149)
        proof.setAccessibilityLabel("Drawing and motion path")
        for label in [playhead,sizeText,duration,quantity] {
            label.font = .monospacedDigitSystemFont(ofSize:12,weight:.medium)
            label.alignment = .right
        }
        title("Playhead",21,283,87)
        wire(time,"Timeline position",#selector(scrub),97,282,330)
        put(playhead,426,282,91,21)
        title("Size",21,241,75)
        wire(size,"Cutout size",#selector(adjust(_:)),97,239,330)
        put(sizeText,424,239,93,21)
        title("Loop",21,201,74)
        wire(seconds,"Seconds per loop",#selector(adjust(_:)),97,199,330)
        put(duration,427,199,90,21)
        for s in [size,time,seconds] { s.isContinuous=true }
        title("Copies",21,155,70)
        put(quantity,87,154,29,22)
        copies.minValue=1; copies.maxValue=12; copies.increment=1; copies.valueWraps=false
        wire(copies,"Copy count",#selector(adjust(_:)),123,151,20,27)
        wire(colors,"Paint layer",#selector(selectPaint),193,151,253)
        wire(well,"Layer color",#selector(adjust(_:)),450,150,70,28)
        wire(follow,"Follow snow",#selector(adjust(_:)),20,110,169)
        wire(ease,"Ease at each pose",#selector(adjust(_:)),192,110,240)
        note.font = .systemFont(ofSize:12)
        put(note,21,56,499,45)
        wire(export,"Save as a local pack",#selector(saveFile),13,14,136,32)
        wire(cancel,"Cancel",#selector(discard),272,14,96,32)
        cancel.keyEquivalent="\u{1b}"
        wire(keep,"Use cutouts in the preview",#selector(commit),368,14,157,32)
        keep.keyEquivalent="\r"
        panel.center()
        refresh()
    }
    required init?(coder:NSCoder) { fatalError("not used") }
    private func report(_ message:String,_ error:Bool=false) {
        note.stringValue=message
        note.textColor = error ? .systemRed : .secondaryLabelColor
        note.toolTip=message
    }
    private func listColors(_ actor:PaperOrnament) {
        colors.removeAllItems()
        for (index,paint) in actor.layers.enumerated() {
            let swatch=NSImage(size:NSSize(width:20,height:13),flipped:false) { rect in
                paint.color.setFill()
                NSBezierPath(roundedRect:rect,xRadius:3,yRadius:3).fill()
                return true
            }
            colors.addItem(withTitle:"Layer \(index+1)")
            colors.lastItem?.image=swatch
        }
        layerIndex=min(layerIndex,max(0,colors.numberOfItems-1))
        colors.selectItem(at:layerIndex)
        well.color=actor.layers[layerIndex].color
    }
    private func refresh() {
        do {
            let actors=try PaperOrnament.decode(designs)
            subjects.removeAllItems()
            subjects.addItems(withTitles:actors.map(\.name))
            focus=max(0,min(focus,actors.count-1))
            let empty=actors.isEmpty
            enabled.forEach { $0.isEnabled = !empty }
            add.isEnabled=actors.count<8
            if empty {
                proof.actor=nil
                colors.removeAllItems()
                for label in [playhead,sizeText,duration,quantity] { label.stringValue="—" }
                report("The preview will have no paper ornaments. Add a design to get started.")
                return
            }
            subjects.selectItem(at:focus)
            let actor=actors[focus]
            proof.actor=actor
            size.doubleValue=actor.size
            seconds.doubleValue=actor.seconds
            copies.integerValue=actor.copies
            quantity.stringValue=String(actor.copies)
            sizeText.stringValue=String(format:"%.1f pt",actor.size)
            duration.stringValue=String(format:"%.1f s",actor.seconds)
            follow.state=actor.driftAnchor ? .on:.off
            ease.state=actor.ease ? .on:.off
            listColors(actor)
            scrub()
            let count=actors.reduce(0) { $0+$1.copies }
            report("\(actors.count) of 8 designs   ·   \(count) of 48 copies   ·   \(actor.frames.count) poses\nUse in preview to see the snow and lights. Apply to desktop when ready.")
        } catch { report(String(describing:error),true) }
    }
    private func accept(_ next:[Object],select:Int) {
        do {
            _ = try PaperOrnament.decode(next)
            designs=next
            focus=select
            refresh()
        } catch {
            refresh()
            report(String(describing:error),true)
        }
    }
    @objc func selectActor() { focus=subjects.indexOfSelectedItem; layerIndex=0; refresh() }
    @objc func selectPaint() {
        layerIndex=max(0,colors.indexOfSelectedItem)
        if let actor=proof.actor, actor.layers.indices.contains(layerIndex) {
            well.color=actor.layers[layerIndex].color
        }
    }
    @objc func scrub() {
        guard let item=proof.actor else { return }
        proof.phase=time.doubleValue
        playhead.stringValue=String(format:"%.2f s",item.seconds*proof.phase)
    }
    @objc func addActor() {
        guard let workshop else { return }
        do {
            var item=try PaperLibrary.sample(samples.indexOfSelectedItem,store:workshop.store)
            let root=item["name"] as? String ?? "Paper"
            let names=Set(designs.compactMap { $0["name"] as? String })
            var label=root
            var i=1
            while names.contains(label) { i+=1; label=root+" "+String(i) }
            item["name"]=label
            layerIndex=0
            accept(designs+[item],select:designs.count)
        } catch { report(String(describing:error),true) }
    }
    @objc func deleteActor() {
        guard designs.indices.contains(focus) else { return }
        var next=designs
        next.remove(at:focus)
        layerIndex=0
        accept(next,select:focus)
    }
    @objc func adjust(_ sender:NSControl) {
        guard designs.indices.contains(focus) else { return }
        var next=designs
        if sender === size { next[focus]["size"]=(size.doubleValue*10).rounded()/10 }
        if sender === seconds { next[focus]["seconds"]=(seconds.doubleValue*10).rounded()/10 }
        if sender === copies { next[focus]["copies"]=copies.integerValue }
        if sender === follow { next[focus]["anchor"]=follow.state == .on ? "snow":"screen" }
        if sender === ease { next[focus]["interpolation"]=ease.state == .on ? "smooth":"linear" }
        if sender === well, let c=well.color.usingColorSpace(.sRGB),
           var layers=next[focus]["layers"] as? [Object], layers.indices.contains(layerIndex) {
            func channel(_ x:CGFloat)->Int { Int((max(0,min(x,1))*255).rounded()) }
            layers[layerIndex]["fill"]=String(format:"#%02X%02X%02X",channel(c.redComponent),channel(c.greenComponent),channel(c.blueComponent))
            next[focus]["layers"]=layers
        }
        accept(next,select:focus)
    }
    @objc func saveFile() {
        guard let parent=window else { return }
        let panel=NSSavePanel()
        panel.allowedContentTypes=[.json]
        panel.nameFieldStringValue="Paper Parade.json"
        panel.message="Save just the cutouts in a new local pack. Pick a new name to keep existing files."
        panel.beginSheetModal(for:parent) { [weak self] result in
            guard let self, result == .OK, let url=panel.url else { return }
            do { try self.write(to:url) }
            catch { self.report(String(describing:error),true) }
        }
    }
    func write(to url:URL) throws {
        let label=url.deletingPathExtension().lastPathComponent
        var short=label.lowercased().replacingOccurrences(of:"[^a-z0-9]+",with:"-",options:.regularExpression)
        short=String(short.prefix(40)).trimmingCharacters(in:CharacterSet(charactersIn:"-"))
        guard !short.isEmpty else { throw LightError("invalid_id","Include a letter a–z or a number in the filename.") }
        let pack=try Pack(["id":short,"name":label,"format":1,"settings":["ornaments":designs]])
        try Documents.create(pack.document,url)
        report("Saved \(url.lastPathComponent) with \(designs.count) designs. Install it from the Workshop to add it to your pack menu.")
    }
    @objc func commit() {
        guard let workshop else { discard(); return }
        do {
            guard workshop.base.revision == revision,
                  try workshop.store.read().revision == revision,
                  jsonString(workshop.pending.values["ornaments"]!) == original else {
                throw LightError("conflict","The look changed while you were drawing. Save your work as a new pack or cancel and reopen.")
            }
            try workshop.stagePaper(designs)
            discard()
        } catch { report(String(describing:error),true) }
    }
    @objc func discard() {
        well.deactivate()
        if let panel=window, let parent=panel.sheetParent { parent.endSheet(panel) }
        else { window?.orderOut(nil) }
    }
    func windowShouldClose(_ sender:NSWindow)->Bool { discard(); return false }
}
