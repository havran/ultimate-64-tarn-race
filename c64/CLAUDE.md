# TARN RACE for a plain C64, and the cartridge with all four races

This is the folder `c64/` of the repository, `..` is the race in 3D for the Ultimate 64. Here is the same race seen from above, on any C64 at 1 MHz without REU. 50 pictures a second, PAL and NTSC.
The user is Slovak: answer in Slovak, `PLAN.md` is in Slovak and must be kept up to date. The code speaks simple English.

## Rules
- Our own content only: same tracks, names and look as `..`, nothing from other games.
- After a change of drawing or interrupts: `python3 build.py && python3 tools/test_edge.py && python3 tools/test_edge.py --ntsc`, then look at a picture (`tools/look.py`).
- After a change of the title: `tools/test_title.py`, of the cartridge: `python3 cart.py`, `tools/test_cart.py`, `tools/test_title.py --cart`, `tools/test_back.py`, each also with `--ntsc`.
- Numbers: say where they were measured.

## Files
- `build.py [--measure]` -> `build/race.prg` (not packed, 44.6 KB) or `race_m.prg` for the measurements. `cart.py` -> `build/tarn-race.crt` with 2D from above, 2D on the map that turns, 3D for any C64 (`ring/`), 3D for 64 MHz; needs all four to be built before
  (`python3 build.py`, `python3 spin/build.py`, `python3 ring/build.py`, `python3 build.py` in the folder above). 512 KB, 60 of 64 banks used: 0 the launcher, 1 its picture, 2 to 7 2D, 8 to 11 3D for 64 MHz, 12 to 22 `build/spin/rom.bin`, then `build/ring/rom.bin`.
- `disk/` the D64 with 2D, 2D TURN and 3D TURBO: `docs/disk.md`. The programs are built once more for it (`--disk`, flag `DISK`), the cartridge does not change by it. After a change there: `disk/test_link.py`, `disk/test_disk.py`, each also with `--ntsc`.
- `src/main.asm` memory map, variables, main loop, RUN/STOP + RESTORE. `show` interrupts, `picture` camera, sprites, ground, `numbers`, `race` driving, laps, `finish` who came when, `rest` the race goes on unseen, `rivals`, `items`, `sound`,
  `panel` (two rows), `load` start and unpacking, `title`, `table` results and cup, `people` names and records, `packed` where the packed parts lie, `cart` the launcher of the cartridge.
- `tools/tracks.py` the tracks (the same file as in `..`), `ground.py` tracks -> characters, `crafts.py` sprites, `title.py` pictures of the title and the launcher, `gen.py` all of it into `build/`.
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
- Staying on the road (the user: "2D is much harder"): from above one sees less of the way than in 3D, so speeds are 6/7 of those of `..` (`TOP_ROAD` ... in `race.asm`), the camera looks farther ahead (`LOOK_X`, `LOOK_Y`), and with the stick
  in the middle the hovercraft turns by itself towards the next point of the way (`pull`, at most `HELP`, less than `STEER`; not in a drift or in the air). `tools/human.py` drives like a beginner (reacts after 0.25 s, sees only the screen):
  on track 3 it was 24 % of the time on the snow before and 10 % after, on track 4 31 % and 14 % (ue2emu, PAL). More `STEER` (340) did not help it.
- Rivals: 134 to 138 against our 144, all 4 faster after a race that we won, 4 slower after 6th to 8th (`level`, `LEVEL_BY` in `table.asm`). A robot without mistakes (`robot.py`) wins tracks 1, 3 and 4, the beginner comes 7th or 8th.
- Rivals steer every 4th step (two in one step) and move by a cached speed in between.
- The colours of boxes, pads and ramps ("spots") are put into the colour RAM in `bottom`. A box in the last row has its lower half below the screen: behind the colour RAM are the registers of CIA 1 (`spots_1` = 1).
- The title: a bitmap at `$a000` in the place of the map, no interrupts, it waits for lines; so everything that it does has to fit between two of them (`test_title.py` shows how many lines are left). Text only 20 letters a frame.
- The cartridge: Magic Desk, 8 KB banks, only `$de00`, so the REU at `$df00` stays usable. The launcher runs at `$c000`. Four boxes with the same bend seen in four ways (`views` in `title.py`; 2D, 2D TURN, 3D, 3D TURBO), left and right go round and round.
  The map that turns has its own loader in its first bank; that knows from `home` (`$800c`, written by `cart.py`) where it lies, and `start` in `spin/main.asm` writes it into `load`. `spin/test_race.py --whole` plays it in this cartridge. It wants the turbo 3 times in a row: 3860 cycles in less than 72 ticks
  (60 at 64 MHz in ue2emu, 61 on the real Ultimate 64-II, about 80 at 48 MHz: estimate). The turbo comes 2 s after the reset in ue2emu, 4.4 s on the real machine (read over REST, 29 December 2026); after 8 s (`PATIENCE`)
  it says "not found" and goes on looking. 3D needs both 64 MHz and REU. **Nothing starts by itself, and 2D is always chosen first** (the wishes of the user, who missed the screen when it did).
  RUN/STOP + RESTORE in all races (`stop_key` in `main.asm`, here and in `spin/`, `../src/leave.asm`) switches bank 0 on again, looks for "TA" at `$8009` and jumps through `($8000)`: back to the first screen. Without the cartridge: to the title, as before.
  With the ROMs on a RESTORE goes through `$0318`, and variables of the race lie there: `rom_on` (`spin/main.asm`) and `stop_key` put an rti there first. The real key bounces, so a second one comes 30 to 80 cycles after the first one, and both 2D races
  stood still (the user, 30 December 2026). No emulator does that by itself: `tools/test_restore.py` sends the second one with a timer (VICE, 4 minutes). In the 3D race the time without an rti is about 40 cycles at 64 MHz, much later than the key (estimate): left as it is.
  `cold` calls no `$fd50` or `$ff5b`, puts an `rti` behind `$0318` (RESTORE bounces) and lets the Ultimate take its own palette again: Command Interface, target 4, command `$54`; `$51` reads the palette, `$52` sets it (tried in ue2emu).
  This is the only screen for choosing and waiting (the wish of the user): `boot.asm` of the 3D race stays dark until its title, its own message comes only when the turbo is really missing.

