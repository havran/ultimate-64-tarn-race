; The rivals: they steer towards the next point of the way, push each other, and stay near the player. And who is where.

NEAR_US = 20            ; a point of the way is passed so near, 4 texels
NEAR_RIVAL = 13         ; they would cut the corners
    .if RING
PILOT_SPEED = 150       ; our speed behind the finish
    .else
PILOT_SPEED = 128       ; our speed behind the finish
    .endif
PUSH_BY = 48
RIVAL_TURN = 7          ; in 4 steps, 256 = a full turn
    .if RING
TOUCH   = 3             ; 4 texels
PUSHES  = 4             ; each pair is tested in every fourth step
shove .macro            ; axis; does x go up, does y go up: things.asm moves them
    lda #\2 ? PUSH_BY : 256 - PUSH_BY
    sta push_t\1,x
    lda #\3 ? PUSH_BY : 256 - PUSH_BY
    sta push_t\1,y
    .endm
    .else
TOUCH   = 4
PUSHES  = 2

shove .macro            ; axis; does x go up, does y go up
    lda \1_l,x
    .if \2
    clc
    adc #PUSHES * PUSH_BY
    sta \1_l,x
    bcc +
    inc \1_h,x
    .else
    sec
    sbc #PUSHES * PUSH_BY
    sta \1_l,x
    bcs +
    dec \1_h,x
    .endif
+   lda \1_l,y
    .if \3
    clc
    adc #PUSHES * PUSH_BY
    sta \1_l,y
    bcc +
    lda \1_h,y
    adc #0
    sta \1_h,y
    .else
    sec
    sbc #PUSHES * PUSH_BY
    sta \1_l,y
    bcs +
    lda \1_h,y
    sbc #0
    sta \1_h,y
    .endif
+
    .endm
    .endif

advance:                ; is one of the next points of racer x near? Then the one behind it is the next
    lda ahead_n
    sta cnt
    ldy nxt,x
_try:
    lda way_x,y
    sec
    sbc px_h,x
    clc
    adc #NEAR_US
    cmp #2 * NEAR_US
    bcs _no
    lda way_y,y
    sec
    sbc py_h,x
    clc
    adc #NEAR_US
    cmp #2 * NEAR_US
    bcc _found
_no iny
    cpy way_n
    bne +
    ldy #0
+   dec cnt
    bne _try
    rts
_found:
    iny
    lda #0
    sta late
    tya
    sec
    sbc nxt,x
    bcs +
    adc way_n
+   clc
    adc key_h,x
    sta key_h,x
    cpy way_n
    bne +
    ldy #0
    inc round,x
    bne _set            ; always
+   tya
    cmp nxt,x
    bcs _set
    inc round,x
_set:
    tya
    sta nxt,x
    rts

    .if RING
steer_it:               ; one that is not in the picture steers half as often
    lda #4
    ldy #6
    cpx #0
    beq +
    lda near_on,x
    eor pic_no
    beq _seen
    lda parity
    and #4
    bne _r
    lda #8
    ldy #12
    bne +               ; always
_seen:
    lda #4
+   sta gone
    sty gone_up
    jmp steer_rival
_r  rts
    .endif

rivals:                 ; a step. x = 7 to 1, behind the finish we are one of them. Each steers in every 4th step, two in one
    lda key_h
    sta lead
    lda parity
    and #3
    ora #4
    tax
    .if RING
    jsr steer_it
    lda parity
    and #3
    beq +
    tax
    jsr steer_it
    jmp touching
+   lda state
    cmp #3
    bne touching
    ldx #0
    jsr steer_it
    jmp touching
    .else
    jsr steer_rival
    lda parity
    and #3
    beq +               ; 0 is us
    tax
    jsr steer_rival
    jmp _all
+   lda state
    cmp #3
    bne _all
    ldx #0
    jsr steer_rival
_all:
    .if TURNING             ; there they move once for each picture: spin/things.asm
    jmp touching
    .else
    ldx #CRAFTS - 1
-   jsr one_step
    dex
    bne -
    lda state
    cmp #3
    bne +
    jsr one_step        ; we, x = 0
+   jmp touching
    .endif

    .endif

one_step:               ; of racer x
    clc
    lda px_l,x
    adc vx_l,x
    sta px_l,x
    lda px_h,x
    adc vx_h,x
    sta px_h,x
    clc
    lda py_l,x
    adc vy_l,x
    sta py_l,x
    lda py_h,x
    adc vy_h,x
    sta py_h,x
    rts

way_point:              ; actor x: is it at the next point of its way? Then the one behind it is the next -> y
    ldy nxt,x
    lda way_x,y
    sec
    sbc px_h,x
    clc
    adc #NEAR_RIVAL
    cmp #2 * NEAR_RIVAL
    bcs _r
    lda way_y,y
    sec
    sbc py_h,x
    clc
    adc #NEAR_RIVAL
    cmp #2 * NEAR_RIVAL
    bcs _r
    iny
    cpy way_n
    bcc +
    ldy #0
