; Where the packed tracks are. This file has them where there is room at the start; boot moves two parts of them

track_2 .binary "../build/track_2.pck"
program_end
    .cerror * > SCREEN_A, "program too long"

    * = PANEL + 80      ; the holes: behind the two rows of the panel,
title_4 .binary "../build/title_4.pck"         ; the title: screen, colours, sprites
    .cerror * > PANEL + $3f8
    * = LETTERS
    .binary "../build/font.bin"
title_1 .binary "../build/title_1.pck"         ; behind the letters: the mountains
    .cerror * > SPRITES
    * = SPRITES
    .binary "../build/sprites.bin"
title_2 .binary "../build/title_2.pck"         ; behind the sprites: the maps
title_3 .binary "../build/title_3.pck"         ; the boxes
about   = (* + 255) & $ff00
    .fill about - *
    .binary "../build/about.bin"
track_4 .binary "../build/track_4.pck"
track_3 .binary "../build/track_3.pck"
    .cerror * > $8000
    * = MAP
high_from
    .logical $c800
map_1   .binary "../build/map_1.pck"
map_2   .binary "../build/map_2.pck"
map_3   .binary "../build/map_3.pck"
map_4   .binary "../build/map_4.pck"
track_1 .binary "../build/track_1.pck"
high_end
    .cerror * > $ff00       ; boot copies whole pages, and the vectors are there already
    .here
file_end
    .cerror * > $c000
