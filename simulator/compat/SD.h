#pragma once

#include "FS.h"

constexpr std::uint8_t CARD_NONE = 0;

class SimulatedSd : public fs::FS {
public:
    bool begin(int) { return true; }
    std::uint8_t cardType() const { return 1; }
};

extern SimulatedSd SD;
