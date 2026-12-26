// Runs inside Finder: a tab strip on top of every Finder window.
// Finder's own window tabs do the work. This draws them above the window and hides Finder's own bar.
// It uses public AppKit only and replaces none of Finder's methods.
#import <Cocoa/Cocoa.h>
#include <sys/sysctl.h>
#include <sys/xattr.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <malloc/malloc.h>
#define JOIN2(a, b) a##_##b
#define JOIN(a, b) JOIN2(a, b)
#define FMTab JOIN(FMTab, FM_CLASS)            // every build has its own class names, as two builds can meet in one Finder
#define FMBack JOIN(FMBack, FM_CLASS)
#define FMPanel JOIN(FMPanel, FM_CLASS)
#define FMStrip JOIN(FMStrip, FM_CLASS)
#define FMPair JOIN(FMPair, FM_CLASS)
#define FMTint JOIN(FMTint, FM_CLASS)

static double set(NSString *k);
#define kHeight (set(@"narrow") ? 26.0 : 34.0)
static const CGFloat kUnder = 30;     // kUnder: how far the strip reaches behind the window's round corners

// Nothing that goes wrong here may take Finder down: every way in from AppKit passes through this.
static NSUInteger faults;
static void safely(void (^b)(void)) { @try { b(); } @catch (NSException *e) { faults++; NSLog(@"FinderMate: %@ %@", e.reason, e.callStackSymbols); } }
static BOOL isBrowser(NSWindow *w) { return [w isKindOfClass:NSClassFromString(@"TBrowserWindow")]; }
// What the settings window of the app says; until it does, these.
static NSDictionary *settings;
static double set(NSString *k) {
    static NSDictionary *usual; if (!usual) usual = @{@"labels": @1, @"strength": @38, @"sidebar": @1, @"dock": @1, @"dual": @1, @"tabHere": @1, @"reopen": @1, @"numbers": @0, @"context": @1, @"visorHeight": @45, @"visorSlide": @1, @"visorAway": @0, @"visorEsc": @0, @"narrow": @0, @"restore": @1};
    id v = settings[k] ?: usual[k]; return [v respondsToSelector:@selector(doubleValue)] ? [v doubleValue] : 0;
}

// The words, in the language that the app names; until it does, in Finder's.
static NSString *wordsIn; static NSDictionary *words;
static NSString *word(NSString *key) {
    NSArray *have = @[@"en", @"ko", @"ja", @"zh-Hans", @"es"]; NSString *want = settings[@"lang"];
    if (![have containsObject:want ?: @""]) want = [NSBundle preferredLocalizationsFromArray:have].firstObject;
    if (![want isEqual:wordsIn]) { wordsIn = want; NSURL *u = [[NSBundle bundleForClass:NSClassFromString(@FM_NAME)] URLForResource:@"Localizable" withExtension:@"strings" subdirectory:nil localization:want]; words = u ? [NSDictionary dictionaryWithContentsOfURL:u error:nil] : nil; }
    return words[key] ?: key;
}

static NSArray<NSWindow *> *tabsOf(NSWindow *w) { return w.tabGroup.windows.count ? w.tabGroup.windows : @[w]; }
static void openTab(NSWindow *w);
static BOOL holdsTabBar(NSView *v) {
    if ([v isKindOfClass:NSClassFromString(@"NSTabBar")]) return YES;
    for (NSView *s in v.subviews) if (holdsTabBar(s)) return YES;
    return NO;
}
static void showNativeBar(NSWindow *w, BOOL show) {
    for (NSTitlebarAccessoryViewController *c in w.titlebarAccessoryViewControllers)
        if (c.hidden == show && holdsTabBar(c.view)) c.hidden = !show;
}
// A tab that is not chosen also calls itself visible, and keeps the place it had when it was last on show.
static BOOL onShow(NSWindow *w) { return w.visible && (!w.tabGroup || w.tabGroup.selectedWindow == w); }
// Gives the hidden tabs the place of the one on show, before tabs are moved about; Finder may take over the place of any of them.
static void level(NSWindow *w) { for (NSWindow *t in tabsOf(w)) if (t != w && !NSEqualRects(t.frame, w.frame)) [t setFrame:w.frame display:NO]; }
// Putting a tab at another index of its own group leaves it in the hidden bar twice, and AppKit fails at some later change.
// So it is taken out first.
static void reorder(NSWindow *w, NSInteger to) {
    NSWindowTabGroup *g = w.tabGroup; NSInteger n = g.windows.count;
    if (n < 2 || to < 0 || to >= n || [g.windows indexOfObject:w] == (NSUInteger)to) return;
    NSRect f = w.frame; BOOL chosen = g.selectedWindow == w; level(g.selectedWindow);
    [g removeWindow:w]; [g insertWindow:w atIndex:to];
    if (chosen) { g.selectedWindow = w; if (!NSEqualRects(w.frame, f)) [w setFrame:f display:YES]; [w makeKeyAndOrderFront:nil]; }
}
static void front(NSWindow *w) {
    if (!NSApp.active) [NSApp activateIgnoringOtherApps:YES];
    if (w.tabGroup && w.tabGroup.selectedWindow != w) w.tabGroup.selectedWindow = w;
    [w makeKeyAndOrderFront:nil];
}

@interface FMTab : NSView
@property (weak) NSWindow *window_; @property BOOL chosen, over; @property (strong) NSTextField *label; @property (strong) NSButton *close;
@end
@implementation FMTab
- (instancetype)initFor:(NSWindow *)w chosen:(BOOL)c {
    self = [super initWithFrame:NSZeroRect]; self.window_ = w; self.chosen = c;
    self.label = [NSTextField labelWithString:w.title]; self.label.lineBreakMode = NSLineBreakByTruncatingMiddle; self.label.alignment = NSTextAlignmentCenter;
    self.label.font = [NSFont systemFontOfSize:12 weight:c ? NSFontWeightMedium : NSFontWeightRegular];
    self.label.textColor = c ? NSColor.labelColor : NSColor.secondaryLabelColor; self.toolTip = w.title;
    self.close = [NSButton buttonWithImage:[NSImage imageWithSystemSymbolName:@"xmark" accessibilityDescription:word(@"finder.closetab")] target:self action:@selector(shut)];
    self.close.bordered = NO; self.close.symbolConfiguration = [NSImageSymbolConfiguration configurationWithPointSize:9 weight:NSFontWeightSemibold scale:NSImageSymbolScaleMedium];
    self.close.contentTintColor = NSColor.secondaryLabelColor; self.close.hidden = !c;
    [self addSubview:self.label]; [self addSubview:self.close];
    [self addTrackingArea:[[NSTrackingArea alloc] initWithRect:NSZeroRect options:NSTrackingMouseEnteredAndExited | NSTrackingActiveAlways | NSTrackingInVisibleRect owner:self userInfo:nil]];
    [self registerForDraggedTypes:@[NSPasteboardTypeFileURL]];
    self.accessibilityElement = YES; self.accessibilityRole = NSAccessibilityRadioButtonRole; self.accessibilityLabel = w.title; self.accessibilityValue = @(c);
    return self;
}
- (BOOL)accessibilityPerformPress { [self choose]; return YES; }
- (void)layout { [super layout]; NSRect b = self.bounds; self.close.frame = NSMakeRect(7, (b.size.height - 16) / 2, 16, 16); 
    CGFloat l = self.close.hidden ? 8 : 25, r = !self.close.hidden && b.size.width > 160 ? 25 : 8;      // the whole width for the name, less the close button while it shows
    self.label.frame = NSMakeRect(l, (b.size.height - 16) / 2, MAX(0, b.size.width - l - r), 16); }
