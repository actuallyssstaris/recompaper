# EmeraldRecomp on Kobo (Clara Colour first)

A Kobo e-reader host for the recompiled Pokémon Emerald. It does not use SDL:
the picture goes to the panel through [FBInk](https://github.com/NiLuJe/FBInk),
touch is read from evdev, and sound is dropped because Kobo devices have no speaker.

The backend is `gbarecomp/src/runtime/host_window_kobo.cpp`. Build it with
`-DGBARECOMP_KOBO_HOST=ON`.

## Features

| | |
|---|---|
| **Color toggle** | Kaleido colour (GCC16/GLRC16 waveforms, saturation + contrast boost) or grayscale with a 16-level ordered dither. Black-and-white Kobos switch to grayscale automatically. |
| **Orientation** | Portrait (game on top, pad below), landscape, or flipped landscape (pad on both sides). You can change it live from the menu. |
| **Refresh** | `fast` (A2), `balanced` (GLRC16 in colour, DU in gray) or `quality` (GC16/GCC16). Only the changed area is refreshed, with a flashing cleanup every N updates. |
| **Panel FPS cap** | The game always runs at 60 fps. The cap limits panel updates (4–30/s). When motion stops, the last frame is always drawn. |
| **Touch pad** | D-pad with diagonals, A, B, L, R, START, SELECT, MENU and FFWD (landscape). Taps on the game image go to Emerald's own touch controls. |
| **Menu** | Tap **MENU** or press the **power button**. It has every display option, save/load state (slot 1), Mods…, and Quit to Kobo. |
| **Mods** | Lists every feature (and its choice options) from `mods/packages/*/manifest.toml`, such as Widescreen and Absolute RTC. Toggling one rewrites `mods/state.toml`, the same file the desktop launcher uses. **Save & restart** relaunches the game so the mod runtime applies it. |

All settings are saved in `.adds/emerald/kobo.ini` (see `packaging/kobo.ini`).

## Build (Linux / WSL)

1. Install [koxtoolchain](https://github.com/koreader/koxtoolchain) with
   `./gen-tc.sh kobo`. This gives you `~/x-tools/arm-kobo-linux-gnueabihf`.
2. Install `cmake ninja python3 g++ zip`.
3. Run the build with your own ROM (USA dump, sha1 `f3ae0881…`):

```sh
git submodule update --init --recursive
kobo/build.sh /path/to/emerald.gba
```

The build does four things:

1. Builds the host `gba_recompile`.
2. Builds static FBInk (pinned commit).
3. Cross-builds `EmeraldRecomp`, with libstdc++ linked statically against glibc 2.19.
4. Packages `build-kobo/EmeraldRecomp-kobo.zip`.

The ROM is only used at build time to generate code. It is never packaged.

To check that the backend compiles, without the cross toolchain, run
`kobo/check-syntax.sh`.

## Install

1. Install [NickelMenu](https://pgaskin.net/NickelMenu/).
2. Unzip `EmeraldRecomp-kobo.zip` onto the root of the Kobo's USB drive.
3. Copy your ROM to `.adds/emerald/emerald.gba`.
4. Eject the Kobo, then choose **Pokemon Emerald** in the NickelMenu.

`emerald.sh` stops Nickel, runs the game, and restarts Nickel when you quit.
It refuses to run over ssh: restarting Nickel without its own environment can
damage `.kobo/version`. The log is written to `.adds/emerald/emerald.log`.

## Known limits

- **Not yet tested on hardware.** The backend compiles against FBInk master,
  but nobody has run it on a device. Expect to tune the touch mapping
  (`touch_flip_landscape`, `touch_swap`, `touch_mirror_x/y` in `kobo.ini`)
  and the CPU speed on first boot.
- Netplay and the desktop ImGui launcher/overlay are not part of the Kobo build.
- Animated host overlays (touch trails, the battle touch panel) are turned off
  because they cause ghosting on e-ink. The battle touch controls still work.
