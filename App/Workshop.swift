import AppKit
import UniformTypeIdentifiers

final class WorkshopWindow: NSWindowController, NSWindowDelegate {
    let store: WorkshopStore
    private(set) var base: Snapshot
    private(set) var draft = Object()
    var didSave: ((Snapshot) -> Void)?
    let stage: HolidayStage
    let picker = NSPopUpButton()
    let groups = NSPopUpButton()
    private(set) var mixerWindow:MixerWindow?
    let mixerButton=NSButton(title:"Mix scenes…",target:nil,action:nil)
    private(set) var keepsakeWindow:KeepsakeWindow?
    let keepsakes=NSButton(title:"Keepsakes…",target:nil,action:nil)
    private(set) var glassWindow:GlassWindow?
    let glassButton=NSButton(title:"Glass studio…",target:nil,action:nil)
    private(set) var filmWindow:FilmWindow?
    let filmButton=NSButton(title:"Postcard…",target:nil,action:nil)
    private(set) var paperDesk:PaperDesk?
    let paperButton = NSButton(title:"Edit cutouts…",target:nil,action:nil)
    let trainButton=NSButton(title:"Call train",target:nil,action:nil)
    let wishButton=NSButton(title:"Make a wish",target:nil,action:nil)
    let shakeButton=NSButton(title:"Shake trees",target:nil,action:nil)
    let tip=NSTextField(labelWithString:"Try changes here.")
    let flyButton = NSButton(title:"Call Santa",target:nil,action:nil)
    let stokeButton = NSButton(title:"Stoke fire",target:nil,action:nil)
    let fields = NSPopUpButton()
    let value = NSTextField()
    let slider = NSSlider(value:0,minValue:0,maxValue:1,target:nil,action:nil)
    let choices = NSPopUpButton()
    let toggle = NSButton(checkboxWithTitle:"Enabled",target:nil,action:nil)
    let hint = NSTextField(wrappingLabelWithString:"")
    let detail = NSTextField(labelWithString:"")
    let status = NSTextField(wrappingLabelWithString:"")
    let apply = NSButton(title:"Apply to desktop",target:nil,action:nil)
    let revert = NSButton(title:"Revert preview",target:nil,action:nil)
    let undo = NSButton(title:"Undo last edit",target:nil,action:nil)
    let install = NSButton(title:"Install pack…",target:nil,action:nil)
    let resetKey = NSButton(title:"Default",target:nil,action:nil)
    let editValue = NSButton(title:"Preview",target:nil,action:nil)
    var timer: Timer?
    private var lastTick = 0.0
    private var lastPointer: CGPoint?
    private var current: Knob { Catalog.byKey[(fields.selectedItem?.representedObject as? String) ?? "bulbSize"]! }
    var pending: Look { Look(base.look.values.merging(draft) { _,new in new }) }

