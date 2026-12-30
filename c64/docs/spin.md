# The whole race on the map that turns (`spin/`): any C64, 1 MHz, no REU

The way ahead is always up on the screen, the island turns under us. Seven rivals, boxes, shots, mines, shields, drift, jump, sounds, title, table, cup, four tracks: all of the race seen from above, with another picture.
`python3 spin/build.py` (after `python3 build.py`) -> `build/spin.crt`, a Magic Desk cartridge with 128 KB, 13 of 16 banks used. The same banks (`build/spin/rom.bin`) are the second race of `build/tarn-race.crt` (`python3 cart.py`).

| | measured |
|---|---|
| pictures a second, PAL | 24.9 to 25.6 on the four tracks, 1.2 to 6 % of the pictures are seen for a frame more (VICE, 1300 to 1700 pictures each); 23 to 25, at least 19 in a second, while a test reads the memory (ue2emu) |
| NTSC | 27.5 to 29.1 (VICE) |
| with the turbo of an Ultimate 64 | 50 on PAL, 60 on NTSC (ue2emu): it finds that by itself (`how_fast`) |
| a picture with its two steps, without bad lines and interrupts | 32,900 to 33,700 cycles on average, 40,300 in the worst 25 pictures in a row (simulator); PAL leaves about 34,600 in two frames (estimate) |

## How it is put together
- `src/race, rivals, items, numbers, tables, sound, title, table` belong to both games. `TURNING` (0 in `src/main.asm`, 1 in `spin/main.asm`) switches what differs: how a square is put into the map, `below`, where rivals move, the title comes unpacked.
- `spin/main.asm` memory map, variables, main loop. `view` the map (from `turn/from_ram.asm`), `things` view, camera, sprites, points on the small map, `show` interrupts, `panel`, `cart` the cartridge with the loader, `data.py` tables and tracks.
- A picture: its steps (as many as frames went by, NTSC leaves out each 6th) -> `moves` (the rivals move once, by one or two steps; the view follows the hovercraft) -> `camera` -> wait until the other screen is free -> sprites -> `draw`.
- The interrupt at line 186 takes over a picture when `ready` is set: after 6 rows (8 on NTSC), the others are drawn before the beam comes to them. In VICE the nearest was ready 17 lines before it on PAL, 31 on NTSC.
- Line 176: a forbidden mode shows black, and from there on the rows of characters begin at 183 and 191, wherever those of the map did (before that the panel jumped by a row when the fine scrolling was 6).
  `$d011` may change to that only where the VIC does not count a row wrongly: not in the line in which a row begins, and not in the one before it (`black` waits for that). Before, it left out a whole row ("linecrunch") and the panel stood
  8 lines higher in one picture of 100. Now it stands still with each fine scrolling, also when `black` comes up to 9 lines late (`test_panel.py`, 1192 cases each on PAL and NTSC, VICE; the old code failed there).
  The fine scrolling of the map is never 0: line 176 would begin a row and take the time of the CPU, so it would be seen now and then (12 of 40 pictures on PAL).
  With 7 line 175 is a bad line, so the interrupt comes a line earlier then.

## The map
- As in `docs/turn.md`, but the sum of the three distances is the page of the table at once (units of 1.5 texels, `UNIT` and `SHIFT` in `turn/gen_ram.py`): 4 cycles less for each edge, 1.98 instead of 1.79 wrong points in a cell with an edge (computed).
- 256 angles (`camera`, `turned`), a new one for nearly each picture while we turn. All tables for it are half a sine wave without its sign, 128 bytes each (`of_...`, `data.py` checks that they give the same for all angles): less memory than 64 angles
  took before. The change of the turning from picture to picture is 0.5 degrees a frame (that of the hovercraft itself 0.5), with 64 angles it was 1.6, with 128 0.8 (VICE, `test_vice.py` prints it). A new angle costs about 4900 cycles; waiting with a single step
  when there is no time saved nearly nothing and was as rough as 128. The edges still have 32 directions (`turned_by`).
- The road has no dots (the wish of the user): a character is put to the nearest cell, so dots jump when the map turns. The specks on the snow do that too.
- Boxes and mines are characters in it, as from above; under the hovercraft one reads the same map (`below`, exact at the edges).
- Sprites: the distance (texels, up to 240) is turned with four products; their factors stay in the zero page for the angle of the picture. Within 2.5 points of the exact place (`test_view.py`).

## Staying on the road
Here one sees 1.2 s of the way ahead, so the hovercraft helps less than from above (`HELP` = 96 instead of 192). A beginner in the simulator (`tools/profile.py --spin --human`: reacts after 0.25 s) is 0 to 4 % of the time on the snow and comes 3rd to 7th;
without anybody at the joystick (`--idle`) it is always the last one. With `HELP` = 192 it came 2nd on track 1 by itself.

## Memory
`$0200` variables (while loading: the loader), `$0400` tables, what a track has, `$0800` edges, `$2300` program, `$3800` squares, `$4000` two screens, `$4680` pages of the rows, `$4800` characters, `$5000` letters, small map, `$5400` sprites,
`$68c0` program, `$7000` screen of the panel, `$7400` program, `$8300` to `$feff` the map, a page for a row, also under the I/O: the race runs with `$01` = `$34`.
Free: 14 bytes in the zero page, 59 before `$3800`, 112 before `$7280`, 41 before `$8300`, `$4322` to `$43f7`; `$4280` to `$4321` are names and records during a race. The title and the table are loaded to `$c000` when they are needed, `src/people.asm` with them to `$9000`.

## Tests
- `spin/test_view.py [PLACES [TRACK]]`: pictures, ground and sprites at places by lot against the model, in the simulator. 8000 places: no picture and no ground wrong.
- `spin/test_vice.py [--ntsc] [TRACK [PICTURES]]`: frames for each picture, whether each row is ready before the beam, how evenly the map turns.
- `spin/test_results.py [--ntsc] [--turbo] [--above]`: the table and the cup with short races (4 minutes), `--above`: in the race seen from above.
- `spin/test_names.py [--ntsc]`: names and records in both 2D races with one flash memory that stays, then the 3D race reads the file (8 minutes).
- `spin/test_laps.py [--ntsc] [--above] [TRACK ...]`: a robot drives whole races of three laps (3 minutes each): places and times all the time, then the table.
- `tools/test_restore.py [--ntsc]`: RUN/STOP with a RESTORE that bounces, for both 2D races.
- `spin/test_panel.py [--ntsc]`: the panel begins at the same line with each fine scrolling and each delay of the interrupt, and the picture ends in line 175.
- `spin/test_race.py [back] [single] [cup]`: RUN/STOP + RESTORE, the table, again, the menu, a cup with its points (ue2emu).
- `spin/lap.py [--ntsc] [--turbo] TRACK`: a robot drives a race; `spin/look.py TRACK "wait 3000; shot a; say"` pictures. `tools/profile.py --spin --track N --items`: where the time goes.

## Lessons
- 64tass: `SPIN`, `early`/`EARLY` and `panel_line`/`PANEL_LINE` were each two things with one name.
- A write to `$d011` in a line that may be a bad line comes up to 43 cycles later than it looks.
- What the title leaves in the memory above `$8000` is gone when the map comes, and the other way round: the end of the program lies there and comes with each track.
