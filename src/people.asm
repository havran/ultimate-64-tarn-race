; Part of the title: the list of those who play here (key N), and a new name. "copy" is the one of the book (book.asm)

NEW_X = 112               ; the new name: from this point on, 12 points a letter
NEW_Y = 36
FIRST_ROW = 24          ; of the list
ROW_HIGH = 11

new_people:             ; after a change: into the REU, the file, the tables
    lda #STASH
    jsr book_dma
    lda #1
    sta saving
    jsr names_out
save_all:               ; until it is done. Also without interrupts
    lda saving
    beq _r
    lda #251            ; a step in each frame
-   cmp $d012
    bne -
-   cmp $d012
    beq -
    jsr saver.step
    jmp save_all
_r  rts
saver .block
    .include "flash.asm"
    .bend

book_dma:               ; a = FETCH or STASH: the whole book
    ldx #0
    stx REU+4
    ldy #BOOK
    sty REU+5
    ldy #<copy
    sty REU+2
    ldy #>copy
    sty REU+3
    stx REU+6
    stx REU+7
    ldx #2
    stx REU+8
    sta REU+1
    rts

names_out:              ; for the tables: 0 is YOU, 8 and 9 the two players
    ldx #2
_name:
    stx li
    ldy _whose,x
    lda copy + B_WHO,y
    beq +               ; without a name
    asl
    asl
    asl
    adc #<(copy + B_NAMES)      ; the carry is clear
    ldy #>(copy + B_NAMES)
    bne _go             ; always
+   lda _others,x
    ldy #>_you
_go sta REU+2
    sty REU+3
    lda _to_l,x
    sta REU+4
    lda _to_h,x
    sta REU+5
    ldy #8
    ldx #0
    lda #STASH
    jsr dma
    ldx li
    dex
    bpl _name
    rts
_whose  .byte 0, 0, 1
_others .byte <_you, <_one, <_two
_to_l   .byte <NAMES, <(NAMES + 64), <(NAMES + 72)
_to_h   .byte >NAMES, >(NAMES + 64), >(NAMES + 72)
_you    .text "YOU     "
_one    .text "PLAYER 1"
_two    .text "PLAYER 2"
    .cerror (>_you) != >(* - 1)
    .cerror (<(copy + B_NAMES)) + 8 * PEOPLE > 256
dma:                    ; y = how many bytes, x = 256 times so many more, a = what to do
    sty REU+7
    stx REU+8
    sta REU+1
    rts

level:                  ; the rivals are as fast as for the new player; what they were for the old one stays in the book. y = the old one, x = the new one
    lda speeds          ; our own behind the finish changes too: so it tells how much it is
    sec
    sbc #PILOT_SPEED
    sta copy + B_LEVEL,y
    sta wa
    lda copy + B_LEVEL,x
    sec
    sbc wa
    sta wa
    ldx #CRAFTS - 1
-   lda speeds,x
    clc
    adc wa
    sta speeds,x
    dex
    bpl -
    rts

; ---- the best of all
lap_of:                 ; x = track, a = who -> y: where his best lap is, behind copy + B_LAPS
    sta wa
    asl
    adc wa              ; the carry is clear
    adc lap_first,x
    tay
    rts
lap_first .byte 3 * PEOPLE * range(TRACKS)
records:                ; of all tracks: into the REU to the track, for record.asm and lap.asm
    ldx #TRACKS - 1
_track:
    stx li
    ldy lap_first,x     ; the best one so far, x: the others
    tya
    tax
    lda #PEOPLE - 1
    sta cnt
_next:
    inx
    inx
    inx
    lda copy + B_LAPS + 2,x
    cmp copy + B_LAPS + 2,y
    bne +
    lda copy + B_LAPS + 1,x
    cmp copy + B_LAPS + 1,y
    bne +
    lda copy + B_LAPS,x
    cmp copy + B_LAPS,y
+   bcs +
    txa
    tay
+   dec cnt
    bne _next
    ldx #0
-   lda copy + B_LAPS,y
    sta record,x
    iny
    inx
    cpx #3
    bne -
    ldx li              ; who that is
    tya
    sec
    sbc lap_first,x
    ldy #$ff            ; it stands 3 behind
-   iny
    sec
    sbc #3
    bne -
    tya
    sta holders,x
    asl
    asl
    asl
    tay
    ldx #0
-   lda copy + B_NAMES,y
    sta record + 3,x
    iny
    inx
    cpx #8
    bne -
    lda #<record
    sta REU+2
    lda #>record
    sta REU+3
    lda li
    asl
    asl
    asl
    asl
    asl
    ora #$19
    sta REU+5
    lda #0
    sta REU+4
    tax
    lda #2
    sta REU+6
    ldy #11
    lda #STASH
    jsr dma
    lda #0
    sta REU+6
    ldx li
    dex
    bmi +
    jmp _track