    init(store:WorkshopStore,state:Snapshot) {
        self.store = store
        base = state
        let panel = NSPanel(contentRect:NSRect(x:0,y:0,width:856,height:604),styleMask:[.titled,.closable],backing:.buffered,defer:false)
        panel.title = "Christmas Lights   ·   Workshop"
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.acceptsMouseMovedEvents = true
        stage = HolidayStage(frame:NSRect(x:18,y:284,width:820,height:302))
        super.init(window:panel)
        panel.delegate = self
        let root = panel.contentView!
        func mount(_ view:NSView,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat = 28) {
            view.frame = NSRect(x:x,y:y,width:w,height:h)
            root.addSubview(view)
        }
        func button(_ item:NSButton,_ action:Selector,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat) {
            item.target = self; item.action = action
            item.bezelStyle = .rounded
            mount(item,x,y,w,30)
        }
        func popup(_ item:NSPopUpButton,_ name:String,_ action:Selector,_ x:CGFloat,_ y:CGFloat,_ width:CGFloat) {
            item.target = self; item.action = action
            item.setAccessibilityLabel(name)
            mount(item,x,y,width)
        }
        stage.apply(state.look)
        stage.layer?.cornerRadius = 8; stage.layer?.masksToBounds = true
        root.addSubview(stage)
        popup(picker,"Scene pack",#selector(chosePack),16,241,225)
        detail.font = .systemFont(ofSize:12)
        detail.textColor = .secondaryLabelColor
        detail.lineBreakMode = .byTruncatingTail
        detail.maximumNumberOfLines=2
        detail.lineBreakMode = .byWordWrapping
        mount(detail,251,233,303,36)
        button(mixerButton,#selector(openMixer),557,240,139)
        button(install,#selector(chooseFile),700,240,140)
        let divider = NSBox()
        divider.boxType = .separator
        mount(divider,20,226,816,1)
        popup(groups,"Section",#selector(refreshFields),16,183,142)
        popup(fields,"Setting",#selector(refreshField),161,183,213)
        for name in Catalog.items.map(\.group) where groups.item(withTitle:name) == nil { groups.addItem(withTitle:name) }
        value.font = .monospacedSystemFont(ofSize:12,weight:.regular)
        value.target = self; value.action = #selector(submitValue)
        value.cell?.isScrollable = true
        value.lineBreakMode = .byClipping
        mount(value,384,184,260,24)
        button(editValue,#selector(submitValue),649,181,100)
        button(resetKey,#selector(resetSelected),752,181,88)
        toggle.target = self; toggle.action = #selector(toggled)
        mount(toggle,20,139,345)
        popup(choices,"Choices",#selector(optionSelected),16,139,356)
        slider.target = self; slider.action = #selector(adjusted); slider.isContinuous = true
        mount(slider,20,139,350,26)
        button(paperButton,#selector(editPaper),15,136,175)
        paperButton.toolTip = "Choose a character, edit its colors and scrub the timeline."
        hint.textColor = .secondaryLabelColor; hint.font = .systemFont(ofSize:12)
        mount(hint,384,117,454,55)
        button(trainButton,#selector(trainAction),15,88,149)
        trainButton.toolTip="Bring the train to the platform or send it off early. This only changes your preview."
        button(wishButton,#selector(makeAWish),15,88,149)
        wishButton.toolTip="Send a shooting star across the preview."
        let note = tip
        button(shakeButton,#selector(shakeTrees),15,88,149)
        shakeButton.toolTip="Drop the powder that has collected on the branches."
        note.font = .systemFont(ofSize:12,weight:.medium)
        mount(note,20,94,142,20)
        button(keepsakes,#selector(openKeepsakes),166,88,143)
        button(glassButton,#selector(designGlass),313,88,145)
        glassButton.toolTip="Draw a bulb, edit a palette and save your own local pack."
        button(filmButton,#selector(makeFilm),462,88,124)
        filmButton.toolTip="Make an animated PNG of the preview before applying any changes."
        button(flyButton,#selector(fly),592,88,122)
        button(stokeButton,#selector(stoke),719,88,120)
        status.font = .systemFont(ofSize:12)
        mount(status,20,17,390,68)
        button(undo,#selector(undoEdit),413,26,127)
        button(revert,#selector(discardDraft),541,26,138)
        button(apply,#selector(save),681,26,159)
        apply.keyEquivalent = "\r"; apply.keyEquivalentModifierMask = [.command]
        refreshPacks()
        refreshFields()
        reflect()
        panel.center()
    }
    required init?(coder:NSCoder) { fatalError("not used") }
    override func showWindow(_ sender:Any?) {
        super.showWindow(sender)
        refreshPacks()
        if timer == nil {
            lastTick = ProcessInfo.processInfo.systemUptime
            let loop = Timer(timeInterval:1.0/60,repeats:true) { [weak self] _ in self?.animate() }
            timer = loop; RunLoop.main.add(loop,forMode:.common)
        }
    }
    func windowWillClose(_ notification:Notification) {
        timer?.invalidate(); timer = nil; lastPointer = nil
    }
    @objc func designGlass() {
        do {
            let desk=try GlassWindow(self)
            glassWindow=desk
            if let window,window.isVisible,let sheet=desk.window {
                window.beginSheet(sheet) { [weak self] _ in self?.glassWindow=nil }
            }
        } catch { message(String(describing:error),error:true) }
    }
    @objc func openMixer() {
        do {
            let box=try MixerWindow(self)
            mixerWindow=box
            if let window,window.isVisible,let sheet=box.window {
                window.beginSheet(sheet) { [weak self] _ in self?.mixerWindow=nil }
            }
        } catch { message(String(describing:error),error:true) }
    }
    @objc func openKeepsakes() {
        do {
            let box=try KeepsakeWindow(self)
            keepsakeWindow=box
            if let window,window.isVisible,let sheet=box.window {
                window.beginSheet(sheet) { [weak self] _ in self?.keepsakeWindow=nil }
            }
        } catch { message(String(describing:error),error:true) }
    }
    func stageAppearance(_ settings:Object)throws {
        try Catalog.check(settings,pack:true)
        for (key,value) in settings {
            if jsonString(value)==jsonString(base.look.values[key]!) { draft.removeValue(forKey:key) }
            else { draft[key]=value }
        }
        reflect()
    }
    @objc func makeFilm() {
        let desk=FilmWindow(look:pending,poster:try? Studio.snapshot(stage,scale:1))
        filmWindow=desk
        if let window,window.isVisible,let sheet=desk.window {
            window.beginSheet(sheet) { [weak self] _ in self?.filmWindow=nil }
        }
    }
    @objc func editPaper() {
        let desk=PaperDesk(self)
        paperDesk=desk
        if let window, window.isVisible, let panel=desk.window {
            window.beginSheet(panel)
        }
    }
    func stagePaper(_ actors:[Object]) throws {
        try Catalog.check(["ornaments":actors])
        if jsonString(actors) == jsonString(base.look.values["ornaments"]!) {
            draft.removeValue(forKey:"ornaments")
        } else { draft["ornaments"]=actors }
        reflect()
    }
    func syncTrain() {
        guard !trainButton.isHidden else { return }
        let label=stage.rail.canLeave ? "All aboard":"Call train"
        if trainButton.title != label { trainButton.title=label }
    }
    @objc func trainAction() {
        stage.rail.callTrain()
        syncTrain()
    }
    @objc func makeAWish() { stage.northern.wish() }
    @objc func shakeTrees() { stage.snow.hillside.boughs.jostle() }
    @objc func fly() { stage.sleigh.call() }
    @objc func stoke() { stage.hearth.stoke() }
    func animate() {
        guard let window, window.isVisible else { return }
        let now = ProcessInfo.processInfo.systemUptime
        let cursor = stage.convert(window.mouseLocationOutsideOfEventStream,from:nil)
        let needShift = stage.hearth.containsFire(cursor) || stage.snowSettings.holdShift
        let active = !needShift || NSEvent.modifierFlags.contains(.shift)
        let point = window.isKeyWindow && stage.bounds.contains(cursor) && active ? cursor : nil
        stage.frame(min(0.065,now-lastTick),pointer:point,prior:lastPointer)
        syncTrain()
        lastPointer = point
        lastTick = now
    }
    func message(_ text:String,error:Bool = false) {
        status.stringValue = text
        status.textColor = error ? .systemRed : .secondaryLabelColor
        status.toolTip = text
    }
    func observe(_ state:Snapshot) {
        guard state.revision != base.revision else { return }
        if !draft.isEmpty {
            message("Settings changed elsewhere. Revert this preview to load the latest edits.",error:true)
            apply.isEnabled = false
        } else {
            base = state
            reflect()
        }
    }
    func refreshPacks() {
        let selected = picker.selectedItem?.representedObject as? String
        picker.removeAllItems()
        picker.addItem(withTitle:"My current settings")
        do {
            for id in try store.packIDs() {
                let name = (try? store.pack(id).name) ?? "Invalid pack"
                let item = NSMenuItem(title:name,action:nil,keyEquivalent:"")
                item.representedObject = id; item.toolTip = id
                picker.menu?.addItem(item)
                if selected == id { picker.select(item) }
            }
        } catch { message(String(describing:error),error:true) }
    }
    func choose(_ id:String) {
        refreshPacks()
        guard let row = picker.itemArray.first(where: { $0.representedObject as? String == id }) else {
            message("No installed pack named \(id).",error:true)
            return
        }
        picker.select(row); chosePack()
    }
    @objc func chosePack() {
        guard let id = picker.selectedItem?.representedObject as? String else { discardDraft(); return }
        do {
            let pack = try store.pack(id)
            base = try store.read()
            draft = pack.settings
            detail.stringValue = pack.note; detail.toolTip = pack.note
            reflect()
        } catch { message(String(describing:error),error:true) }
    }
    @objc func chooseFile() {
        let sheet = NSOpenPanel()
        sheet.canChooseDirectories = false
        sheet.allowsMultipleSelection = false
        sheet.allowedContentTypes = [.json]
        sheet.prompt = "Install"
        sheet.message = "Install a local Christmas Lights pack. You can preview it before applying."
        guard let panel = window else { return }
        sheet.beginSheetModal(for:panel) { [weak self] result in
            guard result == .OK, let file = sheet.url else { return }
            self?.installFile(file)
        }
    }
    func installFile(_ file:URL) {
        do {
            let pack = try Pack(Documents.load(file))
            try store.install(pack)
            choose(pack.id)
            message("Installed \(pack.name). This is only a preview.")
        } catch { message(String(describing:error),error:true) }
    }
    @objc func refreshFields() {
        fields.removeAllItems()
        for spec in Catalog.items where spec.group == groups.titleOfSelectedItem {
            fields.addItem(withTitle:spec.label)
            fields.lastItem?.representedObject = spec.key
        }
        refreshField()
    }
    @objc func refreshField() {
        let spec = current
        let look = pending
        let field = look.values[spec.key]!
        value.stringValue = (field as? String) ?? jsonString(field)
        let wish=spec.group=="Northern lights" && stage.northern.enabled
        let shake=look.flag("branchSnow") && look.flag("forest") && look.flag("snowfall") && look.number("snowDriftDepth")>=2.5
        let railway=spec.group=="Railway" && look.flag("railway")
        trainButton.isHidden = !railway
        syncTrain()
        wishButton.isHidden = !wish
        shakeButton.isHidden = railway || wish || !shake
        tip.isHidden = railway || wish || shake
        value.setAccessibilityLabel(spec.label)
        slider.setAccessibilityLabel(spec.label)
        toggle.title = spec.label
        toggle.isHidden = true; slider.isHidden = true; choices.isHidden = true
        paperButton.isHidden = spec.key != "ornaments"
        hint.stringValue = spec.key + (spec.hint.isEmpty ? "" : "\n" + spec.hint)
        func range(_ lo:Double,_ hi:Double) {
            slider.minValue = lo; slider.maxValue = hi
            slider.doubleValue = look.number(spec.key)
            slider.isHidden = false
            hint.stringValue += "  \(lo) – \(hi)"
        }
        switch spec.kind {
        case .toggle: toggle.state = look.flag(spec.key) ? .on : .off; toggle.isHidden = false
        case .number(let a,let b):
            // Double.description gives the shortest round-tripping decimal in
            // the same locale-independent syntax accepted by the text field.
            value.stringValue=String(look.number(spec.key))
            range(a,b)
        case .integer(let a,let b): range(Double(a),Double(b))
        case .option(let options):
            choices.removeAllItems(); choices.addItems(withTitles:options)
            choices.selectItem(withTitle:look.string(spec.key)); choices.isHidden = false
        case .color: value.placeholderString = "Theme color or #RRGGBB"
        case .shape,.palette,.ornaments: value.placeholderString = "JSON array"
        }
    }
    @objc func submitValue() {
        do { set(try current.parse(value.stringValue)) }
        catch { message(String(describing:error),error:true) }
    }
    @objc func resetSelected() { set(current.initial) }
    @objc func toggled() { set(toggle.state == .on) }
    @objc func optionSelected() { if let title = choices.titleOfSelectedItem { set(title) } }
    @objc func adjusted() {
        if case .integer = current.kind { set(Int(slider.doubleValue.rounded())) }
        else { set((slider.doubleValue*1000).rounded()/1000) }
    }
    private func set(_ value:Any) {
        let key = current.key
        if jsonString(value) == jsonString(base.look.values[key]!) { draft.removeValue(forKey:key) }
        else { draft[key] = value }
        reflect()
    }
    func reflect() {
        let next = pending
        flyButton.isHidden = !next.flag("santa")
        stokeButton.isHidden = !next.flag("hearth")
        stage.apply(next)
        stage.frame(0)
        refreshField()
        apply.isEnabled = !draft.isEmpty
        revert.isEnabled = !draft.isEmpty
        if draft.isEmpty {
            picker.selectItem(at:0)
            detail.stringValue = "Live preview • choose a scene or adjust a setting below."
            message("Showing your current settings.")
        } else {
            message("Previewing \(draft.count) setting\(draft.count == 1 ? "" : "s"). \(next.flag("lightsPowered") ? "" : "The menu bar power is off.")")
        }
    }
    @objc func save() {
        guard !draft.isEmpty else { return }
        do {
            base = try store.save(draft,expected:base.revision)
            draft.removeAll()
            didSave?(base)
            reflect()
            message("Saved. Use Undo last edit to restore the previous look.")
        } catch { message(String(describing:error),error:true) }
    }
    @objc func discardDraft() {
        do { base = try store.read(); draft.removeAll(); reflect() }
        catch { message(String(describing:error),error:true) }
    }
    @objc func undoEdit() {
        do {
            base = try store.undo(expected:base.revision)
            draft.removeAll()
            didSave?(base)
            reflect()
            message("Previous settings restored.")
        } catch { message(String(describing:error),error:true) }
    }
}
