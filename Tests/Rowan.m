// Watch the paper actor, not the snow field. Use only an isolated CLI and
// passive preview. No system saver, global pointer events or screen captures.
#import <AppKit/AppKit.h>
#import <ScreenSaver/ScreenSaver.h>
#import <QuartzCore/QuartzCore.h>

static void check(BOOL valid, NSString *message) {
    if (!valid) { fprintf(stderr, "FAIL %s\n", message.UTF8String); exit(1); }
}

static void command(NSString *cli, NSArray<NSString *> *args) {
    NSTask *task = [NSTask new];
    task.executableURL = [NSURL fileURLWithPath:cli];
    task.arguments = args;
    task.standardOutput = NSFileHandle.fileHandleWithNullDevice;
    NSError *error = nil;
    check([task launchAndReturnError:&error], error.localizedDescription ?: @"CLI unavailable");
    [task waitUntilExit];
    check(task.terminationStatus == 0, @"CLI operation failed");
}

static NSView *theatre(NSView *view) {
    if ([NSStringFromClass(view.class) hasSuffix:@".PaperTheatre"]) return view;
    for (NSView *child in view.subviews) {
        NSView *match = theatre(child);
        if (match) return match;
    }
    return nil;
}

typedef struct {
    double span, maxStep, maxSpeed, maxWidth;
    int samples, resets, hops;
} Measurement;

static Measurement measure(Class cls, double period) {
    NSRect rect = NSMakeRect(0, 0, 1440, 900);
    ScreenSaverView *saver = [[cls alloc] initWithFrame:rect isPreview:YES];
    NSPanel *panel = [[NSPanel alloc] initWithContentRect:rect
        styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
        backing:NSBackingStoreBuffered defer:NO];
    panel.ignoresMouseEvents = YES;
    panel.contentView = saver;
    [saver startAnimation];
    NSView *paper = theatre(saver);
    CALayer *bird = paper.layer.sublayers.firstObject;
    check(bird && bird.contents && !paper.hidden && ![paper hitTest:NSZeroPoint],
          @"Expected a passive rendered bird");
    double width = paper.bounds.size.width;
    check(width == 1440 && paper.layer.sublayers.count == 1, @"Incorrect fixture or canvas");
    double lower = width, upper = 0;
    double lastX = bird.position.x, lastOpacity = bird.opacity;
    double start = CACurrentMediaTime(), lastMove = -1;
    double speedX = lastX, speedTime = start;
    BOOL speedVisible = NO, movingBack = NO;
    Measurement m = {0};
    while (CACurrentMediaTime() - start < period + 0.8) {
        @autoreleasepool {
            [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:1.0/120]];
            double now = CACurrentMediaTime(), x = bird.position.x, alpha = bird.opacity;
            double dx = x - lastX;
            BOOL visible = alpha > 0.06 && x >= 0 && x <= width;
            if (visible) {
                lower = fmin(lower,x);
                upper = fmax(upper,x);
                CGAffineTransform t = bird.affineTransform;
                m.maxWidth = fmax(m.maxWidth,bird.bounds.size.width * hypot(t.a,t.b));
                if (lastOpacity > 0.06) m.maxStep = fmax(m.maxStep,fabs(dx));
                if (dx > 0.05) {
                    if (now-lastMove > 0.5) m.hops++;
                    lastMove = now;
                }
                m.samples++;
            }
            if (dx < -0.1) {
                // A long return is fine only when the bird is offscreen or
                // below one eight-bit alpha step at both observed positions.
                BOOL wasVisible = lastX >= 0 && lastX <= width && lastOpacity >= 1.0/255;
                BOOL isVisible = x >= 0 && x <= width && alpha >= 1.0/255;
                check(!wasVisible && !isVisible, @"Visible jump during reset");
                if (!movingBack) m.resets++;
                movingBack = YES;
            } else if (dx > 0.01) movingBack = NO;
            // Average over a short window to tolerate vsync jitter and duplicate polls.
            if (now-speedTime >= 0.15) {
                if (visible && speedVisible) m.maxSpeed = fmax(m.maxSpeed,fabs(x-speedX)/(now-speedTime));
                speedTime=now; speedX=x; speedVisible=visible;
            }
            lastX=x; lastOpacity=alpha;
        }
    }
    [saver stopAnimation];
    m.span = upper-lower;
    printf("%.0f s loop at 1440 × 900: visible span %.1f pt, peak horizontal rate %.1f pt/s, "
           "widest drawing canvas %.1f pt, largest sampled horizontal step %.1f pt, "
           "%d hidden resets, %d moves, %d visible samples\n",
           period, m.span, m.maxSpeed, m.maxWidth, m.maxStep, m.resets, m.hops, m.samples);
    fflush(stdout);
    return m;
}

int main(int argc,char **argv) {
    @autoreleasepool {
        NSString *root = NSProcessInfo.processInfo.environment[@"CHRISTMAS_LIGHTS_HOME"];
        check(argc == 4 && root.isAbsolutePath && ![NSFileManager.defaultManager fileExistsAtPath:root],
              @"Supply the CLI, saver and quiet-rowan.json with an unused absolute fixture home");
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
        NSString *cli = @(argv[1]);
        NSBundle *bundle = [NSBundle bundleWithPath:@(argv[2])];
        NSError *error = nil;
        check([bundle loadAndReturnError:&error], error.localizedDescription ?: @"Saver unavailable");
        command(cli,@[@"pack",@"apply",@"red-visitor"]);
        Measurement old = measure(bundle.principalClass,9);
        command(cli,@[@"pack",@"install",@(argv[3])]);
        command(cli,@[@"pack",@"apply",@"quiet-rowan"]);
        Measurement calm = measure(bundle.principalClass,22);
        check(old.resets == 1 && calm.resets == 1 && calm.hops == 4 && calm.samples > 300, @"Expected four hops and one hidden return");
        check(fabs(calm.span - 1440*0.184) < 1 && calm.maxWidth < 40, @"Wrong path or silhouette size");
        check(calm.maxSpeed < 110 && calm.maxStep < 12 && calm.maxSpeed < old.maxSpeed/4,
              @"Unexpected horizontal movement");
        check(calm.maxWidth < old.maxWidth && calm.span < old.span/3, @"Expected a smaller bird and smaller range");
        printf("PASS real passive bird, four small hops, a fully transparent reset and a slower route\n");
    }
    return 0;
}
