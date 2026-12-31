; Behind the finish: who came when, at the place of the sky, while the race goes on below, as in the 3D race for 64 MHz (../../src/arrive.asm). The columns are those of the table (../src/table.asm),
; which comes 2.5 s after the last one, or with fire. The eight rows take the line of the sea too: at_late in irq.asm

ROWS_STAY = 125         ; steps: 2.5 s
arrivals:               ; in each step (pilot in ../src/race.asm)
    lda rows_on
    bne _next
    inc rows_on
    ldx #160            ; the mountains go
-   lda #10
    sta MATRIX - 1,x
    sta MATRIX - 1 + 160,x
    lda #1
    sta $d800 - 1,x
    sta $d800 - 1 + 160,x
    dex
    bne -
    ldx #1
    jmp sky_is
_next:
    ldx rows_n
    cpx #CRAFTS
    bne +
    rts
+   lda #255            ; who is the next one? First those that were here before us, then we, then the others, by their times
    sta who
    sta la
    sta la+1
    sta lb
    ldx #CRAFTS - 1
_who:
    lda bit_of,x
    and rowed
    bne _not
    ldy #0
    lda before,x
    bne +
    iny
    txa
    beq +
    iny
+   sty lb+1
    lda home_h,x
    cmp #$ff
    beq _not            ; not here yet
    lda la              ; as soon as the best one so far? Then the one with the lower number is the first, as in the table
    cmp home_l,x
    lda la+1
    sbc home_h,x
    lda lb
    sbc lb+1
    bcc _not
    lda home_l,x
    sta la
    lda home_h,x
    sta la+1
    lda lb+1
    sta lb
    stx who
_not:
    dex
    bpl _who
    lda who
    bmi _later
    sec                 ; a rival is asked only in each fourth step: could somebody have been here before this one?
    lda clock
    sbc la
    tax
    lda clock+1
    sbc la+1
    bne +
    cpx #4
    bcs +
_later:
    rts
+   lda lb              ; the time of a rival can be wrong by two steps: behind us it is not less than ours
    cmp #2
    bne +
    lda la
    cmp home_l
    lda la+1
    sbc home_h
    bcs +
    lda home_l
    sta la
    lda home_h
    sta la+1
+   ldx rows_n
    lda _low,x          ; its row
    sta wa
    sta wb
    lda _high,x
    sta wa+1
    clc
    adc #>($d800 - MATRIX)
    sta wb+1
    inx
    stx rows_n
    txa
    ldy #2
    sta (wa),y
    ldx who
    lda bit_of,x
    ora rowed
    sta rowed
    lda craft_colours,x
    ldy #4
    sta (wb),y
    iny
    sta (wb),y
    cpx #0
    bne _squares
-   iny                 ; we: all of the line
    sta (wb),y
    cpy #37
    bne -
    ldy #2
    sta (wb),y
_squares:
    lda #42
    ldy #4
    sta (wa),y
    iny
    sta (wa),y
    lda #<names_8        ; the name; ours is in the book
    ldy #>names_8
    cpx #0
    bne +
    ldx BOOK_AWAY + 4
    beq +
    lda #<(BOOK_AWAY + 8)
    ldy #>(BOOK_AWAY + 8)
+   sta ptr
    sty ptr+1
    txa
    asl
    asl
    asl
    adc ptr
    bcc +
    inc ptr+1
+   sec
    sbc #7              ; y starts with 7
    sta ptr
    bcs +
    dec ptr+1
+   ldy #7
-   lda (ptr),y
    sta (wa),y
    iny
    cpy #15
    bne -
    ldy #17
    ldx rows_n
    dex
    bne _behind
    lda la              ; the first one
    sta win_t
    lda la+1
    sta win_t+1
    jmp _clock
_behind:
    jsr _clock
    lda #44             ; the others: how much later
    ldy #28
    sta (wa),y
    iny
    sec
    lda la_
    sbc win_t
    sta la
    lda la_+1
    sbc win_t+1
    sta la+1
_clock:                 ; la: steps, 1/50 second -> 0:00.00 at (wa),y
    lda la
    sta la_
    lda la+1
    sta la_+1
    lda #<3000
    ldx #>3000
    jsr _in_it
    txa
    sta (wa),y
    lda #37
    jsr _sign
    lda #50
    ldx #0
    jsr _in_it
    txa
    jsr _two
    lda #38
    jsr _sign
    lda la
    asl
_two:
    ldx #0
-   cmp #10
    bcc +
    sbc #10
    inx
    bcs -               ; always
+   pha
    txa
    jsr _sign
    pla
_sign:
    iny
    sta (wa),y
    rts
_in_it:                 ; how often a + 256 * x is in la: x. The rest stays there
    sta wc
    stx wc+1
    ldx #0
-   sec
    lda la
    sbc wc
    pha
    lda la+1
    sbc wc+1
    bcc +
    sta la+1
    pla
    sta la
    inx
    bne -               ; always
+   pla
    rts
_low    .byte <range(MATRIX, MATRIX + 320, 40)
_high   .byte >range(MATRIX, MATRIX + 320, 40)
names_8  .text "YOU     CINDER  BRINE   THISTLE SULPHUR GLACIER CORAL   LICHEN  "
la_     .word 0

sky_is:                 ; x = 0: the mountains, 1: text. The interrupts have their values in the code
    php
    sei
    lda _fine_l,x
    sta fine_at+1
    lda _fine_h,x
    sta fine_at+2
    lda _number,x
    sta number_at+1
    lda _line,x
    sta ground_at+1
    lda _ram,x
    sta ground_v+1
    lda _rom,x
    sta ground_v_2+1
    lda t_high
    ldy t_low
    cpx #0
    beq +
    lda #0
    tay
+   sta is_high+1
    sty is_low+1
    plp
    rts
_fine_l .byte <now_fine, <text_fine
_fine_h .byte >now_fine, >text_fine
_number .byte NUMBER_Y, 0       ; nobody sees the big number there: our place is in the rows
_line   .byte GROUND_LINE, rings.GROUND_TOP - 4
_ram    .byte <ground_ram, <late_ram
_rom    .byte <ground_rom, <late_rom
text_fine .byte 0
