; Where the packed tracks are. This file has them where there is room at the start; boot moves two parts of them.
; people.asm in as many parts as there are holes for it: build.py cuts and packs it. How long the holes are: PEOPLE_ROOM
PEOPLE_PARTS = [$0400, people_2, people_3, people_4]
PEOPLE_ROOM = [$0400, PANEL - people_2, PANEL + $3f8 - people_3, SPRITES - people_4]

track_2 .binary "../build/track_2.pck"
program_end
    .cerror * > SCREEN_A, "program too long"

    * = tables_end      ; the holes: behind what a track has,
people_2 .binary "../build/people_2.pck"
    .cerror * > PANEL
    * = PANEL + 80      ; behind the two rows of the panel,
title_4 .binary "../build/title_4.pck"         ; the title: screen, colours, sprites
people_3 .binary "../build/people_3.pck"
    .cerror * > PANEL + $3f8
    * = LETTERS
    .binary "../build/font.bin"
title_1 .binary "../build/title_1.pck"         ; behind the letters: the mountains
people_4 .binary "../build/people_4.pck"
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
    .cerror * > BOOK        ; boot copies whole pages, and then the book comes there. The vectors at $fffa are there already
    .here
low_from
    .binary "../build/people_1.pck"
    .cerror * - low_from > $0400
file_end
    .cerror * > $c000
