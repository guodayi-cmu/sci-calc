#pragma once

#include <ctime>
#include <string>

class ESP32Time {
public:
    explicit ESP32Time(long offset) : offsetSeconds(offset) {}

    std::string getTime(const char* format) const {
        const std::time_t now = std::time(nullptr) + offsetSeconds;
        std::tm local{};
        gmtime_r(&now, &local);
        char timeText[96]{};
        std::strftime(timeText, sizeof(timeText), format, &local);
        return timeText;
    }

private:
    long offsetSeconds;
};
