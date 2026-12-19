import AppKit
import UniformTypeIdentifiers

final class MixerWindow:NSWindowController,NSWindowDelegate {
    weak var workshop:WorkshopWindow?
    let original:Look
    let revision:String
    let stage=HolidayStage(frame:CGRect(x:16,y:314,width:796,height:260))
    private var timer:Timer?
    private var last=0.0
    private(set) var catalog=[String:PackFile]()
    private(set) var menus=[String:NSPopUpButton]()
    private(set) var result:SceneRecipe.Result?
    private(set) var problem:String?
    private(set) var layers=[String:String]()
    private(set) var overrides=Object()
    private(set) var savedPins=[String:String]()
    private let detail=NSTextField(wrappingLabelWithString:"")
    private let status=NSTextField(wrappingLabelWithString:"")
    let closeButton=NSButton(title:"Close",target:nil,action:nil)
    let loadButton=NSButton(title:"Open recipe…",target:nil,action:nil)
    let recipeButton=NSButton(title:"Save recipe…",target:nil,action:nil)
    let buildButton=NSButton(title:"Save pack…",target:nil,action:nil)
    let reset=NSButton(title:"Reset",target:nil,action:nil)
    let refresh=NSButton(title:"Refresh",target:nil,action:nil)
    let accept=NSButton(title:"Try in Workshop",target:nil,action:nil)
    let example=NSButton(title:"Try an example",target:nil,action:nil)
    let dropOverrides=NSButton(title:"Clear overrides",target:nil,action:nil)

