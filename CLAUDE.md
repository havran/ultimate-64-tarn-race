# TARN RACE: a hovercraft race for the Ultimate 64 (prototype)

Racing game in the style of the kart games with a flat, turning track, played with a joystick in port 2. Our own content only: the moon Tarn and the hovercraft
come from MELTWATER (`/srv/c64/mercenary-remake`); nothing from Nintendo (names, characters, tracks, music). The aim: it must be fun.

## Commands
- `python3 build.py`: `build/race.prg` for the real Ultimate, `build/race_emu.prg` for ue2emu (`SHIFT` differs).
- `python3 tools/check.py [--ntsc]` ground against an exact model; run it after each change of `ground.asm` or of the tiles. 1 to 10 of 768 points differ: rounding.
- `python3 tools/test_race.py [--ntsc] [--drift] [--pictures folder]` a robot drives the whole race (4 minutes). Its reading over REST stops the CPU, so late
  lines and long pictures there mean nothing. `tools/test_sky.py` the colours of the sky.
- `python3 tools/test_push.py` puts a rival onto us: they must push each other away.
- `python3 tools/test_rivals.py [--ntsc]` how the rivals drive: laps, distance from the middle of the road (3 minutes).
- `python3 tools/look.py folder "wait 7000; joy 2 fire 100; wait 5000; shot a; say"` pictures and speed.
- `python3 tools/gen.py --look` pictures of the map, panorama and hovercraft in `build/look_*.png`.

## How it works
- Memory map: at the top of `src/main.asm`. It is nearly full: about 10 to 30 bytes are free in each of the parts. No REU is needed yet.
- Screen 320 x 200: 64 lines of sky are characters in multicolour, moved by `$d016`; 112 lines of ground, each pixel its own colour through `$d021`
  (`show.asm`, from MELTWATER); 3 rows of text. So the sky costs no memory for pictures and nearly no time.
- `ground.asm`: 160 points in a line; from line 48 on two lines are the same. Before, each line is written twice too and the next one covers the second: one
  routine is enough.
- The map: 64 x 64 tiles of 16 x 16 texels. An edge tile holds distances along one of 15 directions, not colours; the type of the tile says what to add,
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
- Pictures of the hovercraft: 5 angles to the right, a column in the 32 bytes behind the lines of each page of the ground. `racers.asm` sorts the four by distance and
  `draw.asm` draws all with one routine: any size, turned round for the left, other colours (`tint_l`, `tint_r`; `colours`). `rows` is at `$0100`, below the stack.

## Lessons
- An interrupt that is over in less than a microsecond is set again by the VIC: wait before `sta $d019` (`sky_end`). The sky had the wrong colour now and then.
- What is copied to small places (`$0200`, behind the variables) is needed by the interrupts too: copy it before `start_show`.
- `.text` uses the encoding of the game: the line with SYS needs `.enc "none"`.
- `.cerror` for the end of the memory must also ask for less than the start: behind `$ffff` the address begins again.
- 64tass does not tell upper from lower case.

## Measured (ue2emu)
With the rivals a picture takes 24.8 ms on PAL and NTSC, 25.5 at the start; there are 40 and 33 ms. 25 and 30 pictures a second; late lines in 24 s: PAL 0, NTSC 1.
Robot with 4 drifts: best lap 26.0 s, 2nd place, about one point behind the first; without drifts 30.6 s and 4th. Rivals keep within 65 texels of the middle (the road: 49).
Not tried: VICE, the rivals on the real machine.
Real Ultimate 64-II (firmware 3.16, core 1.51, PAL, 28 December 2026, still without rivals): 22.8 ms, 25 pictures a second, 0 late lines (one reading during the countdown); the user
saw it and says that all looks right, so `SHIFT` = -47 is confirmed. NTSC not tried there.
