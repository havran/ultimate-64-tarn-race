; Lies where there is room

steer_to:                ; x = who. It turns towards wa, wb and x stays. sn, cs: where it looked before
    jsr bearing
    mov wa, aside       ; how much it turns
    ldy #3
    jsr halve
    ldx #0
    stx sign            ; slower in a sharp curve
    lda ahead+1
    bmi _sharp
    lda wa+1
    clc
    adc #2
    cmp #4
    bcc _turn
_sharp:
    ldx #28
    stx sign
    lda #<RIVAL_TURN
    ldy #>RIVAL_TURN
    bit aside+1
    bpl +
    lda #<-RIVAL_TURN
    ldy #>-RIVAL_TURN
+   sta wa
    sty wa+1
_turn:
    ldx who
    cpx #CRAFTS
    bcc +
    asl wa              ; a shot
    rol wa+1
+   clc
    lda r_yaw_l,x
    adc wa
    sta r_yaw_l,x
    lda r_yaw_h,x
    adc wa+1
    sta r_yaw_h,x
    rts
