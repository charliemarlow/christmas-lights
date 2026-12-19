#import <AppKit/AppKit.h>
#import <ScreenSaver/ScreenSaver.h>
#import <QuartzCore/QuartzCore.h>
#import <ScreenCaptureKit/ScreenCaptureKit.h>
#import <CoreMedia/CoreMedia.h>
#import <objc/runtime.h>
#include <math.h>
#include <stdatomic.h>

static double tick[4096], cost[4096];
static _Atomic double sampleSeconds=0;
static double vsync[4096];
static NSUInteger nv=0;
static void (*originalLink)(id,SEL,id);
static void tracedLink(id self, SEL cmd, id arg) {
  double t=CACurrentMediaTime();
  if (sampleSeconds && t>=sampleSeconds && nv<4096) vsync[nv++]=t;
  originalLink(self,cmd,arg);
}
static NSUInteger n = 0;
static void (*original)(id,SEL);
static void traced(id self, SEL cmd) {
    double t=CACurrentMediaTime();
    original(self,cmd);
    double end=CACurrentMediaTime();
    if (n<4096 && (sampleSeconds==0 || t>=sampleSeconds)) { tick[n]=t; cost[n]=1000*(end-t); n++; }
}
static int compare(const void *a,const void *b) {
    double aa=*(const double*)a, bb=*(const double*)b;
    return (aa > bb) - (aa < bb);
}
static void report(const char *name, double *time, NSUInteger count) {
    if (count<2) { printf("%s: %lu frames; no cadence available\n",name,(unsigned long)count); return; }
    double delta[4096];
    NSUInteger stalls=0;
    for (NSUInteger i=1;i<count;i++) { delta[i-1]=1000*(time[i]-time[i-1]); if(delta[i-1]>=30) stalls++; }
    qsort(delta,count-1,sizeof(double),compare);
    printf("%s: %.1f fps, %lu samples, p50 %.1f ms, p95 %.1f ms, max %.1f ms, %lu gaps >=30 ms\n",
        name,(count-1)/(time[count-1]-time[0]),(unsigned long)count,delta[(count-2)/2],
        delta[(NSUInteger)(.95*(count-2))],delta[count-2],(unsigned long)stalls);
}
@interface Probe : NSObject <SCStreamOutput>
@property (atomic) BOOL captureOK;
@end
static double delivered[4096];
static atomic_uint nd=0;
@implementation Probe {
    uint64_t _prior;
}
- (void)stream:(SCStream*)stream didOutputSampleBuffer:(CMSampleBufferRef)sample ofType:(SCStreamOutputType)type {
    if(type != SCStreamOutputTypeScreen || !CMSampleBufferIsValid(sample)) return;
    NSArray *attachments=(__bridge NSArray*)CMSampleBufferGetSampleAttachmentsArray(sample,false);
    NSNumber *status=attachments.firstObject[SCStreamFrameInfoStatus];
    if(status && status.integerValue != SCFrameStatusComplete) return;
    CVPixelBufferRef pb=CMSampleBufferGetImageBuffer(sample);
    if(!pb || CVPixelBufferGetPixelFormatType(pb)!=kCVPixelFormatType_32BGRA) return;
    double t=CACurrentMediaTime();
    if(sampleSeconds==0 || t<sampleSeconds) return;
    CVPixelBufferLockBaseAddress(pb,kCVPixelBufferLock_ReadOnly);
    const uint8_t *p=CVPixelBufferGetBaseAddress(pb);
    size_t w=CVPixelBufferGetWidth(pb),h=CVPixelBufferGetHeight(pb), stride=CVPixelBufferGetBytesPerRow(pb);
    uint64_t hash=1469598103934665603ULL;
    // Hash only the snow field in this process's saver window; never retain or write frames.
    if(p) for(size_t y=h/5;y<h*4/5;y+=3) for(size_t x=w/5;x<w*4/5;x+=3)
        hash=(hash ^ p[y*stride+x*4])*1099511628211ULL;
    CVPixelBufferUnlockBaseAddress(pb,kCVPixelBufferLock_ReadOnly);
    if(hash==_prior) return;
    _prior=hash;
    unsigned index=atomic_load(&nd);
    if(index<4096) { double pts=CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sample)); delivered[index]=isfinite(pts)?pts:t; atomic_store(&nd,index+1); }
}
@end

