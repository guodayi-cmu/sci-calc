#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build

if [[ ! -f .build/u8g2/src/clib/u8g2.h ]]; then
    if [[ -L .build/u8g2 ]]; then rm .build/u8g2; fi
    installed="../sci_calc_code/.pio/libdeps/sci_calc_firmware/U8g2"
    if [[ -f "$installed/src/clib/u8g2.h" ]]; then
        ln -s "../$installed" .build/u8g2
    else
        staging="$(mktemp -d .build/u8g2-download.XXXXXXXX)"
        trap 'rm -rf "$staging"' EXIT
        curl -fsSL --retry 2 "https://codeload.github.com/olikraus/U8g2_Arduino/tar.gz/refs/tags/2.36.18" \
            -o "$staging/source.tar.gz"
        mkdir "$staging/source"
        tar -xf "$staging/source.tar.gz" --strip-components=1 -C "$staging/source"
        test -f "$staging/source/src/clib/u8g2.h"
        mv "$staging/source" .build/u8g2
        rm "$staging/source.tar.gz"
        rmdir "$staging"
        trap - EXIT
    fi
fi

if [[ $# -eq 0 ]]; then set -- all; fi
jobs="$(sysctl -n hw.logicalcpu 2>/dev/null || nproc 2>/dev/null || echo 4)"
exec make -j "$jobs" "$@"
