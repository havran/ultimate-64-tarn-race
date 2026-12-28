; Driving, laps, states. One step is 1/50 second, on PAL and NTSC.

TOP_ROAD = 168          ; speeds: 1/64 texel in a step
TOP_SNOW = 84
TOP_WATER = 122
TOP_BOOST = 238
DRIFT_FROM = 70         ; slower than this one cannot drift
STEER = 300             ; 65536 = a full turn
DRIFT_TURN = 330
DRIFT_STEER = 170
HOP = $0190
HOP_WAIT = 4
JUMP = $03a0
GRAVITY = $0028
STAGE_1 = 60            ; charge
STAGE_2 = 100
STAGE_3 = 170
EDGE = 6                ; of the world, 4 texels

to_title:               ; comes back with a race
    lda #1
    sta seed
    lda #0
    tay
    jsr set_all
    lda #$35
    sta $01
    lda #$16            ; enter.asm, title.asm
    jsr cold_part
start_race:             ; a = 1: two players
    ldy #1
    jmp set_mode

step:
    lda sound_t
    beq +
    dec sound_t
+   ldx #<read_joy
    ldy #>read_joy
    jsr both
    jsr stop
    bcc to_title
    lda state
    cmp #1
    beq _count
    ldx #<player
    ldy #>player
    jsr both
    jsr rivals
    jsr items
    lda state           ; all at the finish?
    cmp #3
    bne _r
    lda split
    beq +
    lda other + state - speed
    cmp #3
    bne _r
+   lda timer
    bne _r
    lda press
    bne _again
    lda joy
    and #2
    bne to_title
_r  rts
_again:
    lda split
    jmp start_race
_count:
    dec timer
    lda timer
    sta other + timer - speed
    beq _go
    ldx #1
    cmp #150
    beq _beep
    cmp #100
    beq _beep
    cmp #50
    beq _beep
    rts
_go ldx #<_away
    ldy #>_away
    jsr both
    ldx #2
_beep:
    txa
    jmp sound_on
_away:
    lda #2
    sta state
    lda joy             ; fire: a start with a boost
    and #16
    beq +
    lda #45
    sta boost
+   rts

read_joy:               ; port 2, for the second player port 1
    lda #$35
    sta $01
    lda $d419           ; fire 2 and 3, only of port 2
    eor pot_rest
    sta wa
    lda $d41a
    eor pot_rest+1
    ora wa
    ldx flip
    beq +
    lda #0
+   asl                 ; pressed: carry
    lda $dc00,x
    ldx #$34
    stx $01
    eor #$ff
    and #31
    sta joy
    and #1              ; or up
    bcc +
    lda #1
+   tax
    eor use_old
    stx use_old
    and use_old
    sta using
    lda joy
    and #16
    tax
    eor fired
    stx fired
    and fired
    sta press
    rts
pot_rest .byte 0, 0

player:                 ; a step of one of us
    lda state
    cmp #2
    beq +
    lda #0
    sta using
    lda timer
    beq ++
    dec timer
    bpl ++              ; always
+   jsr clock
+   lda r_speed_l       ; others can change it
    sta speed
    lda r_speed_h
    sta speed+1
    lda rush
    beq +
    cmp boost
    bcc +
    beq +
    jsr boost_on
+   lda spun
    cmp #SPIN
    bne +
    lda #0
    sta drift
    sta charge
    sta boost
+   jsr drive
    lda #0
    sta who
    jsr advance
    lda state
    cmp #2
    bne +               ; after the finish the place stays
    jsr places
    jsr guide
+   lda speed
    sta r_speed_l
    lda speed+1
    sta r_speed_h
    lda yaw
    sta r_yaw_l
    lda yaw+1
    sta r_yaw_h
    lda boost
    sta rush
    lda lift+1
    sta above
    ldx flip
    lda surface
    sta beside,x
    rts
beside  .fill 2

clock:                  ; both times
    ldx #0
    jsr _one
    ldx #3
_one:
    lda total,x
    clc
    adc #2
    sta total,x
    cmp #100
    bcc +
    lda #0
    sta total,x
    inc total + 1,x
    lda total + 1,x
    cmp #60
    bne +
    lda #0
    sta total + 1,x
    inc total + 2,x
+   rts

toward:                 ; x += (y - x) / 2 ** a. x, y: words in the zero page
    pha
    sec
    lda @w 0,y
    sbc 0,x
    sta wa
    lda @w 1,y
    sbc 1,x
    sta wa+1
    pla
    tay
    jsr halve
    ldy #wa
add_to:                 ; x += y
    clc
    lda 0,x
    adc @w 0,y
    sta 0,x
    lda 1,x
    adc @w 1,y
    sta 1,x
    rts
