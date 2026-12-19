import AppKit
import ImageIO
import UniformTypeIdentifiers

/// Hold the encoded movie while the user chooses a still. Both commands
/// save the pixels being previewed, without re-running a random simulation.
final class FilmReel {
    let bytes:Data
    let spec:Film
    let source:CGImageSource
    init(_ bytes:Data,_ spec:Film) throws {
        guard let raw=CGImageSourceCreateWithData(bytes as CFData,nil),CGImageSourceGetCount(raw)==spec.count else {
            throw LightError("film_decode","The preview did not contain the expected frames.")
        }
        self.bytes=bytes
        self.spec=spec
        source=raw
    }
    func read(_ index:Int) throws -> CGImage {
        guard index>=0,index<spec.count,
              let frame=CGImageSourceCreateImageAtIndex(source,index,[kCGImageSourceShouldCache:false] as CFDictionary),
              frame.width==spec.width,frame.height==spec.height else {
            throw LightError("film_decode","Could not decode frame \(index+1).")
        }
        return frame
    }
    func framePNG(_ index:Int) throws -> Data {
        guard let data=NSBitmapImageRep(cgImage:try read(index)).representation(using:.png,properties:[:]) else {
            throw LightError("film_decode","Cannot prepare the picture.")
        }
        return data
    }
}

