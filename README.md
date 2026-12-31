# ultimate-64-tarn-race

**TARN RACE**: a hovercraft race for the **Ultimate 64 at 64 MHz**, in the style of the kart games. Four tracks on the
half melted moon Tarn, eight hovercraft, drifts, boosts and items, for one player or for two on a split screen.
Written in 6502 assembly.

**[Download the game](https://github.com/havran/ultimate-64-tarn-race/releases/latest)**: a cartridge (CRT) with this race and three versions for any C64, a disk (D64) with this race and two of them, or this race alone (PRG).
[Which file?](#which-file) What is new: [CHANGELOG.md](CHANGELOG.md)

**[A video of all four versions](https://github.com/havran/ultimate-64-tarn-race/releases/download/v1.5.0/ultimate-64-tarn-race-video.mp4)** (55 seconds, 8 MB, recorded in emulators):

[![A video of all four versions](docs/video.jpg)](https://github.com/havran/ultimate-64-tarn-race/releases/download/v1.5.0/ultimate-64-tarn-race-video.mp4)

| | |
| --- | --- |
| ![Title](docs/title.png) | ![A race](docs/race.png) |
| ![Two players](docs/two.png) | ![Results](docs/results.png) |

The ground is a turning plane where each point has a colour of its own (16 colours of our own palette), 25 pictures a
second on PAL and 30 on NTSC.

## For any C64: `c64/`

[c64/](c64/README.md) has the same race for a plain C64 without turbo and REU: in 3D too, nearly the same race as here with 25 pictures
a second, and seen from above, with a map that stands still or with one that turns. A cartridge has all of them and this race together; one chooses at the start.
It is in the [download](https://github.com/havran/ultimate-64-tarn-race/releases/latest) too, and so is a disk with three of them.

| | |
| --- | --- |
| ![The choice at the start](c64/docs/choice.png) | ![3D on a plain C64](c64/docs/ring.png) |

## Which file?

| | Cartridge (CRT) | Disk (D64) | Program (PRG) |
| --- | --- | --- | --- |
| **2D** and **2D TURN**, any C64 | yes | yes | |
| **3D**, any C64 | yes | | |
| **3D TURBO**, Ultimate 64 with 64 MHz and a REU | yes | yes | yes |
| Needs | an Ultimate with firmware 3.11 or newer, or a cartridge that takes Magic Desk files of 512 KB | a 1541, 1541-II, 1570 or 1571, or the drive of an Ultimate | an Ultimate 64 |
| Loading | nearly none | 18 seconds for 2D, 12 for 2D TURN | a few seconds |
| Names and records without an Ultimate | until the machine is switched off | on the disk | |

If you have an Ultimate, take the cartridge: it has everything and starts at once. The disk is for a C64 with a disk drive.
Start it with `LOAD"*",8,1` and `RUN`.

**Why is the 3D race for any C64 not on the disk?** There is enough room on the disk, but not in the memory of the C64. That race draws with
176 KB of ready made programs, and a C64 has 64 KB. A cartridge is part of the memory: the processor runs these programs directly from it, without
loading them. A second disk would not help.

**And a REU?** It is the other way round:

| | Cartridge | REU | Disk |
| --- | --- | --- | --- |
| How fast is it read? | about 70 to 100 KB a second, copied by the processor (counted) | about 1 MB a second, the processor waits | about 2 KB a second with our loader (VICE) |
| Do programs run directly from it? | yes | no, they have to be copied into the memory first | no |
| After switching off | all is still there | empty, it has to be filled again | all is still there |

So a cartridge is better for programs and ready made data, a REU for moving big pictures and maps quickly. The 3D race for any C64 lives from the
cartridge (25 pictures a second; from a REU about 11, an estimate), 3D TURBO needs the REU.

## What you need

- For the 3D race an Ultimate 64 with 64 MHz. A C64 without it, also with an Ultimate cartridge, is too slow. It was played on an
  Ultimate 64-II (firmware 3.16, PAL). NTSC was tested in an emulator only.
- In its menu: *Turbo Control* = `U64 Turbo Registers`, *Command Interface* = `Enabled` (for our colours), and the REU
  switched on.
- A joystick in port 2, a second one in port 1 for the second player.

Run the cartridge (CRT) or the PRG file from the menu of the Ultimate, or load the PRG file and start it with `RUN`. It is one packed file and unpacks
itself. How names and records are kept: [below](#names-and-records).

The colours of the ground are written to the cycle. If another machine shows the ground too far to the left or right, change
`SHIFT` in `src/main.asm` (63 cycles are 8 points). The emulator X64U 0.2.1 needs -118 instead of -47.

## How to play

The hovercraft drives by itself. Three laps, and the first one at the line wins.

| Joystick | |
| --- | --- |
| left / right | steer |
| fire and left / right | drift: hold it and steer. The longer, the bigger the boost when you let go of fire or the stick |
| fire alone | hop, also over mines and shots |
| up, or the second button | use the item from the box |
| down | brake |

- **Start**: press fire just before GO for a boost.
- **Slipstream**: stay close behind somebody for a second.
- **Items**: a shot along the road, a mine, a shield, a boost.
- Snow and water are slow. Ramps and yellow fields help.
- The rivals are a little faster than you on the road, so you need the drifts. When you win, all of them get a little faster in the next race.
- **RUN/STOP + RESTORE** goes back to the title at any time.

In the title, left / right chooses the track, up / down one or two players, fire starts, **N** shows the names.

| Track | A lap |
| --- | --- |
| Lagoon Loop | 3.7 km |
| Night Crossing | 4.0 km |
| The Furnace | 5.0 km |
| The Long Thaw | 5.5 km |

Left of the first track is the **cup**: all four tracks, 10, 8, 6, 5, 4, 3, 2, 1 points in each race. After each race fire shows the points, and fire
again starts the next one.

## Names and records

At the first start the game asks for a name (up to 8 letters, with the joystick or the keyboard; fire alone: no name). **N** in the title shows who
plays here: up to six names, the best lap of each on every track, and the most points in the cup. Choose who drives, or a new one; INST/DEL twice
removes a name with its records.

All of it is kept in the flash memory of the Ultimate, in the file `/Flash/tarnrace.sav`, so it is still there after switching off. This needs the
Command Interface (menu of the Ultimate: C64 and Cartridge Settings, Command Interface: Enabled); without it the game works too, but forgets. When you
update the firmware and it asks "Reformat Flash Disk?", say no, or the names and records are gone.

The other races of the cartridge ([c64/](c64/README.md)) use the same file: a name that was given in one of them is there in all of them. The
records are separate, because each version has its own speed. The race on the disk (D64) uses it as well.

## Build

`python3 build.py` writes `build/race.prg` for the Ultimate. It needs Python 3, [64tass](https://tass64.sourceforge.net/)
(Debian: `apt install 64tass`) and `rustc` for the packer.

| | |
| --- | --- |
| `src/` | the game; `main.asm` has the memory map and the main loop |
| `c64/` | the versions for any C64, the cartridge and the disk, with their own `README.md` and `build.py` |
| `tools/tracks.py`, `tools/scenery.py`, `tools/craft.py`, `tools/title.py` | tracks, things beside the road, hovercraft, title |
| `tools/test_*.py`, `tools/check.py`, `tools/fuzz.py` | tests; most of them drive the game in the emulator ue2emu |
| `CLAUDE.md` | how everything works, in detail |
| `PLAN.md` | what is done and what comes next (in Slovak) |

The colour of each point comes from writing `$d021` while the line is shown, a technique from the Upic format of Aleksi
Eeben.

## Licence

MIT, see [LICENSE](LICENSE).