- (void)drawRect:(NSRect)r {
    if (!self.chosen && !self.over) return;
    [[NSColor.labelColor colorWithAlphaComponent:self.chosen ? 0.14 : 0.06] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:NSInsetRect(self.bounds, 1, 0) xRadius:8 yRadius:8] fill];
}
- (void)mouseEntered:(NSEvent *)e { self.over = YES; self.close.hidden = NO; self.needsLayout = YES; self.needsDisplay = YES; }
- (void)mouseExited:(NSEvent *)e { self.over = NO; self.close.hidden = !self.chosen; self.needsLayout = YES; self.needsDisplay = YES; }
- (BOOL)acceptsFirstMouse:(NSEvent *)e { return YES; }
- (void)choose { NSWindow *w = self.window_; if (w) safely(^{ front(w); }); }
- (void)shut { NSWindow *w = self.window_; safely(^{ [w performClose:nil]; }); }
// Dragging along the strip gives the tab a new place; dragging it well away makes a window of it.
- (void)mouseDown:(NSEvent *)e {
    NSWindow *w = self.window_; if (!w) return;
    [self choose];
    NSPoint from = NSEvent.mouseLocation; FMTab *v = nil; BOOL moving = NO; NSInteger to = NSNotFound; CGFloat x0 = 0;
    while (YES) {
        NSEvent *n = [NSApp nextEventMatchingMask:NSEventMaskLeftMouseDragged | NSEventMaskLeftMouseUp untilDate:NSDate.distantFuture inMode:NSEventTrackingRunLoopMode dequeue:YES];
        NSPoint m = NSEvent.mouseLocation; NSArray *all = w.tabGroup.windows;
        if (!moving && all.count > 1 && hypot(m.x - from.x, m.y - from.y) > 6) {
            for (NSWindow *c in w.childWindows) for (NSView *s in c.contentView.subviews) if ([s isKindOfClass:FMTab.class] && ((FMTab *)s).window_ == w) v = (FMTab *)s;   // the strip now on show is another one
            if (v) { moving = YES; x0 = v.frame.origin.x; [v.superview addSubview:v]; }
        }
        BOOL away = fabs(m.y - from.y) > 70;
        if (moving) {
            CGFloat each = v.frame.size.width; NSRect f = v.frame; f.origin.x = x0 + m.x - from.x; v.frame = f; v.alphaValue = away ? 0.4 : 0.85;
            to = MAX(0, MIN((NSInteger)all.count - 1, (NSInteger)floor((NSMidX(f) - 10) / each)));
        }
        if (n.type != NSEventTypeLeftMouseUp) continue;
        if (!moving) return;
        v.alphaValue = 1; level(w);
        safely(^{
        if (away) { [w moveTabToNewWindow:nil]; NSRect f = w.frame; f.origin = NSMakePoint(m.x - 120, m.y - f.size.height - kHeight / 2); [w setFrameOrigin:f.origin]; [w makeKeyAndOrderFront:nil]; }
        else reorder(w, to); });
        v.superview.needsLayout = YES; [NSNotificationCenter.defaultCenter postNotificationName:NSWindowDidMoveNotification object:w];     // puts the strip in order again
        return;
    }
}
// Holding files over a tab opens it, so that they can be dropped inside.
- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)i { [self performSelector:@selector(choose) withObject:nil afterDelay:0.45 inModes:@[NSRunLoopCommonModes]]; return NSDragOperationGeneric; }
- (void)draggingExited:(id<NSDraggingInfo>)i { [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(choose) object:nil]; }
- (BOOL)performDragOperation:(id<NSDraggingInfo>)i { return NO; }
- (void)otherMouseUp:(NSEvent *)e { if (e.buttonNumber == 2) [self shut]; }
@end

// The empty part of the strip: moves the window, and a double click zooms it.
@interface FMBack : NSVisualEffectView @property (weak) NSWindow *owner; @end
@implementation FMBack { NSPoint _grab; }
- (BOOL)acceptsFirstMouse:(NSEvent *)e { return YES; }
- (void)mouseDown:(NSEvent *)e {
    NSWindow *w = self.owner; if (!w) return;
    front(w); if (e.clickCount == 2) { [w performZoom:nil]; return; }
    NSPoint m = NSEvent.mouseLocation; _grab = NSMakePoint(m.x - w.frame.origin.x, m.y - w.frame.origin.y);
}
- (void)mouseDragged:(NSEvent *)e { NSPoint m = NSEvent.mouseLocation; [self.owner setFrameOrigin:NSMakePoint(m.x - _grab.x, m.y - _grab.y)]; }
@end

@interface FMPanel : NSPanel @end
@implementation FMPanel
- (BOOL)canBecomeKeyWindow { return NO; }
- (BOOL)canBecomeMainWindow { return NO; }
- (NSRect)constrainFrameRect:(NSRect)f toScreen:(NSScreen *)s { return f; }
@end

