#import <AppKit/AppKit.h>
#import <ScreenSaver/ScreenSaver.h>
#import <QuartzCore/QuartzCore.h>

// Load the *installed fixture bundle*. Observe the native view tree and real paths.
// The window stays offscreen. For delivered FPS run the separate Cadence program.
static void require(BOOL pass, NSString *message) {
    if (!pass) { fprintf(stderr,"FAIL %s\n",message.UTF8String); exit(1); }
}
static void run(NSString *cli,NSArray *args) {
    NSTask *task=[NSTask new];
    task.executableURL=[NSURL fileURLWithPath:cli];
    task.arguments=args;
    task.standardOutput=[NSFileHandle fileHandleWithNullDevice];
    NSError *error=nil;
    require([task launchAndReturnError:&error],error.localizedDescription?:@"Cannot launch lights");
    [task waitUntilExit];
    require(task.terminationStatus==0,@"CLI failed while saver was running");
}
static NSView *findView(NSView *parent,NSString *name) {
    if([NSStringFromClass(parent.class) hasSuffix:name])return parent;
    for(NSView *child in parent.subviews){
        NSView *found=findView(child,name);
        if(found)return found;
    }
    return nil;
}
static CALayer *named(CALayer *parent,NSString *label) {
    for(CALayer *child in parent.sublayers) if([child.name isEqualToString:label]) return child;
    return nil;
}
static void spin(double seconds) {
    [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:seconds]];
}
static NSData *drawLights(NSView *view) {
    NSBitmapImageRep *rep=[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:(NSInteger)view.bounds.size.width
        pixelsHigh:(NSInteger)view.bounds.size.height bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO
        colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext=[NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
    [view drawRect:view.bounds];
    [NSGraphicsContext restoreGraphicsState];
    return [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
}
static CAShapeLayer *weatherPath(CALayer *parent,NSString *wanted) {
    if([parent isKindOfClass:CAShapeLayer.class] && [parent.name isEqualToString:wanted]) {
        CAShapeLayer *shape=(CAShapeLayer*)parent;
        if(shape.path && !CGPathIsEmpty(shape.path)) return shape;
    }
    for(CALayer *child in parent.sublayers) {
        CAShapeLayer *match=weatherPath(child,wanted);
        if(match)return match;
    }
    return nil;
}
static NSInteger paths(NSView *view) {
    NSInteger count=0;
    for(CALayer *layer in view.layer.sublayers)
        if([layer isKindOfClass:CAShapeLayer.class] && ((CAShapeLayer*)layer).path && !CGPathIsEmpty(((CAShapeLayer*)layer).path))count++;
    return count;
}
int main(int argc,char **argv) {
  @autoreleasepool {
    NSString *root=NSProcessInfo.processInfo.environment[@"CHRISTMAS_LIGHTS_HOME"];
    require(argc==3 && root.isAbsolutePath && ![NSFileManager.defaultManager fileExistsAtPath:root],@"Need CLI, saver and unused absolute fixture");
    NSString *cli=@(argv[1]);
    run(cli,@[@"pack",@"apply",@"peppermint-sky"]);
    [NSApplication sharedApplication];
    [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    NSBundle *bundle=[NSBundle bundleWithPath:@(argv[2])];
    NSError *error=nil;
    require([bundle loadAndReturnError:&error],error.localizedDescription?:@"Cannot load saver");
    NSRect rect=NSMakeRect(0,0,720,380);
    NSPanel *panel=[[NSPanel alloc] initWithContentRect:rect styleMask:NSWindowStyleMaskBorderless|NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
    panel.ignoresMouseEvents=YES;
    ScreenSaverView *saver=[[bundle.principalClass alloc] initWithFrame:rect isPreview:YES];
    panel.contentView=saver;
    [saver startAnimation];
    spin(0.45);
    NSView *snow=findView(saver,@"SnowCanvas"), *lights=findView(saver,@".Lights"), *sky=findView(saver,@"HolidayNight");
    require(snow && lights && sky && !snow.hidden && !lights.hidden,@"Fixture pack was not applied to the saver");
    require(paths(snow)>=2,@"No flake paths in loaded saver");
    CAGradientLayer *gradient=(CAGradientLayer*)sky.layer.sublayers.firstObject;
    require([gradient isKindOfClass:CAGradientLayer.class],@"Missing sky gradient");
    NSArray *colors=[gradient.colors copy];
    run(cli,@[@"set",@"snowfall",@"false",@"lightsEdgeMask",@"0",@"skyTop",@"#283878"]);
    spin(1.8);
    require(snow.hidden && lights.hidden && ![colors isEqual:gradient.colors],@"Saver failed to reload CLI settings");
    run(cli,@[@"set",@"snowfall",@"true",@"lightsEdgeMask",@"9",@"snowTool",@"Shovel",@"snowHoldShift",@"false"]);
    [saver stopAnimation];
    [saver startAnimation];
    spin(0.3);
    require(!snow.hidden && !lights.hidden && paths(snow)>=2,@"Restart did not reconstruct the scene");
    [saver setFrameSize:NSMakeSize(500,300)];
    spin(0.25);
    require(snow.bounds.size.width==500 && paths(snow)>=2,@"Saver failed resize");
    run(cli,@[@"pack",@"apply",@"hickory-house"]);
    run(cli,@[@"set",@"poker",@"true",@"fireSound",@"true"]);
    spin(1.85);
    NSView *hearth=findView(saver,@"HearthView");
    require(hearth && !hearth.hidden && [hearth hitTest:NSMakePoint(410,64)]==nil,@"Missing or interactive hearth");
    CALayer *house=hearth.layer.sublayers.firstObject;
    require(house.sublayers.count>=6,@"Missing mantel layers");
    CALayer *flame=house.sublayers[1];
    id image=flame.contents;
    require(image != nil && house.sublayers.lastObject.hidden,@"Missing flames or visible poker");
    spin(0.38);
    [saver animateOneFrame];
    require(flame.contents && flame.contents!=image && house.sublayers.lastObject.hidden,@"Fire froze or poker appeared");
    require(NSClassFromString(@"ChristmasLightsSaver.CracklingFire")==nil,@"Unexpected audio controller");
    run(cli,@[@"set",@"hearth",@"false",@"fireSound",@"false"]);
    spin(1.85);
    require(hearth.hidden,@"Saver ignored fireplace toggle");
    printf("PASS passive live fire animation, hit testing, hidden poker and CLI removal\n");
    run(cli,@[@"pack",@"apply",@"midnight-mail"]);
    run(cli,@[@"set",@"santaArrival",@"0.15",@"santaDuration",@"18"]);
    spin(1.85);
    NSView *village=findView(saver,@"VillageView"), *flight=findView(saver,@"SleighView");
    NSView *street=findView(saver,@"Street");
    require(village && !village.hidden && village.layer.sublayers.count>5,@"Empty village in companion");
    require(street && !street.hidden && street.layer.sublayers.count>=7,@"No walkers in companion");
    require([flight hitTest:NSZeroPoint]==nil && [village hitTest:NSZeroPoint]==nil && [street hitTest:NSZeroPoint]==nil,@"Companion contains an interactive scene");
    CALayer *team=flight.layer.sublayers.firstObject;
    require(flight && !flight.hidden && team && !team.hidden && team.sublayers.count==44,@"Missing Santa, reindeer or stars");
    CAShapeLayer *reins=(CAShapeLayer *)team.sublayers.firstObject;
    require([reins isKindOfClass:CAShapeLayer.class] && reins.path && !CGPathIsEmpty(reins.path),@"Missing moving reins");
    CGFloat firstX=team.position.x;
    CALayer *walker=street.layer.sublayers.lastObject;
    CGFloat walkX=walker.position.x;
    spin(0.46);
    require(fabs(team.position.x-firstX)>5 && fabs(walker.position.x-walkX)>1,@"Frozen sleigh or walker in companion");
    [saver setFrameSize:NSMakeSize(970,420)];
    spin(0.35);
    require(flight.bounds.size.width==970 && village.bounds.size.width==970 && street.bounds.size.width==970,@"Village or flight did not resize");
    run(cli,@[@"set",@"village",@"false",@"santa",@"false"]);
    spin(1.85);
    require(flight.hidden && team.hidden && !team.sublayers.count && village.hidden && !village.layer.sublayers.count && street.hidden,@"Sleigh or village left a lingering layer");
    printf("PASS moving reindeer, lantern walkers, resize, click-through and clean removal in the passive saver\n");
    run(cli,@[@"pack",@"apply",@"red-visitor"]);
    spin(1.85);
    NSView *paper=findView(saver,@"PaperTheatre");
    require(paper && !paper.hidden && paper.layer.sublayers.count==1,@"Cardinal missing from plugin layer");
    require([paper hitTest:NSZeroPoint]==nil,@"Interactive plugin in the saver");
    CALayer *bird=paper.layer.sublayers.firstObject;
    CGPoint start=bird.position;
    require(bird.contents!=nil,@"Missing paper drawing");
    spin(0.5);
    require(!CGPointEqualToPoint(bird.position,start),@"Cardinal did not move");
    run(cli,@[@"pack",@"apply",@"honeymoon"]);
    spin(1.85);
    require(paper.layer.sublayers.count==4 && bird.superlayer==nil,@"Plugin change left unexpected sprites");
    CGFloat star=paper.layer.sublayers[1].position.x;
    spin(0.35);
    require(fabs(paper.layer.sublayers[1].position.x-star)>0.3,@"Shooting star is static");
    run(cli,@[@"set",@"ornaments",@"[]"]);
    spin(1.85);
    require(paper.hidden && !paper.layer.sublayers.count,@"Plugin failed to detach");
    printf("PASS passive paper animation, live CLI change, staggered copies and removal\n");
    run(cli,@[@"pack",@"apply",@"carillon"]);
    run(cli,@[@"set",@"steady",@"true",@"glowOpacity",@"0",@"lightsPowered",@"true"]);
    spin(1.9);
    NSData *bells=drawLights(lights);
    require(bells.length>2000,@"Missing bulb image");
    run(cli,@[@"set",@"bulbPath",@"[]"]);
    spin(1.9);
    NSData *plain=drawLights(lights);
    require(plain.length>2000 && ![bells isEqualToData:plain],@"Changing only the glass outline did not change saver pixels");
    run(cli,@[@"pack",@"apply",@"carillon"]);
    run(cli,@[@"set",@"steady",@"true",@"glowOpacity",@"0"]);
    spin(1.9);
    require([bells isEqualToData:drawLights(lights)],@"The restored outline did not reproduce the original saver pixels");
    printf("PASS passive glass changes and restored pixels in the real saver view\n");
    run(cli,@[@"pack",@"apply",@"winter-gale"]);
    spin(4.5);
    CAShapeLayer *powder=weatherPath(saver.layer,@"Powder on boughs");
    CAShapeLayer *crystal=weatherPath(snow.layer,@"Sixfold snow crystals");
    require(powder && crystal && weatherPath(snow.layer,@"Wind streaks"),@"Missing weather paths in companion");
    CGPathRef early=CGPathCreateCopy(crystal.path);
    spin(0.31);
    require(crystal.path && !CGPathEqualToPath(early,crystal.path),@"Still crystal field in companion");
    CGPathRelease(early);
    [saver setFrameSize:NSMakeSize(800,380)];
    spin(2.35);
    require(powder.superlayer==nil && weatherPath(saver.layer,@"Powder on boughs") && snow.bounds.size.width==800,@"Stale or missing canopy after resize");
    run(cli,@[@"pack",@"apply",@"fir-run"]);
    spin(1.9);
    require(!weatherPath(saver.layer,@"Powder on boughs") && !weatherPath(snow.layer,@"Sixfold snow crystals") && !weatherPath(snow.layer,@"Wind streaks"),@"Switching scenes did not clear weather");
    printf("PASS real passive weather, moving crystal paths, loaded branches, clean resize and return to Fir Run\n");
    run(cli,@[@"pack",@"apply",@"sugarplum-crossing"]);
    spin(4.1);
    CALayer *mixed=flight.layer.sublayers.firstObject;
    require(!village.hidden && !flight.hidden && mixed && !mixed.hidden && !snow.hidden && paper.hidden && hearth.hidden,@"Mixed layers did not appear together");
    require(weatherPath(saver.layer,@"Powder on boughs") && weatherPath(snow.layer,@"Sixfold snow crystals"),@"Missing mixed weather");
    CGFloat originalX=mixed.position.x;
    spin(0.32);
    require(fabs(mixed.position.x-originalX)>3 && [village hitTest:NSZeroPoint]==nil,@"Frozen or interactive mixed scene");
    printf("PASS passive Sugarplum Crossing, animated sleigh above the village, moving weather, no extra overlays\n");
    run(cli,@[@"pack",@"apply",@"borealis"]);
    run(cli,@[@"set",@"meteorRate",@"36",@"meteorSpeed",@"0.68"]);
    spin(1.95);
    NSView *northern=findView(saver,@"NorthernSky");
    require(northern && !northern.hidden && northern.alphaValue==1 && [northern hitTest:NSZeroPoint]==nil,@"Interactive, invisible or translucent sky in the saver");
    CALayer *curtain=nil,*moon=nil,*shower=nil;
    for(CALayer *member in northern.layer.sublayers) {
        if([member.name isEqualToString:@"Aurora curtains"])curtain=member;
        if([member.name isEqualToString:@"Winter moon"])moon=member;
        if([member.name isEqualToString:@"Meteor shower"])shower=member;
    }
    require(curtain.contents && moon.contents && shower && !findView(saver,@"NSButton"),@"The full passive scene failed to load");
    id curtainImage=curtain.contents,moonImage=moon.contents;
    spin(0.32);
    require(curtainImage!=curtain.contents && moonImage==moon.contents,@"Moving rays lost or static moon repeatedly painted");
    BOOL moved=NO;
    for(int i=0;i<110 && !moved;i++) {
        CALayer *stripe=shower.sublayers.firstObject;
        if(stripe) {
            CGPoint old=stripe.position;
            spin(0.09);
            moved=stripe.superlayer && fabs(old.x-stripe.position.x)>1;
        } else spin(0.04);
    }
    require(moved,@"The passive meteor shower did not move");
    run(cli,@[@"set",@"moonPhase",@"0.5",@"auroraSpeed",@"0",@"skyOverlay",@"0.2",@"meteorRate",@"0"]);
    spin(1.85);
    require(moon.contents && moon.contents!=moonImage && !shower.sublayers.count && northern.alphaValue==1,@"Phase, meteor cleanup or desktop-only opacity leaked");
    curtainImage=curtain.contents;
    spin(0.25);
    require(curtainImage==curtain.contents,@"Paused aurora regenerated needlessly");
    [saver setFrameSize:NSMakeSize(1010,450)];
    spin(0.45);
    require(curtain.contents!=curtainImage && curtain.bounds.size.width==1010,@"Aurora failed to resize");
    run(cli,@[@"set",@"moon",@"false",@"aurora",@"false"]);
    spin(1.85);
    require(northern.hidden && !curtain.contents && !moon.contents && !shower.sublayers.count,@"Sky failed to release its layers");
    printf("PASS real saver aurora movement, meteor travel, moon phase, no desktop opacity, pause, resize and cleanup\n");
    run(cli,@[@"pack",@"apply",@"holly-line"]);
    run(cli,@[@"set",@"trainSpeed",@"141",@"stationWait",@"0",@"trainSteam",@"1"]);
    spin(1.85);
    NSView *rail=findView(saver,@"RailwayView");
    require(rail && !rail.hidden && ![rail hitTest:NSZeroPoint] && ![rail respondsToSelector:NSSelectorFromString(@"callTrain")],@"Interactive or missing saver railway");
    CALayer *engine=named(rail.layer,@"Steam locomotive");
    CALayer *rod=named(engine,@"Coupling rod");
    require(engine.contents && rod && named(engine,@"Headlight") && named(rail.layer,@"Clock station").contents && named(rail.layer,@"Platform signal").backgroundColor,@"Missing train or station parts");
    require(named(rail.layer,@"Holiday car 3").contents && !named(rail.layer,@"Holiday car 4"),@"Incorrect number of railway cars");
    for(int attempt=0;attempt<28 && !named(rail.layer,@"Steam");attempt++)spin(0.075);
    CGPoint oldEngine=engine.position,oldRod=rod.position;
    spin(0.17);
    require(engine.position.x>oldEngine.x && !CGPointEqualToPoint(oldRod,rod.position) && named(rail.layer,@"Steam"),@"Static passive engine, rod or steam");
    run(cli,@[@"set",@"trainStation",@"false",@"trainCars",@"7",@"trainDirection",@"Westbound",@"trainSteam",@"0",@"railBridge",@"false"]);
    spin(1.85);
    require(!engine.superlayer && !named(rail.layer,@"Clock station") && named(rail.layer,@"Holiday car 7") && !named(rail.layer,@"Steam"),@"Incomplete train change");
    engine=named(rail.layer,@"Steam locomotive");
    oldEngine=engine.position;
    spin(0.17);
    require(engine.position.x<oldEngine.x,@"Train failed to reverse");
    [saver setFrameSize:NSMakeSize(820,365)];
    spin(0.45);
    require(!engine.superlayer && named(rail.layer,@"Snowbound viaduct").bounds.size.width==820,@"Railway did not resize");
    run(cli,@[@"set",@"railway",@"false"]);
    spin(1.85);
    require(rail.hidden && !rail.layer.sublayers.count,@"Railway did not detach");
    printf("PASS real passive east and west trains, piston, steam, station, car limits, resize and removal\n");
    require(!panel.visible && !findView(saver,@"NSButton"),@"Saver exposed UI");
    [saver stopAnimation];
    printf("PASS loaded saver preview, snow paths, edge + sky reload by CLI, stop/start, resize, no visible controls\n");
  }
  return 0;
}
