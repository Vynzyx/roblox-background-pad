// Background Pad
// Keeps the host process reporting itself as active while another window is
// focused, and keeps GameController delivering events in the background.

#import <Cocoa/Cocoa.h>
#import <GameController/GameController.h>
#import <objc/runtime.h>

static BOOL (*oIsActive)(id, SEL);
static BOOL (*oIsKey)(id, SEL);
static BOOL (*oIsMain)(id, SEL);
static id   (*oKeyWindow)(id, SEL);
static id   (*oMainWindow)(id, SEL);
static void (*oPost2)(id, SEL, NSNotificationName, id);
static void (*oPost3)(id, SEL, NSNotificationName, id, NSDictionary *);
static void (*oSetMonitor)(id, SEL, BOOL);

static FILE *gF;
static NSTimeInterval gLast;

static void L(NSString *fmt, ...) {
  if (!gF) return;
  va_list ap; va_start(ap, fmt);
  NSString *s = [[NSString alloc] initWithFormat:fmt arguments:ap];
  va_end(ap);
  fprintf(gF, "%s\n", s.UTF8String); fflush(gF);
}

static BOOL isRBX(id w) { return w && [NSStringFromClass([w class]) containsString:@"RBXWindow"]; }

static BOOL fixIsActive(id s, SEL c) { return YES; }
static BOOL fixIsKey(id s, SEL c) {
  if (isRBX(s)) {
    BOOL r = [s isVisible] && ![s isMiniaturized];
    NSTimeInterval t = [NSDate timeIntervalSinceReferenceDate];
    if (t - gLast > 1.0) { gLast = t; L(@"isKeyWindow -> %d (visible=%d mini=%d)", r, [s isVisible], [s isMiniaturized]); }
    return r;
  }
  return oIsKey(s, c);
}
static BOOL fixIsMain(id s, SEL c) { return isRBX(s) ? ([s isVisible] && ![s isMiniaturized]) : oIsMain(s, c); }

static NSWindow *firstRBX(void) {
  for (NSWindow *w in [NSApp windows]) if (isRBX(w) && [w isVisible] && ![w isMiniaturized]) return w;
  return nil;
}
static id fixKeyWindow(id s, SEL c) { id w = oKeyWindow(s, c); return w ?: firstRBX(); }
static id fixMainWindow(id s, SEL c) { id w = oMainWindow(s, c); return w ?: firstRBX(); }

static BOOL swallow(NSString *n) {
  if (!n) return NO;
  return [n isEqualToString:NSWindowDidResignKeyNotification]
      || [n isEqualToString:NSWindowDidResignMainNotification]
      || [n isEqualToString:@"NSWindowDidResignKeyAppearanceNotification"]
      || [n isEqualToString:NSApplicationWillResignActiveNotification]
      || [n isEqualToString:NSApplicationDidResignActiveNotification]
      || [n isEqualToString:@"GCApplicationWillResignActiveNotification"];
}
static void post2(id s, SEL c, NSNotificationName n, id o) {
  if (swallow(n)) { L(@"swallowed %@", n); return; }
  oPost2(s, c, n, o);
}
static void post3(id s, SEL c, NSNotificationName n, id o, NSDictionary *u) {
  if (swallow(n)) { L(@"swallowed %@", n); return; }
  oPost3(s, c, n, o, u);
}
static void setMonitor(id s, SEL c, BOOL v) { oSetMonitor(s, c, YES); }

static void swz(Class cls, SEL sel, IMP imp, IMP *orig) {
  Method m = class_getInstanceMethod(cls, sel);
  if (!m) { L(@"missing %@", NSStringFromSelector(sel)); return; }
  *orig = method_getImplementation(m);
  method_setImplementation(m, imp);
}

__attribute__((constructor)) static void init(void) {
  @autoreleasepool {
    if (![[[NSBundle mainBundle] bundleIdentifier] isEqualToString:@"com.roblox.RobloxPlayer"]) return;
    NSString *logPath = [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Logs/backgroundpad.log"];
    gF = fopen(logPath.UTF8String, "w");
    L(@"=== backgroundpad loaded pid=%d", getpid());

    [GCController setShouldMonitorBackgroundEvents:YES];
    Method sm = class_getClassMethod([GCController class], @selector(setShouldMonitorBackgroundEvents:));
    if (sm) { oSetMonitor = (void *)method_getImplementation(sm); method_setImplementation(sm, (IMP)setMonitor); }
    else L(@"missing setShouldMonitorBackgroundEvents:");

    swz([NSApplication class], @selector(isActive), (IMP)fixIsActive, (IMP *)&oIsActive);
    swz([NSApplication class], @selector(keyWindow), (IMP)fixKeyWindow, (IMP *)&oKeyWindow);
    swz([NSApplication class], @selector(mainWindow), (IMP)fixMainWindow, (IMP *)&oMainWindow);
    swz([NSWindow class], @selector(isKeyWindow), (IMP)fixIsKey, (IMP *)&oIsKey);
    swz([NSWindow class], @selector(isMainWindow), (IMP)fixIsMain, (IMP *)&oIsMain);
    swz([NSNotificationCenter class], @selector(postNotificationName:object:), (IMP)post2, (IMP *)&oPost2);
    swz([NSNotificationCenter class], @selector(postNotificationName:object:userInfo:), (IMP)post3, (IMP *)&oPost3);

    L(@"swizzles installed");
  }
}
