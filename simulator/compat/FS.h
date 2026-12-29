#pragma once

#include "Arduino.h"

struct File : Stream {
    explicit operator bool() const { return false; }
    bool isDirectory() const { return false; }
    std::size_t size() const { return 0; }
    int available() const { return 0; }
    int read() const { return -1; }
    void close() {}
};

namespace fs {
class FS {
public:
    File open(const char* path);
};
}
