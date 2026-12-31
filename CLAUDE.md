# TARN RACE: a hovercraft race for the Ultimate 64 (prototype)

Racing game in the style of the kart games with a flat, turning track, for one player (joystick in port 2) or two on a split screen (the second one in port 1). Our own content only: the moon Tarn and the hovercraft
come from MELTWATER (`/srv/c64/mercenary-remake`); nothing from Nintendo (names, characters, tracks, music). The aim: it must be fun.

`c64/`: the same race for any C64, seen from above in two versions and in 3D (`c64/ring/`), the cartridge with all four and a disk with three of them; it has its own `CLAUDE.md`. `CHANGELOG.md`: a new section for each release, the newest first. It uses `tools/` and `build/race.prg` of this folder: after a change here build the cartridge again (`python3 c64/cart.py`).

## Commands
- `python3 build.py`: `build/race.prg` for the real Ultimate, `build/race_emu.prg` for ue2emu (`SHIFT` differs), both packed. `--quick`: only this one. `--disk`: `race_disk.prg` for `c64/disk`, where RUN/STOP + RESTORE loads the first screen of the disk. `raw.prg`, `raw_emu.prg` are not packed and cannot be started: a part of them lies under the I/O.
- `python3 tools/test_packed.py` does it unpack itself, and does each part come to its place?
- `python3 tools/test_names.py [--ntsc] folder` names and records: the question at the first start, the list, a race, a cup for two, switched off and on again, without the Command Interface (6 minutes).
  `play.run` starts the game for all other tests and presses fire when it asks for a name: each emulator has a new flash file.
- `python3 tools/tracks.py [3]` pictures of the tracks from above, `build/look_track_*.png`. The tracks themselves are in this file.
- `python3 tools/scenery.py` pictures of what stands beside the road and where, `build/look_scenery.png` and `build/look_track_*.png`; the pictures themselves are in this file.
- `python3 tools/title.py` how the title should look, `build/look_title.png`: its colours, the logo and the small maps are in this file.
- Most tests take `--track 1` to `--track 4` (`tools/play.py`).
- `python3 tools/check.py [--ntsc]` ground against an exact model; run it after each change of `ground.asm` or of the tiles. 1 to 10 of 768 points differ: rounding.
- `python3 tools/test_race.py [--ntsc] [--drift] [--pictures folder]` a robot drives the whole race (4 minutes), with `--items` it uses what it finds; prints places and how much company it had. Its reading over REST stops the CPU, so late
  lines and long pictures there mean nothing. `tools/test_sky.py` the colours of the sky.
- `python3 tools/test_two.py [--ntsc] [--pictures folder]` two robots drive a whole race on the split screen, then back to the menu.
- `python3 tools/speed.py [--players 2] [--ntsc]` how long a picture takes, and late lines, nearly without reading memory.
- `python3 tools/test_joy.py` with two players each joystick steers only its own hovercraft.
- `python3 tools/test_menu.py [--ntsc] folder` the title (small maps against the model, records, what a race finds after it) and RUN/STOP + RESTORE; `tools/test_craft.py` does the drawing write over the pictures of the hovercraft (4 minutes)?
- `python3 tools/test_drift.py [--ntsc]` fire alone hops once and never by itself; a drift ends with fire and with the stick in the middle (2 minutes).
- `python3 tools/test_push.py` puts a rival onto us: they must push each other away.
- `python3 tools/test_rivals.py [--ntsc]` how the rivals drive: laps, distance from the middle of the road (3 minutes).
- `python3 tools/test_rules.py` the small rules: start with a boost, no lap without the whole way, slipstream, the table that stays while one still steers, the speeds that go round after each race, boost of both players (1 minute).
- `python3 tools/test_results.py [--players 2] [--place 1] folder` the table after a race, against the times in it, then next track, again, menu; the race is only its last line (1 minute).
- `python3 tools/test_cup.py [--players 2] [--ntsc] [--place 1] folder` the cup: chosen in the title, four races of which each is only the last line, the points against its own sums (5 minutes).
  `python3 tools/drive_cup.py [--drift] [--items] [--ntsc] [--pictures folder]` a robot (`play.Robot`) drives a whole cup (12 minutes): how do the points go?
