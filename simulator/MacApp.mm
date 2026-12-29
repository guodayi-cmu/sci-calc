#import <Cocoa/Cocoa.h>

#include "Simulator.h"

#include <algorithm>
#include <cstring>
#include <map>
#include <optional>

using simulator::KeyMask;

namespace {

constexpr CGFloat designWidth = 1000;
constexpr CGFloat designHeight = 700;
constexpr NSInteger layerIndex = 24;
const NSRect board = {{40, 113}, {568, 547}};
const NSRect oledRect = {{68, 144}, {512, 128}};

struct Legend {
    NSString* name;
    NSString* shifted;
};

const std::array<Legend, 30> legends = {{
    {@"ESC", nil}, {@"÷", @"("}, {@"×", @")"}, {@"−", nil}, {@"sin", @"asin"}, {@"sec", nil},
    {@"7", nil}, {@"8", @"↑"}, {@"9", nil}, {@"+", nil}, {@"cos", @"acos"}, {@"csc", nil},
    {@"4", @"←"}, {@"5", nil}, {@"6", @"→"}, {@"^", @"√"}, {@"tan", @"atan"}, {@"cot", nil},
    {@"1", nil}, {@"2", @"↓"}, {@"3", nil}, {@"ENTER", nil}, {@"exp", @"ln"}, {@"RPN", nil},
    {@"LAYER", nil}, {@"0", nil}, {@".", nil}, {@"DEL", nil}, {@"DEG/RAD", nil}, {@"TAB", nil},
}};

NSColor* color(unsigned hex) {
    return [NSColor colorWithSRGBRed:((hex >> 16) & 255) / 255.0
                              green:((hex >> 8) & 255) / 255.0
                               blue:(hex & 255) / 255.0 alpha:1.0];
}

NSBezierPath* rounded(NSRect rect, CGFloat radius) {
    return [NSBezierPath bezierPathWithRoundedRect:rect xRadius:radius yRadius:radius];
}

void fill(NSRect rect, CGFloat radius, unsigned hex) {
    [color(hex) setFill];
    [rounded(rect, radius) fill];
}

void border(NSRect rect, CGFloat radius, unsigned hex) {
    [color(hex) setStroke];
    NSBezierPath* path = rounded(rect, radius);
    path.lineWidth = 1;
    [path stroke];
}

NSDictionary* type(CGFloat size, NSFontWeight weight, unsigned hex, bool mono = false) {
    NSFont* font = mono ? [NSFont monospacedSystemFontOfSize:size weight:weight]
                       : [NSFont systemFontOfSize:size weight:weight];
    return @{NSFontAttributeName:font, NSForegroundColorAttributeName:color(hex)};
}

void write(NSString* value, CGFloat x, CGFloat y, CGFloat size, NSFontWeight weight, unsigned hex,
           bool mono = false) {
    [value drawAtPoint:NSMakePoint(x, y) withAttributes:type(size, weight, hex, mono)];
}

void center(NSString* value, NSRect rect, CGFloat size, NSFontWeight weight, unsigned hex) {
    NSDictionary* attributes = type(size, weight, hex);
    NSSize measured = [value sizeWithAttributes:attributes];
    [value drawAtPoint:NSMakePoint(NSMidX(rect) - measured.width / 2, NSMidY(rect) - measured.height / 2)
        withAttributes:attributes];
}

NSRect keyRect(NSInteger index) {
    constexpr CGFloat keyWidth = 77;
    constexpr CGFloat keyHeight = 55;
    return NSMakeRect(69 + (index % simulator::keyColumns) * 87,
                      297 + (index / simulator::keyColumns) * 66, keyWidth, keyHeight);
}

enum class Layer { Primary, Secondary, Follow };

struct Binding {
    KeyMask keys;
    Layer layer = Layer::Primary;
};

std::optional<Binding> bindingFor(NSEvent* event) {
    using simulator::key;
    switch (event.keyCode) {
        case 36: case 76: return Binding{key(3, 3), Layer::Follow};
        case 48: return Binding{key(4, 5), Layer::Follow};
        case 51: case 117: return Binding{key(4, 3), Layer::Follow};
        case 53: return Binding{key(0, 0), Layer::Follow};
        case 123: return Binding{key(2, 0), Layer::Secondary};
        case 124: return Binding{key(2, 2), Layer::Secondary};
        case 125: return Binding{key(3, 1), Layer::Secondary};
        case 126: return Binding{key(1, 1), Layer::Secondary};
    }
    NSString* characters = event.characters;
    if (characters.length != 1) return std::nullopt;
    switch ([characters characterAtIndex:0]) {
        case '0': return Binding{key(4, 1)};
        case '1': return Binding{key(3, 0)};
        case '2': return Binding{key(3, 1)};
        case '3': return Binding{key(3, 2)};
        case '4': return Binding{key(2, 0)};
        case '5': return Binding{key(2, 1)};
        case '6': return Binding{key(2, 2)};
        case '7': return Binding{key(1, 0)};
        case '8': return Binding{key(1, 1)};
        case '9': return Binding{key(1, 2)};
        case '/': case 0x00F7: return Binding{key(0, 1)};
        case '*': case 0x00D7: return Binding{key(0, 2)};
        case '-': case 0x2212: return Binding{key(0, 3)};
        case '+': return Binding{key(1, 3)};
        case '^': return Binding{key(2, 3)};
        case '.': return Binding{key(4, 2)};
        case '(': return Binding{key(0, 1), Layer::Secondary};
        case ')': return Binding{key(0, 2), Layer::Secondary};
        case '=': return Binding{key(3, 3), Layer::Follow};
    }
    return std::nullopt;
}

struct Geometry {
    CGFloat scale;
    NSPoint origin;
};

Geometry geometry(NSRect bounds) {
    const CGFloat scale = std::min(NSWidth(bounds) / designWidth, NSHeight(bounds) / designHeight);
    return {scale, NSMakePoint((NSWidth(bounds) - designWidth * scale) / 2,
                              (NSHeight(bounds) - designHeight * scale) / 2)};
}

}

