# TARN RACE for the C64

The hovercraft race on the half melted moon Tarn, seen from above, for **any C64** (PAL or NTSC, no expansion needed): four tracks, seven rivals, drifts, boosts, items and a cup.
It scrolls in all directions with 50 pictures a second. The same race in 3D, for the Ultimate 64 at 64 MHz: [ultimate-64-tarn-race](https://github.com/havran/ultimate-64-tarn-race).

**The cartridge** (`tarn-race.crt`, Magic Desk) has both. At the start it looks for 64 MHz and a REU: the 3D race needs both, the 2D race runs everywhere. Left / right chooses, fire starts; RUN/STOP + RESTORE comes back to this choice.

## How to play
Joystick in port 2. The hovercraft drives by itself, three laps.

| Joystick | |
| --- | --- |
| left / right | steer |
| fire and left / right | drift: the longer, the bigger the boost when you let go |
| fire alone | hop, also over mines and shots |
| up | use the item from the box |
| down | brake |

In the title: left / right a track, up / down one race or the cup, fire starts. **RUN/STOP + RESTORE** goes back to the title, or with the cartridge to the choice of 2D and 3D. With the stick in the middle the hovercraft follows the road a little by itself. The best laps are lost when the machine is switched off.

## Building
Python 3, 64tass, Rust (only for the packer):

    python3 build.py        # build/race.prg
    python3 cart.py         # build/tarn-race.crt, needs ../tarn-race with its build/race.prg

It was tested in ue2emu and VICE, PAL and NTSC.
