; Where the packed tracks are. This file has them where there is room at the start; boot moves two parts of them

track_2 .binary "../build/track_2.pck"
track_3 .binary "../build/track_3.pck"
program_end
    .cerror * > SCREEN_A, "program too long"

    * = PANEL + 80      ; the holes: behind the two rows of the panel,
card_1  .binary "../build/card_1.pck"
    .cerror * > PANEL + $3f8
    * = LETTERS
    .binary "../build/font.bin"
card_2  .binary "../build/card_2.pck"           ; behind the letters,
    .cerror * > SPRITES
    * = SPRITES
    .binary "../build/sprites.bin"
card_3  .binary "../build/card_3.pck"           ; behind the sprites
track_4 .binary "../build/track_4.pck"
    .cerror * > TITLE_CHARS
    * = MAP
high_from
    .logical $c800
map_1   .binary "../build/map_1.pck"
map_2   .binary "../build/map_2.pck"
map_3   .binary "../build/map_3.pck"
map_4   .binary "../build/map_4.pck"
track_1 .binary "../build/track_1.pck"
high_end
    .cerror * > $fffa
    .here
page_from
    .logical $0400
card_4  .binary "../build/card_4.pck"
    .cerror * > $0801
    .here
file_end
    .cerror * > $c000
