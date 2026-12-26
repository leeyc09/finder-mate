// A stand-in for Finder: windows of a class with the same name, native tabs, and the payload inside.
// Does things at random and stops at the first wrong thing, so that Finder does not have to find it.   harness <payload bundle> <steps> <seed>
#import <Cocoa/Cocoa.h>
#include <sys/xattr.h>
@interface NSObject (P) - (NSString *)install; - (void)uninstall; - (void)dual; - (void)visor; - (void)apply:(NSString *)j; - (void)tell:(NSString *)j; - (void)menu:(NSMenu *)m; - (BOOL)key:(int)c flags:(NSEventModifierFlags)f first:(BOOL)x; - (void)folders:(NSURL *(*)(NSWindow *))f go:(void (*)(NSWindow *, NSURL *))g open:(NSWindow *(*)(NSURL *))o file:(NSString *)p; - (void)write; - (NSArray *)openWindows; - (void)comeBack; - (void)setGone:(BOOL)g; - (void)sync; @end
@interface TBrowserWindow : NSWindow @property (strong) NSURL *folder; @end
@interface TContextMenu : NSMenu @end
@implementation TContextMenu @end
static NSURL *folderOf(NSWindow *w) { return ((TBrowserWindow *)w).folder; }
static void goTo(NSWindow *w, NSURL *u) { ((TBrowserWindow *)w).folder = u; }
static NSMutableArray *all; static int made;
@interface App : NSApplication @end      // always the active one, as far as the payload can see
@implementation App
- (BOOL)isActive { return YES; }
- (NSWindow *)keyWindow { NSWindow *w = super.keyWindow; if (w) return w; for (NSWindow *o in self.orderedWindows) if (o.visible && [o.className isEqual:@"TBrowserWindow"]) return o; return nil; }
- (BOOL)sendAction:(SEL)a to:(id)t from:(id)s { if (!t && [self.keyWindow respondsToSelector:a]) t = self.keyWindow; return [super sendAction:a to:t from:s]; }
@end
static NSWindow *make(void);
@implementation TBrowserWindow
- (void)newWindowForTab:(id)s { NSWindow *w = make(); [self addTabbedWindow:w ordered:NSWindowAbove]; [w makeKeyAndOrderFront:nil]; }
- (BOOL)canBecomeKeyWindow { return YES; } - (BOOL)canBecomeMainWindow { return YES; }
@end
// A list like Finder's: 200 rows of which every third has a tag; row r has label r % 7 + 1.
@interface TListView : NSTableView @end
@implementation TListView @end
@interface TTagsImageView : NSImageView @end
@implementation TTagsImageView @end
@interface Node : NSObject @property (strong) NSURL *fileURL, *previewItemURL; @property int label; @end
@implementation Node @end
@interface Source : NSObject <NSTableViewDataSource, NSTableViewDelegate> @end
static NSMutableArray<Node *> *nodes; static NSImage *dot;
@implementation Source
- (NSInteger)numberOfRowsInTableView:(NSTableView *)t { return nodes.count; }
- (id)tableView:(NSTableView *)t objectValueForTableColumn:(NSTableColumn *)c row:(NSInteger)r { return nodes[r]; }
- (NSView *)tableView:(NSTableView *)t viewForTableColumn:(NSTableColumn *)c row:(NSInteger)r {
    NSTableCellView *v = [t makeViewWithIdentifier:@"c" owner:self]; if (!v) { v = [NSTableCellView new]; v.identifier = @"c"; TTagsImageView *i = [[TTagsImageView alloc] initWithFrame:NSMakeRect(300, 2, 12, 12)]; [v addSubview:i]; }
    ((NSImageView *)v.subviews[0]).image = nodes[r].label ? dot : nil; return v; }
