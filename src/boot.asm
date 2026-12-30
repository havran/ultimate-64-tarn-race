; Runs once, in the memory of the pictures.

boot:
    sei
    cld
    ldx #$ff
    txs
    lda #$7f
    sta $dc0d
    sta $dd0d
    lda $dc0d
    lda $dd0d
    lda #0
    sta $d015
    sta $d01a
    sta $d020
    sta $d021
    ldx #2
-   sta 0,x
    inx
    bne -
    lda #$34
    sta $01
    ldx #FIRST_CHARS - 1
-   lda char_data,x
    sta CHARS,x
    dex
    bpl -
    ldx #0
    lda #10
-   .for i = 0, i < 2, i += 1
    sta TEXT + i * 220,x
    .endfor
    inx
    bne -
    ldy #>(high_end - $f000 + 255)
_f2 lda high_from,x
_t2 sta $f000,x
    inx
    bne _f2
    inc _f2+2
    inc _t2+2
    dey
    bne _f2
    ldx #0
-   lda page_2_from,x
    sta $0200,x
    lda page_2_from + 256,x
    sta $0300,x
    inx
    bne -
-   lda page_5_from,x
    sta v_end,x
    inx
    bne -
-   lda page_5_from + 256,x
    sta v_end + 256,x
    inx
    bne -
-   lda page_5_from + 512,x
    sta v_end + 512,x
    inx
    cpx #<(CHARS - v_end)
    bne -
    lda #$35
    sta $01
    lda #<restore_key
    sta $fffa
    lda #>restore_key
    sta $fffb
    ldx #0              ; all black: there is program where the characters are. Only the row of the message is seen, and that only when we have to wait
    txa
-   .for i = 0, i < 4, i += 1
    sta $d800 + i * 256,x
    .endfor
    inx
    bne -
    ldx #39
-   lda #WHITE
    sta $d800 + 9 * 40,x
    lda _wait,x
    sta TEXT + 9 * 40,x
    dex
    bpl -
    lda #$12            ; characters at $0800, screen at $0400
    sta $d018
    lda $dd00
    ora #3
    sta $dd00
    lda #$08
    sta $d016
    lda #$0b
    sta $d011
    lda #WHITE
    sta $d022
    lda #ROAD2
    sta $d023
    jsr speed_test
    jsr sky_out
    jsr title_out
    jsr book_in
    jsr unpack
    lda #$bf            ; the second and third button of port 2 are read as paddles
    sta $dc00
    ldx #0
    ldy #0
-   dex
    bne -
    dey
    bne -
    lda $d419
    sta pot_rest
    lda $d41a
    sta pot_rest+1
    ldx #39
    lda #10
-   sta TEXT + 9 * 40,x
    dex
    bpl -
    ldx #$18
    lda #0
-   sta $d400,x
    dex
    bpl -
    jsr start_show
    lda #$0b            ; dark until the title is there
    sta $d011
    ldx #0
-   lda #WHITE
    sta $d800 + 8 * 40,x
    inx
    bne -
    ldx #39
-   lda #8 + YELLOW     ; 8: multicolour. The colour of bits 11 in the rows of the sky
    .for i = 0, i < 3, i += 1
    sta $d800 + i * 40,x
    .endfor
    lda #8 + VIOLET
    .for i = 3, i < 8, i += 1
    sta $d800 + i * 40,x
    .endfor
    dex
    bpl -
    ; the pictures of the hovercraft into the ends of the pages: over all this here, so from another place
    ldx #_holes_end - _holes - 1
-   lda _holes,x
    sta HOLES,x
    dex
    bpl -
    jmp HOLES
_holes:
    .logical HOLES
    sei
    ldx #$ff
    txs
    lda #$34
    sta $01
    lda #COLUMNS - 1    ; the last one first: so nothing is lost
    sta cnt
_column:
    lda cnt
    ldy #0
    sty ptr+1
    .for i = 0, i < 5, i += 1
    asl
    rol ptr+1
    .endfor
    sta ptr
    lda ptr+1
    clc
    adc #>craft_data
    sta ptr+1
    lda cnt
    jsr page
    sta _to+2
    ldy #31
-   lda (ptr),y
_to sta $ff00 + 2 * LINES,y
    dey
    bpl -
    dec cnt
    lda cnt
    cmp #$ff
    bne _column
    jmp main
    .cerror * > TEXT + 280, * - TEXT
    .here
_holes_end
HOLES = TEXT            ; the rows of the sky, the next picture writes them again

_wait .text "       WAITING FOR THE 64 MHZ...        "
    .cerror * - _wait != 40
char_data .binary "../build/chars.bin", 0, FIRST_CHARS
sky_data .binary "../build/sky.bin"

