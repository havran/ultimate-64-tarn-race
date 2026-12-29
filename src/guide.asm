; We in the wrong direction, and out of the water

LOST = 100              ; steps in the water until we are put back
TOO_LATE = 250          ; steps without a new point of the way until the same
WRONG_N = 45            ; steps away from the next point until we are told

guide:                  ; a step
    ldy nxt
    jsr to_point
    ldx #0
    jsr bearing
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
+   inc late            ; a cut to another part of the road, or stuck: back to the point that is missing
    lda late
    cmp #TOO_LATE
    bcs _back
    lda surface
    cmp #2
    bne _dry
    lda lift+1
    bne _r
    inc wet
    lda wet
    cmp #LOST
    bne _r
_back:
    lda #0
    sta late
    lda #$3a            ; rescue.asm
    jmp event
_dry:
    lda #0
    sta wet
_r  rts

to_point:               ; y = a point of the way -> wa, wb. x stays
    lda way_x,y
    sta wa+1
    lda way_y,y
    sta wb+1
    lda #0
    sta wa
    sta wb
    rts

bearing:                ; x = who -> ahead, aside: where wa, wb is, seen from it; sn, cs: where it looks
    lda offset,x
    tay
    sec
    lda wa
    sbc pos_x+1,y
    sta delta
    lda wa+1
    sbc pos_x+2,y
    sta delta+1
    sec
    lda wb
    sbc pos_y+1,y
    sta delta+2
    lda wb+1
    sbc pos_y+2,y
    sta delta+3
    lda r_yaw_l,x
    sta ang
    lda r_yaw_h,x
    sta ang+1
    jsr direction
    jsr turn_in
    rts
