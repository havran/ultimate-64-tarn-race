; The title: which track, and how it looks from above. And what the other text screens need too

QUADS = 44              ; characters of the logo: 16 with a quarter of a character for each bit
LOGO_AT = SCREEN_A + 40 + 6
LIST_AT = SCREEN_A + 40 * 9 + 2
CARD_AT = SCREEN_A + 40 * 7 + 22
TITLE_18 = ((SCREEN_A & $3fff) / $400) << 4 | ((TITLE_CHARS & $3fff) / $800) << 1

print .macro            ; text
    lda #<\1
    ldx #>\1
    jsr print_it
    .endm
at .macro               ; row, column, colour: before a text
    .word SCREEN_A + 40 * \1 + \2
    .byte \3
    .endm

title:
    lda #$18            ; multicolour, but not where the colour is below 8
    jsr text_screen
    jsr logo
    #print title_words
    lda cup
    beq +
    lda #TRACKS
    bne _set            ; always
+   lda track
_set:
    sta chosen
_new:
    jsr show_card
_colours:
    ldx #4              ; the lines of the list
-   stx cnt
    lda line_l,x
    sta ptr
    lda line_h,x
    sta ptr+1
    lda #7
    ldy #42
    cpx chosen
    beq +
    lda #3
    ldy #10
+   sta wa
    tya
    ldy #0
    sta (ptr),y
    lda ptr+1
    clc
    adc #>$d800 - SCREEN_A
    sta ptr+1
    lda wa
    ldy #17
-   sta (ptr),y
    dey
    bpl -
    ldx cnt
    dex
    bpl --
_wait:
    jsr next_frame
    jsr read_joy
    lda press
    bne _start
    lda joy
    and #3
    tay
    eor upped
    sty upped
    beq _wait
    ldx chosen
    tya
    beq _wait
    lsr
    bcs _up
    inx
    cpx #TRACKS + 1
    bcc +
    ldx #0
+   stx chosen
    jmp _new
_up dex
    bpl +
    ldx #TRACKS
+   stx chosen
    jmp _new
_start:
    ldx #0
    lda chosen
    cmp #TRACKS
    bne +
    txa                 ; the cup
    ldy #CRAFTS - 1
-   sta points,y
    dey
    bpl -
    inx
+   sta track
    stx cup
loading:                ; the next thing is a race
    #print ready_words
    rts
title_words:
    #at 5, 6, 5
    .text "HOVERCRAFT ON A MELTING MOON"
    .byte $ff
    #at 9, 4, 1
    .text "LAGOON LOOP"
    .byte $ff
    #at 11, 4, 1
    .text "NIGHT CROSSING"
    .byte $ff
    #at 13, 4, 1
    .text "THE FURNACE"
    .byte $ff
    #at 15, 4, 1
    .text "THE LONG THAW"
    .byte $ff
    #at 17, 4, 1
    .text "CUP - ALL FOUR"
    .byte $ff
    #at 20, 2, 1
    .text "FIRE   HOP - DRIFT"
    .byte $ff
    #at 21, 2, 1
    .text "UP     USE THE ITEM"
    .byte $ff
    #at 22, 2, 1
    .text "DOWN   BRAKE"
    .byte $ff
    #at 24, 7, 7
    .text "JOYSTICK 2 - FIRE - START"
    .byte $ff, 0, 0
ready_words:
    #at 24, 7, 7
    .text "       GET READY!        "
    .byte $ff, 0, 0
line_l .for i = 0, i < 5, i += 1
    .byte <(LIST_AT + 80 * i)
    .endfor
line_h .for i = 0, i < 5, i += 1
    .byte >(LIST_AT + 80 * i)
    .endfor
chosen  .byte 0

text_screen:            ; an empty one with our letters. a: $d016
    sei
    sta $d016
    ldx #0
    stx $d01a
    stx $d015
    stx $d020
    stx $d021
    stx upped
    inx
    stx fired           ; as if it was held: a new press is needed
    lda #$0b
    sta $d011
    lda $dd00
    and #$fc
    ora #2              ; the VIC sees $4000 to $7fff
    sta $dd00
    lda #TITLE_18
    sta $d018
    jsr silence
    ldx #0
-   lda #10
    sta SCREEN_A,x
    sta SCREEN_A+$100,x
    sta SCREEN_A+$200,x
    sta SCREEN_A+$2e8,x
    lda LETTERS,x
    sta TITLE_CHARS,x
    lda LETTERS + 8 * QUADS - $100,x
    sta TITLE_CHARS + 8 * QUADS - $100,x
    inx
    bne -
    ldx #0              ; the quarters
-   txa
    lsr
    lsr
    lsr                 ; bit 0, 1: the upper half, 2, 3: the lower
    ldy #0
    sty wa
    pha
    txa
    and #4
    beq +
    pla
    lsr
    lsr
    pha