- `python3 tools/test_items.py [--ntsc] folder` each item, mines, shield, water, wrong way, with pictures.
- `gcc -O2 -o build/sim tools/sim.c`, then after a build `python3 tools/profile.py make` (100 s: copies of the memory) and `python3 tools/profile.py [1a]`: where the
  time of a picture goes, cycles of each routine in a simulator. `python3 tools/fuzz.py 200` draws pictures with everybody at random places: does each one end,
  is anything written outside of its view, how long takes the slowest. Seconds; run it after each change of the drawing.
- `python3 tools/look.py folder "wait 7000; joy 2 fire 100; wait 5000; shot a; say"` pictures and speed.
- `python3 tools/gen.py --look` pictures of the map, panorama and hovercraft in `build/look_*.png`.

## How it works
- Memory map: at the top of `src/main.asm`. Free: 25 bytes behind the program (`vars_end` up to `SCENE`), 9 before `$1000` (`first_end`), 20 in page 2, 0 to 30 in the other parts: what is rare belongs into the REU (`event`). An REU with 256 KB or more is needed: bank 0 the panorama (pages 0 to 6, one for each
  row), messages (8), rows of text (9), the two modes (`$0a`, `$0c`; steps of the lines `$0e`, `$0f`), `cold.asm` (`$10`), `load.asm` (`$12`), `record.asm` (`$14`), `enter.asm` (`$16`), a copy of the tiles and of their colours (`$28`), the events `use.asm` (`$38`), `rescue.asm` (`$3a`), `line.asm` (`$3c`), `arrive.asm` (`$3e`), `result.asm` (`$40`), `words.asm` (`$42`; what lies behind its first 280 bytes, texts, stays in the REU), the cup `$44` to `$4c`, `lap.asm` (`$4e`), the book (`$50`), `flash.asm` (`$54`), `title.asm` (`$56` to `$6b`); bank 1 the left edge; bank 2 the tracks; bank 3 their small maps. The start waits until there is one.
- The last two lines (`DARK`) of each view are black, a gap before the text and between the two views (the wish of the user): `c_lines` = 110 or 54 are drawn, `c_shown` = 112 or 56 shown.
  Nobody draws there: the title makes both pictures black before each race.
- The file: `tools/pack.rs` packs it to about half (30 KB; the cartridge has 32 KB for it), `src/unpacker.asm` puts it back to `$0801` at the start. Unpacked it has two parts: up to `$d000` (1280 bytes are left), and the title from `$d000` to at most `$ee00` (1.9 KB are left):
  `title_out` in `boot.asm` brings that one from under the I/O into the REU. Buffers for the start belong to `$ee00`, and to `$e000` after `title_out`, not into the file; two pages of `unpack.asm` lie over the part that is at `$f000` by then (`high_from`).
  The characters are in the file where they stay (`$0800`); only the first 16 bytes are copied, there is the line of BASIC.
- Events (`event` in `two.asm`, a = page): a small program for something rare, up to 280 bytes, comes to the place of the sky and runs there, only from a step (just after line 251). `sky_lost` tells the main loop
  to bring the sky back after the steps. It must be over soon: at line 50 the sky is shown (3.9 ms on NTSC for all steps). `rescue.asm` once took 5 ms: the sky was broken for a frame.
  Somebody at the finish is the longest one: `arrive.asm` leaves out the other steps of this picture (`cnt_steps`), rivals come only in a step that is not the last one of a picture (`arrivals`), and the table waits for the next picture
  (bit 7 of `sky_lost`; its other bits go into `$01`, so `$b5`). On NTSC it was over at line 82 to 113, now at 24 to 26 with one player, 37 to 60 with two, where the top of the sky can be wrong for a frame (a counter in a test build); PAL 40 before this.
  An event must not come in each step: a rival waiting to shoot did it for seconds. When each event left out steps, the whole race ran at half speed then.
