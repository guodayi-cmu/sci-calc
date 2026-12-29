#pragma once

#include <array>
#include <cstdint>
#include <deque>
#include <string>
#include <vector>

namespace simulator {

constexpr int screenWidth = 256;
constexpr int screenHeight = 64;
constexpr int keyRows = 5;
constexpr int keyColumns = 6;
using Frame = std::array<std::uint8_t, screenWidth * screenHeight / 8>;
using KeyMask = std::uint32_t;

// Bit (row * keyColumns + column) corresponds to one switch in the 5x6 GPIO matrix.
constexpr KeyMask key(int row, int column) {
    return KeyMask{1} << (row * keyColumns + column);
}

constexpr KeyMask layerKey = key(4, 0);

enum class Peripheral { Bluetooth, SdCard };

struct PeripheralEvent {
    Peripheral source;
    std::string detail;
};

// Runs the firmware setup() and advances loop() with a simulated GPIO matrix state.
void boot();
void step(KeyMask keys = 0);

// Latest OLED page buffer and strings drawn into it since clearBuffer().
const Frame& frame();
const std::vector<std::string>& screenText();

// Most recent simulated BLE keystroke or SD .bin open request.
const PeripheralEvent& lastPeripheralEvent();

// Turns multi-key desktop state changes into single-switch transitions for kb.update().
// Modifier-down is delivered before key-down, and key-up before modifier-up.
class KeyQueue {
public:
    void request(KeyMask keys);
    void releaseAll();
    KeyMask advance();
    KeyMask desired() const { return requested; }
    bool idle() const { return pending.empty(); }

private:
    KeyMask requested = 0;
    KeyMask active = 0;
    std::deque<KeyMask> pending;
    unsigned long layerReleasedAt = 0;
    bool hasReleasedLayer = false;
};

int selfTest();

}