+   ldx #PEOPLE - 1     ; the cup
    ldy #0
-   lda copy + B_CUP,x
    cmp copy + B_CUP,y
    bcc +
    txa
    tay
+   dex
    bpl -
    sty holders + TRACKS
    rts
record  .fill 11        ; time, name
holders .fill TRACKS + 1    ; who has the record; the last one: the cup
time_text:              ; y as from lap_of -> buffer: the time, 7 letters. x: 0, or $ff when there is none
    ldx #0
    lda copy + B_LAPS + 2,y
    bmi _none
    sta buffer
    lda copy + B_LAPS + 1,y
    jsr two_digits
    sta buffer + 3
    stx buffer + 2
    lda copy + B_LAPS,y
    jsr two_digits
    sta buffer + 6
    stx buffer + 5
    lda #50
    sta buffer + 1
    lda #49
    sta buffer + 4
    lda #$ff
    sta buffer + 7
    ldx #1
_none:
    dex
    rts
two_digits:             ; a -> x, a. y stays
    ldx #$ff
    sec
-   inx
    sbc #10
    bcs -
    adc #10
    rts
buffer  .fill 9, $ff

; ---- words into the picture
name_of:                ; a = who -> "buffer", and rp shows there
    asl
    asl
    asl
    tay
    ldx #0
-   lda copy + B_NAMES,y
    sta buffer,x
    iny
    inx
    cpx #8
    bne -
buffer_on:
    lda #<buffer
    ldy #>buffer
text_on:
    sta rp
    sty rp+1
    rts
write_at:               ; ay = a text, x = in "places": where it begins, its line, its colour
    jsr text_on
    lda _px,x
    sta px
    lda #0
    sta px+1
    lda _py,x
    sta py
    lda _pens,x
    sta pen
    jmp write
_px     .byte 118, 115, 80, 133, 22, 25, 46, NEW_X
_py     .byte 2, 2, 13, 18, 74, 84, 94, NEW_Y
_pens   .byte WHITE * 17, WHITE * 17, ROAD2 * 17, WHITE * 17, ICE2 * 17, ICE2 * 17, ICE2 * 17, WHITE * 17
write:                  ; rp = the text, up to $ff; px, py = where, pen = its colour. big = 1: twice as big
    ldy #0
_letter:
    sty group
    lda (rp),y
    bmi _done
    sta mp              ; * 8 + CHARS
    lda #>CHARS / 8
    sta mp+1
    .for i = 0, i < 3, i += 1
    asl mp
    rol mp+1
    .endfor
    ldy #6
_line:
    sty wb
    lda (mp),y
    sta wa
    tya
    ldx big
    beq +
    asl
+   clc
    adc py
    tay
    ldx #0
_point:
    asl wa
    bcc _no
    lda big
    bne _big
    jsr plot
_no inx
    cpx #5
    bne _point
    ldy wb
    dey
    bpl _line
    lda #6
    ldx big
    beq +
    asl
+   jsr right
    ldy group
    iny
    bne _letter         ; always
_done:
    rts
_big:
    txa
    pha
    asl
    tax
    jsr plot
    iny
    jsr plot
    inx
    jsr plot
    dey
    jsr plot
    pla
    tax
    jmp _no
big     .byte 0
py      .byte 0

rows_on:                ; ay = 3 rows of 40 letters for below the picture
    jsr text_on
    ldy #119
-   lda (rp),y
    sta ROW_1,y
    dey
    bpl -
    rts

; ---- the next frame: the stick and the keyboard
frame:                  ; -> press, joy, key
-   lda ticks           ; from here on we have time until the first line of the picture
    beq -
    lda #0
    sta ticks
    jsr read_joy
    jsr stop
    bcs +
    jsr leave
+   lda #$35
    sta $01
    inc beat
    lda #$ff            ; the keyboard: key = what is pressed just now, as in "signs"; $ff: nothing
    sta key
    sta $dc00
    lda $dc01
    lda $dc01
    cmp #$ff            ; the other joystick is on these lines too
    bne _back
    ldx #7
    lda #$7f
-   sta wa
    sta $dc00
    lda $dc01
    lda $dc01
    ora _shifts,x
    cmp #$ff
    bne _found
    lda wa
    sec
    ror
    dex
    bpl -
    stx old_key         ; nothing
    bmi _back           ; always
_found:
    ldy #8
