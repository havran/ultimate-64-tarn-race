# Study: 3D from the REU without turbo (not built)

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

## Steps
1. On the PC only: the views of LAGOON LOOP in the colours of the C64 as a moving picture. Does it look good?
2. C64 with 4.3 MB: speed, the craft moves sideways over the views, two rivals. Is it fun?
3. The shift of the lines. 4. Seven rivals, NTSC.

Risks, the biggest first: fun on rails; a view is 5.2 texels, slow driving steps; `$d016` in each line with bad lines and 8 sprites; time on NTSC; colours of the cells.
