# TARN RACE for a plain C64, and the cartridge with both races

The race of `../tarn-race` (Ultimate 64, 3D) seen from above, on any C64 at 1 MHz without REU. 50 pictures a second, PAL and NTSC.
The user is Slovak: answer in Slovak, `PLAN.md` is in Slovak and must be kept up to date. The code speaks simple English.

## Rules
- Our own content only: same tracks, names and look as `../tarn-race`, nothing from other games.
- After a change of drawing or interrupts: `python3 build.py && python3 tools/test_edge.py && python3 tools/test_edge.py --ntsc`, then look at a picture (`tools/look.py`).
- After a change of the title: `tools/test_title.py`, of the cartridge: `python3 cart.py`, `tools/test_cart.py`, each also with `--ntsc`.
- Numbers: say where they were measured.

## Files
- `build.py [--measure]` -> `build/race.prg` (not packed, 44.6 KB) or `race_m.prg` for the measurements. `cart.py` -> `build/tarn-race.crt`; needs both races to be built before.
- `src/main.asm` memory map, variables, main loop, RUN/STOP + RESTORE. `show` interrupts, `picture` camera, sprites, ground, `numbers`, `race` driving, laps, `rivals`, `items`, `sound`,
  `panel` (two rows), `load` start and unpacking, `title`, `table` results and cup, `packed` where the packed parts lie, `cart` the launcher of the cartridge.
- `tools/tracks.py` the tracks (the same file as in `../tarn-race`), `ground.py` tracks -> characters, `crafts.py` sprites, `title.py` pictures of the title and the launcher, `gen.py` all of it into `build/`.
- `tools/sim.c`, `profile.py` a whole race in a simulator (seconds): `--items --drift --track N`. `robot.py` drives in ue2emu, `timing.py` measures there, `look.py` takes pictures.
  `test_edge.py`, `test_title.py` need VICE (cycles). `emu.py` starts our own emulators, `vice.py` registers and joystick there.

## How it works
- Multicolour characters, 4 colours for a track (`LOOKS` in `ground.py`), at most 256 characters: edges are clustered. `FIXED` numbers are the same on all tracks: points, waves, marks, boxes, mines.
- Two screens; a new one is copied (23 x 39 characters) when the corner of the view goes to another character. The main loop may be one picture in front: `make_*` -> `hand_over` -> `next_*` -> interrupt 248.
  A picture is a step; `missed` counts frames without a new one. NTSC shows each 5th picture for two frames.
- Interrupts: 248 `bottom`, 66 `gap` (FLD: that is the fine scrolling, black by a forbidden mode), 72 `open` (switches the ground on behind line 75, in cycle 55, found with timer A of CIA 1 = length of a line).
  When `open` comes too late (RESTORE, a reading over REST, the menu of the Ultimate) the timer has a value that is no place in the clock slide: `_late` leaves out the waiting. Before that check it jumped into nowhere
  and the race stood still (once, ue2emu, NTSC). `test_edge.py` puts all 256 wrong values into it.
  `camera` leaves out one phase, so line 75 is never a bad line. No row can begin from line 248 on: therefore 24 rows (`and #$17`) and `VIEW_H` = 171.
- Rivals steer every 4th step (two in one step) and move by a cached speed in between.
- The colours of boxes, pads and ramps ("spots") are put into the colour RAM in `bottom`. A box in the last row has its lower half below the screen: behind the colour RAM are the registers of CIA 1 (`spots_1` = 1).
- The title: a bitmap at `$a000` in the place of the map, no interrupts, it waits for lines; so everything that it does has to fit between two of them (`test_title.py` shows how many lines are left). Text only 20 letters a frame.
- The cartridge: Magic Desk, 8 KB banks, only `$de00`, so the REU at `$df00` stays usable. The launcher runs at `$c000`. It wants the turbo 3 times in a row: 3860 cycles in less than 72 ticks
  (60 at 64 MHz in ue2emu, 61 on the real Ultimate 64-II, about 80 at 48 MHz: estimate). The turbo comes 2 s after the reset in ue2emu, 4.4 s on the real machine (read over REST, 29 December 2026); after 8 s (`PATIENCE`)
  it says "not found" and goes on looking. 3D needs both 64 MHz and REU. **Nothing starts by itself** (the wish of the user, who missed the screen when it did): what fits is only chosen beforehand, fire starts it.
  This is the only screen for choosing and waiting (the wish of the user): `boot.asm` of the 3D race stays dark until its title, its own message comes only when the turbo is really missing.

## Memory
The program may go up to `$4000` (now `$3e5c`). Free: `$0400` to `$0800` (since the title has no small maps of its own), about 1.2 KB behind `track_4` (`$7b1c` to `$7fff`).
The map of memory is at the top of `main.asm`.

## Lessons
- 64tass does not tell `rows` from `ROWS`: a variable must not have the name of a constant. `_x` is local between two global labels.
- After `tax`, `pha` and so on the flags are those of that value: a loop that asked the wrong register wrote over the zero page.
- `emu.Vice.run_to`: a temporary checkpoint starts VICE by itself, an extra "go on" lets it run past the next stop.
- A test must not rebuild while another one runs: `robot.py` reads the labels again for each race.
- The letters: 0-9, space, A-Z and `: . / ! - # _`. No comma.
- After `cmp` with a branch that was not taken the carry is known, but which way: `bcs` instead of `bcc` made each picture late.
- `joy 2 right 100` and then a wait: the title sees a direction only when it is new. Up and down there change between race and cup.