- Small routines (`stage.asm`, `time.asm`, `small.asm` ...) stand where there is room; `.cerror` in `main.asm` tells which part is full.
- Screen 320 x 200: 64 lines of sky are characters in multicolour, moved by `$d016`; 112 lines of ground (110 with something in them), each pixel its own colour through `$d021`
  (`show.asm`, from MELTWATER); 3 rows of text. So the sky costs no memory for pictures and nearly no time.
- `ground.asm`: 160 points in a line; from line 48 on two lines are the same. `body` draws 8 points; the steps, the line and the pages are written into its code.
  It has two forms, `once` and `twice` (one or two lines), copied by `make_body`. x and `vl` (place in the tile) always count down, so a new tile is a carry that is clear
  (`cross_u`, `cross_v`); `where` turns them round for the other directions, `signs` writes adc or sbc for a new quarter. The step of each line is a sum of
  four products from tables made for each picture (`products`), so nothing is multiplied there.
- The map: 64 x 64 tiles of 16 x 16 texels. An edge tile holds distances along one of 12 directions (`DIRS`), not colours; the type of the tile says what to add,
  `ramp` turns the sum into a colour. So curves are smooth. The 7 plain kinds need only 3 tiles: each holds two patterns at once, what is added says which one is seen (`KINDS` in `gen.py`). Each 16 rows of the map have 256 types of their own; the types 0 to 6 are the same in all. Edges that are nearly alike share a type (`gen.py` says how far that moves a kerb).
- An edge of the road and a shore must not meet in one tile (`gen.py` stops). A narrow place between two shores or two roads looks bad: a tile is one straight edge. Look at the
  picture after each change of a track; put clean ellipses (`lakes`), and ice (`fill`) where the sea would come in between two roads.
- Tracks (`tools/tracks.py`, at most 8, now 4: `and #TRACKS - 1` in the menu wants 2, 4 or 8). Each has its road width, colours, points of the way (even, at most `WAY_MAX` = 48).
  All start to the north. The world stays 64 x 64 tiles; a longer lap (up to 5500 texels) comes from more turns and a road of 4.8 instead of 6.1 tiles.
- Where the tracks are: packed in the file (`pack` in `gen.py`, about 3 KB each), `unpack.asm` puts them into bank 2 of the REU at the start, 8 KB each: map, types, a page of numbers
  (`info` in `gen.py`: way, boxes, places at the start, line, the text of the menu, palette), the record. `load.asm` (from the REU to the place of the sky, before `cold.asm`) brings the page at each start
  and the rest when `track` is not `loaded`; then the screen is off for some frames, also because the new palette goes through the Command Interface.
- Names and records (`book.asm`; the two races in `c64/` read and write the same file, `c64/src/people.asm`: after a change here build and test them too, `c64/spin/test_names.py`): the book is 512 bytes in the REU, the same as in the file `/Flash/tarnrace.sav` in the Ultimate: 6 names and a guest, for each the best lap on each track, the most points in the cup and how fast the rivals are.
  The best lap of a track is the best one of all in the book: `records` in `people.asm` writes it with the name of its owner behind the track (page `$19`) whenever the title comes; `record.asm` fetches it as `best`, `line.asm` writes a new one there and into the book.
  - `boot.asm` reads the file (open, LOAD_REU, close) and takes it only when "TRN1" stands at both ends. `B_WHO` = `$ff`: nobody was asked yet, then the title asks, but only when the Command Interface is there.
  - `flash.asm` saves it: three commands (open with `$0a`, SAVE_REU, close), one in each step, without waiting. `saving` says what comes next. The table does it in the time in which it does not take the stick, the title before anything else, also before RUN/STOP + RESTORE
    goes back to the cartridge (`leave`, in the title for that reason). Never in a race: the flash is erased in pieces of 4 KB, that takes time. Only when there is something new: it wears out.
    Measured in ue2emu: all three take about 130 lines of the screen; 60 times saved while the table was there: no line of it wrong, PAL and NTSC. The real machine is not tried yet.
  - The file has room for the two versions in `c64/` (`B_NEXT`), they do not use it yet. A new firmware can ask "Reformat Flash Disk?": the game warns about it.
  - The key N in the title: the list (`people.asm`). When another one drives, the rivals get his speed (`level`). The tables take the names from the REU (`NAMES`: 0 is YOU, 8 and 9 the two players), `names_out` writes them.
  - The copy of the book in the title is at `$3cc0`: types of the tiles are not needed there. The title begins at `SCENE` and may reach up to there, 700 bytes are left; so `record.asm` brings the tiles with the page of their colours back.