negate:                 ; x = -x
    sec
    lda #0
    sbc 0,x
    sta 0,x
    lda #0
    sbc 1,x
    sta 1,x
    rts
halve:                  ; wa / 2 ** y, with sign, y > 0
-   lda wa+1
    cmp #$80
    ror wa+1
    ror wa
    dey
    bne -
    rts

drive:
    lda joy
    and #16
    beq +
    lda held
    cmp #255
    beq ++
    inc held
    bne ++
+   sta held
+
; ---- hit
    lda spun
    beq +
    lda speed+1
    cmp #40
    bcc +
    lda #40
    sta speed+1
+
; ---- what is below
    jsr below
; ---- up and down
    lda lift
    ora lift+1
    ora lift_v
    ora lift_v+1
    beq _ground
    ldx #lift
    ldy #lift_v
    jsr add_to
    sec
    lda lift_v
    sbc #<GRAVITY
    sta lift_v
    lda lift_v+1
    sbc #>GRAVITY
    sta lift_v+1
    lda lift+1
    bpl _air
    lda #0              ; down again
    sta lift
    sta lift+1
    sta lift_v
    sta lift_v+1
_ground:
    lda tile
    cmp #T_PAD
    bne +
    lda #45
    jsr boost_on
+   lda tile
    cmp #T_RAMP
    bne +
    lda speed+1
    cmp #60
    bcc +
    lda #>JUMP
    ldx #<JUMP
    jsr _up
    lda #30
    jsr boost_on
+   lda state
    cmp #2
    bne _no_hop
    lda press           ; fire alone: a hop. With the stick to a side, also a moment later: at once a drift, on the ground
    beq +
    lda #HOP_WAIT
    sta hop_in
+   lda hop
    beq _no_hop
    lda joy
    and #12
    beq +
    lda #1              ; no hop
    sta hop_in
+   dec hop_in
    bne _no_hop
    tay
    bne _no_hop
    lda #>HOP
    ldx #<HOP
    jsr _up
_no_hop:
    jsr drifting
    jmp +
_up sta lift_v+1
    stx lift_v
    rts
_air:
+
; ---- the course
    jsr steering
    ldx #yaw
    ldy #turn
    jsr add_to
    ldx surface
    lda _grip,x
    ldy drift
    beq +
    lda #3
+   ldy lift+1
    beq +
    lda #4
+   ldx #course
    ldy #yaw
    jsr toward
    lda #2
    ldx #look
    ldy #course
    jsr toward
; ---- the speed
    lda lift+1          ; in the air it stays
    beq +
    jmp _move
+
    lda state
    cmp #2
    bne _stop
    lda boost
    beq +
    dec boost
    lda #TOP_BOOST
    bne _want           ; always
+   lda joy
    and #2
    bne _stop
    ldx surface
    lda _tops,x
    bne _want           ; always
_stop:
    lda #0
_want:
    sta wa+1
    lda #0
    sta wa
    sec
    sbc speed
    sta wa
    lda wa+1
    sbc speed+1
    sta wa+1
    bcs _faster
    ldy #5              ; wa is negative and has 17 bits: the carry was its sign
    ldx joy
    lda state
    cmp #3
    beq +
    lda boost
    bne +
    txa
    and #2
    beq +
    dey                 ; the brake
+
-   sec
    ror wa+1
    ror wa
    dey
    bne -
    lda #<-$20
    ldx #>-$20
    bne _change         ; always
_faster:
    ldy #6
    lda boost
    beq +
    ldy #3
+
-   lsr wa+1
    ror wa
    dey
    bne -
    lda #$80
    ldx #0
_change:
    clc
    adc wa
    sta wa
    txa
    adc wa+1
    sta wa+1
    ldx #speed
    ldy #wa
    jsr add_to
    lda speed+1
    cmp #TOP_BOOST + 8  ; below 0
    bcc _move
    lda #0
    sta speed
    sta speed+1
; ---- the place
_move:
    ldx #5
-   lda pos_x,x
    sta before,x
    dex
    bpl -
    mov ang, course
    jsr direction
    mov arg, speed
    ldx #0
    jsr go
    ldx #0
    jsr _edge
    ldx #3
    jsr _edge
    jmp laps
_edge:                  ; the end of the world: along it, half as fast
    lda pos_x+2,x
    cmp #EDGE
    bcc +
    cmp #256 - EDGE
    bcc _r2
+   .for i = 0, i < 3, i += 1
    lda before + i,x
    sta pos_x + i,x
    .endfor
    lda speed+1
    cmp #40
    bcc _r2
    lsr speed+1
