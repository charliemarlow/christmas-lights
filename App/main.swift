import AppKit
import QuartzCore

if URL(fileURLWithPath:CommandLine.arguments[0]).lastPathComponent == "lights" {
    CLI.main(Array(CommandLine.arguments.dropFirst()))
}
if CommandLine.arguments.dropFirst().first == "--cli" {
    CLI.main(Array(CommandLine.arguments.dropFirst(2)))
}
if CommandLine.arguments.dropFirst().first == "--check-workshop" {
    do { try AppChecks.run(); exit(0) }
    catch {
        FileHandle.standardError.write(Data(("FAIL " + String(describing:error) + "\n").utf8))
        exit(1)
    }
}
if CommandLine.arguments.contains("--test-screen-saver-button") {
    let _ = NSApplication.shared
    let controller = Controller()
    var launched: URL?
    controller.launchScreenSaver = { url, completion in
        launched = url
        completion(nil)
    }
    controller.buildPreferencesForTest()
    func buttons(_ view: NSView) -> [NSButton] {
        (view as? NSButton).map { [$0] } ?? view.subviews.flatMap(buttons)
    }
    let view = controller.preferences.contentViewController!.view
    let matches = buttons(view).filter { $0.title == "Start Screen Saver" }
    precondition(matches.count == 1 && matches[0].isEnabled)
    let button = matches[0]
    precondition(button.superview!.bounds.contains(button.frame))
    let neighbors = button.superview!.subviews.filter { $0 is NSButton && $0 !== button }
    precondition(!neighbors.contains { $0.frame.intersects(button.frame) })
    button.performClick(nil)
    precondition(launched == Controller.screenSaverEngine)
    let engine = Controller.screenSaverEngine.appendingPathComponent("Contents/MacOS/ScreenSaverEngine")
    precondition(FileManager.default.isExecutableFile(atPath: engine.path))
    print("Passed: native button targeted the expected engine URL. Launch was intercepted.")
    exit(0)
}
if CommandLine.arguments.contains("--self-test") {
    let range = (0..<860).map { Lights.heat(time:Double($0) / 20, bulb:7, side:0) }
    let other = (0..<860).map { Lights.heat(time:Double($0) / 20, bulb:8, side:0) }
    precondition(range.min()! > 0 && range.min()! < 0.45 && range.max()! > 0.99)
    precondition(zip(range, other).filter { abs($0 - $1) > 0.25 }.count > 40)
    let silhouettes = BulbShape.allCases.map { $0.path().boundingBox }
    precondition(Set(silhouettes.map { $0.height }).count == 3)
    precondition(BulbShape.allCases.allSatisfy { !$0.path().isEmpty })
    var cord = CordPhysics(hold:0.50)
    cord.layout(CGRect(x:0,y:0,width:800,height:600))
    let radius:CGFloat = 76, travel:CGFloat = 45
    let pointer = CGPoint(x:400,y:590)
    for frame in 0..<30 {
        _ = cord.tick(previous:pointer,current:pointer,now:Double(frame)/60,radius:radius,travel:travel)
    }
    let displaced = cord.displacement(side:0,fraction:0.5)
    precondition(displaced.dy > 40 && abs(displaced.dx) < 0.01)
    precondition(abs(cord.displacement(side:0,fraction:0.05).dy) < 0.1)
    for frame in 30..<55 {
        _ = cord.tick(previous:nil,current:nil,now:Double(frame)/60,radius:radius,travel:travel)
    }
    precondition(cord.displacement(side:0,fraction:0.5).dy > 40)
    for frame in 55..<150 {
        _ = cord.tick(previous:nil,current:nil,now:Double(frame)/60,radius:radius,travel:travel)
    }
    precondition(abs(cord.displacement(side:0,fraction:0.5).dy) < 0.02)
    let corner = CGPoint(x:790,y:591)
    for frame in 150..<175 {
        _ = cord.tick(previous:nil,current:corner,now:Double(frame)/60,radius:radius,travel:travel)
    }
    let fromTop = cord.displacement(side:0,fraction:1)
    let fromRight = cord.displacement(side:1,fraction:0)
    precondition(fromTop == fromRight && fromTop.dx > 20 && fromTop.dy > 20)
    var swiftSwipe = CordPhysics()
    swiftSwipe.layout(CGRect(x:0,y:0,width:800,height:600))
    _ = swiftSwipe.tick(previous:CGPoint(x:200,y:500),current:CGPoint(x:600,y:680),now:1,radius:24,travel:45)
    precondition(swiftSwipe.displacement(side:0,fraction:0.5).dy > 0)
    let noTop = ScreenEdge.allMask ^ ScreenEdge.top.bit
    precondition(!ScreenEdge.top.isEnabled(in:noTop))
    precondition([ScreenEdge.left,.bottom,.right].allSatisfy { $0.isEnabled(in:noTop) })
    precondition(!ScreenEdge.menuOrder.contains { $0.isEnabled(in:0) })
    for mask in 0...ScreenEdge.allMask {
        for edge in ScreenEdge.menuOrder {
            let toggled = mask ^ edge.bit
            precondition(edge.isEnabled(in:mask) != edge.isEnabled(in:toggled))
            precondition(ScreenEdge.menuOrder.filter { $0 != edge }.allSatisfy {
                $0.isEnabled(in:mask) == $0.isEnabled(in:toggled)
            })
        }
    }
    var sides = EdgeMotion()
    sides.set(noTop,animated:true)
    _ = sides.step(1.0/60)
    precondition(sides.powers[0].warmth < 1 && sides.powers[0].slide == 0)
    precondition(sides.powers[1].warmth == 1 && sides.powers[1].slide == 0)
    for _ in 0..<60 { _ = sides.step(1.0/60) }
    precondition(sides.powers[0].stowed && !sides.powers[1].stowed)
    let shifts = sides.shifts(global:0,travel:65)
    let topRightFromTop = EdgeMotion.offset(side:0,fraction:1,length:780,shifts:shifts)
    let topRightFromSide = EdgeMotion.offset(side:1,fraction:0,length:580,shifts:shifts)
    precondition(topRightFromTop == topRightFromSide && topRightFromSide.dy == 65 && topRightFromSide.dx == 0)
    let topLeftFromSide = EdgeMotion.offset(side:3,fraction:1,length:580,shifts:shifts)
    precondition(topLeftFromSide.dy == 65)
    precondition(EdgeMotion.offset(side:1,fraction:0.5,length:580,shifts:shifts) == .zero)
    for mask in 0...15 {
        sides.set(mask,animated:false)
        for global:CGFloat in [0,0.4,1] {
            let d = sides.shifts(global:global,travel:65)
            for side in 0..<4 {
                precondition(EdgeMotion.offset(side:side,fraction:1,length:780,shifts:d) ==
                             EdgeMotion.offset(side:(side+1)%4,fraction:0,length:580,shifts:d))
            }
        }
    }
    sides.set(noTop,animated:false)
    sides.set(ScreenEdge.allMask,animated:true)
    while sides.powers[0].retraction > 0 {
        _ = sides.step(1.0/60)
        precondition(sides.powers[0].warmth == 0)
    }
    for _ in 0..<12 { _ = sides.step(1.0/60) }
    precondition(sides.powers[0].warmth == 1)
    var power = StrandPower(on:true)
    power.on = false
    for _ in 0..<4 { power.step(1.0/60); precondition(power.retraction == 0) }
    precondition(power.warmth > 0 && power.warmth < 1)
    while power.warmth > 0 { power.step(1.0/60); precondition(power.retraction == 0) }
    for _ in 0..<40 { power.step(1.0/60); precondition(power.warmth == 0) }
    precondition(power.stowed && power.slide == 1)
    power.on = true
    while power.retraction > 0 { power.step(1.0/60); precondition(power.warmth == 0) }
    for _ in 0..<20 { power.step(1.0/60) }
    precondition(power.slide == 0 && power.warmth == 1 && !power.stowed)
    power.on = false
    for _ in 0..<17 { power.step(1.0/60) }
    let middle = power.retraction
    precondition(middle > 0 && middle < 1)
    power.on = true
    power.step(1.0/60)
    precondition(power.retraction < middle && power.warmth == 0)
    var settings = SnowSettings()
    settings.values = SnowSettings.sliders.map { $0.3 }
    var snow = SnowField()
    snow.layout(CGSize(width:480,height:300))
    let center = snow.column(240)
    for _ in 0..<25 { precondition(snow.add(2,to:center,cap:SnowField.rows)) }
    for _ in 0..<90 { snow.settle() }
    precondition(snow.mass == 25 && snow.heights[center] < 25 && snow.heights.filter{$0 > 0}.count > 3)
    snow.clear()
    for _ in 0..<3000 { snow.tick(1.0/30,settings:settings,pointer:nil,prior:nil) }
    precondition(snow.mass > 200 && snow.heights.max()! <= Int(settings.values[4]/Double(SnowField.cell)))
    snow.clear()
    for x in (center-40)...(center+40) { for _ in 0..<10 { _ = snow.add(2,to:x,cap:48) } }
    let baseline = snow.mass
    var avalanche=SnowField()
    avalanche.layout(CGSize(width:480,height:300))
    let peak=avalanche.column(240)
    for x in (peak-8)...(peak+8) {
        for _ in 0..<(28-abs(x-peak)*2) { _=avalanche.add(2,to:x,cap:SnowField.rows) }
    }
    let avalancheMass=avalanche.mass,profile=avalanche.heights
    avalanche.avalanche(at:240)
    precondition(avalanche.mass==avalancheMass && avalanche.heights != profile)
    for tool in [SnowTool.shovel,.blower,.broom,.melt] {
        var copy = snow
        copy.work(tool,at:CGPoint(x:270,y:24),from:CGPoint(x:210,y:24),radius:45,dt:0.06)
        precondition(copy.heights != snow.heights)
        if tool == .melt { precondition(copy.mass < baseline && copy.airborne.isEmpty) }
        else {
            precondition(copy.mass == baseline && !copy.airborne.isEmpty)
            if tool == .blower { precondition(copy.airborne.allSatisfy { $0.vx >= 165 }) }
            if tool == .broom { precondition(copy.airborne.allSatisfy { $0.vy <= 45 }) }
        }
    }
    snow.clear()
    settings.values[4] = 0
    for _ in 0..<800 { snow.tick(1.0/30,settings:settings,pointer:nil,prior:nil) }
    precondition(snow.mass == 0 && !snow.flakes.isEmpty)
    precondition(LightsTheme.elicit.palette != LightsTheme.classic.palette)
    print("Passed: connected edge motion, power order, snow accumulation and shoveling, and distinct palettes.")
    exit(0)
}
let app = NSApplication.shared
let controller = Controller()
app.setActivationPolicy(.accessory)
app.delegate = controller
app.run()