- Colours of a track are only other RGB values for the same 16 numbers, so the surface (`kind`) stays right; the hovercraft share them.
- Roads may cross (track 2): nobody can leave out so many points of the way that they would jump to the other road there.
- The way has `way_n` points, all as far from each other. Rivals steer to the next one (`nxt`); one may leave out `ahead_n` - 1, so the jump over the lagoon is a
  short cut. A lap counts at the line when all points were passed (`round` at least `lap`), for us as for the rivals. Before, being at half of the way was enough: one could turn round there and win with laps of 0.02 s (found by the consultant). Place = who has more points (`key_h`), then who is nearer to the next.
- Eight racers (`CRAFTS`): 0 = we, 1 to 7 = rivals; places `pos_x` + 6 * number, behind them the two shots (`ACTORS`). What each one has is in `tables`, behind the program (`low_end`), not in the zero page.
- `rivals.asm`: each rival has a speed (`speeds`, 170 to 174) and a place of its own in the field (`slots`, points in front of the first of us); for each point behind it 16 faster, for each point in front of it 8 slower, at most `_limit`.
  In the last lap the limits are small, so one can get away. So a slow driver has company and a good one can win.
  All seven are nearly the same (the user saw on the Ultimate that one with 174 always got away when the others had less); those that drive in front have the lowest speeds, those behind come in the last lap. Our own speed on the road is 168, but the user drives a lap of 23.56 s on track 1 with drifts
  and was 6 s in front when the rivals had 164 to 168 and came with 8 for each point. A robot with `TOP_ROAD` = 200 drives like that (23.76 s, 4.8 s in front); against the numbers of now it won 3 of 4 races on tracks 1 and 2, by 0.4 to 1.3 s; on tracks 3 and 4 it lost with both;
  the robot with 168 is 0.5 to 4 s behind the winner, once 10 s, and won one (7 races, ue2emu, PAL). The user on the Ultimate: won, lost by 2 s, lost by 0.78 s after leading, won by 0.40 s. So they stay. The sum of all that makes a rival faster can go beyond 255, so it ends at 250. Lanes: a circle around the point of the way, another one after each 8 points
  that were passed (`key_h`, so another one in each lap) and in each race (`speeds` + 1 turns with the speeds). When the lane at a point was always the same one, the numbers 3 to 5 were last in nearly all of 12 races whatever their speed.
  After each finished race (`record.asm`) speeds and places in the field move on by one rival, and all get 3 faster (2 s in a race) when we have won, 3 slower after 6th to 8th, at most 12, and after 2nd to 5th they go back to the numbers of the start. All together, so nobody gets away from the others (the user won track 4 in 1:54, 3 s in front, when 168 was the most; a robot needs 2:16).
  `speeds` 0 is our own behind the finish and tells how far they have moved. The title turns them a random number of times (`beat` = the time in the menu) before each race or cup.
  Rival 4 steers at us when we are near and on the road (`_wild`). Each finds everything equally often in a box (before, two of them always got a boost).