-   dey
    asl
    bcs -
    sty wa
    txa
    asl
    asl
    asl
    ora wa
    cmp old_key
    beq _back
    sta old_key
    tax
    lda _signs,x
    sta key
_back:
    lda #$bf            ; and back to the second and third button, as in "stop"
    sta $dc00
    rts
_shifts .byte 0, $80, 0, 0, 0, 0, $10, $24      ; SHIFT, C=, CTRL
key     .byte $ff
old_key .byte $ff
K_DELETE = $80
K_RETURN = $81
_signs  .byte K_DELETE, K_RETURN, $ff, $ff, $ff, $ff, $ff, $ff
    .text "3WA4ZSE", $ff, "5RD6CFTX", "7YG8BHUV", "9IJ0MKON", "+PL-.:", $ff, $ff, $ff, $ff, $ff, $ff, $ff, "=", $ff, "/", "1", $ff, $ff, "2 ", $ff, "Q", $ff
    .cerror * - _signs != 64
stick_new:              ; -> a: up 1, down 2, left 4, right 8: pressed just now, or held for some time, then every fifth frame
    lda joy
    and #15
    cmp stick
    sta stick
    beq _same
    ldx #0
_r  stx held_so
    rts
_same:
    ldx held_so
    inx
    cpx #20
    beq +
    stx held_so
    lda #0
    rts
+   ldx #15
    bne _r              ; always
held_so .byte 0

; ---- RUN/STOP and RESTORE: back to the first screen of the cartridge (c64/src/cart.asm). Without that cartridge it comes back and does nothing
leave:
    lda #0
    sta restore
    lda #$35
    sta $01
    jsr save_all
    .if DISK
    sei
    lda #0
    sta $d01a
    sta $d015
    sta $d418
    sta $d020
    lda #$0b
    sta $d011
    lda #PART_FIRST
    .include "../c64/build/disk/names.inc"
link = LINK_PART - 1
    .include "../c64/disk/stub.asm"
    .include "../c64/disk/wake.asm"
    .include "../c64/disk/link.asm"
disk_rti
    rti
    .else
    php
    sei
    lda $01
    pha
    lda #$37
    sta $01
    ldx #0              ; Magic Desk: bank 0, on
    stx $de00
    lda $8009           ; "TA", behind the CBM80 of the cartridge
    cmp #$54
    bne +
    lda $800a
    cmp #$41
    bne +
    jmp ($8000)         ; it puts back the 1 MHz, the colours and all else
+   pla
    sta $01
    plp
    rts
    .endif

; ---- a new name
ask:                    ; for a place in the book that is free -> x = which one, 0: he does not want one
    jsr clear
    ldx #3
    lda #<_your
    ldy #>_your
    jsr write_at
    ldx #4              ; three lines: where it is kept
    stx acc
-   lda _notes_l - 4,x
    ldy _notes_h - 4,x
    bit kept
    bmi +
    lda _nots_l - 4,x
    ldy _nots_h - 4,x
+   jsr write_at
    inc acc
    ldx acc
    cpx #7
    bne -
    lda #<_rows
    ldy #>_rows
    jsr rows_on
    ldx #7
    lda #10
-   sta _name,x
    dex
    bpl -
    inx
    stx _at
_loop:
    lda #8 * 6          ; the name again: we have the time before the first line of the picture
    sta bw
    lda #18
    sta bh
    lda #0
    sta bc
    ldx #NEW_X / 2
    lda #NEW_Y
    jsr block
    ldx #7
-   stx li
    jsr pulse
    cpx _at
    beq +
    ldy #ROAD * 17
+   sty bc
    lda #5
    sta bw
    lda #2
    sta bh
    lda li              ; a line below each letter
    asl
    adc li              ; the carry is clear
    asl
    adc #NEW_X / 2
    tax
    lda #NEW_Y + 16
    jsr block
    ldx li
    dex
    bpl -
    inc big
    lda #<_name
    ldy #>_name
    ldx #7
    jsr write_at
    dec big
    jsr frame
    lda press
    bne _done
    lda key
    ldx _at
    cmp #K_RETURN
    beq _done
    cmp #K_DELETE
    beq _delete
    bcs _stick
    sta _name,x
_right:
    inx
    cpx #8
    beq _loop
_there:
    stx _at
    jmp _loop
_delete:                ; this one, or the one before it
    lda _name,x
    cmp #10
    bne +
    dex
    bmi _loop
+   lda #10
    sta _name,x
    bne _there          ; always
_stick:
    jsr stick_new
    ldx _at
    lsr
    bcs _up
    lsr
    bcs _down
    lsr
    bcs _left
    bne _right