+   pla
    lsr
    bcc +
    ldy #$f0
+   sty wa
    lsr
    bcc +
    lda wa
    ora #$0f
    sta wa
+   lda wa
    sta TITLE_CHARS + 8 * QUADS,x
    inx
    bpl -
    lda #$1b
    sta $d011
    rts

print_it:               ; a, x: the texts, each: where, colour, characters, $ff. The last one begins with 0, 0
    sta ptr
    stx ptr+1
_one:
    ldy #1
    lda (ptr),y
    beq _r
    sta wa+1
    clc
    adc #>$d800 - SCREEN_A
    sta wb+1
    dey
    lda (ptr),y
    sec
    sbc #3              ; as many as the characters are behind the beginning
    sta wa
    sta wb
    bcs +
    dec wa+1
    dec wb+1
+   ldy #2
    lda (ptr),y
    sta wc
-   iny
    lda (ptr),y
    bmi +
    sta (wa),y
    lda wc
    sta (wb),y
    bne -               ; always
+   tya
    sec
    adc ptr
    sta ptr
    bcc _one
    inc ptr+1
    bcs _one            ; always
_r  rts

next_frame:
    lda #251
-   cmp $d012
    beq -
-   cmp $d012
    bne -
    rts

logo:                   ; "TARN RACE" with letters of 3 x 4 characters
    lda #0
    sta who
_letter:
    ldx who
    lda _name,x
    sta ptr             ; 8 * its number
    lda #0
    asl ptr
    asl ptr
    rol
    asl ptr
    rol
    adc #>LETTERS
    sta ptr+1
    lda #0
    sta cnt             ; the row
_row:
    lda cnt
    asl
    tay
    lda (ptr),y         ; two lines of points: six bits, from bit 7 on
    sta wa
    iny
    lda (ptr),y
    sta wb
    ldy cnt
    ldx who
    lda _rows_l,y
    clc
    adc _columns,x
    sta wc
    lda #>LOGO_AT
    adc #0
    sta wc+1
    ldy #0
-   lda #0              ; a character of it: bits 0, 1 upper left and right, 2, 3 lower
    asl wa
    bcc +
    ora #1
+   asl wa
    bcc +
    ora #2
+   asl wb
    bcc +
    ora #4
+   asl wb
    bcc +
    ora #8
+   clc
    adc #QUADS
    sta (wc),y
    iny
    cpy #3
    bne -
    lda wc+1
    adc #>$d800 - SCREEN_A - $100 ; the carry is set
    sta wc+1
    ldx cnt
    lda _tones,x
    ldy #2
-   sta (wc),y
    dey
    bpl -
    inc cnt
    lda cnt
    cmp #4
    bne _row
    inc who
    lda who
    cmp #9
    bne _letter
    rts
_name   .text "TARN RACE"
_columns .byte range(0, 27, 3)
_rows_l .byte range(<LOGO_AT, <LOGO_AT + 160, 40)
    .cerror (>(LOGO_AT + 160)) != (>LOGO_AT)
_tones  .byte 1, 3, 3, 6

show_card:              ; the small map of the track that is chosen
    lda #<SCREEN_B
    sta u_to
    lda #>SCREEN_B
    sta u_to+1
    ldy chosen
    cpy #TRACKS
    bne +
    ldy #0
+   sty wb
    ldx _card_h,y
    lda _card_l,y
    jsr unpack
    lda #1              ; unpack has used the places of these
    sta fired
    jsr read_joy
    lda joy
    and #3
    sta upped
    jsr next_frame
    lda #$0b            ; not while it changes
    sta $d011
    lda wb
    asl
    asl
    tay
    lda _looks+1,y
    sta $d022
    lda _looks+2,y
    sta $d023
    ldx #0
-
    .for i = 0, i < 5, i += 1
    lda SCREEN_B + $100 * (i + 1),x
    sta TITLE_CHARS + 8 * CARD_CHARS + $100 * i,x
    .endfor
    inx
    bne -
    lda #<CARD_AT
    sta ptr
    sta wa
    lda #>CARD_AT
    sta ptr+1
    clc
    adc #>$d800 - SCREEN_A
    sta wa+1
    ldx #0
_row:
    ldy #0
-   lda SCREEN_B,x
    sta (ptr),y
    lda #9              ; the line: white, with many colours
    sta (wa),y
    inx
    iny
    cpy #16
    bne -
    txa
    beq _done
    clc
    lda ptr
    adc #40
    sta ptr
    sta wa
    bcc _row
    inc ptr+1
    inc wa+1
    bcs _row            ; always
_done:
    lda #$1b
    sta $d011
    rts
_card_l .byte <card_1, <card_2, <card_3, <card_4
_card_h .byte >card_1, >card_2, >card_3, >card_4
_looks  .byte LOOKS