row_text
    .text " LAP 1/3   TIME 0:00.00   BEST -:--.--  "
    .text " SPEED                    DRIFT         "
    .cerror * - row_text != 80
    .fill 48
    .text " 1 LAP 1/3  0:00.00  BEST -:--.--   --- "
    .text " 2 LAP 1/3  0:00.00  BEST -:--.--   --- "

; The turbo comes some seconds after a reset. A CIA timer counts at 1 MHz: 39835 cycles are 623 to 632 ticks at 64 MHz
speed_test:
    lda #0
    sta cnt
_again:
    lda #FAST
    sta TURBO
    lda #$ff
    sta $dd04
    sta $dd05
    lda #$19
    sta $dd0e
    ldx #31
-   ldy #0
-   dey
    bne -
    dex
    bne --
    lda #0
    sta $dd0e
    inc cnt
    lda $dd05
    cmp #$fd
    beq +
    lda #$1b            ; the message
    sta $d011
    lda #0
    sta cnt
+   lda cnt
    cmp #100
    bne _again
    rts

start_show:             ; I/O on, interrupts off
    lda #62             ; 63 cycles in a line, on NTSC 65
    sta period
    jsr is_ntsc
    lda ntsc
    beq +
    inc period
    inc period
+   lda period          ; this first round is shorter: the interrupts come some microseconds before the pixels
    sec
    sbc #3
    sta $dc04
    lda #0
    sta $dc05
    jsr next_line
    lda #$11
    sta $dc0e
    lda #100
-   sec
    sbc #1
    bne -
    lda period
    sta $dc04
    jsr find_target
    #irq_to C64_RASTER - 2, top
    sta $d01a
    lda #$1b
    sta $d011
    lda #0              ; one picture as a test: how long do the lines wait? SPARE is enough
    sta ticks
    cli
-   lda ticks
    cmp #2
    bcc -
-   lda $fffe           ; and to the end of that picture
    cmp #<bottom
    bne -
    sei
    lda steps
    clc
    adc period
    sec
    sbc #SPARE
    ldx #10
-   cpx $d012
    bne -
    pha
    jsr next_line
    tax
    pla
-   cpx $dc04           ; it has just been loaded: this one is for the next time
    ldx $dc04
    bcs -
    sta $dc04
-   cpx $dc04
    ldx $dc04
    bcs -
    lda period
    sta $dc04
    jsr find_target
    lda #0
    sta slips
    #irq_to 251, bottom
    rts

find_target:            ; what the timer shows MICROS after the start of a line
    jsr next_line
    sec
    sbc #MICROS
    bcs +
    adc period          ; + 1: carry is clear, so one more
    clc
    adc #1
+   sta target
    rts

next_line:              ; waits for the next raster line. a = the timer, exactly as in "line"
    lda $d012
-   cmp $d012
    beq -
    lda #$80            ; 1 MHz and back
    ldx #FAST
    sta TURBO
    stx TURBO
    lda $dc04
    rts

is_ntsc:                ; the highest raster line: 311 or 262
-   bit $d011
    bpl -
-   lda $d012
    cmp #$20
    bcs _pal
    bit $d011
    bmi -
    lda #1
    sta ntsc
_pal rts

sky_out:                ; the panorama into the REU, 256 bytes for a row: 160 columns and the first 40 again. Waits until there is an REU
    lda #0
    sta REU+6
    sta REU+8
    sta REU+9
    sta REU+10
    sta cnt
_row:
    ldx cnt
    stx REU+5
    lda #0
    sta REU+4
    lda #160
    jsr _part
    lda #40             ; its place in the REU goes on
    jsr _part
    inc cnt
    lda cnt
    cmp #7
    bne _row
    lda #<_test         ; the last one back
    sta REU+2
    lda #>_test
    sta REU+3
    lda #0
    sta REU+4
    lda #160
    sta REU+7
    lda #FETCH
    sta REU+1
    ldx #159
-   lda _test,x
    cmp sky_data + 960,x
    bne _none
    dex
    cpx #$ff
    bne -
    lda #<_texts
    sta REU+2
    lda #>_texts
    sta REU+3
    ldx #0
    stx REU+4
    ldx #8
    stx REU+5
    lda #9 * 28
    sta REU+7
    lda #STASH
    sta REU+1
    ldx #0              ; what the modes need
-   ldy #0
_c  lda _parts,x
    sta REU+2,y
    inx
    iny
    cpy #7
    bne _c
    lda #STASH
    sta REU+1
    cpx #_parts_end - _parts
    bne -
    ldx #79
-   lda row_text,x
    sta TEXT + 8 * 40,x
    dex
    bpl -
    jmp strips
_none:
    lda #$1b
    sta $d011
    ldx #39
-   lda _no_reu,x
    sta TEXT + 9 * 40,x
    dex
    bpl -
    jmp sky_out