- `touching.asm`: pairs nearer than 12 texels push each other away and both lose a little; with a boost the other one loses its speed.
- `behind.asm`: the slipstream. Each step looks at one other racer (`timer` counts, it has nothing else to do in the race): 16 to 56 texels in front and less than 8 to the side for about a second gives a boost of 30 steps.
- The boost at the start: fire pressed in the last `START_IN` = 20 steps before GO (`held`), not all the time.
- `racers.asm`: everybody in front of the camera goes into a list (`far_l` ..., at most `IN_SIGHT`), then the farthest one is drawn first. `thing` draws what is no hovercraft.
- Driving (`race.asm`): 50 steps a second on PAL and NTSC. `yaw` = where it looks, `course` = where it moves, `look` = the camera; the grip is how fast `course`
  follows. Holding fire and steering drifts; `STAGE_1` to `STAGE_3` give a longer and longer boost.
- A drift ends when fire is let go, and also after `LOOSE_AFTER` = 6 steps with the stick in the middle, both with the boost: on a joystick one often lets go of the stick first, and before
  the hovercraft went on turning (more than with the stick), so the drift seemed to hang (found by the user on the Ultimate; with the cursor keys of X64U it was fine).
- `lda hop` was meant as `hop_in`, but 64tass took the constant `HOP` = `$0190`, scratch memory: so it hopped by itself after 5 s without steering, and in the air nobody sees that fire is let go. A name of a
  variable must differ from all constants, not only in upper and lower case. `tools/test_drift.py` finds both.
- Fire alone hops, after `HOP_WAIT` steps; with the stick to a side in that time it drifts at once and does not hop (the user found the hop before each drift confusing).
- Two players: all code works for number 0. `both` (`two.asm`) runs a routine for the first one, then `swap` lets 0 and 1 change places (`speed` ... `own_end` with `other`,
  the positions, `pairs`), it runs again and they change back; `flip` = 1 in between. `split` = 1 with two players: then 1 is no rival but the second player, 2 to 7 are the rivals.
  A new variable of a player belongs between `speed` and `own_end`, a new table of all racers that differs for players into `pairs`.
- `set_mode` (a: two players, y: 0 before the title, 1 a race) runs three small programs one after the other at the place of the sky, 280 bytes each: `record.asm`, `load.asm`, `cold.asm`.
  There is room for more code in `record.asm`.
- What differs between the modes is at `OVER`: `one.asm` or `second.asm`, the same names in the same order at the start (`one.c_...` is used for both), from the REU by `set_mode`.
  After them `set_mode` shows the sky again: do it right after line 251, that is at the start of a step.
- Split screen, lines: sky 51, ground 83, sky 139, ground 171, text 227; 56 lines of ground each; camera lower and farther behind (`EYE_2`, `HORIZON_2`). Both use the same two sprites
  for the left edge: `top` moves them to the second sky, `first` puts them back in each frame.
- Joystick in port 1: only fire 1 and the stick (up = use the item), the second and third button are read for port 2 only.
- Title (`title.asm`, the wish of the user: choose the track by its picture): `to_title` is called at the start and from `step`; it sets everything up for one player, `enter.asm` brings the title to
  the place of the tiles (`TILES`; up to 3.75 KB, now 2.1) and it comes back with a race: 1 when two play. Left or right changes `track`, up or down `menu`, fire starts.
  It has a loop of its own, 50 rounds a second, that begins after line 251: transfers of the REU and big rectangles only there. `loaded` = 0 tells `record.asm` to bring the tiles back and `load.asm` to load the
  track with its colours. What it changes (8 sprites for the logo and its shadow, their pointers: there is program too, "first" at `OVER`) it puts back.
