# Study: 3D from the REU without turbo (a demo on the PC, nothing on the C64 yet)

The idea of the user: a third mode for a normal C64 with an REU (Ultimate II+): views of the track are drawn in advance, the rivals are sprites. "Stated" = by the author, the rest is computed or estimated, nothing was tried.

## Others
- BX3D (Benj Edwards, NES, <https://www.bxfoundry.com/bx3d/>), stated: 32 angles of an island, each a big map of 8x8 tiles over which a window scrolls; 16,384 tiles shared by all, ROM 2 MB. Live: only the position and size of sprites, and tables that hide them. A turntable, not a drive.
- fake3d128 (C128, <https://github.com/LukaszDziwosz/fake3d128>), stated: 196 views of a closed loop, 490 KB in the REU, 29.8 views a second on the real machine. Steering only moves the car over the view, no rivals.
- Ridge (C64, EasyFlash, <https://github.com/monteslu/retro-3d-ridge>): 60 views, one set of 256 characters.

## For us
- View of 40 x 16 cells as multicolour bitmap: 6400 bytes = 6400 cycles of DMA, 33 % of a frame on PAL, 37 % on NTSC. So 25 pictures a second are possible, memory is the limit: 10 views in 64 KB, 2560 in 16 MB. Two copies in one VIC bank, `$d018` flips them; the colour RAM (640 cycles) is changed outside of the view.
- One lap of our tracks at 25 views a second: 712 to 1058 views, 4.3 to 6.5 MB for one lane. Load one track at a time.
- Sideways: on flat ground a step to the side moves each line in proportion to its distance below the horizon, so one lane is enough and the lines are shifted (`$d016` 0 to 7 points, the rest by the DMA in whole cells for each row). What stands on the ground would lean.
- Rivals: a table for each view (16 distances: x of the road, x for a texel to the side, y, size; about 80 bytes), shapes from the REU, two or three zones of sprites.
- One drives on rails: how far along the track and how far to the side. No free turning, no way back, short cuts need views of their own. Hills, tunnels and bridges cost nothing.

## The other way: a map that turns (the idea of the user, after BX3D)
- The whole island as one big multicolour bitmap for each of 64 angles, seen from high above without perspective; a window of 40 x 16 cells is copied from it.
- As text the VIC puts the picture together itself: characters and colours are copied (2 bytes a cell), 3 colours are shared (dark grey, white, blue), each cell has one of 0, 2, 3, 7. Light blue and silver are lost.
  The 256 characters of a set are found by k-means (`characters` in `render.rs`). With a set for each 16 rows of the map a window of 17 rows sees two sets at most: one line interrupt.
- LAGOON LOOP, bytes in the REU (computed), "wrong" = the sum of the mistakes of all points; transfers per picture without setting them up:

| | 64 angles | 32 angles | cycles a picture | wrong |
|---|---|---|---|---|
| bitmap | 7,985,900 | 4.0 MB | 6400 | |
| one set for an angle | 1,728,252 | 0.86 MB | 1280 + 2048 when the angle changes | 155,920 |
| two sets for an angle, upper and lower half | 1,875,708 | 0.94 MB | 1280 + 4096 | 142,331 |
| **a set for each 16 rows** (in the demo) | 2,354,940 | 1.2 MB | 1280 + 4096 | 114,425 |

| **plain island, one set for all angles**, 4 colours (in the demo) | 0.8 MB, 128 angles 1,600,168 | 0.4 MB | 640 | |

- The plain island (the idea of the user, `plain` in `render.rs`): road, snow, sea and a kerb in one colour each, the same four colours in all cells, so the colour RAM is never touched and one byte is a cell. 224 characters
  drawn by k-means for the edges in all 128 angles (237,683 cells of 1,598,120 are mixed), 29 for things at whole cells (floes, rock, snowman, flag) and dots that show the speed. The edges are smoother than with a set for each 16 rows.
  A picture costs 640 cycles of DMA and 16 short transfers to set up, about 1500 cycles of 19,656 (estimate): any angle in any frame, 50 pictures a second. 32 angles would fit into the 512 KB of an old REU.
  What is lost: yellow boost pads (they are white and red now; sprites, or a colour RAM of their own), light blue, the stripes of the kerb.
- Not tried: with a fixed set the CPU could look up each cell itself (map with direction and distance of the edge, a table for the angle), without any REU: 25 to 30 cycles a cell, so about a frame for the window (estimate), and rougher edges.
- In the memory of the C64: 2 sets x 2 KB, twice for changing without flicker = 8 KB, and two screens.
- Packed (zlib) the last one is 882 KB, the first 510 KB: a track would fit into a cartridge of 1 MB (not built; unpacking on the C64 costs time).
- Into the REU: the Ultimate loads a file straight into it (`DOS_CMD_LOAD_REU`, $21, of the Command Interface; and `CTRL_CMD_LOAD_REU`), the C64 only waits. How fast it is was not measured.
- One drives freely, also back and over the snow; `$d016` and `$d011` move the last points, so 38 columns and 120 of the 128 lines are seen. No horizon, no hills or tunnels.

## The demo (`rails/`)
- `python3 rails/scene.py` renders everything (17 s) and puts the page into `build/rails` (`index.html`, `demo.js`, 39 pictures, `track.json`; it needs a web server). `node rails/try_page.js [FOLDER]` drives both ways without a browser and saves pictures.
- `render.rs`: triangles and ground with a z-buffer, then for each cell the best 3 colours + 1 common one, with a pattern in Oklab. Views have 52 columns (6 spare cells at each side for the step to the side): 711 x 8320 bytes = 5.9 MB.
- The step to the side is drawn as the C64 could do it: whole cells for a row, 0 to 7 points for a line. Posts and arches near the road lean visibly when one drives at the edge.
- Not in the demo: the limit of 8 sprites in a line. The page was not seen in a browser here (there is none), only its screen.

## Steps
1. (done) On the PC only: both ways with LAGOON LOOP in the colours of the C64. Does it look good, which one is more fun?
2. C64 with an REU: speed, the craft moves sideways over the views, two rivals. Is it fun?
3. The shift of the lines. 4. Seven rivals, NTSC.

Risks, the biggest first: fun on rails; a view is 5.2 texels, slow driving steps; `$d016` in each line with bad lines and 8 sprites; time on NTSC; colours of the cells.