@class SimulatorView;

@interface KeyAccessibility : NSAccessibilityElement
@property(weak) SimulatorView* surface;
@property NSInteger index;
@end

@interface SimulatorView : NSView <NSWindowDelegate>
- (void)start;
- (void)tick:(NSTimer*)timer;
- (void)tapKey:(NSInteger)index;
- (NSRect)screenRectForKey:(NSInteger)index;
@end

@implementation SimulatorView {
    simulator::KeyQueue _keyQueue;
    std::map<unsigned short, Binding> _keyboard;
    NSInteger _pointerKey;
    BOOL _shiftHeld;
    BOOL _nextKeyShifted;
    NSTimer* _timer;
    NSBitmapImageRep* _display;
}

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _pointerKey = -1;
        _display = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:nil
                         pixelsWide:simulator::screenWidth pixelsHigh:simulator::screenHeight
                         bitsPerSample:8 samplesPerPixel:3 hasAlpha:NO isPlanar:NO
                         colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:simulator::screenWidth * 3
                         bitsPerPixel:24];

        [self setAccessibilityElement:YES];
        [self setAccessibilityRole:NSAccessibilityGroupRole];
        [self setAccessibilityLabel:@"SCI-CALC keypad"];
        NSMutableArray* children = [NSMutableArray arrayWithCapacity:legends.size()];
        for (NSInteger index = 0; index < NSInteger(legends.size()); ++index) {
            KeyAccessibility* item = [[KeyAccessibility alloc] init];
            item.surface = self;
            item.index = index;
            [item setAccessibilityParent:self];
            [item setAccessibilityRole:NSAccessibilityButtonRole];
            [item setAccessibilityLabel:legends[index].name];
            if (legends[index].shifted) {
                [item setAccessibilityHelp:[@"With Layer: " stringByAppendingString:legends[index].shifted]];
            }
            [children addObject:item];
        }
        [self setAccessibilityChildren:children];
    }
    return self;
}

- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstResponder { return YES; }

- (void)start {
    _timer = [NSTimer timerWithTimeInterval:0.02 target:self selector:@selector(tick:)
                                  userInfo:nil repeats:YES];
    [[NSRunLoop mainRunLoop] addTimer:_timer forMode:NSRunLoopCommonModes];
}

- (void)tick:(NSTimer*)timer {
    simulator::step(_keyQueue.advance());
    [self setNeedsDisplay:YES];
}

- (void)windowWillClose:(NSNotification*)notification {
    [_timer invalidate];
}

- (void)windowDidResignKey:(NSNotification*)notification {
    _keyboard.clear();
    _pointerKey = -1;
    _shiftHeld = NO;
    _nextKeyShifted = NO;
    _keyQueue.releaseAll();
    [self setNeedsDisplay:YES];
}

- (void)syncKeys {
    KeyMask keys = 0;
    bool usesLayer = _nextKeyShifted;
    for (const auto& item : _keyboard) {
        keys |= item.second.keys;
        usesLayer |= item.second.layer == Layer::Secondary ||
                     (item.second.layer == Layer::Follow && _shiftHeld);
    }
    if (_pointerKey >= 0) {
        keys |= KeyMask{1} << _pointerKey;
        usesLayer |= _shiftHeld;
    }
    _keyQueue.request(keys | (usesLayer ? simulator::layerKey : 0));
    [self setNeedsDisplay:YES];
}

- (void)flagsChanged:(NSEvent*)event {
    _shiftHeld = (event.modifierFlags & NSEventModifierFlagShift) != 0;
    [self syncKeys];
}

- (void)keyDown:(NSEvent*)event {
    if (event.modifierFlags & (NSEventModifierFlagCommand | NSEventModifierFlagControl |
                               NSEventModifierFlagOption)) {
        [super keyDown:event];
        return;
    }
    const auto binding = bindingFor(event);
    if (!binding) {
        [super keyDown:event];
        return;
    }
    _shiftHeld = (event.modifierFlags & NSEventModifierFlagShift) != 0;
    if (_keyboard.emplace(event.keyCode, *binding).second) [self syncKeys];
}

- (void)keyUp:(NSEvent*)event {
    if (_keyboard.erase(event.keyCode)) {
        _nextKeyShifted = NO;
        [self syncKeys];
    }
}

- (NSInteger)keyAtPoint:(NSPoint)point {
    const auto shape = geometry(self.bounds);
    const NSPoint canvasPoint = NSMakePoint((point.x - shape.origin.x) / shape.scale,
                                           (point.y - shape.origin.y) / shape.scale);
    for (NSInteger index = 0; index < NSInteger(legends.size()); ++index) {
        if (NSPointInRect(canvasPoint, keyRect(index))) return index;
    }
    return -1;
}

- (void)mouseDown:(NSEvent*)event {
    [self.window makeFirstResponder:self];
    _shiftHeld = (event.modifierFlags & NSEventModifierFlagShift) != 0;
    const NSInteger index = [self keyAtPoint:[self convertPoint:event.locationInWindow fromView:nil]];
    if (index == layerIndex) _nextKeyShifted = !_nextKeyShifted;
    else _pointerKey = index;
    [self syncKeys];
}

- (void)mouseUp:(NSEvent*)event {
    if (_pointerKey >= 0) _nextKeyShifted = NO;
    _pointerKey = -1;
    [self syncKeys];
}

- (void)tapKey:(NSInteger)index {
    if (index == layerIndex) {
        _nextKeyShifted = !_nextKeyShifted;
        [self syncKeys];
        return;
    }
    _pointerKey = index;
    [self syncKeys];
    _pointerKey = -1;
    _nextKeyShifted = NO;
    [self syncKeys];
}

- (NSRect)screenRectForKey:(NSInteger)index {
    const auto shape = geometry(self.bounds);
    NSRect key = keyRect(index);
    key.origin.x = shape.origin.x + key.origin.x * shape.scale;
    key.origin.y = shape.origin.y + key.origin.y * shape.scale;
    key.size.width *= shape.scale;
    key.size.height *= shape.scale;
    return [self.window convertRectToScreen:[self convertRect:key toView:nil]];
}

