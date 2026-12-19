import AppKit
import UniformTypeIdentifiers

extension Knob {
    // Packs can deliberately tune tool strength. Exporting a keepsake should
    // never include incidental brush, push radius or delay preferences.
    var keepsake:Bool { pack && group != "Tools" && key != "eraserRadius" && key != "eraserDelay" }
}

/// A local preset keeps the whole draft. The buttons that move a look to
/// the Workshop or a shareable pack take only its permitted visual settings.
final class KeepsakeWindow:NSWindowController, NSWindowDelegate {
    weak var workshop:WorkshopWindow?
    let original:Look
    let revision:String
    let left:CGImage
    let canvas=NSImageView()
    let selector=NSPopUpButton()
    let name=NSTextField()
    let save=NSButton(title:"Keep preview",target:nil,action:nil)
    let refresh=NSButton(title:"Refresh",target:nil,action:nil)
    let done=NSButton(title:"Close",target:nil,action:nil)
    let accept=NSButton(title:"Try this look",target:nil,action:nil)
    let packButton=NSButton(title:"Save pack…",target:nil,action:nil)
    let printButton=NSButton(title:"Save picture…",target:nil,action:nil)
    let status=NSTextField(wrappingLabelWithString:"")
    let explanation=NSTextField(wrappingLabelWithString:"")
    private(set) var comparison:Data?
    private(set) var target:Object?
    private(set) var fromPreset:String?
    private var sourceDigest:String?