- Results (the wish of the user: the same as in 3D): `clock` counts the steps since GO, also behind the finish; `home` (`finish.asm`) writes for each racer when it came over the line (asked in each 4th step, so it calculates back, at most 3 steps).
  The table comes by itself when all are there, or with fire: then `rest` plays the race on without pictures (a missing lap of 38 s takes 5 s at 1 MHz, ue2emu; it stops after 40 s of the race, who is still not there stands last without a time).
  `table.asm` has the columns and words of `../src`: place, colour, name, time, how much later; before or behind whom we were; best lap; record of the track. Fire again, right the next track, down the menu; in the cup only fire counts, and the points have a page of their own.
  It takes the stick only after a second, the points of the cup only after 1.5 s (`wait_long`): the next race must not start from a press that was still meant for the table. `spin/test_results.py [--above]` checks all of it with short races. It found that the race that turns had always put us first (`before` was not kept while the table was loaded).
  Short races do not see the end of laps 1 and 2. There a `bne +` over the finish in `laps` hit a new `+` inside the finish, so each lap wrote over 255 bytes behind `before`: all rivals had a time, we were last (2D),
  other variables were overwritten (the race that turns). `spin/test_laps.py [--above] [--ntsc] [TRACK]` drives whole races and watches times and places. Give a branch over many lines a name; a new `+` takes the branches above it.

- Names and records (`src/people.asm`, both 2D races; the wish of the user: the name of the 3D race is here too): the same file as `../src/book.asm`, `/Flash/tarnrace.sav`. In memory are 162 bytes (`BOOK`): its first 64 (mark, who, names) and the
  section of this race (`SECTION`: `$b0` from above, `$120` turning). To save, it reads the file, puts these two parts in and writes all 512 bytes, so the other races lose nothing; whoever has no name any more is wiped in all sections (`$190`: the ring map).
  No REU needed: the bytes go through `$df1d` and `$df1e`. It waits for each answer, at most 4 s (counted in frames, so any speed is right), while the table or a dark screen stands still. While it writes, a pending NMI of CIA 2 keeps RESTORE away.
  It lies at `$9000` beside the title and is gone in a race. `tools/people.py` assembles it with the labels of the race (`game.inc`), so `build.py` assembles twice. From above it is packed in four pieces that fill holes (`PEOPLE_ROOM` in `packed.asm`,
  `build.py` cuts it, 166 bytes are left), and the book is at `$fe40`. Turning: loaded with the title and the table; the book is at `$8e00`, in a race at `$4280` (rows of the first screen that no race uses; while the track is loaded they are black).
  The title may call only `P_RECORD` between two lines, and the text about a new choice comes a frame after its frames: both at once were too long on NTSC (`test_title.py`: 0 lines left, now 23).
  `spin/test_names.py [--ntsc]` plays both with one flash memory that stays, and then lets the 3D race read the file.

## Memory
The program may go up to `$4000` (now `$3dc8`). Free: 166 bytes behind `people_4` (before `$5c00`), 130 bytes behind `track_3` (`$7f7e` to `$7fff`).
The map of memory is at the top of `main.asm`.

## Lessons
- 64tass does not tell `rows` from `ROWS`: a variable must not have the name of a constant. `_x` is local between two global labels.
- After `tax`, `pha` and so on the flags are those of that value: a loop that asked the wrong register wrote over the zero page.
- `emu.Vice.run_to`: a temporary checkpoint starts VICE by itself, an extra "go on" lets it run past the next stop.
- A test must not rebuild while another one runs: `robot.py` reads the labels again for each race.
- The letters: 0-9, space, A-Z and `: . / ! - # _ +`. No comma.
- After `cmp` with a branch that was not taken the carry is known, but which way: `bcs` instead of `bcc` made each picture late.
- `joy 2 right 100` and then a wait: the title sees a direction only when it is new. Up and down there change between race and cup.
- `rails/`: a demo on the PC of a third way, 3D from the REU without turbo (`docs/rails3d.md`): `python3 rails/scene.py`, then `node rails/try_page.js FOLDER` and look at the pictures. It uses the tracks and crafts of `..`.
- `spin/`: the whole race on the map that turns, straight from the RAM, any C64 (`docs/spin.md`, read it before a change there). It shares most of `src/` with the race from above (`TURNING`): after a change of a shared file build and test both,
  `python3 spin/test_view.py` after a change of `view.asm` or `things.asm`, `spin/test_results.py`, also with `--above`, after one of `finish.asm`, `table.asm` or the laps; `spin/test_laps.py`, both versions, before a release.
- `ring/`: **the race in 3D on any C64**, 1 MHz, no REU (`docs/ring.md`, read it before a change there). It shares `src/` too (`RING`). Tests: `spin/test_results.py --ring`, `ring/stand.py`, speed: `ring/speed.py`, `ring/film.py`.
- `turn/`: a first try of the map that turns on the C64, from the REU or straight from the RAM (`docs/turn.md`). `python3 turn/build.py [--ram]`, then `turn/test_ram.py`, `turn/lap.py --ram TRACK`. `import gen` there is the one of `../tools`.
