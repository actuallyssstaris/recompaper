<div align="center">

# recompaper

**Pokémon Emerald on a Kobo e-reader, running natively.**

A port of [EmeraldRecomp](https://github.com/mstan/EmeraldRecomp) to the Kobo Clara Colour, in colour or grayscale, held upright or sideways.

[![build](https://img.shields.io/github/actions/workflow/status/actuallyssstaris/recompaper/kobo.yml?style=flat-square&color=44bb77)](https://github.com/actuallyssstaris/recompaper/actions)
[![license](https://img.shields.io/badge/license-see%20LICENSE-66ccff?style=flat-square)](LICENSE)
![platform](https://img.shields.io/badge/platform-Kobo-222?style=flat-square)

[Getting started](#getting-started) · [Controls](#controls) · [Settings](#settings) · [Mods](#mods) · [Building](#building)

</div>

---

## Why it runs well

This isn't an emulator. EmeraldRecomp turns the game into native code ahead of time, so the Kobo's
CPU runs it directly. The game always runs at 60 fps. Only the screen updates slower, because e-ink
can't keep up, and only the part of the screen that changed gets redrawn.

<table>
<tr>
<td width="50%" valign="top">

**On the screen**
- colour on the Kaleido panel, or grayscale with dithering
- portrait, landscape or flipped landscape
- three refresh modes: fast, balanced, quality
- black and white Kobos switch to grayscale by themselves

</td>
<td width="50%" valign="top">

**Around it**
- touch pad with a d-pad, A, B, L, R, Start and Select
- menu on the power button
- save and load states
- turn mods on and off from the menu

</td>
</tr>
</table>

## Getting started

1. Install [NickelMenu](https://pgaskin.net/NickelMenu/) on your Kobo.
2. Grab `EmeraldRecomp-kobo.zip` from [Actions](https://github.com/actuallyssstaris/recompaper/actions) and unzip it onto the root of the Kobo.
3. Put your own Emerald ROM (USA) in `.adds/emerald/emerald.gba`.
4. Eject, then pick **Pokemon Emerald** from NickelMenu.

Quitting the game takes you back to the Kobo home screen. If something goes wrong, the log is in `.adds/emerald/emerald.log`.

## Controls

| Portrait | |
|---|---|
| Top half | the game (taps go to the game's own touch controls) |
| Bottom half | d-pad, A, B, L, R, Start, Select |
| MENU / power button | open the menu |

| Landscape | |
|---|---|
| Left side | d-pad, L, Select |
| Right side | A, B, R, Start, fast forward |
| MENU / power button | open the menu |

## Settings

Everything is in the in-game menu and saved to `.adds/emerald/kobo.ini`.

| Setting | |
|---|---|
| `color` | on, or off for grayscale |
| `orientation` | portrait, landscape, landscape_flipped |
| `refresh` | fast, balanced, quality |
| `fps` | screen updates per second (4 to 30) |
| `full_every` | full flash after this many updates, 0 for never |
| `saturation` / `contrast` | colour boost in % |
| `touch_flip_landscape` | turn on if taps land mirrored when sideways |

## Mods

Mods live in `.adds/emerald/mods`, the same format as desktop EmeraldRecomp. Open
**Menu → Mods** to turn them on and off, then **Save & restart**.

## Building

You need Linux or WSL, [koxtoolchain](https://github.com/koreader/koxtoolchain) (`kobov4`), cmake, ninja, python3 and g++.

```sh
git submodule update --init --recursive
kobo/build.sh /path/to/emerald.gba
```

That gives you `build-kobo/EmeraldRecomp-kobo.zip`. The ROM is only used to generate code and never ends up in the zip.

GitHub Actions builds it too. Add a secret named `EMERALD_ROM_URL` that links to your ROM, then run the **kobo** workflow.

## Not tested yet

Nobody has run it on a real Kobo yet. Touch might land in the wrong place at first: try the
`touch_*` settings in `kobo.ini`.

## Credits

[mstan](https://github.com/mstan) for EmeraldRecomp and gbarecomp, [NiLuJe](https://github.com/NiLuJe) for FBInk,
[pgaskin](https://github.com/pgaskin) for NickelMenu, and [pret](https://github.com/pret/pokeemerald) for the decomp.