    init(_ host:WorkshopWindow)throws {
        workshop=host
        original=host.pending
        revision=host.base.revision
        let panel=NSPanel(contentRect:NSRect(x:0,y:0,width:828,height:590),styleMask:[.titled,.closable],backing:.buffered,defer:false)
        panel.title="Scene mixer"
        panel.hidesOnDeactivate=false
        panel.isReleasedWhenClosed=false
        super.init(window:panel)
        panel.delegate=self
        func mount(_ v:NSView,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat) {
            v.frame=NSRect(x:x,y:y,width:w,height:h)
            panel.contentView!.addSubview(v)
        }
        func action(_ b:NSButton,_ s:Selector,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat) {
            b.bezelStyle = .rounded
            b.target=self;b.action=s
            mount(b,x,y,w,29)
        }
        stage.layer?.masksToBounds=true
        stage.layer?.cornerRadius=8
        panel.contentView!.addSubview(stage)
        for (i,layer) in SceneRecipe.layers.enumerated() {
            let x=CGFloat(i%4)*201+16,y=CGFloat(2-i/4)*52+98
            let title=NSTextField(labelWithString:layer.title)
            title.font = .systemFont(ofSize:12,weight:.semibold)
            title.toolTip=layer.keys.joined(separator:", ")
            mount(title,x+4,y+25,185,17)
            let picker=NSPopUpButton()
            picker.setAccessibilityLabel(layer.title)
            picker.target=self;picker.action=#selector(choose(_:))
            picker.tag=i
            picker.toolTip="Changing this menu replaces the recipe overrides for this layer. Other layers stay as they are."
            mount(picker,x,y,192,26)
            menus[layer.id]=picker
        }
        action(example,#selector(exampleScene),446,266,165)
        detail.font = .systemFont(ofSize:12,weight:.medium)
        mount(detail,20,261,418,40)
        action(refresh,#selector(reload),615,266,97)
        action(reset,#selector(clear),714,266,94)
        status.font = .systemFont(ofSize:12)
        mount(status,20,50,618,39)
        action(dropOverrides,#selector(removeOverrides),650,60,156)
        action(closeButton,#selector(discard),12,13,78)
        action(loadButton,#selector(openRecipe),195,13,138)
        action(recipeButton,#selector(saveRecipe),336,13,145)
        action(buildButton,#selector(savePack),485,13,132)
        action(accept,#selector(use),622,13,191)
        accept.bezelColor = .controlAccentColor
        closeButton.keyEquivalent="\u{1b}"
        try buildMenus()
        update()
        last=ProcessInfo.processInfo.systemUptime
        timer=Timer.scheduledTimer(withTimeInterval:1.0/30,repeats:true){ [weak self] _ in self?.animate() }
    }
    required init?(coder:NSCoder) { fatalError("not used") }
    deinit { timer?.invalidate() }
    var animating:Bool { timer?.isValid == true }
    func animate() {
        guard window?.isVisible==true else { return }
        let now=ProcessInfo.processInfo.systemUptime
        stage.frame(min(0.065,now-last))
        last=now
    }
    private func report(_ text:String,error:Bool=false) {
        problem=error ? text:nil
        status.stringValue=text;status.toolTip=text
        status.textColor=error ? .systemRed:.secondaryLabelColor
    }
    private func buildMenus()throws {
        guard let store=workshop?.store else { return }
        var next=[String:PackFile]()
        for id in try store.packIDs() { if let file=try? store.packFile(id) { next[id]=file } }
        catalog=next
        let names=Dictionary(grouping:next.values,by:{ $0.item.name }).mapValues(\.count)
        let order=next.keys.sorted()
        for layer in SceneRecipe.layers {
            guard let menu=menus[layer.id] else { continue }
            menu.removeAllItems()
            func add(_ title:String,_ key:String) {
                let row=NSMenuItem(title:title,action:nil,keyEquivalent:"")
                row.representedObject=key
                row.toolTip=key
                menu.menu?.addItem(row)
            }
            add("Keep preview","")
            add("Factory defaults","@default")
            if layer.off != nil { add("Turn off","@off") }
            menu.menu?.addItem(.separator())
            for key in order {
                guard let pack=catalog[key],!layer.select(pack.item.settings).isEmpty else { continue }
                var name=pack.item.name
                if (names[name] ?? 0)>1 { name+=" (\(key))" }
                add(name,key)
            }
        }
        syncMenus()
    }
    private func syncMenus() {
        for (id,menu) in menus {
            let source=layers[id] ?? ""
            if let row=menu.itemArray.first(where:{ $0.representedObject as? String==source }) { menu.select(row) }
            else {
                let missing=NSMenuItem(title:"Missing • \(source)",action:nil,keyEquivalent:"")
                missing.representedObject=source;missing.isEnabled=false
                menu.menu?.addItem(missing);menu.select(missing)
            }
        }
    }
    private func recipe(id:String="mixer",title:String="Workshop mix")throws->SceneRecipe {
        try SceneRecipe(name:title,id:id,choices:layers,settings:overrides)
    }
    private func update() {
        dropOverrides.isHidden=overrides.isEmpty
        dropOverrides.toolTip=overrides.keys.sorted().joined(separator:", ")
        result=nil
        for b in [accept,buildButton,recipeButton] { b.isEnabled=false }
        guard let store=workshop?.store else { return }
        if layers.isEmpty {
            detail.stringValue="Choose a pack for any layer. Keep preview leaves that part of your draft alone."
            stage.apply(original);stage.frame(0)
            report("A recipe remembers which packs you picked. A pack contains a copy of the settings.")
            return
        }
        do {
            let draft=try recipe()
            let resolved=try draft.resolve(store)
            for (id,rev) in resolved.pins {
                if catalog[id]?.revision != rev || (savedPins[id] != nil && savedPins[id] != rev) {
                    throw LightError("source_changed","\(id) changed. Click Refresh to see the new version before using it.")
                }
            }
            let look=Look(original.values.merging(resolved.pack.settings){ _,value in value })
            _=try Documents.encoded(look.document)
            stage.apply(look);stage.frame(0)
            result=resolved
            savedPins=resolved.pins
            let reportData=resolved.report(over:original)
            let warnings=reportData["notices"] as? [String] ?? []
            let count=(reportData["changed"] as? [String])?.count ?? 0
            detail.stringValue="\(layers.count) selected · \(resolved.pins.count) source packs · \(count) changes to the preview" +
                (overrides.isEmpty ? "" : " · \(overrides.count) overrides")
            detail.toolTip=resolved.origins.keys.sorted().map{"\($0) ← \(resolved.origins[$0]!)"}.joined(separator:"\n")
            for b in [accept,buildButton,recipeButton] { b.isEnabled=true }
            let tip=overrides.isEmpty ? "Only the selected settings are included. Apply the result in the Workshop." :
                "Changing a menu clears the overrides for that layer. Apply the result in the Workshop."
            report(warnings.first ?? tip)
        } catch {
            detail.stringValue="The picture is the last valid preview. Resolve the source before saving."
            report(String(describing:error),error:true)
        }
    }
    @objc func choose(_ sender:NSPopUpButton) {
        guard SceneRecipe.layers.indices.contains(sender.tag),
              let source=sender.selectedItem?.representedObject as? String else { return }
        let layer=SceneRecipe.layers[sender.tag]
        let id=layer.id
        if source != (layers[id] ?? "") {
            for key in layer.keys { overrides.removeValue(forKey:key) }
        }
        if source.isEmpty { layers.removeValue(forKey:id) }
        else { layers[id]=source }
        update()
    }
    @objc func removeOverrides() { overrides.removeAll();update() }
    @objc func reload() {
        do { try buildMenus();savedPins.removeAll();update() }
        catch { report(String(describing:error),error:true) }
    }
    @objc func clear() {
        layers.removeAll();overrides.removeAll();savedPins.removeAll()
        syncMenus()
        stage.reset();update()
    }
    @objc func exampleScene() {
        guard let recipe=try? SceneRecipe.example(id:"sugarplum-crossing") else { return }
        layers=recipe.choices
        overrides=recipe.overrides
        savedPins.removeAll()
        syncMenus()
        stage.reset();update()
    }
    func read(_ url:URL)throws {
        let recipe=try SceneRecipe(Documents.load(url))
        layers=recipe.choices;overrides=recipe.overrides;savedPins=recipe.pins
        syncMenus()
        update()
    }
    @objc func openRecipe() {
        guard let window else { return }
        let panel=NSOpenPanel()
        panel.allowedContentTypes=[.json]
        panel.allowsMultipleSelection=false
        panel.canChooseDirectories=false
        panel.message="Choose a mix/1 recipe. Install its source packs first."
        panel.beginSheetModal(for:window) { [weak self] answer in
            guard let self,answer == .OK,let file=panel.url else { return }
            do { try self.read(file) }
            catch { self.report(String(describing:error),error:true) }
        }
    }
    private func checked(_ draft:SceneRecipe)throws->SceneRecipe.Result {
        guard let old=result,let store=workshop?.store else { throw LightError("missing","Choose a valid layer first.") }
        let next=try draft.resolve(store)
        guard next.pins==old.pins && jsonString(next.pack.settings)==jsonString(old.pack.settings) else {
            throw LightError("source_changed","A source changed. Click Refresh and review the new preview.")
        }
        return next
    }
    func write(_ url:URL,recipeOnly:Bool)throws {
        let name=url.deletingPathExtension().lastPathComponent
        let draft=try recipe(id:KeepsakeWindow.id(name),title:name)
        let built=try checked(draft)
        let document=try recipeOnly ? draft.encoded(pinning:built.pins):built.pack.document
        try Documents.create(document,url)
        report(recipeOnly ? "Saved a recipe. Keep its source packs installed." : "Saved a standalone pack. Install it from the Workshop.")
    }
    @objc func saveRecipe() { export(true) }
    @objc func savePack() { export(false) }
    private func export(_ isRecipe:Bool) {
        guard let window else { return }
        let panel=NSSavePanel()
        panel.allowedContentTypes=[.json]
        panel.nameFieldStringValue=isRecipe ? "Winter recipe.json":"My winter scene.json"
        panel.message=isRecipe ? "Save source IDs, revisions and your overrides." : "Save appearance settings without source references."
        panel.beginSheetModal(for:window) { [weak self] answer in
            guard let self,answer == .OK,let file=panel.url else { return }
            do { try self.write(file,recipeOnly:isRecipe) }
            catch { self.report(String(describing:error),error:true) }
        }
    }
    @objc func use() {
        guard let workshop else { return }
        do {
            let draft=try recipe()
            let value=try checked(draft)
            guard workshop.base.revision==revision,try workshop.store.read().revision==revision,
                  jsonString(workshop.pending.document)==jsonString(original.document) else {
                throw LightError("conflict","The desktop or draft changed. Save the mix or return to the Workshop to review.")
            }
            try workshop.stageAppearance(value.pack.settings)
            workshop.picker.selectItem(at:0)
            workshop.detail.stringValue="Previewing your mix. Apply to desktop when ready."
            discard()
        } catch { report(String(describing:error),error:true) }
    }
    @objc func discard() {
        timer?.invalidate();timer=nil
        if let panel=window,let parent=panel.sheetParent { parent.endSheet(panel) }
        else { window?.orderOut(nil) }
    }
    func windowShouldClose(_ sender:NSWindow)->Bool { discard();return false }
}
