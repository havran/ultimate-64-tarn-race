; Lies where there is room

TOUCH = 3               ; 4 texels
PUSH_BY = 48

touching:               ; each pair. Those that are too near push each other away
    lda #3
    sta who
_a  lda who
    sta cnt
_b  dec cnt
    bmi _next
    bne +
    lda lift+1          ; we are in the air
    bne _next
+   ldx who
    ldy cnt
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
    lda cnt
    bne _b
    lda #1              ; one of them are we
    sta sound
    lda #4
    sta sound_t
    ldx who
    lda boost
    beq +
    lsr r_speed_h,x     ; with the boost it is the other one who loses
    bpl _b              ; always
+   lda speed+1
    cmp #90
    bcc _b
    dec speed+1
    dec speed+1
    bne _b              ; always
_next:
    dec who
    beq +
    jmp _a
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
