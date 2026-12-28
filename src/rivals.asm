; The three rivals: they steer towards the next point of the way, push each other, and stay near the player. And who is where.

NEAR_US = 20            ; a point of the way is passed so near, 4 texels
NEAR_RIVAL = 13         ; they would cut the corners
AHEAD_N = 6             ; so many points may be left out: enough for the jump over the lagoon
RIVAL_TURN = $01c0

offset .byte 0, 6, 12, 18

grid:                   ; everybody behind the line
    ldx #3
-   ldy offset,x
    lda _x,x
    sta pos_x+2,y
    lda _y,x
    sta pos_y+2,y
    lda #0
    sta r_yaw_l,x
    sta r_yaw_h,x
    sta r_speed_l,x
    sta r_speed_h,x
    dex
    bpl -
    lda #4
    sta place
    rts
_x  .byte 46, 34, 46, 34
_y  .byte START_LINE + 20, START_LINE + 5, START_LINE + 10, START_LINE + 15

rivals:                 ; a step
    lda #3
    sta who
-   jsr advance
    ldx who
    beq +
    jsr rival
    dec who
    bpl -               ; always
+   jsr touching
; ---- the places
    ldx #3
-   ldy round,x         ; how far each is
    lda nxt,x
    cpy #0
    beq _k
_m  clc
    adc #WAY_N
    dey
    bne _m
_k  sta key_h,x
    ldy nxt,x
    lda offset,x
    tax
    sec
    lda pos_x+2,x
    sbc way_x,y
    bcs +
    eor #$ff
+   sta wa
    sec
    lda pos_y+2,x
    sbc way_y,y
    bcs +
    eor #$ff
+   clc
    adc wa
    bcc +
    lda #$ff
+   eor #$ff
    ldx cnt_k
    sta key_l,x
    dex
    stx cnt_k
    bpl -
    lda #3
    sta cnt_k
    lda state           ; after the finish it stays
    cmp #2
    bne _r
    ldy #1
    ldx #3
-   lda key_l
    cmp key_l,x
    lda key_h
    sbc key_h,x
    bcs +
    iny
+   dex
    bne -
    sty place
_r  rts
cnt_k .byte 3

advance:                ; is one of the next points of "who" near? Then the one behind it is the next
    ldx who
    ldy #NEAR_US
    lda nxt,x
    cpx #0
    beq +
    ldy #NEAR_RIVAL
+   sty wa
    asl wa
    sty wb
    tay
    lda offset,x
    tax
    lda #AHEAD_N
    sta cnt
_try:
    sec
    lda pos_x+2,x
    sbc way_x,y
    clc
    adc wb
    cmp wa
    bcs _no
    sec
    lda pos_y+2,x
    sbc way_y,y
    clc
    adc wb
    cmp wa
    bcc _found
_no iny
    cpy #WAY_N
    bne +
    ldy #0
+   dec cnt
    bne _try
    rts
_found:
    iny
    cpy #WAY_N
    bne +
    ldy #0
+   ldx who
    tya
    cmp nxt,x
    sta nxt,x
    bcs +
    inc round,x
+   rts

rival:                  ; x = who
    ldy nxt,x
    lda way_x,y
    clc
    adc _aside_x,x
    sta wa+1
    lda way_y,y
    clc
    adc _aside_y,x
    sta wb+1
    lda #0
    sta wa
    sta wb
    cpx #3              ; this one likes to push: it steers at us when we are near, on the road
    bne +
    ldy surface
    bne +
    lda key_h
    sbc key_h+3
    cmp #2
    bcs +
    mov wa, pos_x+1
    mov wb, pos_y+1
+   lda offset,x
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
    clc
    lda r_yaw_l,x
    adc wa
    sta r_yaw_l,x
    lda r_yaw_h,x
    adc wa+1
    sta r_yaw_h,x
    sec                 ; who is far in front goes slower, who is far behind faster
    lda key_h,x
    sbc key_h
    tay
    lda _speeds,x
    cpy #$80
    bcs _behind
    cpy #3
    bcc +
    sbc #14
    cpy #6
    bcc +
    sbc #22
    bne +               ; always
_behind:
    cpy #256 - 2
    bcs +
    adc #18
+   sec
    sbc sign
    cmp r_speed_h,x
    beq _go
    bcc _slower
    lda r_speed_l,x
    adc #$80 - 1
    sta r_speed_l,x
    lda r_speed_h,x
    adc #1
    sta r_speed_h,x
    bne _go             ; always
_slower:
    dec r_speed_h,x
_go lda r_speed_l,x
    sta arg
    lda r_speed_h,x
    sta arg+1
    lda offset,x
    tax
    jmp go
_speeds = * - 1
    .byte 176, 168, 172
_aside_x = * - 1
    .byte 4, 256 - 4, 0
_aside_y = * - 1
    .byte 4, 256 - 4, 2
