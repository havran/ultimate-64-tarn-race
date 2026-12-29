; The rivals: they steer towards the next point of the way, push each other, and stay near the player. And who is where.

NEAR_US = 20            ; a point of the way is passed so near, 4 texels
NEAR_RIVAL = 13         ; they would cut the corners
RIVAL_TURN = $01c0
PILOT_SPEED = 150             ; our speed behind the finish
LEVEL_BY = 3            ; so much faster are all after a race that we have won, slower after 6th to 8th place, and step by step back after 2nd to 5th; record.asm
LEVEL_MOST = 12

offset  .byte range(0, 6 * ACTORS, 6)

rivals:                 ; a step
    lda key_h           ; the first one of us
    ldx split
    beq +
    cmp key_h+1
    bcs +
    lda key_h+1
+   sta lead
    lda #CRAFTS - 1
    sta who
-   jsr advance
    ldx who
    jsr rival
    dec who
    lda split
    cmp who
    bcc -
    jsr touching
    ldx #CRAFTS - 1
_far:
    stx who             ; how far each is
    ldy round,x
    lda nxt,x
    cpy #0
    beq _k
_m  clc
    adc way_n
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
    ldx who
    sta key_l,x
    dex
    bpl _far
    rts
lead .byte 0

places:                 ; of 0
    ldy #1
    ldx #CRAFTS - 1
-   lda key_l
    cmp key_l,x
    lda key_h
    sbc key_h,x
    bcs +
    iny
+   dex
    bne -
    sty place
    rts

rival:                  ; x = who
    lda key_h,x         ; it drives on another lane now and then, in each lap on others
    lsr
    lsr
    lsr
    adc who
    adc speeds+1        ; and in each race: so on a track it is not always the same one who has the short way at the end
    and #7
    sta cnt
    ldy nxt,x
    jsr to_point
    ldy cnt
    lda wb+1
    clc
    adc _aside_y,y
    sta wb+1
    lda wa+1
    clc
    adc _aside_x,y
    sta wa+1
    lda _wild,x         ; this one likes to push: it steers at us when we are near, on the road
    beq _way
    ldy split
_try:
    lda beside,y
    bne +
    lda key_h,y
    sec
    sbc key_h,x
    cmp #2
    bcs +
    lda offset,y
    tay
    jsr aim_at
    jmp _way
+   dey
    bpl _try
_way:
    jsr steer_to
    ldy lap
    lda slots,x         ; each has a place of its own in the field, so many points in front of (behind) the first of us: faster behind it, slower in front of it
    clc
    adc lead
    sec
    sbc key_h,x
    bmi _ahead          ; at most so much; in the last lap one can get away
    cmp _limit,y
    bcc _come
    lda _limit,y
_come:
    asl                 ; those behind us come twice as fast as those in front wait
    bpl +               ; always
_ahead:
    cmp _limit_2,y
    bcs +
    lda _limit_2,y
+   asl
    asl
    asl
    clc
    adc speeds,x
    sec
    sbc sign
    ldy rush,x
    beq +
    adc #50 - 1
    bcc +
    lda #250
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
_limit  .byte 3, 3, 3, 2                    ; of our laps
_limit_2 .byte 256 - 5, 256 - 5, 256 - 5, 256 - 3
; of us behind the finish, and of rival 1 to 7: speed on the straights, its place in the field (record.asm turns both round after each race), does it push
; Nearly the same chances for all: who drives in front has not the highest speed, those behind come in the last lap. A bit more than our TOP_ROAD: we have the drifts
speeds .byte PILOT_SPEED, 170, 171, 172, 172, 173, 174, 174
slots   .byte 0, 0, 0, 256 - 1, 256 - 1, 256 - 2, 256 - 2, 256 - 3
_wild   .byte 0, 0, 0, 0, 1, 0, 0, 0
_aside_y .byte 0, 4, 6, 4, 0, 256 - 4, 256 - 6, 256 - 4, 0, 4       ; the lanes: a circle around the point of the way, 4 texels
_aside_x = _aside_y + 2
