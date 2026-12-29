#include "Simulator.h"

#include "UIMain.h"

#include <algorithm>
#include <iostream>
#include <stdexcept>

extern Menu mainMenu, calcMenu, stopwatchMenu, menuSettings;
extern InputBox expressionInput;
extern Calculator calcMain;
extern CalculatorRPN calcRPN;
extern StopwatchUI stopwatchUI;

namespace simulator {
namespace {

constexpr KeyMask enter = key(3, 3);
constexpr KeyMask tab = key(4, 5);
constexpr KeyMask up = key(1, 1);
constexpr KeyMask down = key(3, 1);
constexpr KeyMask escape = key(0, 0);
constexpr KeyMask del = key(4, 3);

void expect(bool condition, const char* message) {
    if (!condition) throw std::runtime_error(message);
}

bool displayed(const std::string& text) {
    const auto& strings = screenText();
    return std::find(strings.begin(), strings.end(), text) != strings.end();
}

void settle(unsigned frames = 40) {
    while (frames--) step();
}

void tap(KeyQueue& queue, KeyMask keys) {
    queue.request(keys);
    queue.request(0);
    for (unsigned frameIndex = 0; !queue.idle() && frameIndex < 24; ++frameIndex) {
        step(queue.advance());
    }
    expect(queue.idle(), "queued key did not reach the firmware");
    step();
}

void pickMain(KeyQueue& queue, int entry, UIElement* target) {
    expect(currentElement == &mainMenu, "expected the main menu");
    for (int attempt = 0; mainMenu.getMenuPos() != entry && attempt < 6; ++attempt) {
        tap(queue, mainMenu.getMenuPos() < entry ? down : up);
    }
    expect(mainMenu.getMenuPos() == entry, "menu navigation did not reach the requested item");
    tap(queue, enter);
    settle();
    expect(currentElement == target, "main menu did not open the requested screen");
}

}

int selfTest() {
    try {
        boot();
        KeyQueue queue;
        settle();
        expect(displayed("Calculator"), "calculator menu did not draw");
        const auto menuPixels = frame();
        expect(std::any_of(menuPixels.begin(), menuPixels.end(), [](auto pixel) { return pixel != 0; }),
               "the OLED framebuffer is empty");
        pickMain(queue, 0, &calcMain);

        // Enter 8/(4/2) through the same GPIO matrix scanned by the hardware firmware.
        for (KeyMask keys : {key(1, 1), key(0, 1), layerKey | key(0, 1),
                             key(2, 0), key(0, 1), key(3, 1), layerKey | key(0, 2)}) {
            tap(queue, keys);
        }
        expect(expressionInput.getStr() == "8/(4/2)", "shifted parentheses or arithmetic keys were dropped");
        tap(queue, enter);
        expect(calcMenu.getSize() == 1 && expressionInput.getStr().empty(), "calculation did not enter history");

        // Copying a history result uses full precision without trailing ".000000".
        tap(queue, tab);
        tap(queue, enter);
        expect(expressionInput.getStr() == "4", "history did not copy the calculated result");
        tap(queue, tab);
        tap(queue, layerKey | enter);
        expect(expressionInput.getStr() == "8/(4/2)", "Layer + Enter did not recall the original formula");
        tap(queue, del);
        expect(expressionInput.getStr() == "8/(4/2", "Delete did not edit the recalled formula");
        tap(queue, enter);
        expect(displayed("INVALID SYNTAX"), "the display did not show a malformed expression");
        expect(expressionInput.getStr() == "8/(4/2", "syntax error cleared the input");
        // Recover to a valid expression and evaluate a second item.
        for (int index = 0; index < 7; ++index) tap(queue, del);
        for (KeyMask keys : {key(3, 1), key(1, 3), key(3, 1)}) tap(queue, keys);
        expect(expressionInput.getStr() == "2+2", "did not enter 2+2 after clearing invalid input");
        tap(queue, enter);
        expect(calcMenu.getSize() == 2, "a valid expression after an error did not enter history");
        tap(queue, tab);
        tap(queue, layerKey | enter);
        expect(expressionInput.getStr() == "2+2", "Layer + Enter recalled the wrong history entry");
        for (int index = 0; index < 3; ++index) tap(queue, del);

        tap(queue, escape);
        settle();

        pickMain(queue, 1, &calcRPN);
        for (KeyMask keys : {key(3, 1), enter, key(3, 2), key(1, 3)}) tap(queue, keys);
        expect(displayed("5"), "RPN did not display 2 3 + as 5");
        expect(frame() != menuPixels, "the RPN screen did not update OLED pixels");
        tap(queue, escape);
        settle();

        pickMain(queue, 4, &stopwatchUI);
        tap(queue, enter);
        settle();
        expect(displayed("enter: Pause"), "the stopwatch did not start");
        tap(queue, del);
        expect(stopwatchMenu.getSize() == 1, "the stopwatch did not record a lap");
        tap(queue, escape);
        settle();

        pickMain(queue, 2, &macropadUI);
        tap(queue, key(1, 0));
        expect(lastPeripheralEvent().source == Peripheral::Bluetooth && lastPeripheralEvent().detail == "7",
               "a macro did not reach the local BLE stub");
        queue.request(escape);
        for (int frameIndex = 0; frameIndex < 54; ++frameIndex) step(queue.advance());
        queue.request(0);
        step(queue.advance());
        settle();

        pickMain(queue, 5, &menuSettings);
        tap(queue, down);
        tap(queue, enter);
        expect(lastPeripheralEvent().source == Peripheral::SdCard && lastPeripheralEvent().detail == "/main.bin",
               "the SD update request did not reach the local stub");

        std::cout << "OLED, matrix, calculator history, RPN, stopwatch, BLE and SD checks passed\n";
        return 0;
    }
    catch (const std::exception& error) {
        std::cerr << "Simulator test failed: " << error.what() << '\n';
        for (const auto& text : screenText()) std::cerr << "  " << text << '\n';
        return 1;
    }
}

}