- Small maps: 72 x 72 points, each the colour that most of 9 texels have, calculated at the start from the tracks (`_small` in `unpack.asm`, 0.4 s in ue2emu for unpacking and all four), so a new track needs nothing more.
  The cup is the fifth choice, behind track 4 (`cup` = 1): all four frames, and the dots go to the next track every 5 seconds.
  Fire that is still held from the table must not start a race: `fired` = 16 at the start of the title. It silences the SID first: `noises` is only called by the main loop, and the engine hummed on in the menu (found by the user on the Ultimate).
  The title has its own palette (`title.PALETTE`); `land` in `tracks.py` = which numbers a track has there. In the sky it has 38 columns, so the left edge needs no sprites. Picture B has the maps without the dots.
- Results: a rival at the line with 3 rounds (`arrivals.asm`) or one of us (`line.asm`) starts `arrive.asm`: `done` = its place (also what `place` shows then), its row of the table goes into the REU behind the
  rows of the sky (pages 0 to 7, from 200 on), with its time (`race_t`, a clock of its own that goes on). When all of us are there `step` calls `set_mode` with y = 2: the view of one player comes, but nothing starts
  again; then `result.asm` changes the program at OVER (also `hud`: it draws two black lines below the table instead, the wish of the user): the sky is no picture any more but column 200, characters in two colours, eight rows for eight racers. `words.asm` writes the rows below. With each one more that comes
  both run again. It takes the stick and fire only after 1.5 s, and only what is pressed newly: one still steers when it comes. The race goes on below: state 3 = `pilot` in `race.asm`, we drive like a rival. `record.asm` puts back what `result.asm` changed outside of OVER.
- The cup (`cup` = 1 to 4, which race; 0 = a race alone; `points`, cleared by the title): in the table fire goes to the points (`begin` = 3), then to the next track, after the fourth to the menu (`table.asm`). The page of points is made
  by four small programs one after the other: `cup.asm` gives places to those who still drive (as they are just now), adds `GETS` and sorts (`ORDER` in the scratch memory at `$0180`; with as many points the better one of this race
  is in front), `standings.asm` writes the rows into the REU, `result.asm` colours them, `cup_words.asm` writes below and at the end shows the cup for the first three: sprite 5, else a part of the left edge; `record.asm` puts it back. `done` has the places in the cup
  meanwhile, then again those in the race, because `record.asm` looks at them. What fire does (`fire_row` in the text of `words.asm`, in the REU) is written there by the title.
  Only fire counts in both tables of the cup: down is the brake, and one tap threw all points away (found by the consultant). The way out is RUN/STOP + RESTORE.
  Before races 2 to 4 one player reads who must be beaten: `whom_to_beat.asm` writes it over
  "HOLD FIRE AND STEER" in page 8 of the REU, the title puts that back. `cup_best` = the most points ever, seen in the title.
  The speeds go round in the cup too: with the same favourite all the time it won all races of the robot (40 points).
  Two whole cups of a robot with the equal rivals (ue2emu): 27, 26, 23, 23, 22 points for the first five on PAL (the robot 4th), 24, 23, 23, 22, 20 on NTSC (2nd), with 6 different winners in 8 races; before, 30 and 29 points for the first one. In 12 races
  alone, with the lanes for each lap: 5 winners, the first one 0.8 s in front of the second on average (0.04 to 1.6).
- The names of the rivals belong to their colours (`_names` in `arrive.asm`, `colours.asm`): with two players number 1 is the second player in the colours of BRINE, so number 2 is CINDER then.
- RUN/STOP + RESTORE (`keys.asm`): the NMI only sets `restore`, the next step looks at RUN/STOP and calls `to_title`.
- Items (`items.asm`): 1 shot, 2 mine, 3 shield, 4 boost; stick up, or the second or third button (POT X, POT Y), uses one. Shots are 8 and 9 in all tables of the
  rivals, so they steer like them; a hop over a shot or a mine saves us, and after a hit one has a shield for 2 s. The second shot is only for players. Boxes that a rival took are back after 40 steps, ours after 150. Boxes and mines are 13 "objects", whole units of 4 texels. A mine goes over by a jump.
