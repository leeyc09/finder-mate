// Finder Mate's way into Finder: a scripting addition, asked once each time Finder starts.
// After that it listens for notifications, so no further scripting commands are sent.
// It loads only code signed by the same developer team as itself (see FMTeam in Info.plist).
#import <Cocoa/Cocoa.h>
#import <Security/Security.h>
static id payload; static NSString *payloadName;

static NSBundle *me(void) { return [NSBundle bundleWithIdentifier:@"local.findermate.loader"]; }
static NSString *folder(void) { return [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/Finder Mate/inside"]; }

static BOOL trusted(NSURL *u) {
#ifdef FM_LEAF      // the ready-made version: signed with a certificate of its own, which has no team, so it must be exactly that one
    NSString *rule = @"identifier \"local.findermate.payload\" and certificate leaf = H\"" FM_LEAF "\"";
#else
    NSString *team = [me() objectForInfoDictionaryKey:@"FMTeam"];
    if (!team.length) return NO;
    NSString *rule = [NSString stringWithFormat:@"anchor apple generic and identifier \"local.findermate.payload\" and certificate leaf[subject.OU] = \"%@\"", team];
#endif
    SecStaticCodeRef code = NULL; SecRequirementRef req = NULL; BOOL ok = NO;
    if (!SecStaticCodeCreateWithPath((__bridge CFURLRef)u, kSecCSDefaultFlags, &code) && !SecRequirementCreateWithString((__bridge CFStringRef)rule, kSecCSDefaultFlags, &req))
        ok = SecStaticCodeCheckValidity(code, kSecCSCheckAllArchitectures | kSecCSStrictValidate, req) == errSecSuccess;
    if (code) CFRelease(code);
    if (req) CFRelease(req);
    return ok;
}
static NSString *unload(void) {
    if (!payload) return @"not in";
    [payload performSelector:@selector(uninstall)]; payload = nil; payloadName = nil; return @"out";
}
static NSString *load(void) {
    NSString *now = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleVersion"];
    if (![[me() objectForInfoDictionaryKey:@"FMTestedFinders"] containsObject:now]) return [@"refused: not tested with Finder " stringByAppendingString:now];
    NSString *name = [[NSString stringWithContentsOfFile:[folder() stringByAppendingPathComponent:@"current"] encoding:NSUTF8StringEncoding error:nil] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!name.length || [name containsString:@"/"] || [name hasPrefix:@"."]) return @"failed: nothing to load";
    if (payload && [name isEqual:payloadName]) return @"already in";
    NSURL *u = [NSURL fileURLWithPath:[[folder() stringByAppendingPathComponent:name] stringByAppendingPathComponent:@"FinderMatePayload.bundle"]];
    if (!trusted(u)) return @"refused: signature";
    NSBundle *b = [NSBundle bundleWithURL:u]; NSError *e = nil;
    if (![b loadAndReturnError:&e]) return [@"failed: " stringByAppendingString:e.localizedDescription ?: @"cannot load"];
    unload();
    id p = [[b principalClass] new];
    if (![p respondsToSelector:@selector(install)] || ![[p performSelector:@selector(install)] isEqual:@"ok"]) return @"failed: payload would not start";
    payload = p; payloadName = name;
    return [@"in " stringByAppendingString:name];
}
static NSString *run(NSString *c) {
    @try {
        if ([c isEqual:@"load"]) return load();
        if ([c isEqual:@"unload"]) return unload();
        if ([c isEqual:@"status"]) return payload ? [NSString stringWithFormat:@"%@: %@", payloadName, [payload performSelector:@selector(status)]] : @"loader only";
        return @"unknown command";
    } @catch (NSException *e) { return [@"failed: " stringByAppendingString:e.reason ?: e.name]; }
}
__attribute__((visibility("default"))) OSErr FMStart(const AppleEvent *ev, AppleEvent *reply, SRefCon c) {
    static id token;
    if (![NSBundle.mainBundle.bundleIdentifier isEqual:@"com.apple.finder"]) return errAEEventNotHandled;
    NSDistributedNotificationCenter *d = NSDistributedNotificationCenter.defaultCenter;
    if (!token) token = [d addObserverForName:@"local.findermate.command" object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n) {
        [NSDistributedNotificationCenter.defaultCenter postNotificationName:@"local.findermate.reply" object:run(n.object) userInfo:nil deliverImmediately:YES];
    }];
    NSData *s = [run(@"load") dataUsingEncoding:NSUTF8StringEncoding];
    if (reply->descriptorType != typeNull) AEPutParamPtr(reply, keyDirectObject, typeUTF8Text, s.bytes, s.length);
    return noErr;
}
