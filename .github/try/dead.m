// Which way makes a letter of two keys: a text view that is nowhere, or one in the window?
#import <AppKit/AppKit.h>
#include <mach/mach_time.h>
static NSTextView *view; static NSWindow *win; static int way;
static void press(int code, long flags) {
    for (int down = 1; down >= 0; down--) {
        CGEventRef e = CGEventCreateKeyboardEvent(NULL, code, down);
        CGEventSetFlags(e, flags); CGEventPost(0, e); CFRelease(e); usleep(30000);
    }
}
static void look(int ms) {
    NSDate *until = [NSDate dateWithTimeIntervalSinceNow:ms / 1000.0];
    while ([until timeIntervalSinceNow] > 0) {
        @autoreleasepool {
        NSEvent *e = [NSApp nextEventMatchingMask:-1 untilDate:nil inMode:NSDefaultRunLoopMode dequeue:YES];
        if (!e) { usleep(5000); continue; }
        if (e.type != NSEventTypeKeyDown) { if (e.type != NSEventTypeKeyUp) [NSApp sendEvent:e]; continue; }
        double t = CFAbsoluteTimeGetCurrent();
        BOOL ok = YES;
        if (way == 0) { static BOOL waits; BOOL w = waits; if (w) [view interpretKeyEvents:[NSArray arrayWithObject:e]];
            NSString *c = e.characters; waits = e.keyCode != 51 && e.keyCode != 123 && c.length == 0; if (waits && !w) [view interpretKeyEvents:[NSArray arrayWithObject:e]];
            printf("  code %d wrote '%s' waits %d\n", e.keyCode, c.UTF8String, waits); continue; }
        if (way == 2) ok = [[view inputContext] handleEvent:e]; else [view interpretKeyEvents:[NSArray arrayWithObject:e]];
        t = (CFAbsoluteTimeGetCurrent() - t) * 1000;
        printf("  code %d characters '%s' marked %d string '%s' handled %d %.2f ms\n", e.keyCode, e.characters.UTF8String, [view hasMarkedText], view.string.UTF8String, ok, t);
        if (![view hasMarkedText]) [view setString:@""];
        }
    }
}
int main(void) { @autoreleasepool {
    setvbuf(stdout, NULL, _IONBF, 0);
    [NSApplication sharedApplication]; [NSApp setActivationPolicy:0]; [NSApp finishLaunching];
    win = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 320, 200) styleMask:15 backing:2 defer:NO];
    [win center]; [win makeKeyAndOrderFront:nil]; [NSApp activateIgnoringOtherApps:YES];
    double t = CFAbsoluteTimeGetCurrent();
    view = [[NSTextView alloc] init];
    printf("making it: %.2f ms, context %p\n", (CFAbsoluteTimeGetCurrent() - t) * 1000, [view inputContext]);
    look(1000);
    for (way = 0; way < 4; way++) {
        printf("way %d\n", way);
        if (way == 1) { [[win contentView] addSubview:view]; printf("first: %d context %p\n", [win makeFirstResponder:view], [view inputContext]); }
        if (way == 3) { [view removeFromSuperview]; [win makeFirstResponder:nil]; [view setString:@""]; }
        press(0, 0); press(14, 0x80000); press(14, 0); look(400);
        printf(" ´ and x\n"); press(14, 0x80000); press(7, 0); look(300);
        printf(" ´ and Space\n"); press(14, 0x80000); press(49, 0); look(300);
        printf(" ´ twice\n"); press(14, 0x80000); press(14, 0x80000); look(300);
        printf(" ¨ and O\n"); press(32, 0x80000); press(31, 0x20000); look(300);
        printf(" ´ and Escape\n"); press(14, 0x80000); press(53, 0); look(300);
        printf(" ´ and Backspace, a\n"); press(14, 0x80000); press(51, 0); press(0, 0); look(300);
        printf(" ´ and Enter\n"); press(14, 0x80000); press(36, 0); look(300);
        printf(" ´ and an arrow, a\n"); press(14, 0x80000); press(123, 0); press(0, 0); look(300);
        printf(" - - ' \"\n"); press(27, 0); press(27, 0); press(39, 0); press(39, 0x20000); look(300);
        printf(" forgotten, then a\n"); press(14, 0x80000); look(200); [[view inputContext] discardMarkedText]; [view setString:@""]; press(0, 0); look(200);
        [view setString:@""]; [view unmarkText];
    }
    return 0;
} }
