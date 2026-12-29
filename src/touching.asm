; Lies where there is room

TOUCH = 3               ; 4 texels
PUSH_BY = 48

touching:               ; each pair. Those that are too near push each other away
    lda #CRAFTS - 1
    sta who
_a  lda who
    sta cnt
_b  dec cnt
    bpl +
    dec who
    bne _a
    rts
+
    ldx who
    ldy cnt
    lda above,x          ; one of them is in the air
    ora above,y
    bne _b
    lda offset,y
    tay
    lda offset,x
    tax
    sec
    lda pos_x+1,x
    sbc pos_x+1,y
    lda pos_x+2,x
    sbc pos_x+2,y
    sta wa
    clc
    adc #TOUCH
    cmp #2 * TOUCH
    bcs _b
    lda pos_y+1,x
    cmp pos_y+1,y
    lda pos_y+2,x
    sbc pos_y+2,y
    sta wb
    clc
    adc #TOUCH
    cmp #2 * TOUCH
    bcs _b
    lda wa
    jsr push
    lda wb
    inx
    inx
    inx
    jsr push
    tya
    tax
    lda wa
    eor #$ff
    jsr push
    inx
    inx
    inx
    lda wb
    eor #$ff
    jsr push
    lda split
    cmp cnt
    bcc _c
    lda #1              ; one of them are we
    sta sound
    lda #4
    sta sound_t
    ldx who
    ldy cnt
    lda rush,y          ; with the boost it is the other one who loses
    bne _ram
    cpx split
    bne +
    lda rush,x
    beq +
    ldx cnt
_ram:
    lda r_speed_h,x     ; in each step, so not below a half of this
    cmp #100
    bcc _c
    lsr r_speed_h,x
    bne _c              ; always
+   jsr _slow           ; else both, a little
    ldx cnt
    jsr _slow
_c  jmp _b
_slow:
    lda r_speed_h,x
    cmp #90
    bcc +
    dec r_speed_h,x
+   rts
push:                   ; the place x a little to where the sign of a says
    asl
    bcs +
    lda pos_x+1,x
    adc #PUSH_BY
    sta pos_x+1,x
    bcc _r
    inc pos_x+2,x
_r  rts
+   lda pos_x+1,x
    sbc #PUSH_BY
    sta pos_x+1,x
    bcs _r
    dec pos_x+2,x
    rts