    init(_ host:WorkshopWindow)throws {
        workshop=host
        original=host.pending
        revision=host.base.revision
        left=try KeepsakePrint.photo(original)
        let panel=NSPanel(contentRect:NSRect(x:0,y:0,width:784,height:542),
                          styleMask:[.titled,.closable],backing:.buffered,defer:false)
        panel.title="The Keepsake Box"
        panel.hidesOnDeactivate=false
        panel.isReleasedWhenClosed=false
        super.init(window:panel)
        panel.delegate=self
        func mount(_ view:NSView,_ x:CGFloat,_ y:CGFloat,_ width:CGFloat,_ height:CGFloat) {
            view.frame=CGRect(x:x,y:y,width:width,height:height)
            panel.contentView!.addSubview(view)
        }
        func title(_ text:String,_ x:CGFloat) {
            let label=NSTextField(labelWithString:text)
            label.font = .systemFont(ofSize:12,weight:.semibold)
            mount(label,x,158,350,18)
        }
        func button(_ item:NSButton,_ action:Selector,_ x:CGFloat,_ y:CGFloat,_ width:CGFloat) {
            item.bezelStyle = .rounded
            item.target=self;item.action=action
            mount(item,x,y,width,30)
        }
        mount(canvas,16,194,752,331)
        canvas.imageScaling = .scaleProportionallyUpOrDown
        canvas.setAccessibilityLabel("Two framed pictures comparing your draft with the selected look.")
        title("Save the left picture as a local preset",20)
        title("Compare with a preset or an earlier version",404)
        name.placeholderString="e.g. Snow on Maple Street"
        name.setAccessibilityLabel("New preset name")
        name.target=self;name.action=#selector(keep)
        name.toolTip="Names become short, lowercase IDs. Saving a preset never changes the desktop."
        mount(name,20,126,222,24)
        button(save,#selector(keep),247,123,130)
        selector.setAccessibilityLabel("Comparison")
        selector.target=self;selector.action=#selector(choose)
        mount(selector,402,123,266,29)
        button(refresh,#selector(reload),671,123,98)
        for label in [explanation,status] {
            label.font = .systemFont(ofSize:12)
            label.textColor = .secondaryLabelColor
        }
        mount(explanation,21,79,742,36)
        mount(status,21,51,742,26)
        button(done,#selector(discard),15,14,86)
        button(printButton,#selector(savePicture),333,14,146)
        button(packButton,#selector(savePack),483,14,131)
        button(accept,#selector(use),619,14,150)
        accept.bezelColor = .controlAccentColor
        done.keyEquivalent="\u{1b}"
        list(selected:nil)
    }
    required init?(coder:NSCoder) { fatalError("not used") }
    static func id(_ text:String)throws->String {
        let folded=text.folding(options:[.diacriticInsensitive,.widthInsensitive],locale:Locale(identifier:"en_US_POSIX"))
        let slug=folded.lowercased().replacingOccurrences(of:"[^a-z0-9]+",with:"-",options:.regularExpression)
            .trimmingCharacters(in:CharacterSet(charactersIn:"-"))
        guard Pack.validID(slug) else { throw LightError("invalid_id","Use a name that gives 1–40 letters, numbers or dashes.") }
        return slug
    }
    func report(_ text:String,error:Bool=false) {
        status.stringValue=text
        status.toolTip=text
        status.textColor=error ? .systemRed : .secondaryLabelColor
    }
    func clear() {
        canvas.image=nil
        target=nil;sourceDigest=nil;fromPreset=nil;comparison=nil
        explanation.stringValue=""
        for b in [accept,printButton,packButton] { b.isEnabled=false }
    }
    func list(selected:String?) {
        guard let store=workshop?.store else { return }
        selector.removeAllItems()
        do {
            let ids=try store.names(in:store.presets)
            for id in ids {
                selector.addItem(withTitle:id)
                selector.lastItem?.representedObject="preset:"+id
            }
            if !ids.isEmpty { selector.menu?.addItem(.separator()) }
            for version in Compatibility.releases.dropLast().reversed() {
                selector.addItem(withTitle:"Controls in "+version)
                selector.lastItem?.representedObject="version:"+version
            }
            let pick=selected ?? ids.first.map { "preset:"+$0 } ?? "version:2.0"
            if let item=selector.itemArray.first(where:{ $0.representedObject as? String == pick }) { selector.select(item) }
            choose()
        } catch { clear();report(String(describing:error),error:true) }
    }
    @objc func reload() { list(selected:selector.selectedItem?.representedObject as? String) }

    @objc func choose() {
        clear()
        guard let store=workshop?.store,let item=selector.selectedItem?.representedObject as? String else { return }
        do {
            let rightLabel:String
            let values:Object
            if item.hasPrefix("preset:") {
                let id=String(item.dropFirst(7))
                let snapshot=try store.preset(id)
                sourceDigest=jsonString(snapshot)
                fromPreset=id
                rightLabel=id
                values=Look(snapshot).values
            } else {
                let version=String(item.dropFirst(8))
                let format=try Compatibility(version)
                values=format.projection(original.values)
                rightLabel=version+" controls"
            }
            let appearance=values.filter { Catalog.byKey[$0.key]?.keepsake == true }
            let protected=original.values.filter { Catalog.byKey[$0.key]?.keepsake == false }
            let right=Look(appearance.merging(protected) { _,v in v })
            let changes=Catalog.items.filter { spec in
                spec.keepsake && jsonString(original.values[spec.key]!) != jsonString(right.values[spec.key]!)
            }
            let count=changes.count
            let details=changes.map { $0.label }.joined(separator:", ")
            let groups=Set(changes.map { $0.group }).sorted()
            let summary=groups.prefix(4).joined(separator:", ") + (groups.count>4 ? " and \(groups.count-4) more.":".")
            let start=count==0 ? "Both looks match." : "\(count) visual change\(count==1 ? "" : "s") in \(summary)"
            let limit=fromPreset==nil ? "Both pictures use today’s renderer. The right one uses the older controls." : "Trying this preset keeps your power, tools and sound choices."
            explanation.stringValue=start+" "+limit
            explanation.toolTip=count==0 ? limit:details
            let png=try KeepsakePrint.mount(left,KeepsakePrint.photo(right),left:"Workshop",right:rightLabel)
            canvas.image=NSImage(data:png)
            comparison=png
            target=appearance
            accept.isEnabled=count>0
            packButton.isEnabled=true
            printButton.isEnabled=true
            report("Save a picture of the pair or make a pack from the right. Try it before you apply it.")
        } catch { report(String(describing:error),error:true) }
    }
    @objc func keep() {
        guard let store=workshop?.store else { return }
        do {
            let key=try Self.id(name.stringValue)
            try store.withLock {
                try Documents.privateFolder(store.presets)
                guard try store.names(in:store.presets).count<128 else { throw LightError("limit","The box holds 128 presets.") }
                try Documents.create(original.document,store.presets.appendingPathComponent(key+".json"))
            }
            name.stringValue=""
            list(selected:"preset:"+key)
            if fromPreset==key { report("Saved \(key) locally. This preset also appears in lights preset list.") }
        } catch { report(String(describing:error),error:true) }
    }
    private func verifySource()throws {
        if let fromPreset {
            guard let store=workshop?.store,jsonString(try store.preset(fromPreset))==sourceDigest else {
                throw LightError("conflict","The saved preset changed. Click Refresh to compare it again.")
            }
        }
    }
    func writePack(_ url:URL)throws {
        try verifySource()
        guard let target else { throw LightError("missing","Select a look first.") }
        let title=url.deletingPathExtension().lastPathComponent
        let pack=try Pack(["format":1,"name":title,"id":try Self.id(title),"settings":target])
        try Documents.create(pack.document,url)
        report("Saved \(url.lastPathComponent) with appearance settings only.")
    }
    func writePhoto(_ url:URL)throws {
        guard let comparison else { throw LightError("missing","No comparison available.") }
        try Studio.write(comparison,to:url)
        report("Saved \(url.lastPathComponent).")
    }
    @objc func savePack() { saveOutput(image:false) }
    @objc func savePicture() { saveOutput(image:true) }
    func saveOutput(image:Bool) {
        guard let window else { return }
        let panel=NSSavePanel()
        panel.allowedContentTypes=image ? [.png]:[.json]
        panel.nameFieldStringValue=image ? "Keepsakes.png":"Winter keepsake.json"
        panel.message=image ? "Keep both pictures." : "Save the right-hand look as a new appearance pack. It leaves out power, tools and sound."
        panel.beginSheetModal(for:window) { [weak self] answer in
            guard answer == .OK,let url=panel.url,let self else { return }
            do {
                if image { try self.writePhoto(url) } else { try self.writePack(url) }
            } catch { self.report(String(describing:error),error:true) }
        }
    }
    @objc func use() {
        guard let workshop,let target else { return }
        do {
            try verifySource()
            guard workshop.base.revision==revision,try workshop.store.read().revision==revision,
                  jsonString(workshop.pending.document)==jsonString(original.document) else {
                throw LightError("conflict","The desktop or preview changed. Reopen the box to compare again.")
            }
            let staged=Look(target).values.filter { Catalog.byKey[$0.key]?.keepsake==true }
            try workshop.stageAppearance(staged)
            workshop.picker.selectItem(at:0)
            workshop.detail.stringValue="Previewing a keepsake. Apply to desktop when ready."
            discard()
        } catch { report(String(describing:error),error:true) }
    }
    @objc func discard() {
        if let panel=window,let parent=panel.sheetParent { parent.endSheet(panel) }
        else { window?.orderOut(nil) }
    }
    func windowShouldClose(_ sender:NSWindow)->Bool { discard();return false }
}