- (void)drawDisplay {
    const auto& frame = simulator::frame();
    unsigned char* pixel = _display.bitmapData;
    for (int y = 0; y < simulator::screenHeight; ++y) {
        for (int x = 0; x < simulator::screenWidth; ++x) {
            const bool lit = frame[(y / 8) * simulator::screenWidth + x] & (1u << (y % 8));
            *pixel++ = lit ? 0xbb : 0x0b;
            *pixel++ = lit ? 0xfc : 0x17;
            *pixel++ = lit ? 0xd6 : 0x13;
        }
    }
    const auto interpolation = [NSGraphicsContext currentContext].imageInterpolation;
    [NSGraphicsContext currentContext].imageInterpolation = NSImageInterpolationNone;
    [_display drawInRect:oledRect fromRect:NSZeroRect operation:NSCompositingOperationCopy
                fraction:1 respectFlipped:YES hints:nil];
    [NSGraphicsContext currentContext].imageInterpolation = interpolation;
}

- (void)drawKey:(NSInteger)index shifted:(BOOL)shifted {
    const auto& legend = legends[index];
    const NSRect rect = keyRect(index);
    const BOOL pressed = (_keyQueue.desired() & (KeyMask{1} << index)) != 0;
    const BOOL layer = index == layerIndex;
    const BOOL enter = index == 21;
    const BOOL accent = layer || enter;
    fill(NSOffsetRect(rect, 0, 3), 10, 0x111916);
    fill(rect, 10, pressed ? 0xbaf4cf : enter ? 0x9fdcb9 : layer ? 0x334e43 : 0x2b3832);
    border(NSInsetRect(rect, 0.5, 0.5), 9, pressed ? 0xdbffe7 : accent ? 0x649f7f : 0x46564e);

    const BOOL showAlternate = shifted && legend.shifted;
    NSString* main = showAlternate ? legend.shifted : legend.name;
    NSString* alternate = showAlternate ? legend.name : legend.shifted;
    const CGFloat size = main.length == 1 ? 23 : main.length < 4 ? 16 : 11;
    if (alternate) {
        NSDictionary* attributes = type(10, NSFontWeightMedium, pressed ? 0x306248 : 0xa1c8b1);
        const NSSize text = [alternate sizeWithAttributes:attributes];
        [alternate drawAtPoint:NSMakePoint(NSMaxX(rect) - text.width - 9, NSMinY(rect) + 6)
               withAttributes:attributes];
    }
    center(main, NSOffsetRect(rect, 0, alternate ? 4 : 0), size, NSFontWeightSemibold,
           enter || pressed ? 0x153324 : 0xeef5ee);
}