@end
static Source *source;
// A sidebar like Finder's: symbols for eight places, of which every fourth is not a folder.
@interface TSidebarView : NSOutlineView @end
@implementation TSidebarView @end
@interface TImageView : NSImageView @end
@implementation TImageView @end
@interface Side : NSObject <NSOutlineViewDataSource, NSOutlineViewDelegate> @end
static NSMutableArray<Node *> *places; static Side *sideSource;
static NSImage *symbol(void) { NSImage *i = [[NSImage imageWithSystemSymbolName:@"folder" accessibilityDescription:nil] copy]; i.template = YES; return i; }
@implementation Side
- (NSInteger)outlineView:(NSOutlineView *)o numberOfChildrenOfItem:(id)i { return i ? 0 : places.count; }
- (id)outlineView:(NSOutlineView *)o child:(NSInteger)n ofItem:(id)i { return places[n]; }
- (BOOL)outlineView:(NSOutlineView *)o isItemExpandable:(id)i { return NO; }
- (NSView *)outlineView:(NSOutlineView *)o viewForTableColumn:(NSTableColumn *)c item:(id)i { NSTableCellView *v = [o makeViewWithIdentifier:@"s" owner:self]; if (!v) { v = [NSTableCellView new]; v.identifier = @"s"; [v addSubview:[[TImageView alloc] initWithFrame:NSMakeRect(0, 0, 20, 20)]]; } ((NSImageView *)v.subviews[0]).image = symbol(); return v; }
@end
static NSOutlineView *sideIn(NSWindow *w) { for (NSView *v in w.contentView.subviews) if ([v isKindOfClass:NSScrollView.class] && [((NSScrollView *)v).documentView isKindOfClass:TSidebarView.class]) return ((NSScrollView *)v).documentView; return nil; }
static NSImageView *sideIcon(NSWindow *w, NSInteger r) { return [[sideIn(w) viewAtColumn:0 row:r makeIfNecessary:NO] subviews][0]; }
static int looked;
static NSString *wrongSide(NSWindow *w, BOOL on) { [sideIn(w) layoutSubtreeIfNeeded]; for (NSUInteger r = 0; r < places.count; r++) { NSImageView *v = sideIcon(w, r); if (!v) continue; looked++; if (v.image.template != (!on || !places[r].previewItemURL.isFileURL)) return [NSString stringWithFormat:@"sidebar row %lu is %@", r, v.image.template ? @"plain" : @"in colour"]; } return nil; }

