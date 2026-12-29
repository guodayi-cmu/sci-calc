# SCI-CALC Simulator (macOS)

A native macOS simulator for developing and testing the SCI-CALC firmware UI. It compiles the unmodified `setup()` and `loop()` from `sci_calc_code/src` and runs the menus, algebraic calculator, RPN calculator, stopwatch, and macropad against a U8g2 256x64 OLED framebuffer. Both the Mac keyboard and mouse clicks drive the same 5x6 GPIO matrix that the firmware scans on hardware.

## Building and running

Run from the repository root. Requires macOS 13 or newer and the Xcode Command Line Tools. The build reuses U8g2 from PlatformIO if present, or downloads U8g2 2.36.18 on first build.

```sh
./simulator/build.sh
open simulator/.build/Sci-Calc-Simulator.app
```

## Controls

- Type numbers, operators, and parentheses on the Mac keyboard, or click the on-screen keys.
- In the algebraic calculator, evaluate an expression such as `8/(4/2)`. Press `Tab` to enter history, then press `Return` to copy the selected answer, or `Layer + Return` (`Shift + Return` on the Mac keyboard) to recall the original formula into the input box for editing.
- When using the mouse, clicking `Layer` switches the key layer for the next click. You can also hold the Mac `Shift` key while clicking on-screen keys.
- In Macropad, hold `Esc` for one second to return to the main menu. The right-hand panel shows the most recent simulated Bluetooth keystroke or SD load request.

Bluetooth pairing, real SD reads/writes, OTA updates, and launching standalone `.bin` programs from the SD card still require physical hardware. The simulator only records those requests.

## Regression tests

```sh
./simulator/build.sh test
```

The test suite checks the OLED framebuffer, GPIO key matrix, algebraic calculation, history recall, RPN input mode, stopwatch laps, and simulated Bluetooth and SD requests.