- Beside the road (`tools/scenery.py`): 7 pictures for each track: arrows to both sides outside of sharp bends, flags at the line, three of its own (`THEMES`); at most `MOST` = 48 places, the rest at random beside the road.
  They follow the boxes in `obj_x`, `obj_y` and come with the track (`SCENE`, pages `$1a` to `$1c` of its 32). `things.asm` draws all pictures, columns of runs (length * 16 + colour); a cell is as many lines high as wide.
  Seen up to `c_far`: 400 texels, with two players 240. `bump.asm`: they are solid, one loses speed and is pushed away, a jump goes over them. The rivals do not feel them (they stay on the road).
- `guide.asm`: 45 steps away from the next point: "wrong way". 100 steps in the water: back onto the way. The same after 250 steps without a new point of the way (`late`): pushed over to another part of the road, a robot drove a whole lap for nothing.
- Left edge of the panorama: `$d016` moves the characters by 0 to 7 pixels, three sprites show what is missing there; their last 8 points are seen, the rest is behind
  the border. Their blocks lie between the characters (`STRIP_AT`), their pictures for all 160 columns are made at the start.
- Pictures of the hovercraft: 5 angles to the right, a column in the 32 bytes behind the lines of each page of the ground. `racers.asm` sorts all by distance and
  `draw.asm` draws all with one routine: any size, turned round for the left, other colours (`tint_l`, `tint_r`; `colours`). `rows` is at `$0100`, below the stack.
  Only the rows of a column that have something in them are looked at: first and last one are at 252 to 255 of its page.

## Lessons
- An interrupt that is over in less than a microsecond is set again by the VIC: wait before `sta $d019` (`sky_end`). The sky had the wrong colour now and then.
- `joy` stood outside of the block of a player: port 1 steered both, port 2 had only fire (found by the user on the Ultimate). The robots only drove badly; that was the sign.
- Reading variables of both players over REST: `flip` tells who is where; read all in one request, or the parts do not belong together.
- Whatever is drawn must end inside of its view: one line below is the first line of the pictures of the hovercraft (`tools/test_craft.py`). Sparks did it with two players.
- After a transfer with bank 1 put `REU+6` back to 0: the next transfer took the program from the wrong bank and the start crashed.
- What only a new picture sets (sprites) is wrong in its second frame if an interrupt changed it: set it in each frame.
- What is copied to small places (`$0200`, behind the variables) is needed by the interrupts too: copy it before `start_show`.
- `.text` uses the encoding of the game: the line with SYS needs `.enc "none"`.
- `.cerror` for the end of the memory must also ask for less than the start: behind `$ffff` the address begins again.
- Writing one half of an address of the REU also puts the other half back to what was written last (seen in ue2emu): write both.
- A picture that stands still: state 1 with the timer above 150 (`check.py`), set again before it runs out. State 3 does not stop any more.
- Writing variables of a player over REST: `pause`, and only when `flip` is 0, or the other one gets them (`last_lap` in `test_results.py`).
- `time` uses `wa` and `wb`: the place of the player was lost ("8TH PLACE" for the sixth).
- `sky_lost` is not only a flag: the main loop puts it into `$01`. With `$80` in it the game stood still after the first one at the finish.
- 64tass does not tell upper from lower case.
- An anonymous label (`-`, `+`) put between a branch and its label takes over that branch: name new ones. The items changed in each step, twice: with a `-` and later with a `+`.
- `ldy lap` before `bmi`: the branch looked at `lap`, not at the difference, and the rivals drove away. Load before calculating.
- The registers of the REU are shared with the interrupts (the left edge, two players): `event` left `REU+8` = 1 while its program ran, and an interrupt copied 320 bytes instead of 64: over the characters of the
  sky, for good. Now `sei` until it is 0 again; `play.letters` looks at the characters after each race.
