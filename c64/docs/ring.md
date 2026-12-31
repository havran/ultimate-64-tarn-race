# `ring/`: the race in 3D on a plain C64

As near as possible to the race for 64 MHz (`../..`), without turbo and REU, from a cartridge. No split screen (the user agreed: "if not, we can leave it out"). Work on it began on 30 December 2026.

## Speed
VICE, a robot drives a whole race (`ring/film.py`), pictures a second on the tracks 1 to 4: PAL 25.1, 25.0, 25.0, 24.8 (the most that 2 frames allow is 25.06), NTSC 29.7, 29.4, 29.0, 28.2 (31 December 2026, with up to eight rivals and things at once). On PAL 0 to 56 pictures of a race stand for 3 frames, all others for 2.
- Two frames are 39,312 cycles, about 31,000 of them are left after bad lines, sprites and interrupts. `ring/speed.py` (simulator, the average of twelve races, net cycles): two steps 5050, rivals 500, camera 850, things and mountains 5870,
  texts 320, sound 140, ground 13,100, together 25,860; with the smooth rivals and more of them 26,950, after the work of the consultant on the far bends 26,240 (31 December 2026, 32 races). **Compare averages only**: one race is too different from the next one.
- `tools/profile.py --ring 3000 --track N`, then `ring/heat.py LABEL` shows the cycles of each line. `ring/times.py` measures the parts in VICE, `ring/play.py` how long each picture stands.
- What saves most: a thing that was not in the picture, or for which no sprite was left, is asked only in each 4th picture (`r_on`, `last_pic`); rivals that one does not see steer half as often and do not push each other;
  the ground under us, boxes and mines only in one of two steps; mountains by a program without loops in the cartridge (`pan.py`).
- The drawing runs behind the beam: it may begin when the beam has passed line `BEGIN`, and must be ready before it comes to the last row in the next frame. How late it may begin follows from how long the last one took (`begin_by` in `race_on.asm`).
  Never less than `EARLIEST`: with an empty window the race waited for ever. `ring/stand.py` looks for that.

## The ground
`ring/rings/`: `rings.py` makes everything for all four tracks, `rings.c` is its model, `test_rings.py` compares the 6502 code with it (80,000 views without a wrong character, simulator). 180 directions around the camera, 2 degrees each, a column of the
screen is 8 points = 2 degrees. Each row of characters is a ring at one distance and has its own program in the cartridge: it looks into the map (what is there, or an edge, its direction and distance) and puts one of 251 characters there.
So a turn of 2 degrees is a shift by a column, the fine part is `$d016`. Pads, ramps and the line are drawn over it with characters of their own and the colour RAM (`ringmark.asm`).
- Each row has its own number of distances (79 to 164) and of directions (11 to 25) for the edges in its characters; the pointers to them lie in the bank of the row. The edges in the map are fitted to the places from which they are really seen, and only those that put enough
  right are kept (`worth`). The places are 60,000 random views of a drive (`look_around`), and the characters of rows 0 to 3 are made from what is really seen where a row says "this direction, this level" (`find_truth`): far away a cell shows more than one edge. Both are
  ideas of the consultant, and cost no cycle. 3.5 % of the points of the ground are wrong against the exact picture (model, four tracks), before 3.6; in row 0, the farthest one, 13 to 17 %, before 16 to 20. `rings` needs about 26 s for that.
