# TARN RACE: a hovercraft race for the Ultimate 64 (prototype)

Racing game in the style of the kart games with a flat, turning track, for one player (joystick in port 2) or two on a split screen (the second one in port 1). Our own content only: the moon Tarn and the hovercraft
come from MELTWATER (`/srv/c64/mercenary-remake`); nothing from Nintendo (names, characters, tracks, music). The aim: it must be fun.

## Commands
- `python3 build.py`: `build/race.prg` for the real Ultimate, `build/race_emu.prg` for ue2emu (`SHIFT` differs).
- `python3 tools/check.py [--ntsc]` ground against an exact model; run it after each change of `ground.asm` or of the tiles. 1 to 10 of 768 points differ: rounding.
- `python3 tools/test_race.py [--ntsc] [--drift] [--pictures folder]` a robot drives the whole race (4 minutes). Its reading over REST stops the CPU, so late
  lines and long pictures there mean nothing. `tools/test_sky.py` the colours of the sky.
- `python3 tools/test_two.py [--ntsc] [--pictures folder]` two robots drive a whole race on the split screen, then back to the menu.
- `python3 tools/test_joy.py` with two players each joystick steers only its own hovercraft.
- `python3 tools/test_menu.py [--ntsc] folder` the menu and RUN/STOP + RESTORE; `tools/test_craft.py` does the drawing write over the pictures of the hovercraft (4 minutes)?
- `python3 tools/test_push.py` puts a rival onto us: they must push each other away.
- `python3 tools/test_rivals.py [--ntsc]` how the rivals drive: laps, distance from the middle of the road (3 minutes).
- `python3 tools/test_items.py [--ntsc] folder` each item, mines, shield, water, wrong way, with pictures.
- `gcc -O2 -o build/sim tools/sim.c`, then after a build `python3 tools/profile.py make` (100 s: copies of the memory) and `python3 tools/profile.py [1a]`: where the
  time of a picture goes, cycles of each routine in a simulator. `python3 tools/fuzz.py 200` draws pictures with everybody at random places: does each one end,
  is anything written outside of its view, how long takes the slowest. Seconds; run it after each change of the drawing.
- `python3 tools/look.py folder "wait 7000; joy 2 fire 100; wait 5000; shot a; say"` pictures and speed.
- `python3 tools/gen.py --look` pictures of the map, panorama and hovercraft in `build/look_*.png`.

## How it works
- Memory map: at the top of `src/main.asm`. It is nearly full: about 10 to 30 bytes are free in each of the parts. An REU is needed: bank 0 the panorama (pages 0 to 6, one for each
  row), messages (8), rows of text (9), the two modes (`$0a`, `$0c`; steps of the lines `$0e`, `$0f`), `cold.asm` (`$10`); bank 1 the left edge. The start waits until there is one.
- The last two lines (`DARK`) of each view are black, a gap before the text and between the two views (the wish of the user): `c_lines` = 110 or 54 are drawn, `c_shown` = 112 or 56 shown.
  `dark_line` clears them in both pictures, once at the end of the start and for two players in `cold.asm`; not earlier: the pictures lie over the program of the start.
- Small routines (`stage.asm`, `time.asm`, `small.asm` ...) stand where there is room; `.cerror` in `main.asm` tells which part is full.
- Screen 320 x 200: 64 lines of sky are characters in multicolour, moved by `$d016`; 112 lines of ground (110 with something in them), each pixel its own colour through `$d021`
  (`show.asm`, from MELTWATER); 3 rows of text. So the sky costs no memory for pictures and nearly no time.
- `ground.asm`: 160 points in a line; from line 48 on two lines are the same. `body` draws 8 points; the steps, the line and the pages are written into its code.
  It has two forms, `once` and `twice` (one or two lines), copied by `make_body`. x and `vl` (place in the tile) always count down, so a new tile is a carry that is clear
  (`cross_u`, `cross_v`); `where` turns them round for the other directions, `signs` writes adc or sbc for a new quarter. The step of each line is a sum of
  four products from tables made for each picture (`products`), so nothing is multiplied there.
- The map: 64 x 64 tiles of 16 x 16 texels. An edge tile holds distances along one of 12 directions (`DIRS`), not colours; the type of the tile says what to add,
  `ramp` turns the sum into a colour. So curves are smooth. Each 16 rows of the map have 256 types of their own; the types 0 to 6 are the same in all.
- An edge of the road and a shore must not meet in one tile (`gen.py` stops). Track: `WAY`, `PADS`, `RAMPS`, `LAGOONS` in `gen.py`.
- The way has `WAY_N` points, all as far from each other. Rivals steer to the next one (`nxt`); one may leave out `AHEAD_N`, so the jump over the lagoon is a
  short cut. Our lap counts at the line, when we were at half of the way. Place = who has more points (`key_h`), then who is nearer to the next.