final class FilmWindow:NSWindowController, NSWindowDelegate {
    let look:Look
    private(set) var reel:FilmReel?
    private(set) var task:Process?
    private(set) var workingFolder:URL?
    private(set) var position=0
    private var timer:Timer?
    private var origin=0.0
    let make=NSButton(title:"Make preview",target:nil,action:nil)
    let save=NSButton(title:"Save loop…",target:nil,action:nil)
    let still=NSButton(title:"Save frame…",target:nil,action:nil)
    let closeButton=NSButton(title:"Done",target:nil,action:nil)
    let play=NSButton(title:"Play",target:nil,action:nil)
    let frameView=NSImageView()
    let scrub=NSSlider(value:0,minValue:0,maxValue:1,target:nil,action:nil)
    let status=NSTextField(wrappingLabelWithString:"")
    let marker=NSTextField(labelWithString:"")
    let start=NSPopUpButton(),duration=NSPopUpButton(),fps=NSPopUpButton(),size=NSPopUpButton()
    private let spinner=NSProgressIndicator()
    static let sizes=[(480,270),(640,360),(820,302),(960,540)]
    static let rates=[6,10,12,15,20,24,30]
    var playing:Bool { timer != nil }
    var busy:Bool { task != nil }
    init(look:Look,poster:Data?) {
        self.look=look
        let panel=NSPanel(contentRect:NSRect(x:0,y:0,width:660,height:528),styleMask:[.titled,.closable],backing:.buffered,defer:false)
        panel.title="Moving postcards"
        panel.isReleasedWhenClosed=false
        panel.hidesOnDeactivate=false
        super.init(window:panel)
        panel.delegate=self
        let root=panel.contentView!
        func put(_ v:NSView,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat) {
            v.frame=NSRect(x:x,y:y,width:w,height:h)
            root.addSubview(v)
        }
        func button(_ item:NSButton,_ action:Selector,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat) {
            item.target=self;item.action=action;item.bezelStyle = .rounded
            put(item,x,y,w,30)
        }
        let well=NSView()
        well.wantsLayer=true
        well.layer?.backgroundColor=Ink.rgb(0x081425)
        well.layer?.cornerRadius=9
        put(well,20,234,620,276)
        frameView.imageScaling = .scaleProportionallyUpOrDown
        frameView.image=poster.flatMap { NSImage(data:$0) }
        frameView.setAccessibilityLabel("Preview of this moving postcard")
        put(frameView,28,242,604,260)
        button(play,#selector(toggle),14,192,90)
        scrub.isContinuous=true
        scrub.target=self; scrub.action = #selector(seek)
        scrub.setAccessibilityLabel("Choose a frame")
        put(scrub,112,195,405,24)
        put(marker,524,198,116,18)
        marker.font = .monospacedDigitSystemFont(ofSize:12,weight:.medium)
        marker.alignment = .right
        func popup(_ control:NSPopUpButton,_ title:String,_ names:[String],_ index:Int,_ x:CGFloat,_ width:CGFloat) {
            let label=NSTextField(labelWithString:title)
            label.font = .systemFont(ofSize:12,weight:.semibold)
            label.textColor = .secondaryLabelColor
            put(label,x+4,161,width-7,17)
            control.addItems(withTitles:names)
            control.selectItem(at:index)
            control.setAccessibilityLabel(title)
            control.target=self
            control.action = #selector(changed)
            put(control,x,128,width,28)
        }
        popup(start,"Start at",(0...30).map { "\($0) s" },3,16,126)
        popup(duration,"Length",(1...8).map { "\($0) s" },2,145,128)
        popup(fps,"Frame rate",Self.rates.map { "\($0) fps" },2,276,131)
        popup(size,"Picture size",Self.sizes.map { "\($0.0) × \($0.1) pixels" },0,410,234)
        spinner.style = .spinning
        spinner.controlSize = .small
        spinner.isDisplayedWhenStopped=false
        put(spinner,21,91,18,18)
        status.font = .systemFont(ofSize:12)
        put(status,20,71,620,46)
        let divider=NSBox()
        divider.boxType = .separator
        put(divider,20,62,620,1)
        button(make,#selector(render),14,17,153)
        button(still,#selector(saveStill),223,17,139)
        button(save,#selector(saveMovie),365,17,143)
        button(closeButton,#selector(finish),524,17,121)
        closeButton.keyEquivalent="\u{1b}"
        save.keyEquivalent="s";save.keyEquivalentModifierMask=[.command]
        still.toolTip="Save exactly the picture shown above as a still PNG."
        save.toolTip="Save the silent animation to a new PNG. It loops in a compatible viewer."
        refresh()
        panel.center()
    }
    required init?(coder:NSCoder){ fatalError("not used") }
    func spec() throws -> Film {
        let (w,h)=Self.sizes[size.indexOfSelectedItem]
        return try Film(start:Double(start.indexOfSelectedItem),duration:duration.indexOfSelectedItem+1,
                        fps:Self.rates[fps.indexOfSelectedItem],width:w,height:h)
    }
    @objc func changed() {
        guard !busy else { return }
        pause()
        reel=nil
        position=0
        refresh()
    }
    func refresh(_ error:String?=nil) {
        let ready=reel != nil && !busy
        for control:NSControl in [start,duration,fps,size] { control.isEnabled = !busy }
        for control:NSControl in [scrub,still,save,play] { control.isEnabled=ready }
        status.textColor=error==nil ? .labelColor:.systemRed
        make.title=busy ? "Stop":"Make preview"
        make.isEnabled=true
        status.frame.origin.x=busy ? 48:20
        status.frame.size.width=busy ? 585:620
        if busy { spinner.startAnimation(nil) } else { spinner.stopAnimation(nil) }
        if !ready { marker.stringValue=""; scrub.doubleValue=0 }
        do {
            let film=try spec()
            if busy {
                status.stringValue="Drawing \(film.count) frames locally. The Workshop stays unchanged."
            } else if let reel {
                let size=ByteCountFormatter.string(fromByteCount:Int64(reel.bytes.count),countStyle:.file)
                status.stringValue="\(size)   •   Silent animated PNG. Drag the timeline to pick one frame or save the whole loop."
            } else {
                status.stringValue="Make a fresh \(film.count)-frame loop from your Workshop settings. No screen or sound is recorded."
            }
        } catch {
            status.textColor = .systemRed
            status.stringValue=String(describing:error)
            make.isEnabled=false
        }
        if let error { status.stringValue=error }
    }

    @objc func render() {
        if busy { cancelWork(); return }
        pause()
        reel=nil
        let root=FileManager.default.temporaryDirectory.appendingPathComponent("ChristmasFilm-"+UUID().uuidString)
        do {
            let plan=try spec()
            try Documents.privateFolder(root)
            // The worker never receives menu, pointer or sound preferences.
            let scene=look.values.filter { $0.key=="lightsPowered" || Catalog.byKey[$0.key]?.pack==true }
            try Documents.create(["format":1,"settings":scene],root.appendingPathComponent("settings.json"))
            let file=root.appendingPathComponent("postcard.png")
            let worker=Process()
            worker.executableURL=HolidayResources.bundle.bundleURL.appendingPathComponent("Contents/MacOS/lights")
            worker.environment=["CHRISTMAS_LIGHTS_HOME":root.path]
            worker.arguments=["film",file.path,"--at",String(plan.start),"--duration",String(plan.duration),
                              "--fps",String(plan.fps),"--width",String(plan.width),"--height",String(plan.height)]
            worker.standardInput=FileHandle.nullDevice
            worker.standardOutput=FileHandle.nullDevice
            let diagnostic=root.appendingPathComponent("error.json")
            try Documents.createBytes(Data(),diagnostic)
            let errors=try FileHandle(forWritingTo:diagnostic)
            defer { try? errors.close() }
            worker.standardError=errors
            worker.qualityOfService = .userInitiated
            worker.terminationHandler={ [weak self] process in
                DispatchQueue.main.async {
                    defer { try? FileManager.default.removeItem(at:root) }
                    guard let self,process === self.task else { return }
                    self.task=nil
                    self.workingFolder=nil
                    do {
                        guard process.terminationStatus==0 else {
                            let doc=try? Documents.load(diagnostic)
                            let error=doc?["error"] as? Object
                            throw LightError("film_worker",error?["message"] as? String ?? "The renderer stopped. Try a smaller clip.")
                        }
                        let movie=try FilmReel(Data(contentsOf:file),plan)
                        self.reel=movie
                        self.scrub.maxValue=Double(plan.count-1)
                        try self.showFrame(0)
                        self.refresh()
                        if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion { self.toggle() }
                    } catch {
                        self.reel=nil
                        self.refresh(String(describing:error))
                    }
                }
            }
            try worker.run()
            task=worker
            workingFolder=root
            refresh()
        } catch {
            try? FileManager.default.removeItem(at:root)
            refresh(String(describing:error))
        }
    }
    private func cancelWork() {
        guard let job=task else { return }
        task=nil
        workingFolder=nil
        if job.isRunning { job.terminate() }
        refresh()
        status.stringValue="Preview stopped. No postcard was saved."
    }
    func showFrame(_ index:Int) throws {
        guard let reel else { throw LightError("film_missing","Make a preview first.") }
        let image=try reel.read(index)
        frameView.image=NSImage(cgImage:image,size:.zero)
        position=index
        marker.stringValue="\(index+1) / \(reel.spec.count)"
        scrub.integerValue=index
    }
    private func pause() {
        timer?.invalidate()
        timer=nil
        play.title="Play"
    }
    @objc func toggle() {
        if playing { pause(); return }
        guard let reel else { return }
        let fps=Double(reel.spec.fps)
        origin=ProcessInfo.processInfo.systemUptime-Double(position)/fps
        let loop=Timer(timeInterval:1.0/fps,repeats:true) { [weak self] timer in
            guard let self,let movie=self.reel else { timer.invalidate(); return }
            let next=Int((ProcessInfo.processInfo.systemUptime-self.origin)*fps+0.1)%movie.spec.count
            guard next != self.position else { return }
            do { try self.showFrame(next) }
            catch { self.pause(); self.refresh(String(describing:error)) }
        }
        timer=loop
        play.title="Pause"
        RunLoop.main.add(loop,forMode:.common)
    }
    @objc func seek() {
        pause()
        do { try showFrame(Int(scrub.doubleValue.rounded())) }
        catch { refresh(String(describing:error)) }
    }
    func write(to file:URL,frameOnly:Bool) throws {
        guard let reel else { throw LightError("film_missing","Make a preview first.") }
        try Studio.write(frameOnly ? reel.framePNG(position) : reel.bytes,to:file)
    }
    private func savePanel(frameOnly:Bool) {
        guard let window,reel != nil else { return }
        pause()
        let panel=NSSavePanel()
        panel.allowedContentTypes=[.png]
        panel.nameFieldStringValue=frameOnly ? "Christmas frame \(position+1).png":"Moving postcard.png"
        panel.message=frameOnly ? "Save this picture to a new file.":"Save a new animated PNG. A viewer without animation support shows the first frame."
        panel.beginSheetModal(for:window) { [weak self] result in
            guard result == .OK, let file=panel.url,let self else { return }
            do {
                try self.write(to:file,frameOnly:frameOnly)
                self.refresh()
                self.status.stringValue="Saved \(file.lastPathComponent)."
            } catch { self.refresh(String(describing:error)) }
        }
    }
    @objc func saveMovie() { savePanel(frameOnly:false) }
    @objc func saveStill() { savePanel(frameOnly:true) }
    @objc func finish() {
        pause()
        cancelWork()
        if let window {
            if let parent=window.sheetParent { parent.endSheet(window) }
            else { window.orderOut(nil) }
        }
    }
    func windowWillClose(_ notification:Notification) { pause(); cancelWork() }
}
