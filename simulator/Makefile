CXX := clang++
CC := clang
AR := ar
FW := ../sci_calc_code/src
U8 := .build/u8g2/src
BUILD := .build
APP := $(BUILD)/Sci-Calc-Simulator.app
MACOS := $(APP)/Contents/MacOS
CPPFLAGS := -Icompat -I$(FW) -I$(U8)
CXXFLAGS := -std=c++17 -O2 -g -mmacosx-version-min=13.0 -MMD -MP
CFLAGS := -O2 -mmacosx-version-min=13.0 -MMD -MP
FIRMWARE_SOURCES := $(wildcard $(FW)/*.cpp $(FW)/*/*.cpp)
FIRMWARE_OBJECTS := $(patsubst $(FW)/%.cpp,$(BUILD)/firmware/%.o,$(FIRMWARE_SOURCES))
DISPLAY_SOURCES := $(wildcard $(U8)/clib/u8g2_*.c $(U8)/clib/u8x8_*.c)
DISPLAY_OBJECTS := $(patsubst $(U8)/clib/%.c,$(BUILD)/display/%.o,$(DISPLAY_SOURCES))
HOST_OBJECTS := $(BUILD)/Simulator.o $(BUILD)/SimulatorTests.o $(BUILD)/MacApp.o

.PHONY: all core test
all: $(MACOS)/sci-calc-simulator $(APP)/Contents/Info.plist \
     $(APP)/Contents/Resources/Sci-Calc-LICENSE.txt $(APP)/Contents/Resources/U8g2-LICENSE.txt

core: $(BUILD)/libdisplay.a $(BUILD)/Simulator.o $(FIRMWARE_OBJECTS)

test: all
	"./$(MACOS)/sci-calc-simulator" --self-test

$(MACOS)/sci-calc-simulator: $(HOST_OBJECTS) $(FIRMWARE_OBJECTS) $(BUILD)/libdisplay.a
	mkdir -p "$(@D)"
	$(CXX) -mmacosx-version-min=13.0 -Wl,-dead_strip -framework Cocoa $^ -o "$@"

$(APP)/Contents/Info.plist: Info.plist
	mkdir -p "$(@D)"
	cp "$<" "$@"

$(APP)/Contents/Resources/Sci-Calc-LICENSE.txt: ../LICENSE
	mkdir -p "$(@D)"
	cp "$<" "$@"

$(APP)/Contents/Resources/U8g2-LICENSE.txt: .build/u8g2/LICENSE
	mkdir -p "$(@D)"
	cp "$<" "$@"

$(BUILD)/libdisplay.a: $(DISPLAY_OBJECTS)
	$(AR) rcs "$@" $^

$(BUILD)/display/%.o: $(U8)/clib/%.c
	mkdir -p "$(@D)"
	$(CC) $(CFLAGS) -c "$<" -o "$@"

$(BUILD)/firmware/%.o: $(FW)/%.cpp
	mkdir -p "$(@D)"
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) -c "$<" -o "$@"

$(BUILD)/%.o: %.cpp
	mkdir -p "$(@D)"
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) -c "$<" -o "$@"

$(BUILD)/MacApp.o: MacApp.mm
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) -fobjc-arc -c "$<" -o "$@"

-include $(FIRMWARE_OBJECTS:.o=.d) $(DISPLAY_OBJECTS:.o=.d) $(HOST_OBJECTS:.o=.d)
