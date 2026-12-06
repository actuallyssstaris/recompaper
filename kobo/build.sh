#!/usr/bin/env bash
# Build EmeraldRecomp for Kobo and package it as KoboRoot-style zip.
#
# Requirements (Linux or WSL):
#   * koxtoolchain "kobo" target in ~/x-tools/arm-kobo-linux-gnueabihf
#     (or KOBO_TC_PREFIX=...)
#   * cmake >= 3.20, ninja, python3 >= 3.11, a native g++ (for gba_recompile)
#   * your own Pokemon Emerald (USA) ROM, sha1 f3ae0881...
#
# Usage: kobo/build.sh /path/to/emerald.gba
set -euo pipefail

ROM=${1:?usage: kobo/build.sh /path/to/pokeemerald.gba}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT="$ROOT/build-kobo"
JOBS=${JOBS:-$(nproc)}
TRIPLE=${KOBO_TRIPLE:-arm-kobov4-linux-gnueabihf}
TC=${KOBO_TC_PREFIX:-$HOME/x-tools/$TRIPLE}
export KOBO_TRIPLE=$TRIPLE KOBO_TC_PREFIX=$TC
FBINK_REV=${FBINK_REV:-bab62e9}
# ccache makes rebuilds fast: the generated game code only changes with the ROM
# or the engine.
LAUNCH=()
command -v ccache >/dev/null && LAUNCH=(-DCMAKE_C_COMPILER_LAUNCHER=ccache -DCMAKE_CXX_COMPILER_LAUNCHER=ccache)

echo "== 0/4 engine patch"
# gbarecomp is an upstream submodule; the Kobo backend ships as a patch on it.
if git -C "$ROOT/gbarecomp" apply --check "$ROOT/kobo/patches/gbarecomp-kobo.patch" 2>/dev/null; then
    git -C "$ROOT/gbarecomp" apply "$ROOT/kobo/patches/gbarecomp-kobo.patch"
elif git -C "$ROOT/gbarecomp" apply --reverse --check "$ROOT/kobo/patches/gbarecomp-kobo.patch" 2>/dev/null; then
    echo "already applied"
else
    echo "gbarecomp-kobo.patch does not apply to this gbarecomp revision" >&2; exit 1
fi

echo "== 1/4 host recompiler"
cmake -S "$ROOT/gbarecomp" -B "$OUT/host-tools" -G Ninja "${LAUNCH[@]}" -DCMAKE_BUILD_TYPE=Release \
      -DGBARECOMP_BUILD_PROFILE=release -DGBARECOMP_BUILD_ORACLE=OFF
cmake --build "$OUT/host-tools" --target gba_recompile -j "$JOBS"

echo "== 2/4 FBInk $FBINK_REV (static, Kobo)"
if [ ! -f "$OUT/FBInk/Release/static/libfbink.a" ]; then
    rm -rf "$OUT/FBInk"
    git clone https://github.com/NiLuJe/FBInk.git "$OUT/FBInk"
    git -C "$OUT/FBInk" checkout -q "$FBINK_REV"
    git -C "$OUT/FBInk" submodule update -q --init --recursive
    # Full (non-MINIMAL) build: we need the drawing primitives and bitmap font.
    PATH="$TC/bin:$PATH" make -C "$OUT/FBInk" CROSS_TC=$TRIPLE \
        KOBO=true static -j "$JOBS"
fi

echo "== 2b/4 zlib (static, Kobo)"
ZLIB_VER=1.3.1
if [ ! -f "$OUT/zlib/lib/libz.a" ]; then
    rm -rf "$OUT/zlib-src"; mkdir -p "$OUT/zlib-src"
    curl -fsSL "https://github.com/madler/zlib/releases/download/v$ZLIB_VER/zlib-$ZLIB_VER.tar.gz" \
        | tar -xz -C "$OUT/zlib-src" --strip-components=1
    (cd "$OUT/zlib-src" && CC="$TC/bin/$TRIPLE-gcc" AR="$TC/bin/$TRIPLE-ar" \
        RANLIB="$TC/bin/$TRIPLE-ranlib" CFLAGS="-O2 -fPIC -march=armv7-a -mfpu=neon -mfloat-abi=hard" \
        ./configure --static --prefix="$OUT/zlib" >/dev/null && make -j "$JOBS" >/dev/null && make install >/dev/null)
fi

echo "== 3/4 cross build"
cmake -S "$ROOT" -B "$OUT/arm" -G Ninja "${LAUNCH[@]}" \
      -DCMAKE_TOOLCHAIN_FILE="$ROOT/kobo/toolchain-kobo.cmake" -DKOBO_TC_PREFIX="$TC" -DKOBO_TRIPLE="$TRIPLE" \
      -DCMAKE_BUILD_TYPE=Release -DGBARECOMP_BUILD_PROFILE=release \
      -DGBARECOMP_KOBO_HOST=ON -DFBINK_ROOT="$OUT/FBInk" \
      -DZLIB_ROOT="$OUT/zlib" -DZLIB_USE_STATIC_LIBS=ON \
      -DZLIB_LIBRARY="$OUT/zlib/lib/libz.a" -DZLIB_INCLUDE_DIR="$OUT/zlib/include" \
      -DGBARECOMP_ROM="$ROM" \
      -DGBARECOMP_RECOMPILER="$OUT/host-tools/gba_recompile" \
      -DGBARECOMP_BUILD_JOBS="$JOBS"
cmake --build "$OUT/arm" --target EmeraldRecomp -j "$JOBS"
"$TC/bin/$TRIPLE-strip" "$OUT/arm/EmeraldRecomp"

echo "== 4/4 package"
PKG="$OUT/package/.adds/emerald"
rm -rf "$OUT/package"; mkdir -p "$PKG" "$OUT/package/.adds/nm"
cp "$OUT/arm/EmeraldRecomp" "$PKG/"
# Runtime game config staged next to the exe by the engine's POST_BUILD step.
(cd "$OUT/arm" && find . -maxdepth 4 -name '*.toml' -not -path './generated/*'     -not -path './host-tools/*' -not -path './CMakeFiles/*' -not -path './mods/*'     -exec cp --parents {} "$PKG/" \;)
cp -r "$ROOT/mods/preloaded" "$PKG/mods"
cp "$ROOT/kobo/packaging/state.toml" "$PKG/mods/state.toml"
cp "$ROOT/kobo/packaging/emerald.sh" "$ROOT/kobo/packaging/kobo.ini" "$PKG/"
mkdir -p "$PKG/fonts"
cp "$ROOT/recomp-ui/assets/common/fonts/LatoLatin-Regular.ttf" "$PKG/fonts/Lato-Regular.ttf"
cp "$ROOT/recomp-ui/assets/common/fonts/LatoLatin-Bold.ttf" "$PKG/fonts/Lato-Bold.ttf"
cp "$ROOT/recomp-ui/assets/common/fonts/NOTICE.md" "$PKG/fonts/"
cp "$ROOT/kobo/packaging/nickelmenu" "$OUT/package/.adds/nm/emerald"
cp "$ROOT/README.md" "$ROOT/LICENSE" "$ROOT/PERMISSIONS.md" "$PKG/"
chmod +x "$PKG/emerald.sh" "$PKG/EmeraldRecomp"
(cd "$OUT/package" && zip -qr "$OUT/EmeraldRecomp-kobo.zip" .adds)
echo "-> $OUT/EmeraldRecomp-kobo.zip  (unzip onto the Kobo's root, then add emerald.gba to .adds/emerald/)"
