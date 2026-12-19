import AppKit
import UniformTypeIdentifiers

final class GlassProof:NSView {
    weak var desk:GlassWindow?
    override func draw(_ dirtyRect:NSRect) {
        guard let desk,let c=NSGraphicsContext.current?.cgContext else { return }
        c.saveGState();defer { c.restoreGState() }
        let look=desk.look
        NSBezierPath(roundedRect:bounds,xRadius:9,yRadius:9).addClip()
        NSGradient(starting:NSColor.holiday("#142239")!,ending:NSColor.holiday("#070F1E")!)?.draw(in:bounds,angle:90)
        let scale:CGFloat=3.5+desk.art.size*2.4
        let y=bounds.height-15
        let gap=min(115,max(35,desk.art.spacing*2.8))
        c.setLineWidth(2.8)
        c.setStrokeColor(look.color("cordColor",look.theme.wire).cgColor)
        c.move(to:NSPoint(x:0,y:y)); c.addLine(to:NSPoint(x:bounds.width,y:y));c.strokePath()
        let n=desk.art.colors.count
        for i in -6...6 {
            let x=bounds.midX+CGFloat(i)*gap
            if x < -50 || x>bounds.width+50 { continue }
            let index=(desk.art.index+i+n*7)%n
            GlassOutline.paint(c,look:look,at:CGPoint(x:x,y:y-5*scale),scale:scale,angle:.pi,index:index)
        }
    }
}

final class GlassWindow:NSWindowController,NSWindowDelegate {
    weak var workshop:WorkshopWindow?
    let original:Look
    let revision:String
    private(set) var art:GlassArt
    var look:Look { Look(original.values.merging(art.settings){ _,new in new }) }
    let grid=GlassGrid(), proof=GlassProof()
    let templates=NSPopUpButton(),points=NSPopUpButton(),kind=NSPopUpButton(),paints=NSPopUpButton()
    let loadButton=NSButton(title:"Load",target:nil,action:nil)
    let undo=NSButton(title:"Undo",target:nil,action:nil)
    let redo=NSButton(title:"Redo",target:nil,action:nil)
    let mirror=NSButton(title:"Mirror",target:nil,action:nil)
    let split=NSButton(title:"Split",target:nil,action:nil)
    let remove=NSButton(title:"Delete",target:nil,action:nil)
    let move=NSButton(title:"Move",target:nil,action:nil)
    let addColor=NSButton(title:"+",target:nil,action:nil)
    let dropColor=NSButton(title:"−",target:nil,action:nil)
    let theme=NSButton(title:"Theme",target:nil,action:nil)
    let save=NSButton(title:"Save pack…",target:nil,action:nil)
    let cancel=NSButton(title:"Cancel",target:nil,action:nil)
    let use=NSButton(title:"Use in preview",target:nil,action:nil)
    let snap=NSButton(checkboxWithTitle:"Snap to ¼",target:nil,action:nil)
    let xField=NSTextField(), yField=NSTextField()
    let well=NSColorWell()
    let size=NSSlider(value:1,minValue:0.65,maxValue:1.85,target:nil,action:nil)
    let spacing=NSSlider(value:37,minValue:14,maxValue:120,target:nil,action:nil)
    let sizeLabel=NSTextField(labelWithString:""),spaceLabel=NSTextField(labelWithString:"")
    let notice=NSTextField(wrappingLabelWithString:"")
    private(set) var focus=GlassOutline.Point(segment:0,pair:0)
    private var trail=[GlassArt](),future=[GlassArt]()
    private var start:GlassArt?