int main(int argc, char**argv) {
  @autoreleasepool {
    if(argc<2) { fprintf(stderr,"Usage: cadence SAVER_PATH [seconds]\n"); return 2; }
    double duration=argc>2?strtod(argv[2],NULL):6;
    if(duration<2 || duration>20) return 2;
    [NSApplication sharedApplication];
    [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    NSBundle *b=[NSBundle bundleWithPath:@(argv[1])]; NSError *err=nil;
    if(![b loadAndReturnError:&err]) { NSLog(@"%@",err); return 2; }
    Class cls=b.principalClass;
    Method m=class_getInstanceMethod(cls,@selector(animateOneFrame));
    original=(void(*)(id,SEL))method_setImplementation(m,(IMP)traced);
    Method linkMethod=class_getInstanceMethod(cls,NSSelectorFromString(@"displayFrame:"));
    if(linkMethod) originalLink=(void(*)(id,SEL,id))method_setImplementation(linkMethod,(IMP)tracedLink);
    NSRect available=NSScreen.mainScreen.visibleFrame;
    CGFloat width=MIN(available.size.width*0.62,980), height=MIN(available.size.height*0.60,610);
    NSRect preview=NSMakeRect(NSMaxX(available)-width-18,NSMinY(available)+22,width,height);
    NSPanel *panel=[[NSPanel alloc] initWithContentRect:preview styleMask:NSWindowStyleMaskTitled|NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
    [panel setTitle:@"Christmas Lights • Frame Test"];
    panel.hidesOnDeactivate=NO;
    panel.ignoresMouseEvents=YES;
    BOOL behind=getenv("CHRISTMAS_LIGHTS_TEST_BEHIND")!=NULL;
    panel.level=behind ? NSNormalWindowLevel-1 : NSFloatingWindowLevel;
    ScreenSaverView *v=[[cls alloc] initWithFrame:NSMakeRect(0,0,width,height) isPreview:YES];
    panel.contentView=v;
    if(behind) [panel orderWindow:NSWindowBelow relativeTo:0]; else [panel orderFrontRegardless];
    __block SCStream *stream=nil;
    Probe *probe=[Probe new];
    [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.35]];
    if(CGPreflightScreenCaptureAccess()) {
        CGWindowID ownID=(CGWindowID)panel.windowNumber;
        [SCShareableContent getShareableContentExcludingDesktopWindows:YES onScreenWindowsOnly:YES
          completionHandler:^(SCShareableContent *shareable, NSError *error) {
            if(error) fprintf(stderr,"Could not enumerate test window: %s\n",error.localizedDescription.UTF8String);
            BOOL found=NO;
            for (SCWindow *win in shareable.windows) if (win.windowID==ownID && win.owningApplication.processID==NSProcessInfo.processInfo.processIdentifier) {
                found=YES;
                SCContentFilter *f=[[SCContentFilter alloc] initWithDesktopIndependentWindow:win];
                SCStreamConfiguration *c=[SCStreamConfiguration new];
                c.width=480; c.height=300; c.capturesAudio=NO; c.showsCursor=NO;
                c.pixelFormat=kCVPixelFormatType_32BGRA; c.minimumFrameInterval=CMTimeMake(1,120);
                c.queueDepth=3; c.ignoreShadowsSingleWindow=YES;
                SCStream *s=[[SCStream alloc] initWithFilter:f configuration:c delegate:nil];
                NSError *e=nil;
                if([s addStreamOutput:probe type:SCStreamOutputTypeScreen sampleHandlerQueue:dispatch_queue_create("local.christmas.cadence",DISPATCH_QUEUE_SERIAL) error:&e]) {
                  dispatch_async(dispatch_get_main_queue(), ^{ stream=s; [s startCaptureWithCompletionHandler:^(NSError *error) { probe.captureOK=(error==nil); if(error) fprintf(stderr,"Could not start test-window capture: %s\n",error.localizedDescription.UTF8String); }]; });
                } else if(e) fprintf(stderr,"Could not attach test-window capture: %s\n",e.localizedDescription.UTF8String);
                break;
            }
            if(!found&&!error) fputs("Test window not available to the compositor capture API.\n",stderr);
        }];
    } else puts("WindowServer frame capture permission is not available; no permission requested.");
    [v startAnimation];
    [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:1.2]];
    n=0; nv=0; atomic_store(&nd,0); sampleSeconds=CACurrentMediaTime();
    [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:duration]];
    [v stopAnimation];
    if(stream) [stream stopCaptureWithCompletionHandler:nil];
    [panel orderOut:nil];
    printf("Saver: %s, animation interval %.2f ms; live preview (%0.fx%0.f points).\n",
        [b.infoDictionary[@"CFBundleShortVersionString"] UTF8String],1000*v.animationTimeInterval,width,height);
    report("ScreenSaverView animation callbacks",tick,n);
    if(n>0) { qsort(cost,n,sizeof(double),compare); printf("Callback work p50 %.2f ms, p95 %.2f ms\n",cost[n/2],cost[(NSUInteger)(.95*(n-1))]); }
    if(linkMethod) report("Display-link callbacks",vsync,nv);
    if(probe.captureOK) report("Distinct captured snow-field frames",delivered,atomic_load(&nd));
    else puts("No presented-frame result; callback cadence is not visual FPS.");
    return n<2?1:0;
  }
}
