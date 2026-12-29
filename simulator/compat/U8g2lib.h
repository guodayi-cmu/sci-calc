#pragma once

#include <clib/u8g2.h>

class U8G2_SSD1322_NHD_256X64_F_4W_HW_SPI {
public:
    U8G2_SSD1322_NHD_256X64_F_4W_HW_SPI(const u8g2_cb_t* rotation, int, int, int) {
        u8g2_Setup_ssd1322_nhd_256x64_f(&display, rotation, u8x8_byte_empty, u8x8_dummy_cb);
    }

    void begin() { u8g2_InitDisplay(&display); }
    void enableUTF8Print() {}
    void clearBuffer();
    void sendBuffer();
    void setClipWindow(int x, int y, int right, int bottom) {
        u8g2_SetClipWindow(&display, x, y, right, bottom);
    }
    void setDrawColor(int color) { u8g2_SetDrawColor(&display, color); }
    void setFont(const uint8_t* font) { u8g2_SetFont(&display, font); }
    void setFontDirection(int direction) { u8g2_SetFontDirection(&display, direction); }
    void setFontMode(int mode) { u8g2_SetFontMode(&display, mode); }
    void setFontPosCenter() { u8g2_SetFontPosCenter(&display); }
    void setCursor(int x, int y) { cursorX = x; cursorY = y; }
    void drawStr(int x, int y, const char* text);
    void drawUTF8(int x, int y, const char* text);
    void print(const char* text) { drawUTF8(cursorX, cursorY, text); }
    int getStrWidth(const char* text) { return u8g2_GetStrWidth(&display, text); }
    void drawBox(int x, int y, int width, int height) { u8g2_DrawBox(&display, x, y, width, height); }
    void drawFrame(int x, int y, int width, int height) { u8g2_DrawFrame(&display, x, y, width, height); }
    void drawRBox(int x, int y, int width, int height, int radius) {
        u8g2_DrawRBox(&display, x, y, width, height, radius);
    }
    void drawRFrame(int x, int y, int width, int height, int radius) {
        u8g2_DrawRFrame(&display, x, y, width, height, radius);
    }
    void drawLine(int x, int y, int endX, int endY) { u8g2_DrawLine(&display, x, y, endX, endY); }
    void drawButtonUTF8(int x, int y, int flags, int width, int paddingX, int paddingY, const char* text) {
        u8g2_DrawButtonUTF8(&display, x, y, flags, width, paddingX, paddingY, text);
    }

private:
    u8g2_t display{};
    int cursorX = 0;
    int cursorY = 0;
};