+   tya
    sta nxt,x
    cpx #CRAFTS
    bcs _r
    inc key_h,x
    cpy #0
    bne _r
    inc round,x
_r  rts

steer_rival:            ; x: which
    jsr home
    stx who
    lda shield,x
    beq +
    sec
    .if RING
    sbc gone
    .else
    sbc #4
    .endif
    bcs _shielded
    lda #0
_shielded:
    sta shield,x
+   jsr under_it
    cmp #K_BOX
    bcc _road
    bne _mine
    jsr take_box
    jmp _road
_mine:
    jsr take_mine
_road:
    ldx who
    beq _no_item        ; we, behind the finish
    lda item,x
    beq _no_item
    lda wait,x
    sec
    .if RING
    sbc gone
    .else
    sbc #4
    .endif
    sta wait,x
    bcs _no_item
    lda #12             ; no place for it: later
    sta wait,x
    jsr use
    ldx who
_no_item:
    jsr way_point
    lda way_x,y
    sec
    sbc px_h,x
    sta dx
    bpl +
    eor #$ff
    clc
    adc #1
+   sta wa
    lda way_y,y
    sec
    sbc py_h,x
    sta dy
    bpl +
    eor #$ff
    clc
    adc #1
+   clc                 ; how far it is
    adc wa
    eor #$ff
    sta key_l,x
    lda key_h,x         ; it drives on another lane now and then, in each lap on others
    lsr
    lsr
    lsr
    adc who
    .if RING
    adc turned          ; and in each race
    .endif
    and #7
    tay
    clc
    lda dx
    adc aside_x,y
    sta dx
    clc
    lda dy
    adc aside_y,y
    sta dy
    .if RING
    cpx #4              ; this one likes to push: it steers at us when we are near, on the road
    bne +
    lda surface
    bne +
    lda key_h
    sec
    sbc key_h,x
    cmp #2
    bcs +
    lda px_h
    sbc px_h,x          ; the carry is clear: 1 less does not matter
    sta dx
    lda py_h
    sec
    sbc py_h,x
    sta dy
+
    .endif
    jsr towards
    .if RING
    ldy gone
    cpy #8
    bcc +
    pha                 ; nobody sees how it turns
    sbc yaw_h,x
    ldy #0
    clc
    adc #20
    cmp #41
    bcc _straight
    ldy #28
_straight:
    pla
    sta yaw_h,x
    jmp _has_turned
+
    .endif
    sec
    sbc yaw_h,x
    ldy #0              ; slower in a sharp curve
    clc
    adc #RIVAL_TURN
    cmp #2 * RIVAL_TURN + 1
    bcc _little
    bmi _left           ; from 128 + RIVAL_TURN on it is a little wrong: then it turns the other way
    cmp #14 + RIVAL_TURN
    bcc +
    ldy #28
+   lda #2 * RIVAL_TURN
    bne _little         ; always
_left:
    cmp #256 - 14 + RIVAL_TURN
    bcs +
    ldy #28
+   lda #0
_little:
    sec
    sbc #RIVAL_TURN
    clc
    adc yaw_h,x
    sta yaw_h,x
_has_turned:
    sty wb
    ldy lap
    lda slots,x         ; each has a place of its own in the field, so many points in front of (behind) us: faster behind it, slower in front of it
    clc
    adc lead
    sec
    sbc key_h,x
    bmi _ahead          ; at most so much; in the last lap one can get away
    cmp limit_1,y
    bcc _come
    lda limit_1,y
_come:
    asl                 ; those behind us come twice as fast as those in front wait
    bpl +               ; always
_ahead:
    cmp limit_2,y
    bcs +
    lda limit_2,y
+   asl
    asl
    asl
    clc
    adc speeds,x
    clc
    adc level
    sec
    sbc wb
    sta wb
    lda rush,x
    beq _slow_one
    sec
    .if RING
    sbc gone
    .else
    sbc #4
    .endif
    bcs +
    lda #0
+   sta rush,x
    lda wb
    clc
    adc #50
    bcc +
    lda #250
+   sta wb
_slow_one:
    lda spun,x
    beq _new_speed
    sec
    .if RING
    sbc gone
    .else
    sbc #4
    .endif
    bcs +
    lda #0
+   sta spun,x
    lda #40
    sta wb
_new_speed:
    lda spd_h,x         ; up by 6, down by 4
    cmp wb
    beq _set
    bcc _up
    .if RING
    sbc gone
    .else
    sbc #4
    .endif
    cmp wb
    bcs _set
    bcc _is             ; always
_up
    .if RING
    adc gone_up
    .else
    adc #6
    .endif
    cmp wb
    bcc _set