@interface FMStrip : NSObject
@property (strong) FMPanel *panel; @property (strong) FMBack *back; @property (strong) NSButton *plus; @property (strong) NSArray<FMTab *> *tabs; @property (copy) NSString *shown; @property (weak) NSWindow *owner;
@property (strong) NSWindowTabGroup *group; @property (copy) void (^changed)(void);      // told the moment a tab comes, goes or is chosen, before it is drawn
@end
@implementation FMStrip
- (instancetype)init {
    self = [super init];
    self.panel = [[FMPanel alloc] initWithContentRect:NSMakeRect(0, 0, 100, 10) styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
    self.panel.releasedWhenClosed = NO; self.panel.opaque = NO; self.panel.backgroundColor = NSColor.clearColor; self.panel.hidesOnDeactivate = NO; self.panel.hasShadow = YES;
    self.panel.animationBehavior = NSWindowAnimationBehaviorNone; self.panel.collectionBehavior = NSWindowCollectionBehaviorTransient | NSWindowCollectionBehaviorIgnoresCycle;
    self.panel.title = @"Finder Mate"; self.panel.excludedFromWindowsMenu = YES;
    self.back = [FMBack new]; self.back.material = NSVisualEffectMaterialTitlebar; self.back.blendingMode = NSVisualEffectBlendingModeBehindWindow; self.back.state = NSVisualEffectStateActive;
    self.back.wantsLayer = YES; self.back.layer.cornerRadius = 14; self.back.layer.maskedCorners = kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner; self.back.layer.masksToBounds = YES;
    self.panel.contentView = self.back;
    self.plus = [NSButton buttonWithImage:[NSImage imageWithSystemSymbolName:@"plus" accessibilityDescription:word(@"finder.newtab")] target:self action:@selector(add)];
    self.plus.bordered = NO; self.plus.contentTintColor = NSColor.secondaryLabelColor; [self.back addSubview:self.plus];
    return self;
}
- (void)add {
    NSWindow *w = self.owner; if (!w) return;
    front(w);
    openTab(w);
}
- (void)showFor:(NSWindow *)w {
    NSArray<NSWindow *> *all = tabsOf(w);
    if (self.owner != w || self.panel.parentWindow != w) {
        [self.panel.parentWindow removeChildWindow:self.panel];
        self.owner = w; self.back.owner = w; [self place]; [w addChildWindow:self.panel ordered:NSWindowBelow];
    }
    self.panel.appearance = w.effectiveAppearance;
    NSString *add = word(@"finder.newtab"); if (![self.plus.toolTip isEqual:add]) { self.plus.toolTip = add; self.plus.accessibilityLabel = add; }
    NSMutableString *key = [NSMutableString stringWithFormat:@"%@\n", wordsIn];      // another language makes the tabs anew
    for (NSWindow *t in all) [key appendFormat:@"%p %@\n", t, t.title];
    if (![key isEqual:self.shown]) {
        self.shown = key; for (FMTab *t in self.tabs) [t removeFromSuperview];
        NSMutableArray *n = [NSMutableArray array];
        for (NSWindow *t in all) { FMTab *v = [[FMTab alloc] initFor:t chosen:t == w]; [self.back addSubview:v]; [n addObject:v]; }
        self.tabs = n;
    }
    [self watch:w.tabGroup]; [self place];
}
- (void)watch:(NSWindowTabGroup *)g {
    if (self.group == g) return;
    for (NSString *k in @[@"windows", @"selectedWindow"]) { [self.group removeObserver:self forKeyPath:k]; [g addObserver:self forKeyPath:k options:0 context:NULL]; }
    self.group = g;
}
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x { safely(^{ if (self.changed) self.changed(); }); }
- (void)place {
    NSWindow *w = self.owner; if (!w) return;
    NSRect f = w.frame; f = NSMakeRect(f.origin.x, NSMaxY(f) - kUnder, f.size.width, kHeight + kUnder);
    if (!NSEqualRects(f, self.panel.frame)) [self.panel setFrame:f display:YES];
    CGFloat x = 10, room = f.size.width - 20 - 30, each = MIN(220, floor(room / MAX(1, self.tabs.count)));
    for (FMTab *t in self.tabs) { t.frame = NSMakeRect(x, kUnder + (kHeight < 30 ? 2 : 4), each, kHeight < 30 ? kHeight - 4 : kHeight - 8); x += each; }
    self.plus.frame = NSMakeRect(x + 5, kUnder + (kHeight - 22) / 2, 22, 22);
}
- (void)remove { self.changed = nil; [self watch:nil]; [self.panel.parentWindow removeChildWindow:self.panel]; [self.panel orderOut:nil]; self.owner = nil; self.back.owner = nil; }
@end

// Two windows that behave as one: they move, resize, come to the front and are put away together.
// A side is a window and its tabs, so the window that stands for it changes as tabs do.
@interface FMPair : NSObject @property (strong) NSWindow *l, *r; @property NSRect lf, rf; @end
@implementation FMPair
static NSWindow *shownTab(NSWindow *w) { return w.tabGroup.selectedWindow ?: w; }
- (NSWindow *)left { return shownTab(self.l); }
- (NSWindow *)right { return shownTab(self.r); }
- (void)note { self.lf = self.left.frame; self.rf = self.right.frame; }
@end

// Seconds since this process began. NSRunningApplication knows no launch date when launchd started Finder, as it does at login.
static double age(void) {
    struct kinfo_proc k; size_t n = sizeof k; int q[] = {CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()};
    if (sysctl(q, 4, &k, &n, NULL, 0) || !n) return INFINITY;
    return NSDate.date.timeIntervalSince1970 - k.kp_proc.p_starttime.tv_sec;
}
// Finder's own scripting, asked from within: an event to one's own process is handled on the spot and needs no permission.
static NSAppleEventDescriptor *targetOf(NSWindow *w) {
    NSAppleEventDescriptor *(^spec)(OSType, OSType, NSAppleEventDescriptor *, NSAppleEventDescriptor *) = ^(OSType want, OSType form, NSAppleEventDescriptor *key, NSAppleEventDescriptor *from) {
        NSAppleEventDescriptor *d = [NSAppleEventDescriptor recordDescriptor]; [d setDescriptor:[NSAppleEventDescriptor descriptorWithTypeCode:want] forKeyword:'want']; [d setDescriptor:[NSAppleEventDescriptor descriptorWithEnumCode:form] forKeyword:'form'];
        [d setDescriptor:key forKeyword:'seld']; [d setDescriptor:from forKeyword:'from']; return [d coerceToDescriptorType:'obj ']; };
    return spec('prop', 'prop', [NSAppleEventDescriptor descriptorWithTypeCode:'fvtg'], spec('brow', 'ID  ', [NSAppleEventDescriptor descriptorWithInt32:(int)w.windowNumber], NSAppleEventDescriptor.nullDescriptor));
}
static NSAppleEventDescriptor *askSelf(OSType what, NSAppleEventDescriptor *of, NSAppleEventDescriptor *data) {
    NSAppleEventDescriptor *e = [NSAppleEventDescriptor appleEventWithEventClass:'core' eventID:what targetDescriptor:NSAppleEventDescriptor.currentProcessDescriptor returnID:kAutoGenerateReturnID transactionID:kAnyTransactionID];
    [e setParamDescriptor:of forKeyword:keyDirectObject]; if (data) [e setParamDescriptor:data forKeyword:what == 'setd' ? 'data' : 'rtyp'];
    return [e sendEventWithOptions:NSAppleEventSendWaitForReply | NSAppleEventSendNeverInteract timeout:2 error:nil];
}
static NSURL *(*folderOf)(NSWindow *); static void (*goTo)(NSWindow *, NSURL *); static NSWindow *(*openAt)(NSURL *);      // the harness has its own
static NSURL *finderFolder(NSWindow *w) {
    NSAppleEventDescriptor *d = [askSelf('getd', targetOf(w), [NSAppleEventDescriptor descriptorWithTypeCode:'alis']) paramDescriptorForKeyword:keyDirectObject];
    return d.descriptorType == 'alis' ? [[d coerceToDescriptorType:'furl'] fileURLValue] : nil;       // Recents, AirDrop and searches are no folder
}
static NSWindow *finderOpen(NSURL *u) {
    NSSet *had = [NSSet setWithArray:NSApp.windows];
    NSAppleEventDescriptor *e = [NSAppleEventDescriptor appleEventWithEventClass:'core' eventID:'crel' targetDescriptor:NSAppleEventDescriptor.currentProcessDescriptor returnID:kAutoGenerateReturnID transactionID:kAnyTransactionID];
    [e setParamDescriptor:[NSAppleEventDescriptor descriptorWithTypeCode:'brow'] forKeyword:'kocl']; [e setParamDescriptor:[NSAppleEventDescriptor descriptorWithFileURL:u] forKeyword:'to  '];
    [e sendEventWithOptions:NSAppleEventSendWaitForReply | NSAppleEventSendNeverInteract timeout:2 error:nil];
    for (NSWindow *w in NSApp.windows) if (isBrowser(w) && ![had containsObject:w]) return w;
    return nil;
}
static void finderGo(NSWindow *w, NSURL *u) { askSelf('setd', targetOf(w), [NSAppleEventDescriptor descriptorWithFileURL:u]); }

static void openTabAt(NSWindow *w, NSURL *u) {
    NSSet *had = [NSSet setWithArray:tabsOf(w)]; [w makeKeyAndOrderFront:nil]; if (![w tryToPerform:@selector(newWindowForTab:) with:nil]) [NSApp sendAction:@selector(newWindowForTab:) to:nil from:nil];      // the window itself: there may be no key window while another app is in front
    if (u) for (NSWindow *t in tabsOf(w)) if (![had containsObject:t]) { goTo(t, u); return; }
}
static void openTab(NSWindow *w) { openTabAt(w, set(@"tabHere") ? folderOf(w) : nil); }

// The colour of a file's last tag, behind its row in list and column view.
@interface FMTint : NSView @property CGFloat strength; @property int number; @property (strong) NSColor *color; @property (weak) id picture; @property (strong) NSURL *url; @end
@implementation FMTint
- (NSView *)hitTest:(NSPoint)p { return nil; }
- (void)drawRect:(NSRect)r { double k = set(@"strength") / 100; [[self.color colorWithAlphaComponent:MIN(1, self.strength ? k * self.strength : k)] setFill]; [[NSBezierPath bezierPathWithRoundedRect:NSInsetRect(self.bounds, self.strength ? 0 : 10, self.strength ? 0 : 1) xRadius:6 yRadius:6] fill]; }
@end
static NSColor *numbered(int n);
// Finder writes a label number beside the tags; other tools and synced files may have the tags only, each as "name\ncolour".
static int tagNumber(NSURL *u) {
    char b[4096]; ssize_t n = getxattr(u.fileSystemRepresentation, "com.apple.metadata:_kMDItemUserTags", b, sizeof b, 0, 0); if (n <= 0) return 0;
    NSArray *a = [NSPropertyListSerialization propertyListWithData:[NSData dataWithBytes:b length:n] options:0 format:NULL error:nil]; if (![a isKindOfClass:NSArray.class]) return 0;
    for (NSString *t in a.reverseObjectEnumerator) { if (![t isKindOfClass:NSString.class]) continue; int c = [[t componentsSeparatedByString:@"\n"].lastObject intValue]; if ([t containsString:@"\n"] && c > 0 && c < 8) return c; }
    return 0;
}
static NSColor *labelColor(NSURL *u) {
    NSNumber *n = nil; [u removeCachedResourceValueForKey:NSURLLabelNumberKey]; [u getResourceValue:&n forKey:NSURLLabelNumberKey error:nil];
    return numbered(n.intValue ?: tagNumber(u));
}
static NSColor *numbered(int n) {
    switch (n) { case 1: return NSColor.systemGrayColor; case 2: return NSColor.systemGreenColor; case 3: return NSColor.systemPurpleColor; case 4: return NSColor.systemBlueColor;
        case 5: return NSColor.systemYellowColor; case 6: return NSColor.systemRedColor; case 7: return NSColor.systemOrangeColor; default: return nil; }
}
// Finder puts its dots only in the rows of files that have tags. Only for those is the disk asked, and only when the dots or the file change.
static void tintRow(NSTableView *t, NSTableRowView *rv, NSInteger row) {
    if (!set(@"labels")) return;
    FMTint *tint = nil; for (NSView *s in rv.subviews) if ([s isKindOfClass:FMTint.class]) { tint = (FMTint *)s; break; }
    NSImageView *dots = nil; NSURL *u = nil;
    for (NSInteger c = 0; c < t.numberOfColumns && !dots; c++) {
        NSTableCellView *cell = [t viewAtColumn:c row:row makeIfNecessary:NO]; if (![cell isKindOfClass:NSTableCellView.class]) continue;
        for (NSView *s in cell.subviews) if ([s isKindOfClass:NSClassFromString(@"TTagsImageView")] && !s.hidden && ((NSImageView *)s).image) dots = (NSImageView *)s;
        id node = dots ? cell.objectValue : nil; if ([node respondsToSelector:@selector(fileURL)]) u = [node performSelector:@selector(fileURL)];
    }
    if (!dots || ![u isKindOfClass:NSURL.class]) { [tint removeFromSuperview]; return; }
    if (!tint) { tint = [[FMTint alloc] initWithFrame:rv.bounds]; tint.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable; [rv addSubview:tint positioned:NSWindowBelow relativeTo:nil]; }
    if (tint.picture != dots.image || ![tint.url isEqual:u]) { tint.picture = dots.image; tint.url = u; tint.color = labelColor(u); tint.needsDisplay = YES; }
    BOOL hide = rv.selected || !tint.color; if (tint.hidden != hide) tint.hidden = hide;
}
// The sidebar's one-colour symbols are changed for the real icons of the places. What Finder had put there is kept, to be put back.
@interface FMIcon : NSObject @property (strong) NSImage *was, *mine; @property (strong) NSURL *url; @end
@implementation FMIcon @end
static char iconKey;
static NSImageView *pictureIn(NSView *cell) { for (NSView *s in cell.subviews) if ([s.className isEqual:@"TImageView"]) return (NSImageView *)s; return nil; }
static void plain(NSView *cell) {
    NSImageView *v = pictureIn(cell); FMIcon *k = v ? objc_getAssociatedObject(v, &iconKey) : nil; if (!k) return;
    objc_setAssociatedObject(v, &iconKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC); if (k.mine && v.image == k.mine) v.image = k.was;
}
static void colour(NSView *cell, id item) {
    if (!set(@"sidebar")) return;
    NSImageView *v = pictureIn(cell); if (!v.image) return;
    // A sidebar item has no fileURL. The top ones (Recents, Shared) are saved searches, whose icon says nothing.
    SEL where = NSSelectorFromString(@"previewItemURL"); NSURL *u = [item respondsToSelector:where] && ![[item className] containsString:@"TopSection"] ? ((id (*)(id, SEL))[item methodForSelector:where])(item, where) : nil;
    if (![u isKindOfClass:NSURL.class] || !u.isFileURL) { plain(cell); return; }
    FMIcon *k = objc_getAssociatedObject(v, &iconKey);
    if (k && [k.url isEqual:u]) {
        if (v.image == k.mine) return;
        if (v.image == k.was) { if (k.mine) v.image = k.mine; return; }      // put back by Finder, or still being read
    }
    NSImage *was = k.mine && v.image == k.mine ? k.was : v.image; if (!was.template) return;      // already in colour
    FMIcon *n = [FMIcon new]; n.was = was; n.url = u; objc_setAssociatedObject(v, &iconKey, n, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    CGFloat side = MAX(14, MIN(NSHeight(v.frame), NSWidth(v.frame)) - 1); __weak NSImageView *wv = v;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{      // a server that does not answer must not stop Finder
        NSString *path = u.path; NSImage *i = path ? [[NSWorkspace.sharedWorkspace iconForFile:path] copy] : nil; i.size = NSMakeSize(side, side);
        dispatch_async(dispatch_get_main_queue(), ^{ safely(^{ NSImageView *x = wv; if (!i || !x || objc_getAssociatedObject(x, &iconKey) != n) return; NSImage *now = x.image; n.mine = i; if (now == n.was || !now.template) x.image = i; }); });
    });
}
// Icons know the numbers of their tags' colours: an array on the desktop, a C++ vector of int in windows. The last one counts, as in lists.
static int lastTag(NSView *v) {
    SEL q = NSSelectorFromString(@"tagColorIndexes"); Method m = class_getInstanceMethod(v.class, q); if (!m) return 0;
    const char *t = method_getTypeEncoding(m);
    if (t[0] == '@') { NSArray *a = ((id (*)(id, SEL))[v methodForSelector:q])(v, q); return [a isKindOfClass:NSArray.class] && [a.lastObject isKindOfClass:NSNumber.class] ? [a.lastObject intValue] : 0; }
    if (strncmp(t, "r^v", 3)) return 0;
    int **p = ((int **(*)(id, SEL))[v methodForSelector:q])(v, q); if (!p || !p[0] || p[1] <= p[0]) return 0;
    size_t len = (char *)p[1] - (char *)p[0]; return len % sizeof(int) || malloc_size(p[0]) < len ? 0 : p[1][-1];      // not what was found in the tested Finder: hands off
}
static void tintIcon(NSView *v) {
    if (!set(@"labels")) return;
    FMTint *tint = nil; NSView *title = nil;
    for (NSView *s in v.subviews) { if ([s isKindOfClass:FMTint.class]) tint = (FMTint *)s; else if ([s.className isEqual:@"TTitleBubbleView"]) title = s; }
    int n = title && !title.hidden ? lastTag(v) : 0; NSColor *c = numbered(n);
    if (!c) { [tint removeFromSuperview]; return; }
    if (!tint) { tint = [[FMTint alloc] initWithFrame:title.frame]; tint.strength = [v.className isEqual:@"TDesktopIconView"] ? 1.85 : 1.3; [v addSubview:tint positioned:NSWindowBelow relativeTo:title]; }
    if (tint.number != n) { tint.number = n; tint.color = c; tint.needsDisplay = YES; }
    if (!NSEqualRects(tint.frame, title.frame)) tint.frame = title.frame;
    SEL q = NSSelectorFromString(@"titleBubbleViewIsSelected"); BOOL hide = [v respondsToSelector:q] && ((BOOL (*)(id, SEL))[v methodForSelector:q])(v, q);
    if (tint.hidden != hide) tint.hidden = hide;
}
static void eachIcon(NSView *v) {
    if ([v.className isEqual:@"TDesktopIconView"]) { tintIcon(v); return; }
    if ([v isKindOfClass:NSTableView.class]) return;
    if ([v isKindOfClass:NSCollectionView.class]) { for (NSCollectionViewItem *i in ((NSCollectionView *)v).visibleItems) if ([i.view.className isEqual:@"TIconView"]) tintIcon(i.view); return; }
    for (NSView *s in v.subviews) if (!s.hidden) eachIcon(s);
}
static void untint(NSView *v) { for (NSView *s in v.subviews.copy) if ([s isKindOfClass:FMTint.class]) [s removeFromSuperview]; else untint(s); }
static BOOL isDesktop(NSWindow *w) { return [w.className isEqual:@"TDesktopWindow"]; }
static void eachTable(NSView *v, void (^b)(NSTableView *)) {
    if ([v isKindOfClass:NSTableView.class]) { if ([v.className isEqual:@"TListView"] || [v.className isEqual:@"TBrowserTableView"] || [v.className isEqual:@"TSidebarView"]) b((NSTableView *)v); return; }
    for (NSView *s in v.subviews) if (!s.hidden) eachTable(s, b);
}

// Finder's icon in the Dock with a bar, while it copies, moves or deletes. The number is read from Finder's own progress window.
@interface FMDock : NSView @property double part; @end
@implementation FMDock
- (void)drawRect:(NSRect)r {
    NSRect b = self.bounds; [NSApp.applicationIconImage drawInRect:b fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1];
    NSRect t = NSMakeRect(NSWidth(b) * 0.12, NSHeight(b) * 0.1, NSWidth(b) * 0.76, NSHeight(b) * 0.11); CGFloat c = NSHeight(t) / 2;
    [[NSColor colorWithWhite:0 alpha:0.65] setFill]; [[NSBezierPath bezierPathWithRoundedRect:t xRadius:c yRadius:c] fill];
    NSRect f = NSInsetRect(t, 1.5, 1.5); CGFloat h = NSHeight(f); f.size.width = MAX(h, NSWidth(f) * self.part);
    [NSColor.whiteColor setFill]; [[NSBezierPath bezierPathWithRoundedRect:f xRadius:h / 2 yRadius:h / 2] fill];
}
@end
static void progressIn(NSView *v, double *sum, int *n) {
    if (v.hidden) return;
    if ([v isKindOfClass:NSProgressIndicator.class]) { NSProgressIndicator *i = (NSProgressIndicator *)v; double all = i.maxValue - i.minValue; if (!i.indeterminate && all > 0) { *sum += MIN(1, MAX(0, (i.doubleValue - i.minValue) / all)); ++*n; } return; }
    for (NSView *s in v.subviews) progressIn(s, sum, n);
}
static void dockBar(BOOL on) {
    double sum = 0; int n = 0;
    if (on) for (NSWindow *w in NSApp.windows) if ((w.visible || w.miniaturized) && [[w.windowController className] isEqual:@"TProgressWindowController"]) progressIn(w.contentView, &sum, &n);
    NSDockTile *t = NSApp.dockTile; FMDock *d = [t.contentView isKindOfClass:FMDock.class] ? (FMDock *)t.contentView : nil;
    if (!n) { if (d) { t.contentView = nil; [t display]; } return; }
    if (!d) { if (t.contentView) return; d = [[FMDock alloc] initWithFrame:NSMakeRect(0, 0, t.size.width, t.size.height)]; d.part = -1; t.contentView = d; }      // Finder's own drawing goes first
    double p = sum / n; if (fabs(p - d.part) >= 0.01 || (p == 1 && d.part != 1)) { d.part = p; [t display]; }
}

@interface FM_CLASS : NSObject @property BOOL gone; @end
@implementation FM_CLASS { NSString *_file, *_seen; NSArray *_noted; BOOL _noting; NSMutableArray *_tokens; NSMutableArray<FMStrip *> *_strips; CFRunLoopObserverRef _rest; CFTimeInterval _tinted; BOOL _again; BOOL _waiting, _on, _busy, _pairing, _busyPair; NSMutableArray<FMPair *> *_pairs; NSWindow *_visor; NSRect _home; NSWindowCollectionBehavior _manner; BOOL _down, _sliding; NSRunningApplication *_before; NSArray<NSWindow *> *_parked; NSMutableArray<NSURL *> *_closed; NSInteger _live; id _keys, _remote; }
- (NSString *)install {
    _tokens = [NSMutableArray array]; _strips = [NSMutableArray array]; _on = YES;
    __weak FM_CLASS *me = self; NSNotificationCenter *c = NSNotificationCenter.defaultCenter;
    for (NSString *n in @[NSWindowDidUpdateNotification, NSWindowDidBecomeMainNotification, NSWindowDidDeminiaturizeNotification, NSWindowDidExitFullScreenNotification, NSWindowDidEnterFullScreenNotification, NSWindowDidChangeOcclusionStateNotification])
        [_tokens addObject:[c addObserverForName:n object:nil queue:nil usingBlock:^(NSNotification *x) { safely(^{ if (isBrowser(x.object)) [me soon]; }); }]];
    [_tokens addObject:[c addObserverForName:NSWindowDidResizeNotification object:nil queue:nil usingBlock:^(NSNotification *x) { safely(^{ [me follow:x.object]; }); }]];
    [_tokens addObject:[c addObserverForName:NSWindowDidMoveNotification object:nil queue:nil usingBlock:^(NSNotification *x) { safely(^{ [me follow:x.object]; }); }]];
    [_tokens addObject:[c addObserverForName:NSWindowWillCloseNotification object:nil queue:nil usingBlock:^(NSNotification *x) { safely(^{ [me noteClosed:x.object]; [me closing:x.object]; [me visorCloses:x.object]; }); }]];
    _pairs = [NSMutableArray array]; _closed = [NSMutableArray array]; _live = -1; if (!folderOf) { folderOf = finderFolder; goTo = finderGo; openAt = finderOpen; }
    if (!_file) _file = [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/Finder Mate/tabs.json"];
    [_tokens addObject:[c addObserverForName:NSApplicationWillTerminateNotification object:nil queue:nil usingBlock:^(NSNotification *x) { me.gone = YES; }]];
    [_tokens addObject:[c addObserverForName:NSMenuDidBeginTrackingNotification object:nil queue:nil usingBlock:^(NSNotification *x) { NSMenu *m = x.object; if (![m.className isEqual:@"TContextMenu"]) return;      // Finder empties and fills it right after this
        [NSRunLoop.currentRunLoop performInModes:@[NSRunLoopCommonModes, NSEventTrackingRunLoopMode] block:^{ safely(^{ [me menu:m]; }); }]; }]];
    [_tokens addObject:[c addObserverForName:NSApplicationDidResignActiveNotification object:nil queue:nil usingBlock:^(NSNotification *x) { safely(^{ [me visorLeft]; }); }]];
    // Dots can change with no event and no window update, so the rows are looked at whenever Finder is about to rest, at most ten times a second.
    // The timer only wakes the loop for a look that came too early; a look sets no timer, so an idle Finder stays idle.
    _rest = CFRunLoopObserverCreateWithHandler(NULL, kCFRunLoopBeforeWaiting, true, 0, ^(CFRunLoopObserverRef o, CFRunLoopActivity a) { [me rest]; });
    CFRunLoopAddObserver(CFRunLoopGetMain(), _rest, kCFRunLoopCommonModes);
    [_tokens addObject:[c addObserverForName:NSViewBoundsDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *x) {      // scrolling brings rows in
        NSView *t = [x.object isKindOfClass:NSClipView.class] ? ((NSClipView *)x.object).documentView : nil;
        if ([t isKindOfClass:NSTableView.class] && isBrowser(t.window)) safely(^{ [me tint:(NSTableView *)t]; });
        if ([t isKindOfClass:NSCollectionView.class] && isBrowser(t.window)) safely(^{ eachIcon(t); }); }]];
    [_tokens addObject:[c addObserverForName:NSWindowDidBecomeKeyNotification object:nil queue:nil usingBlock:^(NSNotification *x) { safely(^{ [me together:x.object]; }); }]];
    [_tokens addObject:[c addObserverForName:NSWindowWillMiniaturizeNotification object:nil queue:nil usingBlock:^(NSNotification *x) { safely(^{ [me away:x.object down:YES]; }); }]];
    [_tokens addObject:[c addObserverForName:NSWindowDidDeminiaturizeNotification object:nil queue:nil usingBlock:^(NSNotification *x) { safely(^{ [me away:x.object down:NO]; }); }]];
    [_tokens addObject:[c addObserverForName:NSWindowWillEnterFullScreenNotification object:nil queue:nil usingBlock:^(NSNotification *x) { safely(^{ FMPair *p = [me pairOf:x.object]; if (p) [me part:p]; }); }]];
    _keys = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown handler:^NSEvent *(NSEvent *e) {
        NSEventModifierFlags f = e.modifierFlags & (NSEventModifierFlagCommand | NSEventModifierFlagShift | NSEventModifierFlagOption | NSEventModifierFlagControl);
        if (!isBrowser(NSApp.keyWindow)) return e;
        __block BOOL used = NO; BOOL first = !e.isARepeat; int code = e.keyCode; safely(^{ used = [me key:code flags:f first:first]; }); return used ? nil : e; }];
    // The Finder Mate app asks whether this is in, and passes on its menu.
    NSDistributedNotificationCenter *d = NSDistributedNotificationCenter.defaultCenter;
    _remote = [d addObserverForName:@"local.findermate.payload" object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *x) {
        if ([x.object isEqual:@"hello"]) [NSDistributedNotificationCenter.defaultCenter postNotificationName:@"local.findermate.inside" object:@"in" userInfo:nil deliverImmediately:YES];
        if ([x.object isEqual:@"dual"]) safely(^{ [me dual]; });
        if ([x.object isKindOfClass:NSString.class] && [x.object hasPrefix:@"{"]) safely(^{ [me apply:x.object]; });
        if ([x.object isKindOfClass:NSString.class] && [x.object hasPrefix:@"live:"]) [me setLive:[[x.object substringFromIndex:5] integerValue]];
        if ([x.object isEqual:@"visor"]) safely(^{ [me visor]; }); }];
    [d postNotificationName:@"local.findermate.inside" object:@"in" userInfo:nil deliverImmediately:YES];
    // A Finder that has just started gets its windows back; one that only gets a new version of this has them.
    NSDictionary *was = [self recorded]; BOOL young = age() < 120;
    if (young && was && [was[@"pid"] intValue] != getpid()) {
        _noting = YES;      // nothing is written before this is over
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 1500 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ safely(^{ [me comeBack]; }); });
    }
    [self sync]; return @"ok";
}
- (void)setLive:(NSInteger)n { _live = n; }
- (void)apply:(NSString *)json {
    NSDictionary *d = [NSJSONSerialization JSONObjectWithData:[json dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil]; if (![d isKindOfClass:NSDictionary.class] || [d isEqual:settings]) return;
    [self uncolour]; settings = d; [self tintAll]; dockBar(set(@"dock") != 0); [self sync]; for (FMStrip *s in _strips) { [s place]; [self makeRoom:s.owner]; }
}
- (BOOL)key:(int)code flags:(NSEventModifierFlags)f first:(BOOL)first {
    NSWindow *w = NSApp.keyWindow; const NSEventModifierFlags cmd = NSEventModifierFlagCommand;
    if (!isBrowser(w)) return NO;
    if (code == 32 && f == cmd && set(@"dual")) { if (first) [self dual]; return YES; }
    if (code == 17 && f == cmd && set(@"tabHere")) { if (first) [self newTab:w at:folderOf(w)]; return YES; }
    if (code == 17 && f == (cmd | NSEventModifierFlagShift) && set(@"reopen")) {
        if (!first) return YES; NSURL *u = nil; while (_closed.count && !u) { u = _closed.lastObject; [_closed removeLastObject]; if (![u checkResourceIsReachableAndReturnError:nil]) u = nil; }
        if (u) [self newTab:w at:u]; else NSBeep(); return YES; }
    if (f == cmd && set(@"numbers")) {
        const int keys[] = {18, 19, 20, 21, 23, 22, 26, 28, 25}; NSArray<NSWindow *> *all = tabsOf(w);
        for (int i = 0; i < 9; i++) if (keys[i] == code) { NSUInteger n = i == 8 ? all.count - 1 : i; if (n < all.count) front(all[n]); return YES; } }
    if (code == 53 && !f && set(@"visorEsc") && _visor && !_down && [tabsOf(_visor) containsObject:w] && ![w.firstResponder isKindOfClass:NSText.class]) { if (first) [self visor]; return YES; }
    return NO;
}
- (void)newTab:(NSWindow *)w at:(NSURL *)u { openTabAt(w, u); }
- (void)folders:(NSURL *(*)(NSWindow *))f go:(void (*)(NSWindow *, NSURL *))g open:(NSWindow *(*)(NSURL *))o file:(NSString *)p { folderOf = f; goTo = g; openAt = o; _file = p; }      // for the harness
// Cut, move here and copy path in the menu of the right button. Finder's own items do the work, so that they act on what was clicked.
static NSString *const mine = @"FinderMate";
- (void)menu:(NSMenu *)m {
    if (![m.className isEqual:@"TContextMenu"]) return;
    for (NSMenuItem *i in m.itemArray.copy) if ([i.identifier isEqual:mine]) [m removeItem:i];
    if (!set(@"context")) return;
    NSMenuItem *(^add)(NSString *, SEL, id, NSInteger) = ^(NSString *t, SEL a, id target, NSInteger at) { NSMenuItem *i = [[NSMenuItem alloc] initWithTitle:t action:a keyEquivalent:@""]; i.identifier = mine; i.target = target; [m insertItem:i atIndex:at]; return i; };
    NSInteger copy = [m indexOfItemWithTarget:nil andAction:@selector(copy:)], paste = [m indexOfItemWithTarget:nil andAction:@selector(paste:)];
    if (copy >= 0) {
        NSMenuItem *p = add(word(@"path.copy"), nil, nil, copy + 1); NSMenu *sub = [NSMenu new]; p.submenu = sub;
        for (NSArray *x in @[@[@"path.posix", @"Path"], @[@"path.url", @"URL"], @[@"path.hfs", @"HFS Path"], @[@"path.windows", @"Windows Path"], @[@"path.name", @"Name"]]) { NSMenuItem *i = [sub addItemWithTitle:word(x[0]) action:@selector(menuCopy:) keyEquivalent:@""]; i.target = self; i.representedObject = [@"path:" stringByAppendingString:x[1]]; }
        add(word(@"finder.cut"), @selector(menuCopy:), self, copy).representedObject = @"cut";
    }
    if (_live >= 0 && _live == NSPasteboard.generalPasteboard.changeCount) {
        if (paste >= 0) paste = [m indexOfItemWithTarget:nil andAction:@selector(paste:)];
        add(word(@"finder.move"), NSSelectorFromString(@"cmdMoveItemsHere:"), nil, paste >= 0 ? paste + 1 : m.numberOfItems);
    }
}
- (void)menuCopy:(NSMenuItem *)i {
    NSMenu *m = i.menu; if (m.supermenu) m = m.supermenu; NSInteger at = [m indexOfItemWithTarget:nil andAction:@selector(copy:)]; if (at < 0) { NSBeep(); return; }
    NSInteger was = NSPasteboard.generalPasteboard.changeCount; [m performActionForItemAtIndex:at]; [self copied:was what:i.representedObject tries:20];
}
- (void)copied:(NSInteger)was what:(NSString *)what tries:(int)n {
    NSInteger now = NSPasteboard.generalPasteboard.changeCount;
    if (now != was) { if ([what isEqual:@"cut"]) _live = now; [NSDistributedNotificationCenter.defaultCenter postNotificationName:@"local.findermate.ask" object:[NSString stringWithFormat:@"%@:%ld", what, now] userInfo:nil deliverImmediately:YES]; return; }
    if (n <= 0) { NSBeep(); return; }
    __weak FM_CLASS *me = self; dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 25 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ safely(^{ [me copied:was what:what tries:n - 1]; }); });
}
// The open windows, their tabs and folders are written down shortly after each change, for the next start of Finder.
- (NSDictionary *)recorded {
    NSData *d = [NSData dataWithContentsOfFile:_file]; id x = d ? [NSJSONSerialization JSONObjectWithData:d options:0 error:nil] : nil;
    return [x isKindOfClass:NSDictionary.class] && [x[@"windows"] isKindOfClass:NSArray.class] ? x : nil;
}
- (NSArray<NSWindow *> *)leaders {      // one window of each group of tabs, without the Visor
    NSMutableArray *a = [NSMutableArray array];
    for (NSWindow *w in NSApp.windows) if (isBrowser(w) && (onShow(w) || (w.miniaturized && (!w.tabGroup || w.tabGroup.selectedWindow == w))) && !(_visor && [tabsOf(_visor) containsObject:w])) [a addObject:w];
    return a;
}
static NSArray<NSString *> *pathsOf(NSWindow *w) { NSMutableArray *a = [NSMutableArray array]; for (NSWindow *t in tabsOf(w)) { NSString *p = folderOf(t).path; if (p) [a addObject:p]; } return a; }
- (NSArray *)openWindows {
    NSMutableArray *a = [NSMutableArray array];
    for (NSWindow *w in self.leaders) { NSArray *p = pathsOf(w); if (p.count) [a addObject:@{@"tabs": p, @"chosen": folderOf(w).path ?: @"", @"frame": NSStringFromRect(w.frame)}]; }
    return a;
}
- (void)noteSoon {
    if (_noting || _gone || !_on) return;
    _noting = YES; __weak FM_CLASS *me = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 1500 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ safely(^{ [me noteNow]; }); });
}
- (void)noteNow {
    _noting = NO; if (_gone || !_on) return;
    if (!set(@"restore")) { if (_seen) { _seen = nil; _noted = nil; } [NSFileManager.defaultManager removeItemAtPath:_file error:nil]; return; }
    NSMutableString *s = [NSMutableString string]; for (NSWindow *w in self.leaders) { [s appendFormat:@"%p %@\n", w, NSStringFromRect(w.frame)]; for (NSWindow *t in tabsOf(w)) [s appendFormat:@"%p %@\n", t, t.title]; }
    if ([s isEqual:_seen]) return;      // Finder is asked for folders only when something looks different
    _seen = s; [self write];
}
- (void)write {
    NSArray *a = self.openWindows; if ([a isEqual:_noted]) return;
    _noted = a; [[NSJSONSerialization dataWithJSONObject:@{@"pid": @(getpid()), @"windows": a} options:0 error:nil] writeToFile:_file options:NSDataWritingAtomic error:nil];
}
- (void)comeBack {
    NSDictionary *was = [self recorded]; if (was && set(@"restore")) [self open:was[@"windows"]];
    _noting = NO; _seen = nil; [self noteSoon];
}
// Finder brings back some windows itself, so only what is missing is opened: a window that shows one of the folders is taken for the old one.
- (void)open:(NSArray *)windows {
    NSMutableArray<NSWindow *> *free = self.leaders.mutableCopy; NSWindow *top = NSApp.mainWindow;
    for (NSDictionary *g in windows) {
        if (![g isKindOfClass:NSDictionary.class] || ![g[@"tabs"] isKindOfClass:NSArray.class]) continue;
        NSMutableArray<NSString *> *want = [NSMutableArray array]; for (NSString *p in g[@"tabs"]) { BOOL dir = NO; if ([p isKindOfClass:NSString.class] && [NSFileManager.defaultManager fileExistsAtPath:p isDirectory:&dir] && dir) [want addObject:p]; }
        NSWindow *w = nil; NSUInteger most = 0;
        for (NSWindow *o in free) { NSCountedSet *c = [NSCountedSet setWithArray:want]; [c intersectSet:[NSCountedSet setWithArray:pathsOf(o)]]; if (c.count > most) { most = c.count; w = o; } }
        if (w) { [free removeObject:w]; for (NSString *p in pathsOf(w)) { NSUInteger i = [want indexOfObject:p]; if (i != NSNotFound) [want removeObjectAtIndex:i]; } if (!want.count) continue; }
        else {
            if (!want.count || !(w = openAt([NSURL fileURLWithPath:want[0] isDirectory:YES]))) continue;
            [want removeObjectAtIndex:0]; NSRect f = [g[@"frame"] isKindOfClass:NSString.class] ? NSRectFromString(g[@"frame"]) : NSZeroRect;
            BOOL onScreen = NO; for (NSScreen *s in NSScreen.screens) onScreen |= NSIntersectsRect(s.visibleFrame, f); if (onScreen && f.size.width > 200 && f.size.height > 100) [w setFrame:f display:YES];
        }
        for (NSString *p in want) openTabAt(tabsOf(w).lastObject, [NSURL fileURLWithPath:p isDirectory:YES]);
        for (NSWindow *t in tabsOf(w)) if ([folderOf(t).path isEqual:g[@"chosen"]]) { if (t.tabGroup && t.tabGroup.selectedWindow != t) t.tabGroup.selectedWindow = t; break; }
    }
    if (top.visible) [top makeKeyAndOrderFront:nil];
}
- (void)noteClosed:(NSWindow *)w { if (!isBrowser(w)) return; NSURL *u = folderOf(w); if (u) { [_closed addObject:u]; if (_closed.count > 30) [_closed removeObjectAtIndex:0]; } }
- (void)visorLeft { if (set(@"visorAway") && _visor && !_down && !_sliding) { _before = nil; [self lower]; } }
- (void)uncolour {
    for (NSWindow *w in NSApp.windows) if (isBrowser(w)) eachTable(w.contentView, ^(NSTableView *t) { [t enumerateAvailableRowViewsUsingBlock:^(NSTableRowView *rv, NSInteger row) { for (NSView *s in rv.subviews.copy) if ([s isKindOfClass:FMTint.class]) [s removeFromSuperview]; if (row >= 0) plain([t viewAtColumn:0 row:row makeIfNecessary:NO]); }]; });
    for (NSWindow *w in NSApp.windows) if (isBrowser(w) || isDesktop(w)) untint(w.contentView);
}
- (void)uninstall {
    safely(^{ [self unvisor]; });
    for (FMPair *p in _pairs.copy) [self part:p];
    [NSObject cancelPreviousPerformRequestsWithTarget:self]; _again = NO;
    if (_rest) { CFRunLoopObserverInvalidate(_rest); CFRelease(_rest); _rest = NULL; }
    [self uncolour];
    dockBar(NO); _on = NO; if (_keys) [NSEvent removeMonitor:_keys]; _keys = nil;
    if (_remote) [NSDistributedNotificationCenter.defaultCenter removeObserver:_remote]; _remote = nil;
    [NSDistributedNotificationCenter.defaultCenter postNotificationName:@"local.findermate.inside" object:@"out" userInfo:nil deliverImmediately:YES];
    for (id t in _tokens) [NSNotificationCenter.defaultCenter removeObserver:t]; _tokens = nil;
    for (FMStrip *s in _strips) [s remove]; _strips = nil;
    for (NSWindow *w in NSApp.windows) if (isBrowser(w)) showNativeBar(w, YES);
}
- (void)follow:(NSWindow *)w { [self stretch:w]; for (FMStrip *s in _strips) if (s.owner == w) { [s place]; [self soon]; } }
- (void)reorder:(NSWindow *)w to:(NSNumber *)i { reorder(w, i.integerValue); [self soon]; }
// The visor: one Finder window that slides up from the bottom of the screen and down again.
static NSRect below(NSRect f) { f.origin.y -= NSHeight(f) + 40; return f; }
- (void)visor {
    if (!_on || _sliding) return;
    if (!_visor) { [self openVisor]; return; }
    if (!_down && NSApp.active && [tabsOf(_visor) containsObject:NSApp.keyWindow]) [self lower]; else if (_down) [self raise]; else { [NSApp activateIgnoringOtherApps:YES]; front(_visor); }
}
- (void)openVisor {
    NSSet *had = [NSSet setWithArray:NSApp.windows];
    for (NSMenuItem *top in NSApp.mainMenu.itemArray) for (NSMenuItem *i in top.submenu.itemArray)
        if ([i.keyEquivalent isEqual:@"n"] && (i.keyEquivalentModifierMask & NSEventModifierFlagDeviceIndependentFlagsMask) == NSEventModifierFlagCommand) {
            _sliding = YES; _before = NSWorkspace.sharedWorkspace.frontmostApplication; [top.submenu performActionForItemAtIndex:[top.submenu indexOfItem:i]]; [self waitVisor:had tries:60]; return; }
}
- (void)waitVisor:(NSSet *)had tries:(int)n {
    for (NSWindow *w in NSApp.windows) if (isBrowser(w) && onShow(w) && ![had containsObject:w]) {
        for (NSWindow *t in tabsOf(w)) if ([had containsObject:t]) { _sliding = NO; return; }      // opened as a tab of another window: leave it be
        _sliding = NO; _visor = w; _home = w.frame; _manner = w.collectionBehavior; [self raise]; return; }
    if (n <= 0) { _sliding = NO; return; }
    __weak FM_CLASS *me = self; dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 25 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ safely(^{ [me waitVisor:had tries:n - 1]; }); });
}
- (void)visorCloses:(NSWindow *)w {
    NSArray *all = _parked ?: tabsOf(w); if (_parked) { NSMutableArray *m = _parked.mutableCopy; [m removeObject:w]; _parked = m; }
    if (_visor && [all containsObject:w] && all.count == 1) [w setFrame:_home display:NO];      // new windows open where the last one was closed
    if (w != _visor) return; NSWindow *next = nil; for (NSWindow *t in all) if (t != w) next = t;
    _visor = next; if (!next) { _down = NO; _parked = nil; }
}
// Hiding a window takes it out of its tabs, so the visor's tabs are noted, hidden one by one, and put together again.
- (void)park:(NSWindow *)w {
    NSArray *all = tabsOf(w).copy; BOOL was = _busy; _busy = YES;
    @try { _parked = all; _visor = w; for (NSWindow *t in all) if (t != w) { [w.tabGroup removeWindow:t]; [t orderOut:nil]; } [w orderOut:nil]; } @finally { _busy = was; }
}
- (void)unpark:(NSWindow *)w {      // w is on show
    NSArray<NSWindow *> *all = _parked; _parked = nil; NSUInteger at = [all indexOfObject:w]; if (at == NSNotFound) return;
    BOOL was = _busy; _busy = YES;
    @try {
        NSWindow *next = w; for (NSUInteger i = at + 1; i < all.count; i++) { [all[i] setFrame:w.frame display:NO]; [next addTabbedWindow:all[i] ordered:NSWindowAbove]; next = all[i]; }
        next = w; for (NSUInteger i = at; i-- > 0;) { [all[i] setFrame:w.frame display:NO]; [next addTabbedWindow:all[i] ordered:NSWindowBelow]; next = all[i]; }
        if (all.count > 1) w.tabGroup.selectedWindow = w;
    } @finally { _busy = was; }
}
- (NSRect)visorPlace {
    NSScreen *s = NSScreen.mainScreen; for (NSScreen *x in NSScreen.screens) if (NSMouseInRect(NSEvent.mouseLocation, x.frame, NO)) s = x;
    NSRect v = s.visibleFrame; v.size.height = round(NSHeight(v) * MIN(95, MAX(20, set(@"visorHeight"))) / 100); return v;
}
- (void)slide:(NSWindow *)w to:(NSRect)f then:(void (^)(void))b {
    _sliding = YES; __weak FM_CLASS *me = self;
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *c) { c.duration = set(@"visorSlide") ? 0.18 : 0; c.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut]; [w.animator setFrame:f display:YES]; }
                        completionHandler:^{ safely(^{ [me slid]; b(); }); }];
}
- (void)slid { _sliding = NO; }
- (void)raise {
    NSWindow *w = _visor.tabGroup.selectedWindow ?: _visor; NSRect f = [self visorPlace]; _down = NO;
    NSRunningApplication *a = NSWorkspace.sharedWorkspace.frontmostApplication; if (![a isEqual:NSRunningApplication.currentApplication]) _before = a;
    for (NSWindow *t in _parked ?: tabsOf(w)) { t.collectionBehavior = (_manner & ~(NSWindowCollectionBehaviorFullScreenPrimary | NSWindowCollectionBehaviorCanJoinAllSpaces)) | NSWindowCollectionBehaviorMoveToActiveSpace | NSWindowCollectionBehaviorFullScreenAuxiliary; t.restorable = NO; }      // or Finder would bring the Visor back as a plain window
    [w setFrame:below(f) display:NO]; [w orderFront:nil]; [self unpark:w]; [NSApp activateIgnoringOtherApps:YES]; [w makeKeyAndOrderFront:nil]; [self now];
    [self slide:w to:f then:^{ if (w.visible) { [w setFrame:f display:YES]; level(w); [self soon]; } }];
}
- (void)lower {
    FMPair *p = [self pairOf:_visor]; for (NSWindow *t in tabsOf(_visor)) p = p ?: [self pairOf:t]; if (p) [self part:p];
    NSWindow *w = _visor.tabGroup.selectedWindow ?: _visor; NSRect f = w.frame; NSRunningApplication *a = _before; _before = nil;
    [self slide:w to:below(f) then:^{
        if (!self->_visor) return;
        self->_down = YES; [self park:w]; [w setFrame:f display:NO]; [self now];      // Finder remembers places: not one below the screen
        if (a && !a.terminated && NSApp.active) [a activateWithOptions:0];
    }];
}
- (void)unvisor {
    NSWindow *v = _visor; if (!v) return; if (_down) { [v orderFront:nil]; [self unpark:v]; } _visor = nil;
    for (NSWindow *t in tabsOf(v)) { t.collectionBehavior = _manner; t.restorable = YES; }
    NSWindow *w = v.tabGroup.selectedWindow ?: v; if (_down || _sliding) [w orderFront:nil]; [w setFrame:_home display:YES]; level(w); _down = NO;
}
- (FMPair *)pairOf:(NSWindow *)w { for (FMPair *p in _pairs) if (p.left == w || p.right == w) return p; return nil; }
- (void)dual {
    NSWindow *w = NSApp.keyWindow; if (!isBrowser(w)) w = NSApp.mainWindow;
    if (!isBrowser(w)) for (NSWindow *o in NSApp.orderedWindows) if (isBrowser(o) && onShow(o)) { w = o; break; }
    if (!isBrowser(w) || _pairing || (w.styleMask & NSWindowStyleMaskFullScreen)) { NSBeep(); return; }
    FMPair *p = [self pairOf:w]; if (p) { [self part:p]; return; }
    NSArray *all = tabsOf(w);
    if (all.count > 1) { NSUInteger i = [all indexOfObject:w]; [self join:w with:all[i + 1 < all.count ? i + 1 : i - 1]]; return; }
    _pairing = YES; [w makeKeyAndOrderFront:nil]; [NSApp sendAction:@selector(newWindowForTab:) to:nil from:nil]; [self await:w tries:40];
}
- (void)await:(NSWindow *)w tries:(int)n {        // Finder makes the new tab in its own time
    for (NSWindow *t in tabsOf(w)) if (t != w) { _pairing = NO; [self join:w with:t]; return; }
    if (!n) { _pairing = NO; NSBeep(); return; }
    __weak FM_CLASS *me = self; dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 25 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ safely(^{ [me await:w tries:n - 1]; }); });
}
- (void)join:(NSWindow *)l with:(NSWindow *)r {
    NSRect f = l.frame, v = l.screen.visibleFrame; CGFloat least = MAX(l.minSize.width, 480) * 2;
    if (f.size.width < least) { f.size.width = MIN(least, v.size.width); f.origin.x = MAX(v.origin.x, MIN(f.origin.x, NSMaxX(v) - f.size.width)); }
    level(l); [r.tabGroup removeWindow:r]; if (l.tabGroup.selectedWindow != l) l.tabGroup.selectedWindow = l;
    CGFloat half = floor(f.size.width / 2); FMPair *p = [FMPair new]; p.l = l; p.r = r;
    [l setFrame:NSMakeRect(f.origin.x, f.origin.y, half, f.size.height) display:YES];
    [r setFrame:NSMakeRect(NSMaxX(l.frame), f.origin.y, f.size.width - half, f.size.height) display:YES];
    [r orderWindow:NSWindowBelow relativeTo:l.windowNumber]; [p note]; [_pairs addObject:p]; [l makeKeyAndOrderFront:nil]; [self soon];
}
- (void)part:(FMPair *)p {     // the right side's tabs go back beside the left side's
    NSWindow *l = p.left, *r = p.right, *key = NSApp.keyWindow == r ? r : l; NSRect f = NSUnionRect(l.frame, r.frame); [_pairs removeObject:p];
    for (NSWindow *t in tabsOf(r).copy) [tabsOf(l).lastObject addTabbedWindow:t ordered:NSWindowAbove];
    if (key.tabGroup.selectedWindow != key) key.tabGroup.selectedWindow = key;
    [key setFrame:f display:YES]; level(key); [key makeKeyAndOrderFront:nil]; [self soon];
}
- (void)stretch:(NSWindow *)w {
    FMPair *p = [self pairOf:w]; if (!p || _busyPair) return;
    NSWindow *l = p.left, *r = p.right; NSRect a = l.frame, b = r.frame; BOOL isLeft = w == l;
    if (NSEqualRects(isLeft ? a : b, isLeft ? p.lf : p.rf)) return;
    if (isLeft) { BOOL sized = a.size.width != p.lf.size.width; CGFloat x = NSMaxX(a);
        b = NSMakeRect(x, a.origin.y, sized ? MAX(r.minSize.width, NSMaxX(p.rf) - x) : p.rf.size.width, a.size.height); }
    else { BOOL sized = b.size.width != p.rf.size.width; CGFloat wide = sized ? MAX(l.minSize.width, b.origin.x - p.lf.origin.x) : p.lf.size.width;
        a = NSMakeRect(b.origin.x - wide, b.origin.y, wide, b.size.height); }
    _busyPair = YES; [isLeft ? r : l setFrame:isLeft ? b : a display:YES]; _busyPair = NO; [p note];
    for (FMStrip *s in _strips) if (s.owner == l || s.owner == r) [s place];
}
- (void)together:(NSWindow *)w { FMPair *p = [self pairOf:w]; if (!p) return; NSWindow *o = p.left == w ? p.right : p.left; if (o.visible && !o.miniaturized) [o orderWindow:NSWindowBelow relativeTo:w.windowNumber]; }
- (void)away:(NSWindow *)w down:(BOOL)d {
    FMPair *p = [self pairOf:w]; if (!p || _busyPair) return;
    NSWindow *o = p.left == w ? p.right : p.left; _busyPair = YES; if (d && !o.miniaturized) [o miniaturize:nil]; if (!d && o.miniaturized) [o deminiaturize:nil]; _busyPair = NO;
}
// When a window of a pair closes another tab stands for its side; when it was the last, the other side takes the whole place.
- (void)leaving:(NSWindow *)w {
    for (FMPair *p in _pairs.copy) for (int side = 0; side < 2; side++) {
        NSWindow *mine = side ? p.r : p.l, *other = side ? p.left : p.right; if (mine != w && ![tabsOf(mine) containsObject:w]) continue;
        NSWindow *next = nil; for (NSWindow *t in tabsOf(w)) if (t != w) { next = t; break; }
        if (next) { if (mine == w) { if (side) p.r = next; else p.l = next; } continue; }
        NSRect f = NSUnionRect(p.left.frame, p.right.frame); [_pairs removeObject:p]; [other setFrame:f display:YES];
    }
}
- (void)closing:(NSWindow *)w { [self leaving:w]; for (FMStrip *s in _strips.copy) if (s.owner == w) { [s remove]; [_strips removeObject:s]; } [self soon]; }
- (void)soon {
    if (_waiting || !_on) return;
    _waiting = YES; __weak FM_CLASS *me = self;
    dispatch_async(dispatch_get_main_queue(), ^{ [me later]; });
}
- (void)later {
    _waiting = NO; [self now];
}
- (void)rest {
    if (!_on) return;
    CFTimeInterval t = CACurrentMediaTime();
    if (t - _tinted >= 0.1) { _tinted = t; [self tintAll]; safely(^{ dockBar(set(@"dock") != 0); }); }
    else if (!_again) { _again = YES; [self performSelector:@selector(woken) withObject:nil afterDelay:0.11 inModes:@[NSRunLoopCommonModes]]; }
}
- (void)woken { _again = NO; }
- (void)tintAll { if (_on) safely(^{ for (NSWindow *w in NSApp.windows) { if (isBrowser(w) && onShow(w)) eachTable(w.contentView, ^(NSTableView *t) { [self tint:t]; }); if ((isBrowser(w) && onShow(w)) || (isDesktop(w) && w.visible)) eachIcon(w.contentView); } }); }
- (void)tint:(NSTableView *)t {
    if (_on && [t.className isEqual:@"TSidebarView"] && [t isKindOfClass:NSOutlineView.class]) {
        [t enumerateAvailableRowViewsUsingBlock:^(NSTableRowView *rv, NSInteger row) { NSView *c = row < 0 ? nil : [t viewAtColumn:0 row:row makeIfNecessary:NO]; if (c) colour(c, [(NSOutlineView *)t itemAtRow:row]); }]; return;
    }
    if (!_on || !([t.className isEqual:@"TListView"] || [t.className isEqual:@"TBrowserTableView"])) return;
    [t enumerateAvailableRowViewsUsingBlock:^(NSTableRowView *rv, NSInteger row) { tintRow(t, rv, row); }];
}
- (void)now {
    if (!_on || _busy) return;
    _busy = YES; @try { [self sync]; } @catch (NSException *e) { NSLog(@"FinderMate: %@", e); } _busy = NO;
}
// Every tab has a strip of its own, tied to its window, also while the tab is hidden. When tabs change the strip then comes
// and goes with the window in one step. One strip moved from tab to tab left a gap of up to 50 ms.
- (void)sync {
    NSMutableArray<FMStrip *> *left = _strips.mutableCopy, *kept = [NSMutableArray array]; __weak FM_CLASS *me = self;
    for (NSWindow *w in NSApp.windows) {
        if (!isBrowser(w)) continue;
        BOOL full = NO, seen = NO;
        for (NSWindow *t in tabsOf(w)) { full |= (t.styleMask & NSWindowStyleMaskFullScreen) != 0; seen |= t.visible; }
        showNativeBar(w, full);
        if (full || !seen || w.miniaturized) continue;
        FMStrip *s = nil;
        for (FMStrip *o in left) if (o.owner == w) { s = o; break; }
        if (s) [left removeObject:s]; else { s = [FMStrip new]; s.changed = ^{ [me now]; [me soon]; }; }
        [kept addObject:s]; if (onShow(w)) [self makeRoom:w];
        [s showFor:w];
    }
    for (FMStrip *s in left) [s remove];
    _strips = kept; [self noteSoon];
}
// A window right under the menu bar is shortened, so that its strip stays on the screen.
- (void)makeRoom:(NSWindow *)w {
    if (NSEvent.pressedMouseButtons || w.inLiveResize || !w.screen) return;
    NSRect f = w.frame; CGFloat over = NSMaxY(f) + kHeight - NSMaxY(w.screen.visibleFrame);
    if (over < 0.5) return;
    f.size.height = MAX(w.minSize.height, f.size.height - over); f.origin.y = NSMaxY(w.screen.visibleFrame) - kHeight - f.size.height;
    [w setFrame:f display:YES];
}
- (NSString *)status {
    NSMutableArray *o = [NSMutableArray array];
    for (FMStrip *s in _strips) { NSWindow *w = s.owner; if (!onShow(w)) continue; NSMutableArray *a = [NSMutableArray array];
        for (NSTitlebarAccessoryViewController *c in w.titlebarAccessoryViewControllers) [a addObject:[NSString stringWithFormat:@"%@%@", holdsTabBar(c.view) ? @"tab bar" : c.view.className, c.hidden ? @" hidden" : @""]];
        [o addObject:[NSString stringWithFormat:@"%lu tabs, on '%@' window %@ strip %@ native bar %d [%@]", s.tabs.count, w.title, NSStringFromRect(w.frame), NSStringFromRect(s.panel.frame), w.tabGroup.tabBarVisible, [a componentsJoinedByString:@", "]]]; }
    return [NSString stringWithFormat:@"%lu strips, %lu pairs, %lu faults; %@", _strips.count, _pairs.count, faults, [o componentsJoinedByString:@" | "]];
}
@end
