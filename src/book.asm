; The book: who plays here, and the best of everybody. 512 bytes in the REU, the same as in the file /Flash/tarnrace.sav (boot.asm reads it, flash.asm
; writes it). The three races in c64/ use the same file: the names are the same, each has a section of its own for the best (c64/src/people.asm)

BOOK = $50              ; its page in the REU
BOOK_READ = $52         ; what comes from the file, before we have looked at it
PEOPLE = 7              ; 0 is a guest without a name, 1 to 6 have one
B_WHO = 4               ; before it "TRN1", also at the end. Who drives, and the second player. $ff: nobody was asked yet
B_NAMES = 8             ; 8 letters each in the codes of the game (main.asm); the first one is a blank: this place is free
B_LAPS = $40            ; the best laps: 1/100, seconds, minutes ($ff: none) for each of them, that for each track
B_CUP = B_LAPS + 3 * PEOPLE * TRACKS    ; the most points in the cup
B_LEVEL = B_CUP + PEOPLE        ; how much faster the rivals are for them, record.asm
B_NEXT = $b0            ; $b0, $120 and $190: the same for 2D from above, 2D turning and 3D on a plain C64, $70 bytes each
    .cerror B_LEVEL + PEOPLE > B_NEXT
UCI_CONTROL = $df1c     ; the Command Interface of the Ultimate
UCI_DATA = $df1d        ; reads $c9 when it is there
