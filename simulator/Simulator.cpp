#include "Simulator.h"

#include "UIMain.h"

#include <algorithm>
#include <string_view>

void setup();
void loop();

namespace {

constexpr unsigned long frameMillis = 20;

struct State {
    std::uint32_t clock = 0;
    simulator::KeyMask matrix = 0;
    int column = -1;
    unsigned framesSent = 0;
    simulator::Frame frame{};
    std::vector<std::string> drawingText;
    std::vector<std::string> screenText;
    simulator::PeripheralEvent event{};
};

State& state() {
    static State instance;
    return instance;
}

void observeText(int x, int y, const char* text) {
    if (x >= 0 && y >= 0 && x < simulator::screenWidth && y < simulator::screenHeight && *text) {
        state().drawingText.emplace_back(text);
    }
}

}

SimulatedSerial Serial;
SimulatedEsp ESP;
SimulatedSd SD;
SimulatedUpdate Update;

unsigned long millis() { return state().clock; }
void delay(unsigned long milliseconds) { state().clock += milliseconds; }
void pinMode(int, int) {}

// Keyboard.cpp scans the matrix one column at a time, driving the active column HIGH.
void digitalWrite(int pin, int value) {
    const auto* columns = COL_MOSI;
    const auto* end = columns + COLCNT;
    const auto* column = std::find(columns, end, pin);
    if (column != end) {
        state().column = value == HIGH ? int(column - columns) : -1;
    }
}

int digitalRead(int pin) {
    const auto* rows = ROW_MISO;
    const auto* end = rows + ROWCNT;
    const auto* row = std::find(rows, end, pin);
    const int column = state().column;
    return row != end && column >= 0 && (state().matrix & simulator::key(int(row - rows), column));
}

// Battery divider on GPIO 36: ~3.95 V at a 2:1 divider (2450 / 4095 * 2 * 3.3).
int analogRead(int) { return 2450; }

File fs::FS::open(const char* path) {
    const std::string_view name(path);
    if (name.size() >= 4 && name.substr(name.size() - 4) == ".bin") {
        state().event = {simulator::Peripheral::SdCard, path};
    }
    return {};
}

void BleKeyboard::releaseAll() {
    if (!chord.empty()) {
        std::string keys;
        for (auto code : chord) {
            if (!keys.empty()) keys += " + ";
            keys += getKeyString(code);
        }
        state().event = {simulator::Peripheral::Bluetooth, std::move(keys)};
        chord.clear();
    }
}

void U8G2_SSD1322_NHD_256X64_F_4W_HW_SPI::clearBuffer() {
    u8g2_ClearBuffer(&display);
    state().drawingText.clear();
}

void U8G2_SSD1322_NHD_256X64_F_4W_HW_SPI::sendBuffer() {
    auto& sim = state();
    // Firmware menu transitions can send several frames per loop while waiting for millis().
    if (sim.framesSent++ > 0) sim.clock += frameMillis;
    std::copy_n(u8g2_GetBufferPtr(&display), sim.frame.size(), sim.frame.begin());
    sim.screenText = sim.drawingText;
}

void U8G2_SSD1322_NHD_256X64_F_4W_HW_SPI::drawStr(int x, int y, const char* text) {
    observeText(x, y, text);
    u8g2_DrawStr(&display, x, y, text);
}

void U8G2_SSD1322_NHD_256X64_F_4W_HW_SPI::drawUTF8(int x, int y, const char* text) {
    observeText(x, y, text);
    u8g2_DrawUTF8(&display, x, y, text);
}

namespace simulator {

static_assert(keyRows == ROWCNT && keyColumns == COLCNT);
static_assert(screenWidth == WIDTH && screenHeight == HEIGHT);

void boot() { setup(); }

void step(KeyMask keys) {
    auto& sim = state();
    sim.matrix = keys;
    sim.clock += frameMillis;
    sim.framesSent = 0;
    loop();
}

const Frame& frame() { return state().frame; }
const std::vector<std::string>& screenText() { return state().screenText; }
const PeripheralEvent& lastPeripheralEvent() { return state().event; }

void KeyQueue::request(KeyMask keys) {
    if (keys == requested) return;
    requested = keys;
    pending.push_back(keys);
}

void KeyQueue::releaseAll() {
    pending.clear();
    requested = active;
    request(0);
}

KeyMask KeyQueue::advance() {
    if (pending.empty()) return active;
    const KeyMask desiredKeys = pending.front();
    KeyMask changed = desiredKeys ^ active;
    if (changed == 0) {
        pending.pop_front();
        return active;
    }

    // The firmware reads one changed switch per frame. Apply modifier-down before
    // key-down and key-up before modifier-up when a desktop event changes both.
    if (changed & layerKey) {
        const KeyMask released = changed & active & ~layerKey;
        changed = released ? released : layerKey;
    }
    const KeyMask next = changed & (KeyMask{0} - changed);
    if (next == layerKey) {
        if ((active & layerKey) == 0 && hasReleasedLayer &&
            millis() - layerReleasedAt <= DELTA_TIME + frameMillis) {
            return active;
        }
        if (active & layerKey) {
            layerReleasedAt = millis();
            hasReleasedLayer = true;
        }
    }
    active ^= next;
    if (active == desiredKeys) pending.pop_front();
    return active;
}

}
