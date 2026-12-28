# TARN RACE: a hovercraft race for the Ultimate 64 (prototype)

Racing game in the style of the kart games with a flat, turning track, played with a joystick in port 2. Our own content only: the moon Tarn and the hovercraft
come from MELTWATER (`/srv/c64/mercenary-remake`); nothing from Nintendo (names, characters, tracks, music). The aim: it must be fun.

## Commands
- `python3 build.py`: `build/race.prg` for the real Ultimate, `build/race_emu.prg` for ue2emu (`SHIFT` differs).
- `python3 tools/check.py [--ntsc]` ground against an exact model; run it after each change of `ground.asm` or of the tiles. 2 to 9 of 768 points differ: rounding.
- `python3 tools/test_race.py [--ntsc] [--drift] [--pictures folder]` a robot drives the whole race (4 minutes). Its reading over REST stops the CPU, so late
  lines and long pictures there mean nothing. `tools/test_sky.py` the colours of the sky.
- `python3 tools/look.py folder "wait 7000; joy 2 fire 100; wait 5000; shot a; say"` pictures and speed.
- `python3 tools/gen.py --look` pictures of the map, panorama and hovercraft in `build/look_*.png`.

## How it works
- Memory map: at the top of `src/main.asm`. It is nearly full: about 10 to 30 bytes are free in each of the parts. No REU is needed yet.
- Screen 320 x 200: 64 lines of sky are characters in multicolour, moved by `$d016`; 112 lines of ground, each pixel its own colour through `$d021`
  (`show.asm`, from MELTWATER); 3 rows of text. So the sky costs no memory for pictures and nearly no time.
- `ground.asm`: 160 points in a line; from line 48 on two lines are the same.
- The map: 64 x 64 tiles of 16 x 16 texels. An edge tile holds distances along one of 15 directions, not colours; the type of the tile says what to add,
  `ramp` turns the sum into a colour. So curves are smooth. Each 16 rows of the map have 256 types of their own; the types 0 to 6 are the same in all.
- An edge of the road and a shore must not meet in one tile (`gen.py` stops). Track: `WAY`, `PADS`, `RAMPS`, `LAGOONS` in `gen.py`.
- `FREE`: points of the way that one may leave out, so the jump over the lagoon is a short cut. All others must be passed for a lap.
- Driving (`race.asm`): 50 steps a second on PAL and NTSC. `yaw` = where it looks, `course` = where it moves, `look` = the camera; the grip is how fast `course`
  follows. Holding fire and steering drifts; `STAGE_1` to `STAGE_3` give a longer and longer boost.
- Pictures of the hovercraft: 5 angles, a column in the 32 bytes behind the lines of each page of the ground.

## Lessons
- An interrupt that is over in less than a microsecond is set again by the VIC: wait before `sta $d019` (`sky_end`). The sky had the wrong colour now and then.
- What is copied to small places (`$0200`, behind the variables) is needed by the interrupts too: copy it before `start_show`.
- `.text` uses the encoding of the game: the line with SYS needs `.enc "none"`.
- `.cerror` for the end of the memory must also ask for less than the start: behind `$ffff` the address begins again.
- 64tass does not tell upper from lower case.

## Measured (ue2emu)
A picture takes 23 ms on PAL and NTSC, there are 40 and 33 ms; 25 and 30 pictures a second, 0 late lines in 13 s of driving. Robot: 26.0 s for the best lap with
4 drifts, 27.6 s for its first lap without. Not tried: VICE.
Real Ultimate 64-II (firmware 3.16, core 1.51, PAL, 28 December 2026): 22.8 ms, 25 pictures a second, 0 late lines (one reading during the countdown); the user
saw it and says that all looks right, so `SHIFT` = -47 is confirmed. NTSC not tried there.