_same:
    jmp _loop
_left:
    dex
    bmi _same
    bpl _there          ; always
_up:                    ; blank, A to Z, 0 to 9
    ldy _name,x
    iny
    cpy #37
    bne +
    ldy #0
    beq +               ; always
_down:
    ldy _name,x
    dey
    bpl +
    ldy #36
+   tya
    sta _name,x
    jmp _loop
_done:
    ldy #8              ; blanks before it: away
-   lda _name
    cmp #10
    bne _word
    ldx #0
-   lda _name + 1,x
    sta _name,x
    inx
    cpx #7
    bne -
    lda #10
    sta _name,x
    dey
    bne --
    ldx #0              ; nothing else
    rts
_word:
    ldx #0              ; a free place
    ldy #0
-   inx
    tya
    clc
    adc #8
    tay
    lda copy + B_NAMES,y
    cmp #10
    bne -
    stx li
    ldx #0
-   lda _name,x
    sta copy + B_NAMES,y
    iny
    inx
    cpx #8
    bne -
    ldx li
    rts
_at     .byte 0
_name   .fill 8
        .byte $ff
_notes_l .byte <_note_1, <_note_2, <_note_3
_notes_h .byte >_note_1, >_note_2, >_note_3
_nots_l .byte <_not_1, <_not_2, <_not_3
_nots_h .byte >_not_1, >_not_2, >_not_3
_your   .text "YOUR NAME", $ff
_note_1 .text "NAMES AND RECORDS ARE KEPT IN THE FLASH MEMORY", $ff
_note_2 .text "OF THE ULTIMATE. WHEN YOU UPDATE ITS FIRMWARE", $ff
_note_3 .text "DO NOT LET IT REFORMAT THE FLASH DISK!", $ff
_not_1  .text "NAMES AND RECORDS ARE LOST WHEN YOU SWITCH OFF", $ff
_not_2  .text "TO KEEP THEM ENABLE THE COMMAND INTERFACE IN", $ff
_not_3  .text "C64 AND CARTRIDGE SETTINGS OF THE MENU", $ff
_rows   .text " UP DOWN - LETTER   LEFT RIGHT - PLACE  "
        .text " OR TYPE IT AND PRESS RETURN            "
        .text " FIRE - READY - ALSO WITHOUT A NAME     "
kept    .byte 0         ; $80: the Command Interface is on, so the book can be saved

; ---- the list: who is it? With two players it comes twice
list:
    lda #0
    sta _player
    sta _changed
_next_player:
    ldx #0              ; the rows: all with a name, a new one if there is a place, a guest
    lda #1
-   sta wa
    asl
    asl
    asl
    tay
    lda copy + B_NAMES,y
    cmp #10
    beq +
    lda wa
    sta _rows,x
    inx
+   ldy wa
    iny
    tya
    cpy #PEOPLE
    bne -
    cpx #PEOPLE - 1
    bcs +
    lda #$80
    sta _rows,x
    inx
+   lda #0
    sta _rows,x
    stx _last
    ldy _player         ; it begins with who it was
    lda copy + B_WHO,y
-   cmp _rows,x
    beq +
    dex
    bne -
+   stx _at
    jsr clear
    ldx menu
    beq +
    lda _player
    clc
    adc #1
    sta _which
    ldx #1
+   lda _heads_l,x
    ldy _heads_h,x
    jsr write_at
    ldx #2
    lda #<_columns
    ldy #>_columns
    jsr write_at
    ldx _last
-   jsr _row
    dex
    bpl -
_hints:
    lda #<_help
    ldy #>_help
    ldx #0
_hint:
    stx _sure
    jsr rows_on
_loop:
    ldx _at
    jsr pulse
    jsr _write
    jsr frame
    lda press
    beq +
    jmp _fire
+   ldx _at
    lda key
    cmp #K_DELETE
    beq _delete
    jsr stick_new
    and #3
    beq _loop
    pha
    ldy #WHITE * 17
    jsr _write
    ldx _at
    pla
    lsr
    bcc _down
    dex
    bpl _moved
    ldx _last
    bpl _moved          ; always
_down:
    inx
    cpx _last
    bcc _moved
    beq _moved
    ldx #0
_moved:
    stx _at
    lda _sure
    beq _loop
    bne _hints          ; always
_delete:
    lda _rows,x
    bmi _loop
    ldx _sure
    bne _away
    inx
    lda #<_really
    ldy #>_really
    bne _hint           ; always
_away:                  ; the name and all of his records, also those of the races in c64/
    sta li
    ldy copy + B_WHO
    cpy li
    bne +
    ldx #0
    jsr level
