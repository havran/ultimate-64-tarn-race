; The three rivals: they steer towards the next point of the way, push each other, and stay near the player. And who is where.

NEAR_US = 20            ; a point of the way is passed so near, 4 texels
NEAR_RIVAL = 13         ; they would cut the corners
AHEAD_N = 6             ; so many points may be left out: enough for the jump over the lagoon
RIVAL_TURN = $01c0

offset .byte 0, 6, 12, 18, 24, 30       ; two shots, items.asm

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
+   jsr steer_to
    jmp _speed
_speed:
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
    ldy rush,x
    beq +
    adc #50 - 1
+   ldy spun,x
    beq +
    lda #40
+   cmp r_speed_h,x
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