    init(_ workshop:WorkshopWindow)throws {
        self.workshop=workshop
        original=workshop.pending
        revision=workshop.base.revision
        art=try GlassArt(original)
        let panel=NSPanel(contentRect:NSRect(x:0,y:0,width:812,height:562),styleMask:[.titled,.closable],backing:.buffered,defer:false)
        panel.title="Glass studio"
        panel.isReleasedWhenClosed=false
        panel.hidesOnDeactivate=false
        super.init(window:panel)
        panel.delegate=self
        func place(_ view:NSView,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat) {
            view.frame=NSRect(x:x,y:y,width:w,height:h)
            panel.contentView!.addSubview(view)
        }
        func wire(_ item:NSControl,_ label:String,_ action:Selector,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat=27) {
            item.target=self;item.action=action;item.setAccessibilityLabel(label)
            place(item,x,y,w,h)
        }
        func button(_ item:NSButton,_ action:Selector,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat) {
            item.bezelStyle = .rounded
            wire(item,item.title,action,x,y,w,30)
        }
        func label(_ title:String,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat) {
            let caption=NSTextField(labelWithString:title)
            caption.font = .systemFont(ofSize:12,weight:.medium)
            place(caption,x,y,w,18)
        }
        grid.desk=self
        grid.setAccessibilityLabel("Bulb outline. Drag a circle or a square. Double-click a curve to split it.")
        proof.desk=self
        proof.setAccessibilityLabel("Magnified bulbs in your palette")
        place(grid,18,84,418,418)
        place(proof,456,389,338,113)
        templates.addItems(withTitles:["Starting design"]+GlassOutline.names)
        templates.setAccessibilityLabel("Starter glass")
        place(templates,14,517,194,27)
        button(loadButton,#selector(loadShape),209,515,82)
        button(undo,#selector(stepBack),297,515,75)
        button(redo,#selector(stepForward),371,515,75)
        button(mirror,#selector(flip),452,515,105)
        place(snap,660,519,128,23)
        snap.toolTip="Round dragged coordinates to the nearest quarter point."
        undo.keyEquivalent="z";undo.keyEquivalentModifierMask=[.command]
        redo.keyEquivalent="z";redo.keyEquivalentModifierMask=[.command,.shift]
        label("Point",456,353,51)
        wire(points,"Point",#selector(chosePoint),508,348,290)
        label("X",456,315,16);label("Y",581,315,16)
        wire(xField,"X coordinate",#selector(movePoint),474,314,95,23)
        wire(yField,"Y coordinate",#selector(movePoint),598,314,95,23)
        button(move,#selector(movePoint),698,310,101)
        kind.addItems(withTitles:["Start","Line","Quadratic","Cubic"])
        kind.item(at:0)?.isEnabled=false
        wire(kind,"Curve type",#selector(curve),452,273,154)
        button(split,#selector(insert),610,271,88)
        button(remove,#selector(removeRow),698,271,101)
        let divider=NSBox();divider.boxType = .separator
        place(divider,456,256,338,1)
        label("Color",456,219,50)
        wire(paints,"Bulb color",#selector(choseColor),504,214,141)
        wire(well,"Selected paint",#selector(colorChanged),650,213,56,29)
        button(addColor,#selector(appendColor),708,212,45)
        button(dropColor,#selector(removeColor),752,212,46)
        addColor.setAccessibilityLabel("Duplicate color");dropColor.setAccessibilityLabel("Remove color")
        button(theme,#selector(themeColors),452,175,96)
        label("Reset colors to this theme",553,181,235)
        for item in [size,spacing] { item.isContinuous=false }
        label("Scale",456,139,60)
        wire(size,"Bulb scale",#selector(scaleChanged),522,135,202,27)
        place(sizeLabel,730,139,65,20)
        label("Spacing",456,98,64)
        wire(spacing,"Bulb spacing",#selector(scaleChanged),522,94,202,27)
        place(spaceLabel,730,98,65,20)
        for cell in [sizeLabel,spaceLabel] { cell.alignment = .right; cell.font = .monospacedDigitSystemFont(ofSize:12,weight:.medium) }
        notice.font = .systemFont(ofSize:12); place(notice,19,13,422,55)
        button(save,#selector(savePack),452,23,123)
        button(cancel,#selector(discard),577,23,80)
        button(use,#selector(commit),658,23,141)
        cancel.keyEquivalent="\u{1b}";use.keyEquivalent="\r";use.keyEquivalentModifierMask=[.command]
        panel.center()
        refresh()
    }
    required init?(coder:NSCoder) { fatalError("not used") }

    func report(_ text:String,_ warning:Bool=false) {
        notice.stringValue=text
        notice.textColor=warning ? .systemRed:.secondaryLabelColor
    }
    func refresh() {
        if !art.outline.contains(focus) { focus=art.outline.endpoint(min(art.outline.parts.count-1,max(0,focus.segment))) }
        let refs=art.outline.refs
        points.removeAllItems()
        for ref in refs {
            let n=ref.segment==0 ? "Start":(ref==art.outline.endpoint(ref.segment) ? "Endpoint":"Handle \(ref.pair+1)")
            points.addItem(withTitle:"Row \(ref.segment)  ·  \(n)")
        }
        points.selectItem(at:refs.firstIndex(of:focus)!)
        let coord=art.outline.value(focus)
        xField.stringValue=String(format:"%.3f",locale:Locale(identifier:"en_US_POSIX"),coord.x)
        yField.stringValue=String(format:"%.3f",locale:Locale(identifier:"en_US_POSIX"),coord.y)
        kind.isEnabled=focus.segment>0
        kind.selectItem(at:focus.segment==0 ? 0:art.outline.parts[focus.segment].count/2)
        remove.isEnabled=art.outline.parts.count>3
        split.isEnabled=art.outline.parts.count<64
        split.toolTip=focus.segment==0 ? "Split the closing line":"Split this segment halfway without changing the outline"
        undo.isEnabled = !trail.isEmpty
        redo.isEnabled = !future.isEmpty
        paints.removeAllItems()
        for (i,color) in art.colors.enumerated() { paints.addItem(withTitle:"\(i+1)  \(color)") }
        paints.selectItem(at:art.index)
        well.color=art.color
        dropColor.isEnabled=art.colors.count>1
        addColor.isEnabled=art.colors.count<24
        theme.isEnabled = !art.palette.isEmpty
        size.doubleValue=art.size;spacing.doubleValue=art.spacing
        sizeLabel.stringValue=String(format:"%.2f×",art.size)
        spaceLabel.stringValue=String(format:"%.1f pt",art.spacing)
        grid.mark=focus
        grid.needsDisplay=true
        proof.needsDisplay=true
        let info=art.outline.info
        if info["sampledSocket"] as? Bool == false {
            report("The sampled socket points miss the glass. Check the preview for a gap.",true)
        } else if info["coversOrigin"] as? Bool == false {
            report("This shape misses the center. Some of the filament may be hidden.",true)
        } else {
            report("Drag white endpoints and gold handles. Double-click a curve to split it. Arrow keys nudge a point. Hold Shift for larger steps.")
        }
    }
    private func record(_ previous:GlassArt) {
        guard previous != art else { return }
        trail.append(previous)
        if trail.count>80 { trail.removeFirst() }
        future.removeAll()
    }
    private func set(_ edit:(inout GlassArt)throws->Void) {
        do {
            let old=art
            var next=old
            try edit(&next)
            try Catalog.check(next.settings,pack:true)
            art=next
            record(old)
            refresh()
        } catch { report(String(describing:error),true) }
    }
    @objc func stepBack() {
        guard let old=trail.popLast() else { return }
        future.append(art)
        art=old; refresh()
    }
    @objc func stepForward() {
        guard let next=future.popLast() else { return }
        trail.append(art)
        art=next;refresh()
    }
    @objc func loadShape() {
        let index=templates.indexOfSelectedItem-1
        focus = .init(segment:0,pair:0)
        set { art in
            if index<0 {
                let old=try GlassArt(original)
                art.outline=old.outline;art.stock=old.stock
            } else {
                art.outline=try GlassOutline.example(index)
                art.stock=BulbShape.allCases.indices.contains(index) ? BulbShape.allCases[index].rawValue:nil
            }
        }
    }
    func select(_ ref:GlassOutline.Point) {
        if art.outline.contains(ref) { focus=ref;refresh() }
    }
    @objc func chosePoint() { select(art.outline.refs[points.indexOfSelectedItem]) }
    @objc func movePoint() {
        guard let x=Double(xField.stringValue),let y=Double(yField.stringValue) else {
            report("Use numeric coordinates from −6 to 6.",true);return
        }
        moveTo(CGPoint(x:x,y:y))
    }
    private func moveTo(_ point:CGPoint) {
        set { art in art.outline=try art.outline.moving(focus,to:point);art.stock=nil }
    }
    func nudge(_ dx:CGFloat,_ dy:CGFloat) {
        let p=art.outline.value(focus)
        moveTo(CGPoint(x:min(6,max(-6,p.x+dx)),y:min(6,max(-6,p.y+dy))))
    }
    func beginDrag() { start=art }
    func drag(_ point:CGPoint) {
        guard start != nil,let next=try? art.outline.moving(focus,to:point) else { return }
        art.outline=next
        art.stock=nil
        refresh()
    }
    func endDrag() {
        guard let start else { return }
        self.start=nil
        record(start)
        refresh()
    }
    @objc func curve() {
        let degree=kind.indexOfSelectedItem
        set { art in
            art.outline=try art.outline.replacing(focus.segment,degree:degree)
            focus=art.outline.endpoint(focus.segment)
            art.stock=nil
        }
    }
    @objc func flip() { set { item in item.outline=try item.outline.mirrored();item.stock=nil } }
    @objc func insert() { subdivide(focus.segment,0.5) }
    func splitNearest(_ point:CGPoint,within range:CGFloat) {
        var best:Int?
        var distance=range
        var t=0.5
        for row in art.outline.parts.indices {
            for i in 1..<80 {
                let fraction=CGFloat(i)/80
                let p=art.outline.sample(row,fraction)
                let d=hypot(p.x-point.x,p.y-point.y)
                if d<distance { distance=d; best=row; t=fraction }
            }
        }
        if let best { subdivide(best,t) }
    }
    private func subdivide(_ row:Int,_ fraction:Double) {
        set { art in
            art.outline=try art.outline.splitting(row,at:fraction)
            art.stock=nil
            focus=art.outline.endpoint(row==0 ? art.outline.parts.count-1:row)
        }
    }
    @objc func removeRow() {
        set { art in
            art.outline=try art.outline.removing(focus.segment)
            focus=art.outline.endpoint(min(focus.segment,art.outline.parts.count-1))
            art.stock=nil
        }
    }
    @objc func choseColor() { art.index=paints.indexOfSelectedItem;refresh() }
    @objc func colorChanged() {
        let value=GlassArt.hex(well.color)
        set { a in a.palette=a.colors;a.palette[a.index]=value }
    }
    @objc func appendColor() {
        guard art.colors.count<24 else { return }
        set { a in a.palette=a.colors+[a.colors[a.index]];a.index=a.palette.count-1 }
    }
    @objc func removeColor() {
        guard art.colors.count>1 else { return }
        set { a in a.palette=a.colors;a.palette.remove(at:a.index);a.index=min(a.index,a.palette.count-1) }
    }
    @objc func themeColors() { set { a in a.palette=[];a.index=0 } }
    @objc func scaleChanged() {
        let s=(size.doubleValue*100).rounded()/100, pitch=(spacing.doubleValue*10).rounded()/10
        set { a in a.size=s; a.spacing=pitch }
    }
    func write(to url:URL) throws {
        let title=url.deletingPathExtension().lastPathComponent
        let id=String(title.lowercased().replacingOccurrences(of:"[^a-z0-9]+",with:"-",options:.regularExpression).prefix(40))
            .trimmingCharacters(in:CharacterSet(charactersIn:"-"))
        let item=try Pack(["id":id,"name":title,"format":1,"settings":art.settings])
        try Documents.create(item.document,url)
        report("Saved \(url.lastPathComponent). Install it from the Workshop to make this design available again.")
    }
    @objc func savePack() {
        guard let window else { return }
        let panel=NSSavePanel()
        panel.allowedContentTypes=[.json]
        panel.nameFieldStringValue="My glass.json"
        panel.message="Save the glass outline, colors, size and spacing in a new local pack."
        panel.beginSheetModal(for:window) { [weak self] answer in
            guard answer == .OK, let file=panel.url,let self else { return }
            do { try self.write(to:file) }
            catch { self.report(String(describing:error),true) }
        }
    }
    @objc func commit() {
        guard let workshop else { discard();return }
        do {
            guard workshop.base.revision==revision,try workshop.store.read().revision==revision,
                  jsonString(workshop.pending.document)==jsonString(original.document) else {
                throw LightError("conflict","The preview or settings changed. Save your drawing as a pack or reopen it.")
            }
            try workshop.stageAppearance(art.settings)
            discard()
        } catch { report(String(describing:error),true) }
    }
    @objc func discard() {
        well.deactivate()
        if let panel=window,let parent=panel.sheetParent { parent.endSheet(panel) }
        else { window?.orderOut(nil) }
    }
    func windowShouldClose(_ sender:NSWindow)->Bool { discard(); return false }
}
