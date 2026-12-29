#pragma once

#include <cstdint>
#include <vector>

// HID key values used by the firmware's ESP32 BLE Keyboard library.
constexpr std::uint8_t KEY_LEFT_CTRL = 0x80;
constexpr std::uint8_t KEY_LEFT_SHIFT = 0x81;
constexpr std::uint8_t KEY_LEFT_ALT = 0x82;
constexpr std::uint8_t KEY_LEFT_GUI = 0x83;
constexpr std::uint8_t KEY_RIGHT_CTRL = 0x84;
constexpr std::uint8_t KEY_RIGHT_SHIFT = 0x85;
constexpr std::uint8_t KEY_RIGHT_ALT = 0x86;
constexpr std::uint8_t KEY_RIGHT_GUI = 0x87;
constexpr std::uint8_t KEY_UP_ARROW = 0xDA;
constexpr std::uint8_t KEY_DOWN_ARROW = 0xD9;
constexpr std::uint8_t KEY_LEFT_ARROW = 0xD8;
constexpr std::uint8_t KEY_RIGHT_ARROW = 0xD7;
constexpr std::uint8_t KEY_BACKSPACE = 0xB2;
constexpr std::uint8_t KEY_TAB = 0xB3;
constexpr std::uint8_t KEY_RETURN = 0xB0;
constexpr std::uint8_t KEY_ESC = 0xB1;
constexpr std::uint8_t KEY_INSERT = 0xD1;
constexpr std::uint8_t KEY_PRTSC = 0xCE;
constexpr std::uint8_t KEY_DELETE = 0xD4;
constexpr std::uint8_t KEY_PAGE_UP = 0xD3;
constexpr std::uint8_t KEY_PAGE_DOWN = 0xD6;
constexpr std::uint8_t KEY_HOME = 0xD2;
constexpr std::uint8_t KEY_END = 0xD5;
constexpr std::uint8_t KEY_CAPS_LOCK = 0xC1;
constexpr std::uint8_t KEY_F1 = 0xC2;
constexpr std::uint8_t KEY_F2 = 0xC3;
constexpr std::uint8_t KEY_F3 = 0xC4;
constexpr std::uint8_t KEY_F4 = 0xC5;
constexpr std::uint8_t KEY_F5 = 0xC6;
constexpr std::uint8_t KEY_F6 = 0xC7;
constexpr std::uint8_t KEY_F7 = 0xC8;
constexpr std::uint8_t KEY_F8 = 0xC9;
constexpr std::uint8_t KEY_F9 = 0xCA;
constexpr std::uint8_t KEY_F10 = 0xCB;
constexpr std::uint8_t KEY_F11 = 0xCC;
constexpr std::uint8_t KEY_F12 = 0xCD;
constexpr std::uint8_t KEY_F13 = 0xF0;
constexpr std::uint8_t KEY_F14 = 0xF1;
constexpr std::uint8_t KEY_F15 = 0xF2;
constexpr std::uint8_t KEY_F16 = 0xF3;
constexpr std::uint8_t KEY_F17 = 0xF4;
constexpr std::uint8_t KEY_F18 = 0xF5;
constexpr std::uint8_t KEY_F19 = 0xF6;
constexpr std::uint8_t KEY_F20 = 0xF7;
constexpr std::uint8_t KEY_F21 = 0xF8;
constexpr std::uint8_t KEY_F22 = 0xF9;
constexpr std::uint8_t KEY_F23 = 0xFA;
constexpr std::uint8_t KEY_F24 = 0xFB;

class BleKeyboard {
public:
    BleKeyboard(const char*, const char*, int) {}
    void begin() { connected = true; }
    bool isConnected() const { return connected; }
    void press(std::uint16_t code) { chord.push_back(code); }
    void releaseAll();

private:
    bool connected = false;
    std::vector<std::uint16_t> chord;
};
