; We in the wrong direction, and out of the water

LOST = 100              ; steps in the water until we are put back
WRONG_N = 45            ; steps away from the next point until we are told

wrong   .byte 0         ; steps
wet     .byte 0

guide:                  ; a step
    ldx nxt
    lda #0
    sec
    sbc pos_x+1
    sta delta
    lda way_x,x
    sbc pos_x+2
    sta delta+1
    lda #0
    sec
    sbc pos_y+1
    sta delta+2
    lda way_y,x
    sbc pos_y+2
    sta delta+3
    mov ang, yaw
    jsr direction
    jsr turn_in
    lda ahead+1
    bpl _right
    lda spun
    bne _right
    lda wrong
    cmp #WRONG_N + 1
    bcs +
    inc wrong
    bne +               ; always
_right:
    lda #0
    sta wrong
+   lda surface
    cmp #2
    bne _dry
    lda lift+1
    bne _r
    inc wet
    lda wet
    cmp #LOST
    bne _r
    ldy nxt             ; onto the point before the next one, looking at the next one
    dey
    bpl +
    ldy #WAY_N - 1
+   lda way_x,y
    sta pos_x+2
    lda way_y,y
    sta pos_y+2
    lda #0
    sta pos_x+1
    sta pos_y+1
    sta speed+1
    sta drift
    sta charge
    sta boost
    sta turn
    sta turn+1
    lda #200            ; each time it turns a little
    sta wet
-   ldx #0
    ldy nxt
    lda way_x,y
    sta wa+1
    lda way_y,y
    sta wb+1
    stx wa
    stx wb
    jsr steer_to
    dec wet
    bne -
    lda r_yaw_l
    sta yaw
    sta course
    sta look
    lda r_yaw_h
    sta yaw+1
    sta course+1
    sta look+1
    lda #30             ; it falls from above
    sta lift+1
    lda #2
    jmp sound_on
_dry:
    lda #0
    sta wet
_r  rts