+   ldx #1
-   lda copy + B_WHO,x
    cmp li
    bne +
    lda #0
    sta copy + B_WHO,x
+   dex
    bpl -
    lda li
    asl
    asl
    asl
    tax
    ldy #8
    lda #10
-   sta copy + B_NAMES,x
    inx
    dey
    bne -
    ldx #TRACKS - 1
-   lda li
    jsr lap_of
    lda #$ff
    .for i = 0, i < 4 * (B_NEXT - B_LAPS), i += B_NEXT - B_LAPS
    sta copy + B_LAPS + i,y
    sta copy + B_LAPS + i + 1,y
    sta copy + B_LAPS + i + 2,y
    .endfor
    dex
    bpl -
    ldx li
    lda #0
    .for i = 0, i < 4 * (B_NEXT - B_LAPS), i += B_NEXT - B_LAPS
    sta copy + B_CUP + i,x
    sta copy + B_LEVEL + i,x
    .endfor
    inc _changed
    jsr records
    jmp _next_player
_fire:
    ldx _at
    lda _rows,x
    bpl _old
    jsr ask
    txa
    bne +
    jmp _next_player
+   inc _changed
_old:                   ; a = who
    ldy _player
    beq _first
    cmp #0
    beq _take
    cmp copy + B_WHO    ; that is the first one
    bne _take
    jmp _loop
_first:
    cmp #0              ; and here it was the second one
    beq +
    cmp copy + B_WHO + 1
    bne +
    sty copy + B_WHO + 1
+   pha
    tax
    ldy copy + B_WHO
    jsr level
    pla
    ldy #0
_take:
    cmp copy + B_WHO,y
    beq +
    sta copy + B_WHO,y
    inc _changed
+   inc _player
    lda menu
    cmp _player
    bcc +
    jmp _next_player
+   lda _changed
    beq +
    jmp new_people
+   rts

_row:                   ; x = which one, with all of his records. x stays
    stx acc
    ldy #WHITE * 17
    jsr _write
    ldx acc
    lda _rows,x
    bmi _r
    sta who
    ldx #TRACKS - 1
_lap:
    stx li
    lda who
    jsr lap_of
    jsr time_text
    bmi +
    ldx li
    jsr _pen
    lda _laps_at,x
    sta px
    lda #0
    sta px+1
    jsr buffer_on
    jsr write
+   ldx li
    dex
    bpl _lap
    ldx who             ; the cup
    lda copy + B_CUP,x
    beq _x
    jsr two_digits
    sta buffer + 1
    txa
    bne +
    lda #10
+   sta buffer
    lda #$ff
    sta buffer + 2
    ldx #TRACKS
    jsr _pen
    lda #<302
    sta px
    lda #>302
    sta px+1
    jsr buffer_on
    jsr write
_x  ldx acc
_r  rts
_pen:                   ; x = track: the record is yellow
    ldy #ICE2 * 17
    lda holders,x
    cmp who
    bne +
    ldy #YELLOW * 17
+   sty pen
    rts
_write:                 ; x = row, y = colour: the name
    sty pen
    txa
    asl
    sta wa
    asl
    asl
    adc wa              ; the carry is clear
    sta wa
    txa
    adc wa
    adc #FIRST_ROW
    sta py
    lda #8
    sta px
    lda #0
    sta px+1
    lda _rows,x
    beq _guest
    bmi _new
    jsr name_of
    jmp write
_guest:
    lda #<_a_guest
    ldy #>_a_guest
    bne +               ; always
_new:
    lda #<_a_new
    ldy #>_a_new
+   jsr text_on
    jmp write
_player .byte 0
_changed .byte 0
_last   .byte 0
_at     .byte 0
_sure   .byte 0
_rows   .fill PEOPLE + 1
_laps_at .byte 80, 134, 188, 242
_heads_l .byte <_who, <_of_two
_heads_h .byte >_who, >_of_two
_who    .text "WHO IS DRIVING", $ff
_of_two .text "WHO IS PLAYER "
_which  .byte 0, $ff
_columns .text "TRACK 1  TRACK 2  TRACK 3  TRACK 4  CUP", $ff
_a_guest .text "GUEST", $ff
_a_new  .text "NEW PLAYER", $ff
_help   .text " UP DOWN - CHOOSE          FIRE - READY "
        .text " BEST LAP ON EACH TRACK - MOST POINTS   "
        .text " INST/DEL - REMOVE                      "
_really .text " INST/DEL AGAIN                         "
        .text " REMOVES THE NAME AND ALL ITS RECORDS   "
        .text "                                        "
