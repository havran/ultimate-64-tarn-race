# Changelog

The files are on the [page of the releases](https://github.com/havran/ultimate-64-tarn-race/releases). Newest first.

## 1.5.0 - 31 December 2026
### Better
- 3D on any C64: up to eight rivals and other things at once in front of you, before only four. In a crowd rivals vanished again and again
- 3D on any C64: the bends far away have cleaner edges, and drawing takes a bit less time

### Repaired
- 3D on any C64: rivals flashed at a wrong place for a moment when a picture took longer than usual
- 3D on any C64: when there was much to see at once, a band in the middle of the picture flickered
- 3D on any C64: behind the finish the rows of who came when shook to the left and to the right

Only the cartridge changed. The disk and the PRG are the same as in 1.4.0.

## 1.4.1 - 31 December 2026
### Better
- 3D on any C64: the rivals move smoothly. They jumped when somebody touched them, went too far in every second frame, and flickered between two sizes or two views

Only the cartridge changed. The disk and the PRG are the same as in 1.4.0.

## 1.4.0 - 31 December 2026
### New
- **A disk (D64)** with 2D, 2D TURN and 3D TURBO, for a 1541, 1541-II, 1570, 1571 or the drive of an Ultimate. It has its own fast loader: 2D takes 18 seconds, 2D TURN 12, a track 5 (VICE)
- From the disk, 2D and 2D TURN keep names and records on the disk itself: they are still there after switching off, also on a C64 without an Ultimate
- The README says which file is for whom, and why the 3D race for any C64 needs the cartridge

The cartridge and the PRG are the same as in 1.3.0.

## 1.3.0 - 31 December 2026
### New
- **3D on any C64**, without turbo and without a REU: nearly the race of the Ultimate 64, 25 pictures a second on PAL, about 29 on NTSC (VICE)

### Changed
- The cartridge has four versions and 512 KB (before: three and 256 KB). It needs an Ultimate with firmware 3.11 or newer

## 1.2.0 - 30 December 2026
### New
- Names and records that stay: up to six names with their best laps and most points in the cup. On an Ultimate they are kept in its flash memory, and all versions know the same names

### Changed
- The cup: the points stay for 1.5 seconds at least, then fire starts the next race

## 1.1.1 - 30 December 2026
### Fixed
- 2D put you last in the results, whatever your place was
- RUN/STOP + RESTORE could freeze 2D and 2D TURN

### Changed
- 2D TURN: no more dots on the road, they jumped while the map turned

## 1.1.0 - 30 December 2026
### New
- **2D** and **2D TURN**: two versions for any C64, with all four tracks, seven rivals, items, drifts and the cup
- A cartridge with all three versions. One chooses at the start, and RUN/STOP + RESTORE goes back to this choice

### Changed
- The 3D race stays dark until its title, and says that it waits for 64 MHz only when the turbo is really missing

## 1.0.0 - 29 December 2026
- The first release: the 3D race for the Ultimate 64 at 64 MHz, four tracks, seven rivals, a cup, for one or two players
