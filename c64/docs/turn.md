# The map that turns (`turn/`): a first try on the C64, 1 MHz, one hovercraft

The way ahead is always up on the screen, the island turns under us. Four colours, the same in all cells, so the colour RAM is never touched and a cell is one byte. Two ways to get the picture, the same race around it (`main.asm`):

| | from the REU (`build.py`) | from the RAM (`build.py --ram`) |
|---|---|---|
| needs | REU of 1 MB or more | nothing |
| pictures a second, driving (ue2emu, 29 December 2026) | 50 PAL, 60 NTSC | 25 PAL, 28 to 29 NTSC |
| a picture | 640 bytes by DMA; the whole work of a frame takes about 62 of 312 lines (VICE, PAL) | 23,300 to 24,000 cycles, with a new angle 29,000 to 30,000, at most 35,000 (VICE, PAL, with bad lines) |
| a track, on the C64 / packed | 877 KB / 223 KB for 64 angles, 112 KB for 32 | 34 KB / 9 KB |
| four tracks | about 0.9 MB (64 angles): more than the 512 KB of a Magic Desk; or 0.45 MB with 32 angles | in the cartridge now: 13 of 16 banks (128 KB) with the program |
| loading | 44 s, with the turbo of an Ultimate 64 5.5 s (ue2emu) | about 3 s |
| looks | things on the island (floes, rock, snowman), dots in their places | no things; the specks on the snow jump a little between cells, so the road has no dots any more |

## From the REU
- `gen.py` puts the maps of all angles into `reu.bin`, `from_reu.asm` copies 16 rows of 40 bytes below the picture (line 186 on), so one screen is enough.
- Packed blocks, each for an angle, unpacked by `cart.asm` straight from the cartridge to the REU. The Ultimate has only 6 bits for the bank of a Magic Desk: 512 KB, bank 64 is bank 0 again (found in ue2emu with its real firmware).
- Not done: load every 4th angle first (11 s) and the others while one drives, about 220 lines of each frame are free; let the Ultimate load a file into the REU; make angle + 180 degrees from the first half (needs characters in turned pairs).

## From the RAM (`from_ram.asm`, tables and model in `gen_ram.py`)
- The world is 128 x 128 entries of 8 texels, a page for a row. An entry is a character (nothing near it but snow, road or sea) or an edge: kind, direction (32), distance.
- An entry lies exactly in the middle of cell (19, 11), the fine scrolling does the rest. So the place of each cell against the grid depends only on the angle: for each column and row "which entry" and "how far beside its middle"
  (7 x 7 classes) are found once for an angle and written into the code of a row.
- A cell: 15 cycles. An edge (about 165 of 624 cells, 8 texels wide on both sides): 50, distance + correction for the column + for the row -> page of a table, kind and direction less the angle -> byte in it -> one of 222 characters.
- Against the exact picture 2.1 % of the points are wrong (computed, 40 places); 372 different edges became 222 characters.
- Beyond the border: rows by the table `page_of`, columns read the bytes with the distances, whose numbers are characters of the sea too.
- What is below us (`ground_at`) comes from the same map, so it is exact at the edges. `progress_at`: 32 x 32 places.
- `test_ram.py`: 440 places on four tracks, no picture and no ground wrong (VICE). `lap.py`: a robot drives a lap on each track.
- Memory: `$0400` how far along the way, `$0800` tables, `$2080` program, `$4000` two screens, characters, sprites, `$69xx` code of a row, `$6f00` to `$cfff` and `$e000` to `$feff` the map (125 rows at most; the tracks need 118 to 122).
  About 200 bytes are free behind the code of the row, 200 before `$4000`.
- What it leaves for rivals: on PAL a picture with a new angle and two steps fills nearly two frames. Rivals would cost about 20 pictures a second instead of 25 (estimate), or a picture of 15 rows.

## Both
- RUN/STOP + RESTORE goes back to the start of the cartridge (ue2emu). At least four tracks are needed (the wish of the user).

## Tools
`look.py` pictures and state in ue2emu, `test.py` screen against the REU and pictures a second, `lap.py` a robot, `timing.py` lines (VICE), `test_ram.py` the model. `gen.py` needs `build/rails` (`python3 rails/scene.py`), the four tracks without REU do not.
