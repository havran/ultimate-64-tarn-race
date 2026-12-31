# `ring/`: the race in 3D on a plain C64

As near as possible to the race for 64 MHz (`../..`), without turbo and REU, from a cartridge. No split screen (the user agreed: "if not, we can leave it out"). Work on it began on 30 December 2026.

## Speed
VICE, PAL, a robot drives a whole race (`ring/film.py`): 24.7 pictures a second on track 1, 24.8 on track 2, 24.0 on track 3, 23.9 on track 4; nearly all pictures stand for 2 frames, the others for 3. NTSC, 20 s of track 4: 21.9.
- Two frames are 39,312 cycles, about 31,000 of them are left after bad lines, sprites and interrupts. `ring/speed.py` (simulator, the average of twelve races, net cycles): two steps 4970, rivals 500, camera 850, things 4800, mountains 840,
  texts 320, sound 140, ground 15,200, together 27,600. **Compare averages only**: one race is too different from the next one.
- `tools/profile.py --ring 3000 --track N`, then `ring/heat.py LABEL` shows the cycles of each line. `ring/times.py` measures the parts in VICE, `ring/play.py` how long each picture stands.
- What saves most: a thing that was not in the picture, or for which no sprite was left, is asked only in each 4th picture (`r_on`, `last_pic`); rivals that one does not see steer half as often and do not push each other;
  the ground under us, boxes and mines only in one of two steps; mountains by a program without loops in the cartridge (`pan.py`).
- The drawing runs behind the beam: it may begin when the beam has passed line `BEGIN`, and must be ready before it comes to the last row in the next frame. How late it may begin follows from how long the last one took (`begin_by` in `race_on.asm`).
  Never less than `EARLIEST`: with an empty window the race waited for ever. `ring/stand.py` looks for that.

## The ground
`ring/rings/`: `rings.py` makes everything for all four tracks, `rings.c` is its model, `test_rings.py` compares the 6502 code with it (80,000 views without a wrong character, simulator). 180 directions around the camera, 2 degrees each, a column of the
screen is 8 points = 2 degrees. Each row of characters is a ring at one distance and has its own program in the cartridge: it looks into the map (what is there, or an edge, its direction and distance) and puts one of 251 characters there.
So a turn of 2 degrees is a shift by a column, the fine part is `$d016`. Pads, ramps and the line are drawn over it with characters of their own and the colour RAM (`ringmark.asm`).
- Two frames for each picture have two values for `$d016` and for the places of the sprites, so a turn looks like 50 pictures a second.
- The kerbs: one colour in the characters, `$d022` changes it between red and white in some lines, at most 6 interrupts in a frame (`EVENTS`).
- `below` (`view.asm`) reads the same map: 0 road, 1 kerb, 2 snow, 3 water, 4 pad, 5 ramp, 6 ramp on the snow; from 128 on an edge.

## The things
Sprites 0 to 3 are our hovercraft, 4 to 7 the four nearest things, 7 above the ground is the big number. The images of all sizes are made from the pictures of the other race (`images.py`), 95 of them are in the memory at once (`image_block`), the others come from the cartridge.
0 is an image too: `own_was` begins with 255, or our hovercraft is rubbish until it turns.

## Lines
94 the lower half of the sky, 108 colours and characters of the ground, 115 to 226 the ground, 225 `at_text`, 228 the texts, 251 the next frame. Between ground and texts is one line without characters: eight sprites can take the CPU at the end of
line 226, and without this line the first row of the texts was broken. Bit 3 of `$d011` must stay set there, or the border closes over the last row.
The last row of the sky is character 255, sea, in both sets of characters.

## Memory and cartridge
The map of memory is at the top of `ring/main.asm`. `$d800` to `$dfff` (RAM) is free. 36 banks: 0 the loader, 1 to 22 the ground, 23 the mountains, 24 to 26 images, then packed parts. Drawing and loading need `$01` = `$37`; there interrupts go through the KERNAL (`$0314`),
otherwise `$01` = `$35`. Code that switches must lie below `$8000`.
In the whole cartridge it is the third of four races: 59 of 64 banks. 512 KB with Magic Desk need a new firmware of the Ultimate (3.11, read in its source, not tried).

## Shared code
`src/race.asm`, `rivals.asm`, `items.asm`, `table.asm`, `sound.asm`, `people.asm` with `.if RING`. After a change there `build/race.prg` and `build/spin/program.bin` must be the same as before, if the change was only for this race (`md5sum`).

## Tests
`spin/test_results.py --ring [--ntsc]` table, records, cup (ue2emu); `ring/stand.py [--ntsc] [TRACK]`; `ring/walk.py` title and start; `tools/test_cart.py` in the whole cartridge; `spin/look.py --ring` pictures. No real C64 and no Ultimate yet.
