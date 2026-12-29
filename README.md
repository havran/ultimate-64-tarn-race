# ultimate-64-tarn-race

**TARN RACE**: a hovercraft race for the **Ultimate 64 at 64 MHz**, in the style of the kart games. Four tracks on the
half melted moon Tarn, eight hovercraft, drifts, boosts and items, for one player or for two on a split screen.
Written in 6502 assembly.

| | |
| --- | --- |
| ![Title](docs/title.png) | ![A race](docs/race.png) |
| ![Two players](docs/two.png) | ![Results](docs/results.png) |

The ground is a turning plane where each point has a colour of its own (16 colours of our own palette), 25 pictures a
second on PAL and 30 on NTSC.

## What you need

- An Ultimate 64 with 64 MHz. A C64 without it, also with an Ultimate cartridge, is too slow.
- In its menu: *Turbo Control* = `U64 Turbo Registers`, *Command Interface* = `Enabled` (for our colours), and the REU
  switched on.
- A joystick in port 2, a second one in port 1 for the second player.

Load `race.prg` and start it with `RUN`. It is one packed file and unpacks itself. Records are lost when the machine is
switched off.

## How to play

The hovercraft drives by itself. Three laps, and the first one at the line wins.

| Joystick | |
| --- | --- |
| left / right | steer |
| fire and left / right | drift: hold it and steer. The longer, the bigger the boost when you let go |
| fire alone | hop, also over mines and shots |
| up, or the second button | use the item from the box |
| down | brake |

- **Start**: press fire just before GO for a boost.
- **Slipstream**: stay close behind somebody for a second.
- **Items**: a shot along the road, a mine, a shield, a boost.
- Snow and water are slow. Ramps and yellow fields help.
- **RUN/STOP + RESTORE** goes back to the title at any time.

In the title, left / right chooses the track, up / down one or two players, fire starts.

| Track | A lap |
| --- | --- |
| Lagoon Loop | 3.7 km |
| Night Crossing | 4.0 km |
| The Furnace | 5.0 km |
| The Long Thaw | 5.5 km |

Left of the first track is the **cup**: all four tracks, 10, 8, 6, 5, 4, 3, 2, 1 points in each race.

## Build

`python3 build.py` writes `build/race.prg` for the Ultimate. It needs Python 3, [64tass](https://tass64.sourceforge.net/)
(Debian: `apt install 64tass`) and `rustc` for the packer.

| | |
| --- | --- |
| `src/` | the game; `main.asm` has the memory map and the main loop |
| `tools/tracks.py`, `tools/scenery.py`, `tools/craft.py`, `tools/title.py` | tracks, things beside the road, hovercraft, title |
| `tools/test_*.py`, `tools/check.py`, `tools/fuzz.py` | tests; most of them drive the game in the emulator ue2emu |
| `CLAUDE.md` | how everything works, in detail |
| `PLAN.md` | what is done and what comes next (in Slovak) |

The colour of each point comes from writing `$d021` while the line is shown, a technique from the Upic format of Aleksi
Eeben.

## Licence

MIT, see [LICENSE](LICENSE).