- (void)drawGuide {
    fill(NSMakeRect(631, 113, 329, 365), 21, 0xf7faf6);
    border(NSMakeRect(631.5, 113.5, 328, 364), 20, 0xd4dfd6);
    write(@"Shortcuts", 653, 135, 20, NSFontWeightSemibold, 0x19342a);
    write(@"Or click the on-screen keys directly.", 653, 171, 13, NSFontWeightRegular, 0x4f675c);

    NSArray* shortcuts = @[
        @[@"↑ ↓", @"Navigate menu / history"],
        @[@"Return", @"Select or evaluate"],
        @[@"Tab", @"Toggle input / history"],
        @[@"Shift", @"Layer key (also with clicks)"],
        @[@"Shift + Return", @"Recall formula in history"],
        @[@"Esc", @"Back"],
    ];
    for (NSUInteger index = 0; index < shortcuts.count; ++index) {
        NSArray<NSString*>* row = shortcuts[index];
        const CGFloat y = 207 + index * 40;
        const CGFloat width = std::max(CGFloat(44), [row[0] sizeWithAttributes:
                                    type(11, NSFontWeightMedium, 0x285342, true)].width + 18);
        fill(NSMakeRect(653, y, width, 24), 6, 0xe5eee7);
        write(row[0], 661, y + 5, 11, NSFontWeightMedium, 0x285342, true);
        write(row[1], 653 + width + 12, y + 4, 12, NSFontWeightMedium, 0x254438);
    }
    write(@"In Macropad, hold Esc for 1s to go back.", 653, 447, 11, NSFontWeightRegular, 0x4f675c);

    fill(NSMakeRect(631, 495, 329, 165), 21, 0xe3ece5);
    write(@"Simulated Peripherals", 653, 516, 16, NSFontWeightSemibold, 0x254438);
    write(@"Bluetooth and SD actions are simulated.", 653, 547, 12, NSFontWeightRegular, 0x476354);
    const auto& peripheral = simulator::lastPeripheralEvent();
    if (!peripheral.detail.empty()) {
        NSString* detail = [NSString stringWithUTF8String:peripheral.detail.c_str()];
        if (peripheral.source == simulator::Peripheral::Bluetooth) {
            write(@"Last macro key", 653, 580, 12, NSFontWeightMedium, 0x476354);
        } else {
            write(@"SD programs require hardware", 653, 580, 12, NSFontWeightMedium, 0x476354);
        }
        write(detail, 653, 601, 14, NSFontWeightSemibold, 0x254438, true);
    } else {
        write(@"SD apps and flashing need a real ESP32.", 653, 587, 12, NSFontWeightRegular, 0x476354);
    }
}

- (void)drawRect:(NSRect)dirtyRect {
    [color(0xedf2ec) setFill];
    NSRectFill(self.bounds);

    const auto shape = geometry(self.bounds);
    [NSGraphicsContext saveGraphicsState];
    NSAffineTransform* transform = [NSAffineTransform transform];
    [transform translateXBy:shape.origin.x yBy:shape.origin.y];
    [transform scaleBy:shape.scale];
    [transform concat];

    write(@"SCI-CALC", 40, 24, 41, NSFontWeightHeavy, 0x162c24);
    write(@"Local Firmware Simulator", 43, 77, 14, NSFontWeightMedium, 0x4f675c);
    write(@"256 × 64 OLED", 844, 65, 12, NSFontWeightSemibold, 0x476354, true);

    [NSGraphicsContext saveGraphicsState];
    NSShadow* shadow = [[NSShadow alloc] init];
    shadow.shadowColor = [color(0x192f27) colorWithAlphaComponent:0.23];
    shadow.shadowOffset = NSMakeSize(0, -8);
    shadow.shadowBlurRadius = 21;
    [shadow set];
    fill(board, 25, 0x1b2822);
    [NSGraphicsContext restoreGraphicsState];

    NSGradient* deck = [[NSGradient alloc] initWithStartingColor:color(0x303e35)
                                                    endingColor:color(0x192820)];
    [deck drawInBezierPath:rounded(board, 25) angle:90];
    border(NSInsetRect(board, 0.5, 0.5), 24, 0x43584b);
    fill(NSInsetRect(oledRect, -8, -8), 10, 0x0b1310);
    border(NSInsetRect(oledRect, -7.5, -7.5), 9, 0x111e18);
    [self drawDisplay];

    const BOOL shifted = _shiftHeld || (_keyQueue.desired() & simulator::layerKey);
    for (NSInteger index = 0; index < NSInteger(legends.size()); ++index) {
        [self drawKey:index shifted:shifted];
    }
    [self drawGuide];
    [NSGraphicsContext restoreGraphicsState];
}

@end

@implementation KeyAccessibility
- (BOOL)accessibilityPerformPress {
    [self.surface tapKey:self.index];
    return YES;
}
- (NSRect)accessibilityFrame {
    return [self.surface screenRectForKey:self.index];
}
@end

@interface SimulatorApp : NSObject <NSApplicationDelegate>
@property(strong) NSWindow* window;
@end

@implementation SimulatorApp