_r2 rts
_grip .byte 1, 2, 4
_tops .byte TOP_ROAD, TOP_SNOW, TOP_WATER
before .fill 6

drifting:               ; on the ground
    lda drift
    bne _goes_on
    lda joy
    and #16
    beq _no
    lda speed+1
    cmp #DRIFT_FROM
    bcc _no
    lda joy
    and #12
    beq _no
    ldx #1              ; right
    and #8
    bne +
    ldx #$ff
+   stx drift
    lda #0
    sta charge
_no rts
_goes_on:
    lda speed+1
    cmp #DRIFT_FROM - 10
    bcc _lost
    lda joy
    and #16
    beq _release
    lda boost           ; not while it still runs: or short drifts, one after the other, would be faster than all else
    bne _no
    lda charge
    cmp #STAGE_3
    bcs _no
    inc charge
    lda drift           ; into the curve: faster
    bmi +
    lda joy
    and #8
    beq _no
    inc charge
    rts
+   lda joy
    and #4
    beq _no
    inc charge
    rts
_release:
    jsr stage
    lda _boosts,x
    beq _lost
    jsr boost_on
_lost:
    lda #0
    sta drift
    sta charge
    rts
_boosts .byte 0, 28, 55, 90

steering:               ; turn moves towards what the stick wants
    lda #0
    sta wb
    sta wb+1
    lda state
    cmp #2
    bne _set
    lda speed+1
    cmp #8
    bcc _set
    lda drift
    beq _normal
    bmi _left
    lda #<DRIFT_TURN
    ldx #>DRIFT_TURN
    jsr _add
    jmp _in_drift
_left:
    lda #<-DRIFT_TURN
    ldx #>-DRIFT_TURN
    jsr _add
_in_drift:
    lda joy
    and #4
    beq +
    lda #<-DRIFT_STEER
    ldx #>-DRIFT_STEER
    jsr _add
+   lda joy
    and #8
    beq _set
    lda #<DRIFT_STEER
    ldx #>DRIFT_STEER
    jsr _add
    jmp _set
_normal:
    lda joy
    and #4
    beq +
    lda #<-STEER
    ldx #>-STEER
    jsr _add
+   lda joy
    and #8
    beq _set
    lda #<STEER
    ldx #>STEER
    jsr _add
_set:
    lda #2
    ldx #turn
    ldy #wb
    jmp toward
_add:
    clc
    adc wb
    sta wb
    txa
    adc wb+1
    sta wb+1
    rts

go:                     ; x: whose place (behind pos_x). Moves it by arg into the direction sn, cs
    stx off
    lda sn
    sta fac
    jsr mul
    ldx off
    lda sn_s
    jsr _along
    lda cs
    sta fac
    jsr mul
    lda off
    clc
    adc #3
    tax
    lda cs_s
    eor #$80
_along:                 ; res to a place, a: its sign
    bmi +
    clc
    lda pos_x,x
    adc res
    sta pos_x,x
    lda pos_x+1,x
    adc res+1
    sta pos_x+1,x
    bcc _r
    inc pos_x+2,x
_r  rts
+   sec
    lda pos_x,x
    sbc res
    sta pos_x,x
    lda pos_x+1,x
    sbc res+1
    sta pos_x+1,x
    bcs _r
    dec pos_x+2,x
    rts

laps:
    lda state
    cmp #2
    bne _r
    lda lapmsg
    beq +
    dec lapmsg
+   lda nxt             ; one of the points behind the half: who cuts a corner leaves some out
    sec
    sbc way_half
    cmp #8
    bcs +
    lda #1
    sta half
+   lda lap             ; the first time: only the start
    beq +
    lda half
    beq _r
+   lda pos_y+2         ; over the line, to the north
    cmp fin_y
    bcs _r
    cmp fin_y2
    bcc _r
    lda pos_x+2
    cmp fin_x2
    bcs _r
    lda #0
    sta half
    inc lap
    lda lap
    cmp #1
    beq _new            ; the first time: only the start
    jsr _best
    lda #100
    sta lapmsg
    lda lap
    cmp #LAP_COUNT + 1
    bne +
    dec lap
    lda #3
    sta state
    lda #100
    sta timer
+   ldx #2
    stx sound
    lda #14
    sta sound_t
_new:
    lda #0
    sta laptime
    sta laptime+1
    sta laptime+2
_r  rts
_best:                  ; is it the best lap?
    lda laptime+2
    cmp best+2
    bne +
    lda laptime+1
    cmp best+1
    bne +
    lda laptime
    cmp best
+   bcs _r
    ldx #2
-   lda laptime,x
    sta best,x
    dex
    bpl -
    rts
LAP_COUNT = 3
