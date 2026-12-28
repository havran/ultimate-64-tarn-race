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
STAGE_1 = 40            ; charge
STAGE_2 = 100
STAGE_3 = 170
EDGE = 6                ; of the world, 4 texels

to_title:
    lda #0
    sta state
    lda #1
    sta seed
    lda #$ff
    sta quad
    sta best + 2        ; none
    jsr on_the_line
    rts

on_the_line:            ; everything to the start
    ldx #0
    txa
-   sta pos_x,x         ; to the end of "surface"
    inx
    cpx #surface - pos_x + 1
    bne -
    ldx #7
-   sta nxt,x           ; and round
    dex
    bpl -
    sta lap
    sta half
    sta wrong
    sta wet
    ldx #5
-   sta total,x
    dex
    bpl -
    jsr items_new
    jmp grid

step:
    lda #$35
    sta $01
    lda $d419           ; fire 2 and 3
    eor pot_rest
    sta wa
    lda $d41a
    eor pot_rest+1
    ora wa
    asl                 ; pressed: carry
    lda $dc00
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
    sta use_now
    lda joy
    and #16
    tax
    eor fired
    stx fired
    and fired           ; pressed just now
    sta press
    lda sound_t
    beq +
    dec sound_t
+   lda state
    beq _title
    cmp #1
    beq _count
    cmp #2
    beq _race
    jsr drive           ; 3: finish, it rolls out
    jsr rivals
    jsr items
    lda timer
    beq +
    dec timer
    rts
+   lda press
    bne _start
    rts
_title:
    lda look            ; the camera turns slowly
    clc
    adc #40
    sta look
    bcc +
    inc look+1
+   lda press
    bne _start
    rts
_start:
    jsr on_the_line
    lda #1
    sta state
    lda #180
    sta timer
    rts
_count:
    dec timer
    lda timer
    beq _go
    ldx #1
    cmp #150
    beq _beep
    cmp #100
    beq _beep
    cmp #50
    beq _beep
    rts
_go ldx #2
    stx state
    lda joy             ; pressed fire not longer than half a second before: a start with a boost
    and #16
    beq _beep
    lda held
    cmp #25
    bcs _beep
    lda #45
    sta boost
_beep:
    stx sound
    lda #14
    sta sound_t
    rts
_race:
    jsr clock
    jsr drive
    jsr rivals
    jsr guide
    jmp items
press .byte 0
use_now .byte 0         ; the item, pressed just now
use_old .byte 0
pot_rest .byte 0, 0
hop_in .byte 0           ; steps until it hops
held  .byte 0           ; steps since fire is pressed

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

toward .macro           ; \1 += (\2 - \1) / 2 ** a
    tay
    sec
    lda \2
    sbc \1
    sta wa
    lda \2+1
    sbc \1+1
    sta wa+1
    jsr halve
    #add16 \1, wa
    .endm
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
    #add16 lift, lift_v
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
    #add16 yaw, turn
    ldx surface
    lda _grip,x
    ldy drift
    beq +
    lda #3
+   ldy lift+1
    beq +
    lda #4
+   #toward course, yaw
    lda #2
    #toward look, course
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
    lda #$28
    ldx #0
_change:
    clc
    adc wa
    sta wa
    txa
    adc wa+1
    sta wa+1
    #add16 speed, wa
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
    #toward turn, wb
    rts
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
+   lda nxt
    cmp #WAY_N / 2
    bne +
    sta half
+   lda lap             ; the first time: only the start
    beq +
    lda half
    beq _r
+   lda pos_y+2         ; over the line, to the north
    cmp #START_LINE
    bcs _r
    cmp #START_LINE - 20
    bcc _r
    lda pos_x+2
    cmp #80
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