_parts:                 ; from, page, how many
    .word row_text, $0900
    .byte 0
    .word 208
    .word high_from + OVER - $f000, $0a00
    .byte 0
    .word OVER_SIZE
    .word second_from, $0c00
    .byte 0
    .word OVER_SIZE
    .word SCALE, $0e00
    .byte 0
    .word 2 * LINES
    .word cold_from, $1000
    .byte 0
    .word COLD_SIZE
    .word load_from, $1200
    .byte 0
    .word COLD_SIZE
    .word record_from, $1400
    .byte 0
    .word COLD_SIZE
    .word scale_2, $0f00
    .byte 0
    .word 2 * LINES
    .word enter_from, $1600
    .byte 0
    .word COLD_SIZE
    .word use_from, $3800
    .byte 0
    .word COLD_SIZE
    .word rescue_from, $3a00
    .byte 0
    .word COLD_SIZE
    .word line_from, $3c00
    .byte 0
    .word COLD_SIZE
    .word arrive_from, $3e00
    .byte 0
    .word arrive_size
    .word result_from, $4000
    .byte 0
    .word COLD_SIZE
    .word words_from, $4200
    .byte 0
    .word words_size
    .word cup_from, $4400
    .byte 0
    .word COLD_SIZE
    .word standings_from, $4600
    .byte 0
    .word COLD_SIZE
    .word cup_words_from, $4800
    .byte 0
    .word COLD_SIZE
    .word whom_from, $4c00
    .byte 0
    .word COLD_SIZE
    .word cup_data, $4a00
    .byte 0
    .word cup_data_size
    .word lap_from, LAP_PAGE * 256
    .byte 0
    .word COLD_SIZE
    .word flash_from, FLASH_PAGE * 256
    .byte 0
    .word COLD_SIZE
    .word book_new, BOOK * 256
    .byte 0
    .word 512
    .word TILES, $2800
    .byte 0
    .word TILES_SIZE + 256
    .for i = 0, i < TRACKS, i += 1        ; what stands beside the road
    .word scenes_data + i * SCENE_SIZE, $2000 * i + $1a00
    .byte 2
    .word SCENE_SIZE
    .endfor
    .cerror * - _parts > 255
_parts_end
_part:                  ; a = how many
    sta REU+7
    ldx cnt
    lda _from_l,x
    sta REU+2
    lda _from_h,x
    sta REU+3
    lda #STASH
    sta REU+1
    rts
_from_l .byte <(sky_data + 160 * range(7))
_from_h .byte >(sky_data + 160 * range(7))
_no_reu .text "   SWITCH ON THE REU IN THE MENU        "
_test = $ee00           ; 160 bytes: behind the title in the file
_texts                  ; hud.asm
    .text "        FIRE - START        "
    .text "HOLD FIRE AND STEER - DRIFT "
    .text "          LAST LAP!         "
    .text "          NEW LAP!          "
    .text "           BOOST!           "
    .text "                            "
    .text "   STICK UP - USE IT        "
    .text "   WRONG WAY - TURN AROUND  "
    .text "FIRE JUST BEFORE GO - BOOST "

; The characters move by 0 to 7 pixels to the right, so at the left edge something is missing. Three sprites show the column before the first one:
; the last 8 of their 24 points, the others are behind the border. For each column 3 x 64 bytes in bank 1 of the REU
strips:
    lda #0
    sta li              ; the column that comes first on the screen
_column:
    lda li
    sec
    sbc #1
    bcs +
    lda #159
+   sta group
    ldx #0
    txa
-   sta _data,x
    inx
    bne -
    stx cnt             ; the sprite
_sprite:
    ldx cnt
    lda _firsts,x
    sta bw              ; the line
    lda _places,x
    sta bh
    lda #21
    sta bc
_line:
    lda bw              ; its row * 160 + column
    lsr
    lsr
    lsr
    tax
    clc
    lda _rows_l,x
    adc group
    sta ptr
    lda _rows_h,x
    adc #0
    sta ptr+1
    ldy #0
    lda (ptr),y
    sta ptr
    sty ptr+1           ; the character * 8 + line
    .for i = 0, i < 3, i += 1
    asl ptr
    rol ptr+1
    .endfor
    clc
    lda ptr
    adc #<CHARS
    sta ptr
    lda ptr+1
    adc #>CHARS
    sta ptr+1
    lda bw
    and #7
    tay
    lda (ptr),y         ; colours 2 and 3 change places: 3 is the one that differs from sprite to sprite
    lsr
    and #$55
    eor (ptr),y
    ldx bh
    sta _data,x
    inx
    inx
    inx
    stx bh
    inc bw
    dec bc
    bne _line
    inc cnt
    lda cnt
    cmp #3
    bne _sprite
    lda #<_data
    sta REU+2
    lda #>_data
    sta REU+3
    lda #0
    sta REU+4
    sta REU+7
    lda li
    sta REU+5
    lda #1
    sta REU+6
    sta REU+8
    lda #STASH
    sta REU+1
    inc li
    lda li
    cmp #160
    beq +
    jmp _column
