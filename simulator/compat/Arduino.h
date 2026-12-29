#pragma once

#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <string>
#include <utility>

using byte = std::uint8_t;
using std::max;
using std::min;

constexpr int INPUT = 0;
constexpr int OUTPUT = 1;
constexpr int LOW = 0;
constexpr int HIGH = 1;

template<typename T> T constrain(T value, T lower, T upper) {
    return min(max(value, lower), upper);
}

template<typename T> std::string String(T value) {
    return std::to_string(value);
}

unsigned long millis();
void delay(unsigned long milliseconds);
void pinMode(int, int);
void digitalWrite(int pin, int value);
int digitalRead(int pin);
int analogRead(int pin);

struct Stream {};
struct SimulatedSerial {
    void begin(unsigned long) {}
    template<typename... Args> void println(Args&&...) {}
    template<typename... Args> void printf(Args&&...) {}
    void write(int) {}
};
struct SimulatedEsp {
    void restart() {}
};

extern SimulatedSerial Serial;
extern SimulatedEsp ESP;
