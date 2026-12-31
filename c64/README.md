# TARN RACE for the C64

The hovercraft race on the half melted moon Tarn, in 3D and seen from above, for **any C64** (PAL or NTSC, no expansion needed): four tracks, seven rivals, drifts, boosts, items and a cup.
The race for the Ultimate 64 at 64 MHz is in [the folder above](../README.md).

| | |
| --- | --- |
| ![The choice at the start](docs/choice.png) | ![Seen from above](docs/above.png) |
| ![3D on a plain C64](docs/ring.png) | ![Behind the finish](docs/ring_end.png) |
| ![The map turns](docs/turning.png) | ![Results](docs/results.png) |

**[The cartridge](https://github.com/havran/ultimate-64-tarn-race/releases/latest)** (CRT, Magic Desk, 512 KB) has four versions of the race:

| | | runs on |
| --- | --- | --- |
| **2D** | from above, 50 pictures a second | any C64 |
| **2D TURNING** | from above, the map turns so that we always drive up; 25 pictures a second on PAL, about 28 on NTSC, 50 or 60 with the turbo of an Ultimate 64 | any C64 |
| **3D** | behind the hovercraft, nearly the race of the Ultimate 64; 25 pictures a second on PAL, about 29 on NTSC (VICE) | any C64 |
| **3D TURBO** | the race of the Ultimate 64, also for two players | 64 MHz and a REU |

The CRT needs an Ultimate with firmware 3.11 or newer (read in its source; the cartridge runs on a real Ultimate 64), or another cartridge that takes Magic Desk files of 512 KB. At the start it looks for 64 MHz and a REU. Left / right chooses, fire starts; RUN/STOP + RESTORE comes back to this choice. 2D, 2D TURNING and 3D TURBO were played on a real Ultimate 64; the 3D race for any C64, and a C64 without an Ultimate, were only tried in emulators.

![The disk](docs/disk.png)

**The disk** (D64) has 2D, 2D TURNING and 3D TURBO; the 3D race for any C64 needs the cartridge ([why?](../README.md#which-file)). `LOAD"*",8,1` and `RUN`. It has its own fast loader and works with a 1541, 1541-II, 1570 or 1571, or with the drive of an Ultimate
(tried in emulators, no real drive yet), not with a 1581, an SD2IEC or a 1540. Loading takes 18 seconds for 2D, 12 for 2D TURNING and 5 for each of its tracks (VICE).

## How to play
Joystick in port 2. The hovercraft drives by itself, three laps.

| Joystick | |
| --- | --- |
| left / right | steer |
| fire and left / right | drift: the longer, the bigger the boost when you let go |
| fire alone | hop, also over mines and shots |
| up | use the item from the box |
| down | brake |

In the title: left / right a track, up / down one race or the cup, fire starts. **RUN/STOP + RESTORE** goes back to the title, or with the cartridge to the choice at the start. With the stick in the middle the hovercraft follows the road a little by itself.

**Names and records:** N in the title shows who plays here: up to six names with their best laps and most points in the cup, a new one, a guest. On an Ultimate with the Command Interface enabled all of it is kept in
the flash memory, in `/Flash/tarnrace.sav`, the same file for all four versions: the name is the same, the records are separate. From the disk, without the Command Interface, 2D and 2D TURNING keep
them on the disk, if it is not write protected; that takes 3 seconds. On any other C64 they last until the machine is switched off.

## Building
Python 3, 64tass, Rust (only for the packer):

    python3 build.py        # build/race.prg, seen from above
    python3 spin/build.py   # build/spin.crt, the map that turns
    python3 ring/build.py   # build/ring.crt, 3D for any C64 (it needs gcc too)
    python3 ../build.py     # the race in 3D for 64 MHz
    python3 cart.py         # build/tarn-race.crt, all four

    python3 build.py --disk && python3 spin/build.py --disk && python3 ../build.py --disk && python3 disk/disk.py       # build/tarn-race.d64

It was tested in ue2emu and VICE, PAL and NTSC.