static void prepare(NSString *dir) {
    places = [NSMutableArray array]; sideSource = [Side new]; for (int i = 0; i < 8; i++) { Node *n = [Node new]; n.previewItemURL = i % 4 ? [[NSURL fileURLWithPath:@[@"", @"/Applications", @"/Users", @"/"][i % 4]] fileReferenceURL] : [NSURL URLWithString:@"x-applefinder-vnode:AirDrop"]; [places addObject:n]; }
    nodes = [NSMutableArray array]; source = [Source new]; dot = [NSImage imageNamed:NSImageNameStatusAvailable]; [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    for (int i = 0; i < 200; i++) { Node *n = [Node new]; NSString *f = [dir stringByAppendingFormat:@"/%d", i]; [@"" writeToFile:f atomically:NO encoding:NSUTF8StringEncoding error:nil]; n.fileURL = [NSURL fileURLWithPath:f]; n.label = i % 3 ? 0 : i % 7 + 1; if (n.label) [n.fileURL setResourceValue:@(n.label) forKey:NSURLLabelNumberKey error:nil]; [nodes addObject:n]; }
}
static NSTableView *tableIn(NSWindow *w) { for (NSView *v in w.contentView.subviews) if ([v isKindOfClass:NSScrollView.class]) return ((NSScrollView *)v).documentView; return nil; }
static NSString *wrongTint(NSWindow *w) {
    NSTableView *t = tableIn(w); __block NSString *bad = nil; NSRange seen = [t rowsInRect:t.visibleRect];
    NSArray *c = @[NSNull.null, NSColor.systemGrayColor, NSColor.systemGreenColor, NSColor.systemPurpleColor, NSColor.systemBlueColor, NSColor.systemYellowColor, NSColor.systemRedColor, NSColor.systemOrangeColor];
    [t enumerateAvailableRowViewsUsingBlock:^(NSTableRowView *rv, NSInteger r) { if (r < 0 || !NSLocationInRange(r, seen) || ![t viewAtColumn:0 row:r makeIfNecessary:NO]) return; int n = 0; id got = NSNull.null; for (NSView *s in rv.subviews) if ([s.className hasPrefix:@"FMTint"]) { n++; if (!s.hidden) got = [s valueForKey:@"color"]; }
        id want = rv.selected ? c[0] : c[nodes[r].label]; if (n > 1 || ![got isEqual:want]) { NSView *c = [t viewAtColumn:0 row:r makeIfNecessary:NO]; NSTableCellView *cc = (id)c; bad = [NSString stringWithFormat:@"row %ld has %d tints; cell %@ object %@ dots %@ hid %d; row frame %@ visible %@ seen %@ window visible %d sel %d occl %lu", r, n, c.className, [(id)cc.objectValue className], [c.subviews[0] className], [c.subviews[0] isHidden], NSStringFromRect(rv.frame), NSStringFromRect(t.visibleRect), NSStringFromRange(seen), w.visible, !w.tabGroup || w.tabGroup.selectedWindow == w, w.occlusionState]; } }]; return bad;
}
// The desktop and an icon view: tags as an array in the one, as a C++ vector in the other.
@interface TTitleBubbleView : NSView @end
@implementation TTitleBubbleView @end
@interface TDesktopWindow : NSWindow @end
@implementation TDesktopWindow @end
@interface TDesktopIconView : NSView @property (strong) NSArray *tagColorIndexes; @property BOOL chosen; @end
@implementation TDesktopIconView - (BOOL)titleBubbleViewIsSelected { return _chosen; } @end
@interface TIconView : NSView { @public int *vec[3]; } @property BOOL chosen; @end
@implementation TIconView - (const void *)tagColorIndexes { return vec; } - (BOOL)titleBubbleViewIsSelected { return _chosen; } @end
@interface TIconCollectionView : NSCollectionView @end
@implementation TIconCollectionView @end
@interface IconItem : NSCollectionViewItem @end
static void titled(NSView *v) { [v addSubview:[[TTitleBubbleView alloc] initWithFrame:NSMakeRect(5, 5, 50, 15)]]; }
@implementation IconItem - (void)loadView { self.view = [[TIconView alloc] initWithFrame:NSMakeRect(0, 0, 60, 60)]; titled(self.view); } @end
@interface IconSource : NSObject <NSCollectionViewDataSource> @end
@implementation IconSource
- (NSInteger)collectionView:(NSCollectionView *)c numberOfItemsInSection:(NSInteger)s { return 6; }
- (NSCollectionViewItem *)collectionView:(NSCollectionView *)c itemForRepresentedObjectAtIndexPath:(NSIndexPath *)i { return [c makeItemWithIdentifier:@"i" forIndexPath:i]; }
@end
static NSWindow *desk; static NSMutableArray<NSView *> *icons; static IconSource *iconSource; static TIconCollectionView *grid;
static void makeDesk(void) {
    desk = [[TDesktopWindow alloc] initWithContentRect:NSMakeRect(0, 100, 500, 400) styleMask:0 backing:NSBackingStoreBuffered defer:NO]; desk.releasedWhenClosed = NO; icons = [NSMutableArray array];
    for (int i = 0; i < 6; i++) { TDesktopIconView *v = [[TDesktopIconView alloc] initWithFrame:NSMakeRect(i * 70, 300, 60, 60)]; titled(v); [desk.contentView addSubview:v]; [icons addObject:v]; }
    NSCollectionViewFlowLayout *l = [NSCollectionViewFlowLayout new]; l.itemSize = NSMakeSize(60, 60); grid = [[TIconCollectionView alloc] initWithFrame:NSMakeRect(0, 0, 500, 200)]; grid.collectionViewLayout = l; iconSource = [IconSource new];
    [grid registerClass:IconItem.class forItemWithIdentifier:@"i"]; grid.dataSource = iconSource; NSScrollView *sv = [[NSScrollView alloc] initWithFrame:NSMakeRect(0, 0, 500, 200)]; sv.documentView = grid; [desk.contentView addSubview:sv]; [desk orderFront:nil]; [desk.contentView layoutSubtreeIfNeeded];
}
static int want[12]; static BOOL sel[12]; static int iconsLooked;
static NSView *iconAt(int i) { if (i < 6) return icons[i]; return [grid itemAtIndexPath:[NSIndexPath indexPathForItem:i - 6 inSection:0]].view; }
static void tagIcon(int i, int n) {
    NSView *v = iconAt(i); if (!v) return; want[i] = n; sel[i] = random() % 4 == 0;
    if (i < 6) { ((TDesktopIconView *)v).tagColorIndexes = n ? @[@(random() % 7 + 1), @(n)] : @[]; ((TDesktopIconView *)v).chosen = sel[i]; return; }
    TIconView *t = (TIconView *)v; t.chosen = sel[i]; free(t->vec[0]); t->vec[0] = t->vec[1] = t->vec[2] = NULL; if (n) { t->vec[0] = malloc(8); t->vec[0][0] = 3; t->vec[0][1] = n; t->vec[1] = t->vec[2] = t->vec[0] + 2; }
}
static NSString *wrongIcon(BOOL on) {
    NSArray *c = @[NSNull.null, NSColor.systemGrayColor, NSColor.systemGreenColor, NSColor.systemPurpleColor, NSColor.systemBlueColor, NSColor.systemYellowColor, NSColor.systemRedColor, NSColor.systemOrangeColor];
    for (int i = 0; i < 12; i++) { NSView *v = iconAt(i); if (!v) continue; iconsLooked++; id got = c[0]; int n = 0; for (NSView *s in v.subviews) if ([s.className hasPrefix:@"FMTint"]) { n++; if (!s.hidden) got = [s valueForKey:@"color"]; }
        if (n > 1 || ![got isEqual:on && !sel[i] ? c[want[i]] : c[0]]) return [NSString stringWithFormat:@"icon %d has %d tints, %@", i, n, got]; }
    return nil;
}
// Finder's window for copying, with a bar for each copy.
@interface TProgressWindowController : NSWindowController @end
@implementation TProgressWindowController @end
static NSMutableArray<NSProgressIndicator *> *copies; static TProgressWindowController *copying;
static NSString *wrongDock(BOOL on) {
    double sum = 0; for (NSProgressIndicator *i in copies) sum += i.doubleValue / 100; NSView *v = NSApp.dockTile.contentView; BOOL ours = [v.className hasPrefix:@"FMDock"];
    if (ours != (on && copies.count > 0)) return ours ? @"a bar in the Dock and nothing to copy" : @"no bar in the Dock"; if (!ours) return nil;
    double p = [[v valueForKey:@"part"] doubleValue]; return fabs(p - sum / copies.count) > 0.011 ? [NSString stringWithFormat:@"the Dock says %.2f, not %.2f", p, sum / copies.count] : nil;
}
static void doCopy(void) {
    if (!copying) { copies = [NSMutableArray array]; NSWindow *w = [[NSWindow alloc] initWithContentRect:NSMakeRect(900, 100, 300, 200) styleMask:NSWindowStyleMaskTitled backing:NSBackingStoreBuffered defer:NO]; w.releasedWhenClosed = NO; copying = [[TProgressWindowController alloc] initWithWindow:w]; }
    int k = random() % 3;
    if (k == 0 && copies.count < 3) { NSProgressIndicator *i = [[NSProgressIndicator alloc] initWithFrame:NSMakeRect(10, 10 + 40 * copies.count, 200, 20)]; i.indeterminate = NO; i.maxValue = 100; [copies addObject:i]; [copying.window.contentView addSubview:i]; [copying.window orderFront:nil]; }
    else if (k == 1 && copies.count) { [copies.lastObject removeFromSuperview]; [copies removeLastObject]; if (!copies.count) [copying.window orderOut:nil]; }
    for (NSProgressIndicator *i in copies) i.doubleValue = random() % 101;
}
@interface Menu : NSObject @end
static NSWindow *make(void);
@implementation Menu - (void)fresh:(id)s { [make() makeKeyAndOrderFront:nil]; } @end
static Menu *menuTarget;
static void makeMenu(void) { menuTarget = [Menu new]; NSMenu *m = [NSMenu new], *f = [[NSMenu alloc] initWithTitle:@"File"]; NSMenuItem *t = [m addItemWithTitle:@"File" action:nil keyEquivalent:@""]; t.submenu = f; [f addItemWithTitle:@"New" action:@selector(fresh:) keyEquivalent:@"n"].target = menuTarget; NSApp.mainMenu = m; }
static NSMutableArray *keep;
static NSWindow *make(void) {
    NSWindow *w = [[TBrowserWindow alloc] initWithContentRect:NSMakeRect(200 + arc4random_uniform(300), 200, 900, 400) styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable | NSWindowStyleMaskFullSizeContentView backing:NSBackingStoreBuffered defer:NO];
    w.releasedWhenClosed = NO; w.title = [NSString stringWithFormat:@"w%d", ++made]; w.tabbingIdentifier = @"t"; w.toolbar = [[NSToolbar alloc] initWithIdentifier:@"x"]; w.minSize = NSMakeSize(300, 200); w.animationBehavior = NSWindowAnimationBehaviorNone;
    NSScrollView *sv = [[NSScrollView alloc] initWithFrame:w.contentView.bounds]; sv.autoresizingMask = 18; TListView *t = [[TListView alloc] initWithFrame:sv.bounds]; [t addTableColumn:[[NSTableColumn alloc] initWithIdentifier:@"n"]]; t.dataSource = source; t.delegate = source; sv.documentView = t; [w.contentView addSubview:sv];
    NSScrollView *ss = [[NSScrollView alloc] initWithFrame:NSMakeRect(500, 0, 200, 250)]; TSidebarView *sb = [[TSidebarView alloc] initWithFrame:ss.bounds]; NSTableColumn *sc = [[NSTableColumn alloc] initWithIdentifier:@"s"]; [sb addTableColumn:sc]; sb.outlineTableColumn = sc; sb.dataSource = sideSource; sb.delegate = sideSource; sb.rowHeight = 20; ss.documentView = sb; [w.contentView addSubview:ss]; [sb reloadData];
    ((TBrowserWindow *)w).folder = [NSURL fileURLWithPath:NSHomeDirectory()]; [all addObject:w]; [keep addObject:w]; return w;
}
static double tall = 34;
static NSWindow *openAt(NSURL *u) { NSWindow *w = make(); [w makeKeyAndOrderFront:nil]; goTo(w, u); return w; }
static void spin(double s) { NSDate *e = [NSDate dateWithTimeIntervalSinceNow:s]; while (e.timeIntervalSinceNow > 0) { NSEvent *v = [NSApp nextEventMatchingMask:NSEventMaskAny untilDate:[NSDate dateWithTimeIntervalSinceNow:0.004] inMode:NSDefaultRunLoopMode dequeue:YES]; if (v) [NSApp sendEvent:v]; } }
@implementation NSObject (Tell)
- (void)tell:(NSString *)j { tall = [j containsString:@"\"narrow\":1"] ? 26 : 34; [(id)self apply:j]; }
@end
int main(int n, char **a) { @autoreleasepool {
    [App sharedApplication]; NSApp.activationPolicy = NSApplicationActivationPolicyAccessory; [NSApp finishLaunching]; all = [NSMutableArray array]; NSString *dir = [NSTemporaryDirectory() stringByAppendingFormat:@"fmharness%d", getpid()]; prepare(dir); keep = [NSMutableArray array]; makeMenu(); makeDesk();
    NSBundle *b = [NSBundle bundleWithPath:@(a[1])]; NSError *e = nil; if (![b loadAndReturnError:&e]) { NSLog(@"%@", e); return 1; }
    id p = [[b principalClass] new]; [make() makeKeyAndOrderFront:nil]; [p install]; [p folders:folderOf go:goTo open:openAt file:[NSTemporaryDirectory() stringByAppendingFormat:@"fm-tabs-%d.json", getpid()]]; srandom(atoi(a[3])); int bad = 0, steps = atoi(a[2]);
    for (int i = 0; i < steps && !bad; i++) { @autoreleasepool {
        NSMutableArray<NSWindow *> *open = [NSMutableArray array]; for (NSWindow *w in all) if (w.visible) [open addObject:w]; [all setArray:open];
        if (!open.count) { [make() makeKeyAndOrderFront:nil]; spin(0.02); continue; }
        NSWindow *w = open[random() % open.count], *s = w.tabGroup.selectedWindow ?: w; int act = random() % 27; if (atoi(a[3]) >= 200) { act = (int[]){16, 2, 2, 16, 16, 4, 16, 16, 0, 16, 16, 9}[i % 12]; NSWindow *v = [p valueForKey:@"_visor"]; if (v.visible) { w = v.tabGroup.windows.count > 1 ? v.tabGroup.windows[random() % v.tabGroup.windows.count] : v; s = v.tabGroup.selectedWindow ?: v; } }      // the visor with tabs, step by step
        if (atoi(a[3]) / 100 == 1) act = (int[]){0, 0, 2, 4, 5, 6}[random() % 6];      // seeds from 100: mostly the dual mode and the order of tabs
        NSString *name = @"";
        @try { switch (act) {
            case 0: case 1: name = @"dual"; [s makeKeyAndOrderFront:nil]; [p dual]; break;
            case 2: name = @"new tab"; if (open.count < 9) [s performSelector:@selector(newWindowForTab:) withObject:nil]; break;
            case 3: name = @"new window"; if (open.count < 9) [make() makeKeyAndOrderFront:nil]; break;
            case 4: name = @"choose"; w.tabGroup.selectedWindow = w; [w makeKeyAndOrderFront:nil]; break;
            case 5: name = @"reorder"; if (w.tabGroup.windows.count > 1) { [p performSelector:@selector(reorder:to:) withObject:w withObject:@(random() % w.tabGroup.windows.count)]; } break;
            case 6: name = @"tear off"; if (w.tabGroup.windows.count > 1) [w moveTabToNewWindow:nil]; break;
            case 7: name = @"move"; [s setFrameOrigin:NSMakePoint(100 + random() % 400, 100 + random() % 300)]; break;
            case 8: name = @"resize"; [s setFrame:NSMakeRect(s.frame.origin.x, s.frame.origin.y, 500 + random() % 500, 300 + random() % 200) display:YES]; break;
            case 10: case 11: name = @"scroll"; [tableIn(s) scrollRowToVisible:random() % 200]; break;
            case 12: name = @"select"; [tableIn(s) selectRowIndexes:[NSIndexSet indexSetWithIndex:random() % 200] byExtendingSelection:NO]; break;
            case 13: { name = @"change a tag"; Node *x = nodes[random() % 40]; x.label = random() % 8; dot = [dot copy]; [x.fileURL setResourceValue:@(x.label) forKey:NSURLLabelNumberKey error:nil]; const char *path = x.fileURL.fileSystemRepresentation, *tags = "com.apple.metadata:_kMDItemUserTags"; removexattr(path, tags, 0);
                if (x.label && random() % 2) { removexattr(path, "com.apple.FinderInfo", 0); NSData *d = [NSPropertyListSerialization dataWithPropertyList:@[@"plain", [NSString stringWithFormat:@"tag\n%d", (int)x.label]] format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil]; setxattr(path, tags, d.bytes, d.length, 0, 0); }      // as other tools leave it
                spin(0.6); for (NSWindow *o in open) { NSTableView *t = tableIn(o); [t enumerateAvailableRowViewsUsingBlock:^(NSTableRowView *rv, NSInteger r) { if (r >= 0 && nodes[r] == x) ((NSImageView *)[[t viewAtColumn:0 row:r makeIfNecessary:NO] subviews][0]).image = x.label ? dot : nil; }]; } spin(0.25); break; }
            case 16: case 17: { name = @"visor"; if (atoi(a[3]) / 100 == 1) break; NSWindow *v = [p valueForKey:@"_visor"]; NSArray *had = v ? [p valueForKey:@"_parked"] ?: (v.tabGroup.windows.count ? v.tabGroup.windows.copy : @[v]) : nil; BOOL was = [[p valueForKey:@"_down"] boolValue]; BOOL paired = [[p valueForKey:@"_pairs"] count] > 0; [p visor]; spin(0.7);
                if (getenv("TALK")) printf("step %d visor had %d tabs, was %s\n", i, (int)had.count, was ? "down" : "up"); NSWindow *x = [p valueForKey:@"_visor"]; BOOL now = [[p valueForKey:@"_down"] boolValue]; NSArray *has = x ? [p valueForKey:@"_parked"] ?: (x.tabGroup.windows.count ? x.tabGroup.windows.copy : @[x]) : nil; NSWindow *top = x.tabGroup.selectedWindow ?: x;
                if (!x) { printf("step %d: no visor\n", i); bad = 1; } if (had && (paired ? ![[NSSet setWithArray:had] isSubsetOfSet:[NSSet setWithArray:has ?: @[]]] : ![had isEqual:has])) { printf("step %d: the visor had %d tabs and has %d\n", i, (int)had.count, (int)has.count); bad = 1; }
                if (was && now) { printf("step %d: the visor did not come up\n", i); bad = 1; } if (now == top.visible) { printf("step %d: the visor is %s but %s\n", i, now ? "down" : "up", top.visible ? "visible" : "hidden"); bad = 1; }
                if (was && !now && fabs(NSMinY(top.frame) - NSMinY(top.screen.visibleFrame)) > 1) { printf("step %d: the visor stands at %s\n", i, NSStringFromRect(top.frame).UTF8String); bad = 1; } } break;
            case 19: { name = @"copy"; doCopy(); NSString *t = nil; for (int q = 0; q < 50 && (q < 5 || t); q++) { spin(0.02); t = wrongDock(YES); } if (t) { printf("step %d: %s\n", i, t.UTF8String); bad = 1; }
                if (getenv("DOCK") && copies.count) { NSView *v = NSApp.dockTile.contentView; NSBitmapImageRep *b = [v bitmapImageRepForCachingDisplayInRect:v.bounds]; [v cacheDisplayInRect:v.bounds toBitmapImageRep:b]; [[b representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:@(getenv("DOCK")) atomically:YES]; } } break;
            case 20: { name = @"tab here"; if (open.count > 8) break; NSURL *u = [NSURL fileURLWithPath:random() % 2 ? @"/Users" : @"/Applications"]; [s makeKeyAndOrderFront:nil]; goTo(s, u); NSUInteger n = s.tabGroup.windows.count ?: 1; [p key:17 flags:NSEventModifierFlagCommand first:YES]; spin(0.1); NSWindow *t = s.tabGroup.selectedWindow;
                if (s.tabGroup.windows.count != n + 1 || t == s || ![folderOf(t) isEqual:u]) { printf("step %d: the new tab shows %s\n", i, folderOf(t).path.UTF8String); bad = 1; } } break;
            case 21: { name = @"reopen"; if (open.count > 8 || open.count < 2) break; NSURL *u = [NSURL fileURLWithPath:random() % 2 ? @"/Library" : @"/System"]; goTo(s, u); [s close]; spin(0.1); NSWindow *o = nil; for (NSWindow *x in open) if (x != s && x.visible) o = x.tabGroup.selectedWindow ?: x; if (!o) break; [o makeKeyAndOrderFront:nil];
                [p key:17 flags:NSEventModifierFlagCommand | NSEventModifierFlagShift first:YES]; spin(0.1); NSWindow *t = o.tabGroup.selectedWindow; if (t == o || ![folderOf(t) isEqual:u]) { printf("step %d: reopened %s, not %s\n", i, folderOf(t).path.UTF8String, u.path.UTF8String); bad = 1; } } break;
            case 22: { name = @"tab by number"; NSArray *g = s.tabGroup.windows; [s makeKeyAndOrderFront:nil]; if ([p key:18 flags:NSEventModifierFlagCommand first:YES]) { printf("step %d: numbers taken though off\n", i); bad = 1; } if (g.count < 2) break;
                [p tell:@"{\"numbers\":1}"]; [p key:18 flags:NSEventModifierFlagCommand first:YES]; if (s.tabGroup.selectedWindow != g.firstObject) { printf("step %d: not the first tab\n", i); bad = 1; } [p key:25 flags:NSEventModifierFlagCommand first:YES]; if (s.tabGroup.selectedWindow != g.lastObject) { printf("step %d: not the last tab\n", i); bad = 1; } [p tell:@"{}"]; } break;
            case 25: { name = @"start again"; if (open.count > 6) break; NSArray *dirs = @[@"/Users", @"/Applications", @"/Library", @"/System", @"/private"]; for (NSWindow *x in open) goTo(x, [NSURL fileURLWithPath:dirs[random() % 5]]);
                [p write]; NSArray *was = [p openWindows]; [p setGone:YES]; int out = random() % 3; for (NSWindow *x in open.copy) if (x.visible && (out == 0 || (out == 1 && random() % 2))) [x close]; spin(0.05); [p setGone:NO]; [p comeBack]; spin(0.05);
                NSMutableArray *now = [p openWindows].mutableCopy; for (NSDictionary *g in was) { NSUInteger at = [now indexOfObjectPassingTest:^BOOL(NSDictionary *n, NSUInteger k, BOOL *stop) { return [[NSCountedSet setWithArray:n[@"tabs"]] isEqual:[NSCountedSet setWithArray:g[@"tabs"]]]; }];
                    if (at == NSNotFound) { printf("step %d: did not come back: %s; now %s\n", i, [g[@"tabs"] componentsJoinedByString:@" "].UTF8String, [[[p openWindows] valueForKey:@"tabs"] description].UTF8String); bad = 1; } else [now removeObjectAtIndex:at]; }
                if (now.count) { printf("step %d: %d windows too many\n", i, (int)now.count); bad = 1; } } break;
            case 26: name = @"narrow tabs"; [p tell:random() % 2 ? @"{\"narrow\":1}" : @"{}"]; break;
            case 23: { name = @"colours off"; [p tell:@"{\"labels\":0,\"sidebar\":0,\"dock\":0}"]; spin(0.15); NSString *t = wrongIcon(NO) ?: wrongSide(s, NO) ?: wrongDock(NO); for (NSView *rv in tableIn(s).subviews) for (NSView *x in rv.subviews) if ([x.className hasPrefix:@"FMTint"]) t = @"a tint is left"; if (t) { printf("step %d switched off: %s\n", i, t.UTF8String); bad = 1; } [p tell:@"{\"strength\":60}"]; spin(0.15); } break;
            case 24: { name = @"menu"; TContextMenu *m = [TContextMenu new]; [m addItemWithTitle:@"Open" action:@selector(open:) keyEquivalent:@""]; [m addItemWithTitle:@"Paste" action:@selector(paste:) keyEquivalent:@""]; [m addItemWithTitle:@"Copy" action:@selector(copy:) keyEquivalent:@""]; NSArray *kept = m.itemArray.copy;
                [NSNotificationCenter.defaultCenter postNotificationName:NSMenuDidBeginTrackingNotification object:m]; [m removeAllItems]; for (NSMenuItem *x in kept) [m addItem:x]; spin(0.05);      // Finder fills its menu anew after it says that it opens
                static NSString *const L[][2] = {{@"ko", @"잘라내기"}, {@"en", @"Cut"}, {@"ja", @"カット"}, {@"zh-Hans", @"剪切"}, {@"es", @"Cortar"}}; int q = random() % 5; [p tell:[NSString stringWithFormat:@"{\"lang\":\"%@\"}", L[q][0]]]; [p menu:m];
                if (![m.itemArray[2].title isEqual:L[q][1]]) { printf("step %d: %s says %s\n", i, L[q][0].UTF8String, m.itemArray[2].title.UTF8String); bad = 1; }
                if (m.numberOfItems != 5 || m.itemArray[2].action != NSSelectorFromString(@"menuCopy:") || m.itemArray[4].submenu.numberOfItems != 5) { printf("step %d: the menu has %d items\n", i, (int)m.numberOfItems); bad = 1; } } break;
            case 18: name = @"tag icons"; for (int k = 0; k < 4; k++) tagIcon(random() % 12, random() % 8); spin(0.25); break;
            case 14: name = @"icon put back"; { NSInteger r = random() % 8; if (sideIcon(s, r)) { sideIcon(s, r).image = symbol(); spin(0.02); if (sideIcon(s, r)) sideIcon(s, r).image = symbol(); } } break;
            case 15: name = @"sidebar reloaded"; { [places exchangeObjectAtIndex:random() % 8 withObjectAtIndex:random() % 8]; for (NSWindow *o in open) [sideIn(o) reloadData]; } break;
            case 9: name = @"close"; [w performClose:nil]; if (w.visible) [w close]; break;
        } } @catch (NSException *x) { printf("step %d %s threw outside the payload: %s\n", i, name.UTF8String, x.reason.UTF8String); bad = 1; }
        spin(random() % 3 ? 0.03 : 0.15);
        NSString *st = [p performSelector:@selector(status)]; if (![st containsString:@" 0 faults"]) { printf("step %d %s: %s\n", i, name.UTF8String, st.UTF8String); bad = 1; }
        spin(0.05); int shown = 0, strips = 0;
        for (NSWindow *o in NSApp.windows) { if ([o isKindOfClass:TBrowserWindow.class] && o.visible && (!o.tabGroup || o.tabGroup.selectedWindow == o)) shown++; if ([o.title isEqual:@"Finder Mate"] && o.parentWindow && o.visible && o.occlusionState != 0 && (!o.parentWindow.tabGroup || o.parentWindow.tabGroup.selectedWindow == o.parentWindow)) { strips++; if (fabs(o.frame.size.width - o.parentWindow.frame.size.width) > 0.5 || fabs(NSMaxY(o.frame) - NSMaxY(o.parentWindow.frame) - tall) > 0.5) { printf("step %d %s: strip out of place\n", i, name.UTF8String); bad = 1; } } }
        spin(0.03); for (NSWindow *o in all) if (o.visible && (!o.tabGroup || o.tabGroup.selectedWindow == o)) { NSString *t = wrongTint(o); for (int q = 0; t && q < 25; q++) { spin(0.02); t = wrongTint(o); } for (int q = 0; !t && q < 40 && (t = wrongSide(o, YES)); q++) { spin(0.02); if (q < 39) t = nil; } if (t) { printf("step %d %s: %s\n", i, name.UTF8String, t.UTF8String); bad = 1; break; } }
        { NSString *t = wrongIcon(YES); for (int q = 0; t && q < 50; q++) { spin(0.02); t = wrongIcon(YES); } if (t) { printf("step %d %s: %s\n", i, name.UTF8String, t.UTF8String); bad = 1; } }
        if (shown != strips) { printf("step %d %s: %d windows on show, %d strips\n", i, name.UTF8String, shown, strips); bad = 1; }
        for (NSWindow *o in NSApp.windows) if (o.visible) o.alphaValue = 0.01;
    } }
    [p uninstall]; spin(0.1); { NSString *t = wrongDock(NO); if (t) { printf("after the end: %s\n", t.UTF8String); bad = 1; } } { NSString *t = wrongIcon(NO); if (t) { printf("after the end: %s\n", t.UTF8String); bad = 1; } if (iconsLooked < steps * 11) { printf("only %d icons looked at\n", iconsLooked); bad = 1; } } for (NSWindow *o in all) if (o.visible && (!o.tabGroup || o.tabGroup.selectedWindow == o)) { NSString *t = wrongSide(o, NO); if (t) { printf("after the end: %s\n", t.UTF8String); bad = 1; } } [NSFileManager.defaultManager removeItemAtPath:dir error:nil]; for (NSWindow *o in NSApp.windows) if ([o.title isEqual:@"Finder Mate"] && o.visible) { puts("a strip is left behind"); bad = 1; }
    if (atoi(a[3]) < 200 && looked < steps * 4) { printf("only %d sidebar rows looked at\n", looked); bad = 1; }
    printf("seed %s: %s\n", a[3], bad ? "FAILED" : "ok"); return bad;
} }
