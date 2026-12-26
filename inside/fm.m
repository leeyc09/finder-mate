// fm start: asks Finder, once, to take the loader in.  fm load | unload | status: talks to the loader that is already in.
#import <Cocoa/Cocoa.h>
int main(int n, char **a) { @autoreleasepool {
    NSString *c = n > 1 ? @(a[1]) : @"";
    if ([c isEqual:@"start"]) {
        NSRunningApplication *f = [NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.apple.finder"].firstObject;
        if (!f) { puts("Finder is not running"); return 1; }
        NSAppleEventDescriptor *to = [NSAppleEventDescriptor descriptorWithProcessIdentifier:f.processIdentifier], *r = nil; NSError *e = nil;
        // The first event only makes Finder read its scripting additions; the second is ours.
        [[NSAppleEventDescriptor appleEventWithEventClass:'ascr' eventID:'gdut' targetDescriptor:to returnID:kAutoGenerateReturnID transactionID:kAnyTransactionID] sendEventWithOptions:NSAppleEventSendWaitForReply timeout:10 error:nil];
        r = [[NSAppleEventDescriptor appleEventWithEventClass:'FMAT' eventID:'load' targetDescriptor:to returnID:kAutoGenerateReturnID transactionID:kAnyTransactionID] sendEventWithOptions:NSAppleEventSendWaitForReply timeout:30 error:&e];
        NSString *s = [r paramDescriptorForKeyword:keyDirectObject].stringValue;
        puts((s ?: e.description ?: r.description ?: @"no answer").UTF8String); return s ? 0 : 1;
    }
    if (![@[@"load", @"unload", @"status"] containsObject:c]) { puts("fm start | load | unload | status"); return 2; }
    __block NSString *got = nil; NSDistributedNotificationCenter *d = NSDistributedNotificationCenter.defaultCenter;
    [d addObserverForName:@"local.findermate.reply" object:nil queue:nil usingBlock:^(NSNotification *x) { got = x.object; }];
    [d postNotificationName:@"local.findermate.command" object:c userInfo:nil deliverImmediately:YES];
    for (NSDate *end = [NSDate dateWithTimeIntervalSinceNow:4]; !got && end.timeIntervalSinceNow > 0;) [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
    puts((got ?: @"no answer: the loader is not in Finder").UTF8String); return got ? 0 : 1;
} }