- Numbers of the four: 0 = we, 1 to 3 = rivals; places `pos_x` + 0, 6, 12, 18. `rivals.asm`: 1 is fast on the straights, 2 and 3 slower, 3 steers at us when we are
  near and on the road. Slower from 3 points in front of us on, much slower from 6, faster from 2 behind. `touching.asm`: pairs nearer than 12 texels push each other
  away; with a boost the other one loses its speed.
- Driving (`race.asm`): 50 steps a second on PAL and NTSC. `yaw` = where it looks, `course` = where it moves, `look` = the camera; the grip is how fast `course`
  follows. Holding fire and steering drifts; `STAGE_1` to `STAGE_3` give a longer and longer boost.
- Fire alone hops, after `HOP_WAIT` steps; with the stick to a side in that time it drifts at once and does not hop (the user found the hop before each drift confusing).
- Two players: all code works for number 0. `both` (`two.asm`) runs a routine for the first one, then `swap` lets 0 and 1 change places (`speed` ... `own_end` with `other`,
  the positions, `pairs`), it runs again and they change back; `flip` = 1 in between. `split` = 1 with two players: then 1 is no rival but the second player, 2 and 3 are the rivals.
  A new variable of a player belongs between `speed` and `own_end`, a new table of all four that differs for players into `pairs`.
- What differs between the modes is at `OVER`: `one.asm` or `second.asm`, the same names in the same order at the start (`one.c_...` is used for both), from the REU by `set_mode`.
  `set_mode` runs `cold.asm` at the place of the sky and shows the sky again after it: do it right after line 251, that is at the start of a step.
- Split screen, lines: sky 51, ground 83, sky 139, ground 171, text 227; 56 lines of ground each; camera lower and farther behind (`EYE_2`, `HORIZON_2`). Both use the same two sprites
  for the left edge: `top` moves them to the second sky, `first` puts them back in each frame.
- Joystick in port 1: only fire 1 and the stick (up = use the item), the second and third button are read for port 2 only.
- Menu: up or down changes `menu`, fire starts. RUN/STOP + RESTORE (`keys.asm`): the NMI only sets `restore`, the next step looks at RUN/STOP and calls `to_title`.
- Items (`items.asm`): 1 shot, 2 mine, 3 shield, 4 boost; stick up, or the second or third button (POT X, POT Y), uses one. Shots are 4 and 5 in all tables of the
  rivals, so they steer like them. Boxes (`BOXES` in `gen.py`) and mines are 13 "objects", whole units of 4 texels. A mine goes over by a jump. `things.asm` draws them.
- `guide.asm`: 45 steps away from the next point: "wrong way". 100 steps in the water: back onto the way.
- Left edge of the panorama: `$d016` moves the characters by 0 to 7 pixels, three sprites show what is missing there; their last 8 points are seen, the rest is behind
  the border. Their blocks lie between the characters (`STRIP_AT`), their pictures for all 160 columns are made at the start.
- Pictures of the hovercraft: 5 angles to the right, a column in the 32 bytes behind the lines of each page of the ground. `racers.asm` sorts the four by distance and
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
- Tests that write state 3 see the number of our place, GO (when the time is 0) and boxes in the picture: `check.py` moves them away.
- 64tass does not tell upper from lower case.

## Measured (ue2emu)
A picture with rivals and items, 60 s without reading memory in between: one player 21 ms on PAL (of 40) and on NTSC (of 33), two players 24.5 ms on PAL and 28 ms on NTSC
(95 % below 31, with a robot that reads memory); 25 and 30 pictures a second, 0 late lines. Before the work on the speed: 26, 29 to 31, 35 to 37 and 37 ms, so two players had
only 20 pictures a second on NTSC. The interrupts of the picture take about 5.4 ms of each frame.
Without interrupts (simulator): one player 14.9 ms (of it the ground 85 %), before 19.5; slowest of 200 random pictures 17.6 ms, two players 11.5 ms for one view.
50 pictures a second would need about 14 ms with everything: not without less detail (estimate).
Robot with 4 drifts: best lap 26.2 s and 2nd; it never uses an item.
Not tried: VICE, items on the real machine (the rivals run there, says the user).
Real Ultimate 64-II (firmware 3.16, core 1.51, PAL, 28 December 2026, the first version without rivals): 22.8 ms, 25 pictures a second, 0 late lines (one reading during the countdown); the user
saw it and says that all looks right, so `SHIFT` = -47 is confirmed. NTSC not tried there.