- What would help more far away: row 0 as two half rows with characters of their own (8 to 10 % wrong, model). The consultant drew it with 6502 code, but it needs about 1000 cycles more in a picture, 2 KB of RAM, and a change of the characters exactly between two lines while eight sprites may take the CPU. Not done.
- The rows 0 + 1 and 2 + 3, far away, are drawn in turn, each pair in every second picture; in between they are moved by the turn (`ring/rings/test_drive.py`: never older than one picture). This and a faster start of a row saved 2000 cycles.
- When a picture is late (`are_we_late` in `race_on.asm`, `rings.hurry`): at most two steps are made, the others wait in `owed`, else each picture of three frames has three steps to make and takes three frames again; the panel is left out once, and when it is
  the turn of rows 0 and 1 (the dearest ones: 3500 cycles, rows 2 and 3 2100, simulator) no far row is drawn, only moved; rows 0 and 1 are at most three pictures old, that is about one line on the screen at full speed. When a picture comes much too early, all rows are drawn.
  Before, rows 4 to 6 waited, in a crowd in each second picture: 24 lines in the middle of the picture were 2 to 4 lines behind and right again, and the user saw a flicker there. VICE, 40 s of a crowded race on track 4: on PAL 28 of 986 pictures stood for three frames, before 40 of 980; on NTSC the beam caught
  up with the last rows in 6 of 1097 pictures, before in 16 of 1108. How much a row changes from picture to picture varied by 61 points in rows 4 to 6, now by 48, as in the rows below them (52).
- Pads, ramps and the line: `find` asks only the box around what we see, `paint` (`ringpaint.asm`) draws, the line is one piece while we look at it nearly straight.
- Two frames for each picture have two values for `$d016` and for the places of the sprites, so a turn looks like 50 pictures a second. Both have the same characters, so between them only 0 to 7 points are possible, and not over the edge of a character.
  `camera` (`view.asm`) turns with an even speed, taken from (course - look), adds a quarter of what is missing (2 points at most) and splits it into two steps (`split`). The place of the camera follows from the direction that the picture really has (`looked`).
  Change of the step from frame to frame while it turns: PAL 3.1 points before, 1.8 now, NTSC 4.5 and 1.6 (VICE, 1000 pictures on each track; 1 point = a quarter of a degree). The picture is 0.6 degrees behind on average (model).
- The kerbs: one colour in the characters, `$d022` changes it between red and white in some lines, at most 6 interrupts in a frame (`EVENTS`), never in a line in which the VIC fetches characters: there the change came in the middle of the next line.
- `below` (`view.asm`) reads the same map: 0 road, 1 kerb, 2 snow, 3 water, 4 pad, 5 ramp, 6 ramp on the snow; from 128 on an edge.

## The things
Sprites 0 to 3 are our hovercraft, 4 to 7 the four nearest things, 7 above the ground is the big number. The images of all sizes are made from the pictures of the other race (`images.py`), 95 of them are in the memory at once (`image_block`), the others come from the cartridge.
When there are more than four, things beside the road are left out first; rivals, boxes and mines are more important (`make_sprites`). If more than four are left, sprites 0 to 3 are used twice in a frame: at line 251 (`at_frame`) they get up to four things far away,
in line 180 to 186 (`at_things`, `SWITCH` in `rings.py`) our hovercraft again. So a far thing must end above line 180 (`FAR_LINE`), and our hovercraft must not be higher than `SWITCH_LIFT`; in a jump only four things are seen. Up to four near ones keep 4 to 7.
- Before, a rival that should be seen was missing in 28 to 37 % of the cases in a race in the crowd, up to 200 pictures long; now in 0.4 to 5 %, at most 23 pictures (VICE, PAL, a robot, tracks 3 and 4, 900 pictures each).
- It costs time: a thing takes about 1100 cycles. So in every second picture the far ones are not calculated but go on as in the last picture (`coast.asm`, 300 cycles each; twice in a row when we are late; their speed is `v_q`, `v_y`). They also steer and push each
  other as seldom as those that nobody sees (`near_on`). In these crowds PAL has 24.7 to 25.0 pictures a second (24.9 to 25.0 without all that), NTSC 26.5 to 29.6 (27.8 to 29.5).
- Sprites 0 to 3 are in front of the others, so a far thing covers a near one where they touch: in 0 to 10 % of the pictures of a race, mostly with a quarter of itself or less.
- Boxes farther than 250 texels are not shown (`BOX_FROM`): three points that took the sprites of three rivals.
- When a picture stands for a third frame, `at_frame` must load the same set again (`now_set`): `at_text` had put sprites 4 to 6 to the side, and the things flashed at a wrong place.