- (void)applicationDidFinishLaunching:(NSNotification*)notification {
    simulator::boot();
    auto* view = [[SimulatorView alloc] initWithFrame:NSMakeRect(0, 0, designWidth, designHeight)];
    self.window = [[NSWindow alloc] initWithContentRect:view.frame
                        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                                  NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable
                        backing:NSBackingStoreBuffered defer:NO];
    self.window.title = @"SCI-CALC Simulator";
    self.window.contentMinSize = NSMakeSize(790, 553);
    self.window.contentView = view;
    self.window.delegate = view;
    [self.window center];
    [self.window makeKeyAndOrderFront:nil];
    [self.window makeFirstResponder:view];
    [view start];
    [NSApp activateIgnoringOtherApps:YES];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication*)sender {
    return YES;
}

@end

namespace {

void desktopTap(SimulatorView* view, unsigned short code, NSString* characters, bool shifted = false) {
    NSEvent* event = [NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint
                         modifierFlags:shifted ? NSEventModifierFlagShift : 0 timestamp:0
                           windowNumber:view.window.windowNumber context:nil characters:characters
             charactersIgnoringModifiers:characters isARepeat:NO keyCode:code];
    [view keyDown:event];
    for (int frame = 0; frame < 9; ++frame) [view tick:nil];
    [view keyUp:event];
    for (int frame = 0; frame < 9; ++frame) [view tick:nil];
}

bool previewHistory(SimulatorView* view) {
    desktopTap(view, 36, @"\r");
    desktopTap(view, 28, @"8");
    desktopTap(view, 44, @"/");
    desktopTap(view, 25, @"(", true);
    desktopTap(view, 21, @"4");
    desktopTap(view, 44, @"/");
    desktopTap(view, 19, @"2");
    desktopTap(view, 29, @")", true);
    desktopTap(view, 36, @"\r");
    if (std::count(simulator::screenText().begin(), simulator::screenText().end(), "4") != 1) return false;
    desktopTap(view, 48, @"\t");
    desktopTap(view, 36, @"\r", true);
    return std::count(simulator::screenText().begin(), simulator::screenText().end(), "8/(4/2)") == 2;
}

}

int main(int argc, const char* argv[]) {
    @autoreleasepool {
        if (argc == 2 && std::strcmp(argv[1], "--self-test") == 0) return simulator::selfTest();

        NSApplication* app = [NSApplication sharedApplication];
        if (argc == 3 && std::strcmp(argv[1], "--snapshot") == 0) {
            simulator::boot();
            for (int index = 0; index < 40; ++index) simulator::step();
            NSRect bounds = NSMakeRect(0, 0, designWidth, designHeight);
            NSWindow* window = [[NSWindow alloc] initWithContentRect:bounds
                                      styleMask:NSWindowStyleMaskBorderless
                                      backing:NSBackingStoreBuffered defer:NO];
            SimulatorView* view = [[SimulatorView alloc] initWithFrame:bounds];
            window.contentView = view;
            if (!previewHistory(view)) return 2;
            NSBitmapImageRep* image = [view bitmapImageRepForCachingDisplayInRect:bounds];
            [view cacheDisplayInRect:bounds toBitmapImageRep:image];
            NSData* png = [image representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            return [png writeToFile:[NSString stringWithUTF8String:argv[2]] atomically:YES] ? 0 : 1;
        }

        [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        NSMenu* menu = [[NSMenu alloc] initWithTitle:@""];
        NSMenuItem* item = [[NSMenuItem alloc] initWithTitle:@"" action:nil keyEquivalent:@""];
        [menu addItem:item];
        NSMenu* appMenu = [[NSMenu alloc] initWithTitle:@"SCI-CALC Simulator"];
        [appMenu addItemWithTitle:@"Quit SCI-CALC Simulator" action:@selector(terminate:) keyEquivalent:@"q"];
        item.submenu = appMenu;
        app.mainMenu = menu;
        SimulatorApp* delegate = [[SimulatorApp alloc] init];
        app.delegate = delegate;
        [app run];
    }
    return 0;
}
