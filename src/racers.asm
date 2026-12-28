; All hovercraft into the picture, the farthest first

turn_in:                ; delta, seen in the direction sn, cs -> ahead, aside
    ldx #0
    ldy #0
    tya
    jsr _part
    mov ahead, res
    ldx #2
    ldy #1
    lda #$80
    jsr _part
    #add16 ahead, res
    ldx #0
    ldy #1
    txa
    jsr _part
    mov aside, res
    ldx #2
    ldy #0
    tya
    jsr _part
    #add16 aside, res
    rts
_part:                  ; delta + x times sine (y = 0) or cosine (1), a = $80: negative -> res
    eor delta+1,x
    eor sn_s,y
    sta sign
    lda delta,x
    sta arg
    lda delta+1,x
    sta arg+1
    bpl +
    #neg arg
+   lda sn,y
    sta fac
    jsr mul
    bit sign
    bpl +
    #neg res
+   rts

divide:                 ; wa / wb -> wa
    lda #0
    sta res
    sta res+1
    ldx #16
-   asl wa
    rol wa+1
    rol res
    rol res+1
    lda res
    cmp wb
    tay
    lda res+1
    sbc wb+1
    bcc +
    sta res+1
    tya
    sbc wb
    sta res
    inc wa
+   dex
    bne -
    rts

racers:
    ldx #3
    stx who
_where:                 ; how far are the rivals
    ldx who
    lda offset,x
    tax
    sec
    lda pos_x+1,x
    sbc view_x
    sta delta
    lda pos_x+2,x
    sbc view_x+1
    sta delta+1
    sec
    lda pos_y+1,x
    sbc view_y
    sta delta+2
    lda pos_y+2,x
    sbc view_y+1
    sta delta+3
    jsr turn_in
    ldx who
    lda ahead+1
    cmp #6              ; too near or behind the camera, too far away
    bcc +
    cmp #$80
    bcc ++
+   lda #0
+   sta far_h,x
    lda ahead
    sta far_l,x
    lda aside
    sta side_l,x
    lda aside+1
    sta side_h,x
    dec who
    bne _where
    lda #<OWN_FAR
    sta far_l
    lda #>OWN_FAR
    sta far_h
_again:                 ; the farthest that is left
    lda #0
    sta wa
    sta wa+1
    ldx #3
-   lda wa
    cmp far_l,x
    lda wa+1
    sbc far_h,x
    bcs +
    lda far_l,x
    sta wa
    lda far_h,x
    sta wa+1
    stx who
+   dex
    bpl -
    lda wa+1
    bne +
    rts
+   ldx who
    lda #0
    sta far_h,x
    sta far_l,x
    jsr colours
    lda r_yaw_h,x       ; from which side -> picture 0 to 4, and turned round or not
    cpx #0
    bne +
    lda yaw+1
+   sec
    sbc look+1
    ldy #0
    cmp #$80
    bcc +
    eor #$ff
    ldy #63
+   sty d_flip
    ldx #4
-   cmp _sides,x
    bcs +
    dex
    bpl -
+   txa
    asl
    asl
    asl
    asl
    asl
    sta d_first
    lda who
    bne _rival
    jsr shadow
    lda #115
    sta wb
    jsr size
    lda #128
    sta d_left
    lda #0
    sta d_left+1
    sec
    lda #CRAFT_LINE
    sbc lift+1
    bcs +
    lda #0
+   ldy boost           ; it shakes a little
    beq +
    sta wa
    jsr random
    and #1
    adc wa
+   sta d_top
    jsr draw
    jsr sparks
    jmp _again
_rival:
    ldy #4              ; line of the ground = 4608 / distance
    jsr halve
    lda wa
    sta wb
    lda wa+1
    sta wb+1
    lda #>18432
    sta wa+1
    lda #<18432
    sta wa
    jsr divide
    lda wa
    sta wb
    ldx who             ; the middle: 160 + aside * line / 1536
    lda side_l,x
    sta arg
    lda side_h,x
    sta arg+1
    sta sign
    bpl +
    #neg arg
+   lda wb
    sta fac
    jsr mul
    mov arg, res
    lda #171
    sta fac
    jsr mul
    lsr res+1
    ror res
    lsr res+1
    ror res
    bit sign
    bpl +
    #neg res
+   clc
    lda res
    adc #160
    sta d_left
    lda res+1
    adc #0
    sta d_left+1
    lda wb              ; the upper line
    pha
    jsr size
    lda d_wide
    lsr
    sta wa
    sec
    lda d_left
    sbc wa
    sta d_left
    bcs +
    dec d_left+1
+   lda d_high          ; 7 / 8 of it is above the ground
    lsr
    lsr
    lsr
    sta wa
    clc
    pla
    sbc #7              ; and the carry: the horizon is at 8
    clc
    adc wa
    sec
    sbc d_high
    bcs +
    lda #0
+   sta d_top
    cmp #LINES
    bcs _hidden
    clc                 ; not below the picture
    adc d_high
    cmp #LINES
    bcc +
    lda #LINES - 1
    sbc d_top
    sta d_high
+   jsr draw
_hidden:
    jmp _again
_sides .byte 0, 4, 12, 34, 84

size:                   ; wb = line of the ground below the horizon -> d_step, rows, d_high (- 1), d_wide
    lda #0
    sta wb+1
    lda #<29491
    sta wa
    lda #>29491
    sta wa+1
    jsr divide
    mov d_step, wa
    lsr wa+1
    ror wa
    ldx #0
-   lda wa+1
    cmp #32
    bcs +
    ora #2 * LINES
    sta rows,x
    #add16 wa, d_step
    inx
    bne -               ; always
+   txa
    asl
    sta d_wide
    dex
    stx d_high
    rts

colours:                ; x = who -> tint_l, tint_r. x stays
    ldy #15
-   tya
    sta tint_l,y
    dey
    bpl -
    lda _orange,x
    sta tint_l + ORANGE
    lda _yellow,x
    sta tint_l + YELLOW
    lda _blue,x
    sta tint_l + BLUE
    ldy #15
-   lda tint_l,y
    asl
    asl
    asl
    asl
    sta tint_r,y
    dey
    bpl -
    rts
_orange .byte ORANGE, RED, TEAL, VIOLET
_yellow .byte YELLOW, ORANGE, AQUA, PINK
_blue   .byte BLUE, INK, BLUE, INK

random:                 ; -> a
    lda seed
    asl
    rol seed+1
    bcc +
    eor #$2d
+   sta seed
    eor seed+1
    rts