- The picture that the test stopped (`pause`) is broken: wait 100 ms before a picture is taken.
- A machine that `pause` stopped looks like a crash: text everywhere, one colour, RUN/STOP + RESTORE does nothing, but REST still reads. A `pause` that is not answered within 5 s was sent again, and when the first one
  comes behind the `resume` the machine stands for ever (seen once in `test_cup.py`, at 0:05.00 of the race, and in 1 of 120 tries of the same moment; there one more `resume` let it go on). `again` in `emu.py` sends a second `resume` then. Before looking for a crash: does one more `resume` help?
- A width of 0 is 256 columns: things that are far away wrote over the zero page.

- The registers of the VIC for a mode come from the program loaded for it: `sky_fine` was 0 there, and the first frame of each race had a wrong sky.
- One player draws where two have the black gap between the views: `record.asm` clears it before each race of two.
- `leave.asm` (page 2): RUN/STOP + RESTORE in the race and in the title go back to the first screen of the common cartridge (`c64/src/cart.asm`), when it is there ("TA" at `$8009` after `$de00` = 0); otherwise to the title as before.
- `boot.asm` is dark (`$d011` = `$0b`) until the title is there; the message is seen only when `speed_test` fails or the REU is missing. Before, the program could be seen as garbage below the message.
- Two things in the same page of the REU: the end of the title had the pattern of the tiles. Look at the sizes after each change of `_parts` in `boot.asm`.

## Measured (ue2emu)
With eight racers and what stands beside the road (`speed.py`, track 1): one player 23.2 ms in the middle and 25.6 at most (NTSC), two players 25.9 and 29.5 on PAL, 29.5 and 34.6 on NTSC (track 4: 30.6 and 36): there
sometimes 20 pictures a second. With the table after the race 0 late lines in 8 s. Two players have double lines from line 32 on, not 40, for the time: as sharp for the distance as with one player.
A robot with drifts and items comes 2nd or 3rd on track 1, 3rd or 4th on 2, 4th to 7th on 3; without drifts 4th to 6th on 4; it always has a rival within 200 texels. The last one comes 7 to 12 s after the first one.
Before (four racers):
A picture with rivals and items, 60 s without reading memory in between: one player 21 ms on PAL (of 40) and on NTSC (of 33), two players 24.5 ms on PAL and 28 ms on NTSC
(95 % below 31, with a robot that reads memory); 25 and 30 pictures a second, 0 late lines. Before the work on the speed: 26, 29 to 31, 35 to 37 and 37 ms, so two players had
only 20 pictures a second on NTSC. The interrupts of the picture take about 5.4 ms of each frame.
Without interrupts (simulator): one player 14.9 ms (of it the ground 85 %), before 19.5; slowest of 200 random pictures 17.6 ms, two players 11.5 ms for one view.
50 pictures a second would need about 14 ms with everything: not without less detail (estimate).
Robot with 4 drifts: best lap 26.2 s and 2nd; it never uses an item.
Not tried: VICE, items on the real machine (the rivals run there, says the user).
Real Ultimate 64-II (firmware 3.16, core 1.51, PAL, 28 December 2026, the first version without rivals): 22.8 ms, 25 pictures a second, 0 late lines (one reading during the countdown); the user
saw it and says that all looks right, so `SHIFT` = -47 is confirmed. NTSC not tried there. The emulator X64U 0.2.1 on the PC of the user shows the ground 9 points too far to the right with it, there -118 is right (says the user); not built, the user does not want it.
The fast drawing, two players and the black lines (commit fe3d699) ran there on the same day: the user says that all looks right; the time of a picture was not read.
Four tracks (PAL, a robot with drifts, one player): best laps 26.3, 29.0, 39.6 and 45.4 s, the race 1:22, 1:35, 2:00 and 2:21; the robot came 2nd or 3rd. A picture takes the same time on all four:
21 ms, two players 25 on PAL and 28 on NTSC, 0 to 2 late lines in 45 s with five readings in between. Loading a track, its palette and tracks 2 to 4 are not tried on the real machine.
- Tests read a pair of players in the middle of `swap` now and then: then `test_two` prints laps going back. That is the reading, not the game.
