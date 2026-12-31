# The disk: `build/tarn-race.d64`

One D64 with 2D, 2D TURN and 3D TURBO, 182 of 664 blocks free. The 3D race for a plain C64 is only on the cartridge: it needs 176 KB of drawing programs while one drives, and there are 64 KB of memory (`docs/ring.md`).

    python3 build.py --disk && python3 spin/build.py --disk && python3 ../build.py --disk && python3 disk/disk.py

`LOAD"*",8,1`, `RUN`. It needs a 1541, 1541-II, 1570 or 1571 (tried in VICE), or the drive of an Ultimate (tried in ue2emu); a 1581 gets the message of `boot.asm`, a 1540 cannot even load the first file. **No real drive yet.**

## Files
- `disk/disk.py` puts all together, `image.py` the D64, `pace.py` counts how long the C64 unpacks each sector, `numbers_of_parts.py` the numbers of the parts.
- `disk/boot.asm` the only file that BASIC loads: writes `drive.asm` and the loader into the drive (`M-W`, `M-E`) and waits 5 s for an answer. `drive.asm` stays there until a reset. `loader.asm` runs at `$0200` and comes from the drive each time.
- `disk/stub.asm` is what each program keeps in the memory: `disk_load` with a = the number of a part. `wake.asm`, `link.asm`, `put.asm` the C64's end of the line. The programs are built with `-D DISK=1`.

## How it works
- CLK belongs to the C64: each edge asks for a bit. DATA belongs to the one who talks. The drive waits for each edge, so interrupts, sprites and bad lines only make it slower. ATN is never used. At 1 MHz only.
- The C64 looks 22 cycles after its edge, the drive needs 13 at most; the drive's loop is 24 cycles, a bit of the C64 30. **The first bit of a sector** comes after more work of the drive: 43 of 58 cycles. Once it was about 60: then the first byte of a sector, how many
  come, was now and then 1 too big, only in the last sector of a part (`$a1` for `$a0`), the C64 took one byte that nobody sent, and the *next* loading stood still. About 1 of 8 times in ue2emu, 1 of 14 to 24 in VICE. After a change here run `disk/test_link.py`, 40 times or more, not once.
  Tried with fewer `nop` in `link.asm`: 18 cycles still work on PAL and NTSC, 16 only on PAL.
- The drive reads with a job of its own (`$e0`) that calls the ROM's own parts (`$f50a`, `$f8e0`, `$f5e9`) and stays in it as long as the track is the same: the ROM alone looks for a job only 67 times a second.
- While the C64 unpacks a sector, the drive already reads the next one. `image.py` knows how long each one takes and puts it where the head comes just in time; a part lies on tracks that follow each other.
- Unpacking goes straight to its place with `$01` = `$34`, also under the I/O.
- No disk in the drive: it asks again until there is one.

## Names and records
Without the Command Interface they are on the disk: part 10, two sectors of 254 bytes, the same 512 bytes as `/Flash/tarnrace.sav` (the last 4 are the first 4 again). 2D and 2D TURN share them. With the Command Interface the file in the flash memory is used, as on the cartridge.
Writing takes 2.5 to 3 s; so long the last line of the table is dark, because fire does not count yet, and RESTORE is kept away. Write protected: the game goes on and forgets. 3D TURBO keeps them only in the flash memory.

## How long it takes (VICE, drive 1541, 31 December 2026)
| | s |
| --- | --- |
| `RUN` to the first screen | 3.8 |
| 2D | 18.1 |
| 2D TURN until its title | 11.6 |
| a track of 2D TURN | 5.2 to 5.4 |
| back to the first screen | 2.3 |

Print them with `python3 disk/times.py [--ntsc]`; NTSC is the same.

## Tests
`python3 disk/test_disk.py [--ntsc]` (ue2emu, 10 minutes): all three races, names, records, a reset, the disk taken out while it loads, write protected, with an Ultimate and without. `spin/names.py` is what it shares with `spin/test_names.py`.
`python3 disk/test_link.py [--ntsc] [N]` (VICE): 2D and its names loaded N times in a row.
