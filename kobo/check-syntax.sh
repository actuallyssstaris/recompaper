#!/usr/bin/env bash
# Host-side compile check of the Kobo backend (no cross toolchain needed).
set -e
ROOT=$(cd "$(dirname "$0")/.." && pwd)
FB=${FBINK_ROOT:-/tmp/FBInkm}
[ -d "$FB" ] || git clone -q --depth 1 https://github.com/NiLuJe/FBInk.git "$FB"
cd "$ROOT/gbarecomp"
INC=$(find external -type d -name include -not -path '*/.git/*' | sed 's/^/-I/')
g++ -std=c++20 -fsyntax-only -Wall -Wextra -Wno-unused-parameter -DGBARECOMP_KOBO_HOST=1 \
    -I"$FB" -Isrc/runtime -Isrc/gba -Isrc/armv4t -Isrc $INC src/runtime/host_window_kobo.cpp
g++ -std=c++20 -fsyntax-only -Isrc/runtime -Isrc/gba -Isrc $INC src/runtime/game_launcher_boot_kobo.cpp
g++ -std=c++20 -fsyntax-only -Wall -Wextra src/runtime/kobo_audio.cpp src/runtime/kobo_net.cpp
echo "syntax OK"
