#pragma once

#include "Arduino.h"

struct SimulatedUpdate {
    bool begin(std::size_t) { return false; }
    std::size_t writeStream(Stream&) { return 0; }
    bool end() { return false; }
    bool isFinished() const { return false; }
    int getError() const { return 0; }
};

extern SimulatedUpdate Update;