+
    lda #0
    sta REU+6
    sta REU+8
    ldx #15
-   lda _y,x
    sta $d000,x
    dex
    bpl -
    ldx #2
-   lda _pointers,x
    sta TEXT + $3fd,x
    dex
    bpl -
    lda #$e0
    sta $d01c
    sta $d015
    lda #0
    sta $d010
    sta $d017
    sta $d01b
    sta $d01d
    lda #WHITE
    sta $d025
    lda #ROAD2
    sta $d026
    lda #YELLOW
    sta $d027 + 5
    lda #VIOLET
    sta $d027 + 6
    sta $d027 + 7
    rts
_firsts .byte STRIP_LINES
_places .byte 2, 66, 130
_rows_l .byte <(sky_data + 160 * range(7))
_rows_h .byte >(sky_data + 160 * range(7))
_pointers .byte STRIP_AT[0] / 64, STRIP_AT[1] / 64, STRIP_AT[2] / 64
_y  .byte 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 50 + STRIP_LINES[0], 0, 50 + STRIP_LINES[1], 0, 50 + STRIP_LINES[2]
_data = $ef00

title_out:              ; the title into the REU. In the file it lies under the I/O, so page by page through another place
    lda #TITLE_PAGE
    sta cnt
_page:
    lda #$34
    sta $01
    ldx #0
_a  lda title_from,x
    sta book_at,x
    inx
    bne _a
    lda #$35
    sta $01
    inc _a+2
    lda cnt
    ldx #1
    ldy #STASH
    jsr book_move
    inc cnt
    lda cnt
    cmp #TITLE_PAGE + (TITLE_SIZE + 255) / 256
    bne _page
    rts
book_move:              ; a = page in the REU, x = how many pages from or to book_at, y = what to do
    sta REU+5
    stx REU+8
    lda #<book_at
    sta REU+2
    lda #>book_at
    sta REU+3
    lda #0
    sta REU+4
    sta REU+6
    sta REU+7
    sty REU+1
    rts
book_at = $ee00         ; free until unpack.asm

book_in:                ; the names and records that were saved, if there are any (book.asm)
    lda UCI_DATA
    cmp #$c9
    bne _none
    ldy #0
    jsr _command
    ldy #_read - _bytes
    jsr _command
    ldy #_close - _bytes
    jsr _command
    lda #BOOK_READ
    ldx #2
    ldy #FETCH
    jsr book_move
    ldx #3              ; is all of it there?
-   lda book_at,x
    cmp book_new,x
    bne _none
    lda book_at + 508,x
    cmp book_new,x
    bne _none
    dex
    bpl -
    lda #BOOK
    ldx #2
    ldy #STASH
    jsr book_move
    lda book_at + B_WHO     ; the rivals are as fast as when he played last
    cmp #PEOPLE
    bcs _none
    tay
    ldx #CRAFTS - 1
-   lda speeds,x
    clc
    adc book_at + B_LEVEL,y
    sta speeds,x
    dex
    bpl -
_none:
    rts
_command:               ; y = which one, up to $ff. Waits for the answer and leaves it unread
-   lda _bytes,y
    bmi +
    sta UCI_DATA
    iny
    bne -               ; always
+   lda #1
    sta UCI_CONTROL
    ldx #0
    ldy #0
    lda #10             ; more than a second
    sta cnt
-   lda UCI_CONTROL
    and #$30
    cmp #$20
    beq +
    inx
    bne -
    iny
    bne -
    dec cnt
    bne -
    rts
+   lda #2
    sta UCI_CONTROL
    ldy #0
-   lda UCI_CONTROL
    and #$32
    beq +
    iny
    bne -
+   rts
_bytes  .byte 1, 2, 1   ; open, to read
    .enc "ascii"
    .text "/Flash/tarnrace.sav"
    .enc "race"
    .byte $ff
_read   .byte 1, $21, 0, BOOK_READ, 0, 0, 0, 2, 0, 0, $ff
_close  .byte 1, 3, $ff
book_new:               ; nobody has played yet
    .enc "ascii"
    .text "TRN1"
    .enc "race"
    .byte $ff, 0, 0, 0
    .fill 8 * PEOPLE, 10
    .for i = 0, i < 3, i += 1
    .fill 3 * PEOPLE * TRACKS, $ff
    .fill B_NEXT - B_CUP, 0
    .endfor
    .fill 3 * PEOPLE * TRACKS, $ff
    .fill book_new + 508 - *, 0
    .enc "ascii"
    .text "TRN1"
    .enc "race"
    .include "unpack.asm"