Rivals jumped at first (measured in VICE, PAL, a robot in a crowd, 31 December 2026: their speed on the screen changed by 7.2 points from picture to picture, now by about 2; the place in the second frame was wrong by 3.4 points, now 0.4). What helped:
- Two that touch go apart a little in each picture (`pushed` in `things.asm`; `in_push` = 0: nobody), not 3 texels at once in every fourth step: that was up to 40 points on the screen.
- The second frame of a picture shows where a thing is, the first one the middle between that and the last picture (`one_sprite`). Before, the second one added half of the last movement, and went too far when that changed.
- The size and the view of a rival change only when they are 3 beyond the limit (`old_c`, `old_v`; for the view a table, `view_from`), or they flicker at it.
The lower half of our hovercraft has images with sparks (drift, two colours for the two steps of the boost) and flames (boost), made in `images.effects` and kept in a bank of their own; image numbers from `EFFECTS` on (`image_theme`).
0 is an image too: `own_was` begins with 255, or our hovercraft is rubbish until it turns.

## Lines
99 (`SEVEN_LINE`) sprite 7 is no longer the number but a thing (one that would begin above this line is hidden), 101 the lower colour of the sky (`at_sky` waits for the start of the line: in the middle of it one saw the step, and the later VICs show a grey dot), 108 colours and characters of the ground, 115 to 226 the ground, 180 to 186 `at_things`, 225 `at_text`, 228 the texts, 251 the next frame. Between ground and texts is one line without characters: eight sprites can take the CPU at the end of
line 226, and without this line the first row of the texts was broken. Bit 3 of `$d011` must stay set there, or the border closes over the last row.
The last row of the sky is character 255, sea, in both sets of characters.

## Behind the finish
`ring/behind.py TRACK LEVEL` looks at each frame there: the rows must stand still. They shook by 2 points because the number for `$d016` was in `arrive.asm`, under the BASIC ROM: an interrupt that comes while `$01` = `$37` reads the ROM. **What an interrupt reads must lie below `$8000` or from `$c000` to `$cfff`.**
`arrive.asm`: who came when, a row for each, in the place of the sky, while the race goes on below, as in the race for 64 MHz. `arrivals` runs in each step; rivals are asked only in every 4th one, so a row waits 4 steps, or two of them could stand in the
wrong order. 2.5 s after the last one, or with fire, the full table comes (`src/table.asm`). `at_late` in `irq.asm` is the interrupt between the rows and the ground: eight sprites can take the CPU there, so two lines are black by a forbidden mode
and the ground begins right in each frame (measured in VICE, 696 frames each on PAL and NTSC).
In the cup `whom.asm` says before the races 2 to 4 how many points we are behind or ahead of whom, and at its end the first three see the cup (`trophy` in `src/table.asm`).

## Memory and cartridge
The map of memory is at the top of `ring/main.asm`. `$d800` to `$dfff` (RAM) is free, and 128 bytes each at `$2e80`, `$2f80` ... `$3680`. 37 banks: 0 the loader, 1 to 22 the ground, 23 the mountains, 24 to 26 images, 27 sparks and flames, then packed parts. Drawing and loading need `$01` = `$37`; there interrupts go through the KERNAL (`$0314`),
otherwise `$01` = `$35`. Code that switches must lie below `$8000`.
In the whole cartridge it is the third of four races: 60 of 64 banks. 512 KB with Magic Desk need a new firmware of the Ultimate (3.11, read in its source). Version 1.4.0 of the cartridge runs on the real Ultimate 64 of the user, also this race (31 December 2026).

## Shared code
`src/race.asm`, `rivals.asm`, `items.asm`, `table.asm`, `sound.asm`, `people.asm` with `.if RING`. After a change there `build/race.prg` and `build/spin/program.bin` must be the same as before, if the change was only for this race (`md5sum`).

## Tests
`spin/test_results.py --ring [--ntsc]` table, rows in the sky, records, cup (ue2emu); `spin/test_laps.py --ring` whole races; `ring/rings/test_rings.py`, then `test_drive.py`: the ground against its model; `ring/stand.py [--ntsc] [TRACK]`; `ring/walk.py` title and start; `tools/test_cart.py` in the whole cartridge; `spin/look.py --ring` pictures. No real C64 and no Ultimate yet.