_is lda wb
_set:
    sta spd_h,x
    .if TURNING
    jsr step_of
    lda vx_l,x          ; and two steps in one
    asl
    sta vx2_l,x
    lda vx_h,x
    rol
    sta vx2_h,x
    lda vy_l,x
    asl
    sta vy2_l,x
    lda vy_h,x
    rol
    sta vy2_h,x
    rts
    .endif
step_of:                ; actor x moves by a (1/64 texel) in each step from now on, in its direction
    #times
    ldy yaw_h,x
    lda sine,y
    tay
    jsr mul_y
    ldy yaw_h,x
    bmi _west
    lda wb
    asl
    lda wb+1
    adc #0
    sta vx_l,x
    lda #0
    beq +               ; always
_west:
    lda wb
    eor #$ff
    asl
    lda wb+1
    eor #$ff
    adc #0
    sta vx_l,x
    lda #$ff
    adc #0
+   sta vx_h,x
    lda cosine,y
    tay
    jsr mul_y
    lda yaw_h,x
    clc
    adc #$40
    bpl _north
    lda wb
    asl
    lda wb+1
    adc #0
    sta vy_l,x
    lda #0
    sta vy_h,x
    rts
_north:
    lda wb
    eor #$ff
    asl
    lda wb+1
    eor #$ff
    adc #0
    sta vy_l,x
    lda #$ff
    adc #0
    sta vy_h,x
    rts
limit_1  .byte 3, 3, 3, 2                    ; of our laps
limit_2 .byte 256 - 5, 256 - 5, 256 - 5, 256 - 3
    .if RING
speeds  .byte PILOT_SPEED, 170, 171, 172, 172, 173, 174, 174       ; a bit more than our TOP_ROAD: we have the drifts
    .else
speeds  .byte PILOT_SPEED, 134, 135, 136, 136, 137, 138, 138
    .endif
slots   .byte 0, 0, 0, 256 - 1, 256 - 1, 256 - 2, 256 - 2, 256 - 3
aside_y .byte 0, 4, 6, 4, 0, 256 - 4, 256 - 6, 256 - 4, 0, 4       ; the lanes: a circle around the point of the way, 4 texels
aside_x = aside_y + 2

places:                 ; of us
    ldy nxt             ; how far we are, as for the rivals
    lda way_x,y
    sec
    sbc px_h
    bcs +
    eor #$ff
+   sta wa
    lda way_y,y
    sec
    sbc py_h
    bcs +
    eor #$ff
+   clc
    adc wa
    bcc +
    lda #$ff
+   eor #$ff
    sta key_l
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

touching:               ; pairs that are too near push each other away. Each second one of them in a step
    lda parity
    .if RING
    and #3
    ora #4
    .else
    and #1
    clc
    adc #CRAFTS - 2
    .endif
    tax
_a  stx who
    .if RING                ; one that is not in the picture can only touch us
    ldy #1
    lda near_on,x
    eor pic_no
    bne +
    .endif
    txa
    tay
+   lda px_h,x
    clc
    adc #TOUCH
    sta wa
    lda py_h,x
    clc
    adc #TOUCH
    sta wb
_c  sec
_b  dey                 ; the carry is set
    bmi _next
    lda wa
    sbc px_h,y
    cmp #2 * TOUCH
    bcs _b
    lda wb
    sec
    sbc py_h,y
    cmp #2 * TOUCH
    bcs _b
    tya
    bne +
    lda lift+1          ; we are in the air
    bne _c
    lda #4              ; it is us
    sta sound
    lda #5
    sta sound_t
+   jsr _push
    jmp _c
_next:
    dex
    dex
    .if RING
    dex
    dex
    .endif
    beq +
    bpl _a
+   rts
_push:                  ; both, with PUSHES * PUSH_BY because it is not each step
    .if RING
    lda #PUSHES + 1
    sta push_t,x
    sta push_t,y
    sta in_push
    .endif
    lda px_h,x
    cmp px_h,y
    bcc _x_less
    bne _x_more
    lda px_l,x
    cmp px_l,y
    bcc _x_less
_x_more:
    #shove px, 1, 0
    jmp _in_y
_x_less:
    #shove px, 0, 1
_in_y:
    lda py_h,x
    cmp py_h,y
    bcc _y_less
    bne _y_more
    lda py_l,x
    cmp py_l,y
    bcc _y_less
_y_more:
    #shove py, 1, 0
    jmp _slow
_y_less:
    #shove py, 0, 1
_slow:
    lda rush,y          ; with the boost it is the other one who loses
    bne _x_loses
    lda rush,x
    bne _y_loses
    lda spd_h,x
    cmp #90
    bcc +
    sbc #PUSHES
    sta spd_h,x
+   lda spd_h,y
    cmp #90
    bcc +
    sbc #PUSHES
    sta spd_h,y
+   rts
_x_loses:
    lda spd_h,x
    cmp #100
    bcc +
    lsr
    sta spd_h,x
+   rts
_y_loses:
    lda spd_h,y
    cmp #100
    bcc +
    lsr
    sta spd_h,y
+   rts
