; Driving, laps, states. One step is 1/50 second, on PAL and NTSC. The numbers are those of tarn-race, but slower: one sees less of the road from above.

    .if RING
TOP_ROAD = 168          ; speeds: 1/64 texel in a step: here those of tarn-race
TOP_SNOW = 84
TOP_WATER = 122
TOP_BOOST = 238
    .else
TOP_ROAD = 144          ; speeds: 1/64 texel in a step. tarn-race: 168, 84, 122, 238
TOP_SNOW = 100
TOP_WATER = 104
TOP_BOOST = 204
    .endif
    .if RING
HELP = 0
    .elsif TURNING
HELP = 96               ; so much the hovercraft turns by itself towards the way at most, when the stick is in the middle
    .else
HELP = 192              ; (from above it is harder to steer: there it needs more)
    .endif
DRIFT_FROM = 70         ; slower than this one cannot drift
STEER = 300             ; 65536 = a full turn
DRIFT_TURN = 290
DRIFT_STEER = 150
HOP_V = $0190
HOP_WAIT = 4
START_IN = 20           ; steps before GO
JUMP_V = $03a0
GRAVITY = $0028
LOOSE_AFTER = 6         ; so many steps with the stick in the middle end a drift too
STAGE_1 = 60            ; charge
STAGE_2 = 100
STAGE_3 = 170
WORLD_EDGE = 6          ; 4 texels
LOST = 100              ; steps in the water until we are put back
TOO_LATE = 250          ; steps without a new point of the way until the same
WRONG_N = 45            ; steps away from the next point until we are told
LAP_COUNT = 3

begin_race:
    ldx #zp_race_end - zp_race - 1
    lda #0
-   sta zp_race,x
    dex
    bpl -
    ldx #racers_end - px_f
-   sta px_f - 1,x
    dex
    bne -
    ldx #CRAFTS - 1
-   lda start_x,x
    sta px_h,x
    lda start_y,x
    sta py_h,x
    lda #$ff
    sta home_h,x
    dex                 ; nxt = 0: the first point in front of them
    bpl -
    sta best+2
    lda #1
    sta state
    lda #170
    sta timer
    jsr begin_items
    jmp start_hud

step:
    inc parity
    lda sound_t
    beq +
    dec sound_t
+   jsr read_joy
    lda state
    cmp #1
    beq _count
    jsr tick
    jsr player
    jsr items
    jsr shots
    jmp rivals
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
_go lda #2
    sta state
    lda fired           ; fire just before it, not all the time: a start with a boost
    beq +
    cmp #START_IN
    bcs +
    lda #45
    sta boost
+   ldx #2
_beep:
    txa
    jmp sound_on

    .if !RING               ; there it stays for the title too: ring/main.asm
read_joy:               ; port 2. fired: how long fire is held
    .if TURNING
    lda $01             ; $34 in the race, $35 in the title
    pha
    lda #$35            ; the I/O
    sta $01
    ldx $dc00
    pla
    sta $01
    txa
    .else
    lda $dc00
    .endif
    eor #$ff
    and #31
    sta joy
    ldx #0
    and #16
    beq _none
    lda fired
    bne +
    inx                 ; just now
+   cmp #255
    beq +
    inc fired
+   stx press
    rts
_none:
    stx fired
    stx press
    rts
    .endif

player:
    lda state
    cmp #2
    beq +
    jmp pilot
+   lda total
    clc
    adc #2
    ldx #total
    jsr _clock
    lda laptime
    clc
    adc #2
    ldx #laptime
    jsr _clock
    lda spd_l           ; others can change it
    sta speed
    lda spd_h
    sta speed+1
    lda spun
    beq _well
    dec spun
    lda speed+1
    cmp #40
    bcc +
    lda #40
    sta speed+1
+   lda #0
    sta drift
    sta charge
    sta boost
_well:
    jsr drive
    lda parity
    .if RING
    and #3
    cmp #3
    beq _where
    cmp #1
    bne +
    ldx #0
    jsr advance
    jmp +
_where:
    .else
    lsr
    bcc +
    ldx #0
    jsr advance
    lda parity
    and #2
    bne +
    .endif
    lda state           ; just now at the finish: "laps" knows our place
    cmp #2
    bne +
    jsr places
+   jsr guide
    .if RING
    jsr extras
    .endif
    lda speed
    sta spd_l
    lda speed+1
    sta spd_h
    lda yaw
    sta yaw_l
    lda yaw+1
    sta yaw_h
    lda boost
    sta rush
    rts
_clock:
    sta 0,x
    cmp #100
    bcc +
    lda #0
    sta 0,x
    inc 1,x
    lda 1,x
    cmp #60
    bne +
    lda #0
    sta 1,x
    inc 2,x
+   rts

    .if RING
ease .macro             ; \1 += (\2 - \1) / 2 ** \3, as "toward"
    sec
    lda \2
    sbc \1
    sta wa
    lda \2+1
    sbc \1+1
    .for i = 0, i < \3, i += 1
    cmp #$80
    ror
    ror wa
    .endfor
    tay
    clc
    lda wa
    adc \1
    sta \1
    tya
    adc \1+1
    sta \1+1
    .endm
    .endif

drive:
    .if RING                ; in one of two steps
    lda parity
    lsr
    bcc +
    jsr below
+
    .else
    jsr below
    .endif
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
    cmp #K_PAD
    bne +
    lda #45
    jsr boost_on
+   lda tile
    cmp #K_RAMP
    bne +
    lda speed+1
    cmp #60
    bcc +
    lda #>JUMP_V
    ldx #<JUMP_V
    jsr _up
    lda #30
    jsr boost_on
+   lda press           ; fire alone: a hop. With the stick to a side, also a moment later: at once a drift, on the ground
    beq +
    lda #HOP_WAIT
    sta hop_in
+   lda hop_in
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
    lda #>HOP_V
    ldx #<HOP_V
    jsr _up
_no_hop:
    jsr drifting
    jmp _air
_up sta lift_v+1
    stx lift_v
    rts
_air:
; ---- the course
    jsr steering
    .if RING
    clc
    lda yaw
    adc turn
    sta yaw
    lda yaw+1
    adc turn+1
    sta yaw+1
    .else
    ldx #yaw
    ldy #turn
    jsr add_to
    .endif
    ldx surface
    lda _grip,x
    ldy drift
    beq +
    lda #3
+   ldy lift+1
    beq +
    lda #4
+
    .if RING
    cmp #1
    bne _slowly
    #ease course, yaw, 1
    jmp _eased
_slowly:
    .endif
    ldx #course
    ldy #yaw
    jsr toward
_eased:
    .if RING                ; the camera
    #ease look, course, 2
    .endif
; ---- the speed
    lda lift+1          ; in the air it stays
    beq +
    jmp _move
+   lda boost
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
    sec
    sbc speed
    sta wa
    lda wa+1
    sbc speed+1
    sta wa+1
    bcs _faster
    ldy #5              ; wa is negative and has 17 bits: the carry was its sign
    lda boost
    bne +
    lda joy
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
    .if RING
    lda wa+1
    ldy boost
    bne +
    .for i = 0, i < 3, i += 1
    lsr
    ror wa
    .endfor
+   .for i = 0, i < 3, i += 1
    lsr
    ror wa
    .endfor
    sta wa+1
    jmp _gains
    .endif
    ldy #6
    lda boost
    beq +
    ldy #3
+
-   lsr wa+1
    ror wa
    dey
    bne -
_gains:
    lda #$80
    ldx #0
_change:
    clc
    adc wa
    sta wa
    txa
    adc wa+1
    sta wa+1
    clc
    lda speed
    adc wa
    sta speed
    lda speed+1
    adc wa+1
    sta speed+1
    cmp #TOP_BOOST + 8  ; below 0
    bcc _move
    lda #0
    sta speed
    sta speed+1
; ---- the place
_move:
    lda px_h
    sta _old_x
    lda py_h
    sta _old_y
    ldx #0
    ldy course+1
    lda speed+1
    jsr go
    lda px_h            ; the end of the world: along it, half as fast
    cmp #WORLD_EDGE
    bcc +
    cmp #256 - WORLD_EDGE
    bcc _x_fine
+   lda _old_x
    sta px_h
    jsr _half
_x_fine:
    lda py_h
    cmp #WORLD_EDGE
    bcc +
    cmp #256 - WORLD_EDGE
    bcc _y_fine
+   lda _old_y
    sta py_h
    jsr _half
_y_fine:
    jmp laps
_half:
    lda speed+1
    cmp #40
    bcc +
    lsr speed+1
+   rts
_old_x .byte 0
_old_y .byte 0
_grip .byte 1, 2, 4
_tops .byte TOP_ROAD, TOP_SNOW, TOP_WATER

boost_on:               ; a: at least so many steps
    cmp boost
    bcc +
    sta boost
    lda #3
    sta sound
    lda #24
    sta sound_t
+   rts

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
    beq _side           ; always
_goes_on:
    lda speed+1
    cmp #DRIFT_FROM - 10
    bcc _lost
    lda joy
    and #16
    beq _release
    lda joy
    and #12
    bne _side
    dec loose
    beq _release
    bne +               ; always
_side:
    lda #LOOSE_AFTER
    sta loose
+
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
_no rts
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

stage:                  ; -> x: 0 to 3
    ldx #0
    lda charge
    cmp #STAGE_1
    bcc +
    inx
    cmp #STAGE_2
    bcc +
    inx
    cmp #STAGE_3
    bcc +
    inx
+   rts

steering:               ; turn moves towards what the stick wants
    lda speed+1
    cmp #8
    bcs +
    ldy #0
    beq _set            ; always
+   lda joy             ; 1 left, 2 right
    lsr
    lsr
    and #3
    tay
    lda drift
    beq _free
    bmi +
    iny
    iny
    iny
    iny
    bne _set            ; always
+   tya
    clc
    adc #8
    tay
_set:
    lda _low,y
    sta wb
    lda _high,y
    sta wb+1
-
    .if RING
    #ease turn, wb, 2
    rts
    .else
    lda #2
    ldx #turn
    ldy #wb
    jmp toward
    .endif
_free:
    tya                 ; the stick is in the middle, on the ground: a little towards the way
    bne _set
    lda lift+1
    bne _set
    lda pull
    sta wb
    asl
    lda #0
    adc #$ff
    eor #$ff            ; its sign
    sta wb+1
    asl wb
    rol wb+1
    jmp -
_wants = [0, -STEER, STEER, 0, DRIFT_TURN, DRIFT_TURN - DRIFT_STEER, DRIFT_TURN + DRIFT_STEER, DRIFT_TURN, -DRIFT_TURN, -DRIFT_TURN - DRIFT_STEER, DRIFT_STEER - DRIFT_TURN, -DRIFT_TURN]
_low .byte <_wants
_high .byte >_wants

go:                     ; racer x moves by a (1/64 texel) in the direction y
    #times
    sty cnt
    lda sine,y
    tay
    jsr mul_y
    lda cnt
    bmi _west
    clc
    lda px_f,x
    adc wb
    sta px_f,x
    lda px_l,x
    adc wb+1
    sta px_l,x
    bcc _y
    inc px_h,x
    bcs _y              ; always
_west:
    sec
    lda px_f,x
    sbc wb
    sta px_f,x
    lda px_l,x
    sbc wb+1
    sta px_l,x
    bcs _y
    dec px_h,x
_y  ldy cnt
    lda cosine,y
    tay
    jsr mul_y
    lda cnt
    clc
    adc #$40
    bmi _south
    sec
    lda py_f,x
    sbc wb
    sta py_f,x
    lda py_l,x
    sbc wb+1
    sta py_l,x
    bcs +
    dec py_h,x
+   rts
_south:
    clc
    lda py_f,x
    adc wb
    sta py_f,x
    lda py_l,x
    adc wb+1
    sta py_l,x
    bcc +
    inc py_h,x
+   rts

    .if !TURNING            ; spin/view.asm has its own one
below:                  ; tile and surface under the hovercraft: what is drawn there
    lda py_h
    lsr
    tay                 ; the row of the map
    lsr
    ora #>MAP
    sta ptr+1
    tya
    lsr
    lda #0
    ror
    sta ptr
    lda px_h
    lsr
    tay
    lda (ptr),y
    tay
    lda kinds,y
    sta tile
    cmp #K_MIXED
    beq _look
    cmp #K_PAD
    bcc +
    lda #K_ROAD
+   sta surface
    rts
_look:                  ; the point of the character
    tya
    sta ptr
    lda #0
    asl ptr
    rol
    asl ptr
    rol
    asl ptr
    rol
    ora #>CHARS
    sta ptr+1
    lda py_l
    asl
    rol
    rol
    and #3
    sta wa
    lda py_h
    and #1
    asl
    asl
    ora wa
    tay                 ; its row
    lda px_l
    asl
    lda px_h
    and #1
    rol
    tax                 ; its column
    lda (ptr),y
    and _mask,x
    beq _road           ; %00
    ldx #K_WATER
    tay
    and #$aa
    beq +               ; %01
    ldx #K_SNOW
    tya
    and #$55
    beq +               ; %10
_road:
    ldx #K_ROAD         ; %11: the kerb
+   stx surface
    rts
_mask .byte $c0, $30, $0c, $03
    .endif

laps:
    lda lapmsg
    beq +
    dec lapmsg
+   lda round           ; all points of the way: or one could turn round behind the line
    cmp lap
    bcc _r
    lda py_h            ; just behind the line?
    cmp fin_y
    bcs _r
    clc
    adc #20
    cmp fin_y
    bcc _r
    lda px_h
    cmp fin_x2
    bcs _r
    inc lap
    lda lap
    cmp #1
    beq _new            ; the first time: only the start
    ldx #2
-   lda laptime,x
    sta lastlap,x
    dex
    bpl -
    lda laptime         ; is it the best lap?
    cmp best
    lda laptime+1
    sbc best+1
    lda laptime+2
    sbc best+2
    bcs +
    mov best, laptime
    lda laptime+2
    sta best+2
+   lda #100
    sta lapmsg
    lda lap
    cmp #LAP_COUNT + 1
    bne _sound          ; a name: a new + between here and there would take the branch
    dec lap
    lda #0              ; the finish: it steers itself from now on
    sta lift
    sta lift+1
    sta lift_v
    sta lift_v+1
    sta boost
    sta drift
    sta charge
    sta rush
    lda #3
    sta state
    lda #75
    sta timer
    ldx #1
    stx place
    ldx #CRAFTS - 1     ; who was here before us?
-   jsr home
    lda #0
    ldy home_h,x
    iny
    beq +               ; not yet
    inc place
    lda #1
+   sta before,x
    dex
    bne -
    lda clock
    sta home_l
    lda clock+1
    sta home_h
    jsr steer_rival
_sound:
    lda #2
    jsr sound_on
_new:
    lda #0
    sta laptime
    sta laptime+1
    sta laptime+2
_r  rts

pilot:                  ; behind the finish
    lda yaw_h
    sta yaw+1
    sta course+1
    .if RING
    lda #0
    sta yaw
    sta course
    lda #3
    ldx #look
    ldy #yaw
    jsr toward
    jsr arrivals
    .endif
    lda timer
    beq +
    dec timer
    rts
+   lda press           ; the table comes when all are here, or with fire
    bne +
    jsr missing
    beq _r
    .if RING
    inc rows_seen       ; all rows stay for a moment (ring/arrive.asm)
    lda rows_seen
    cmp #ROWS_STAY
    bcc _r
    .endif
+   jmp results
_r  rts

guide:                  ; wrong direction, water, stuck
    .if RING
    lda parity
    and #3
    bne _far
    .endif
    ldy nxt
    lda way_x,y
    sec
    sbc px_h
    sta dx
    lda way_y,y
    sec
    sbc py_h
    sta dy
    .if !RING
    lda parity
    and #3
    bne _far
    .endif
    jsr towards
    sec
    sbc yaw+1
    tax
    clc                 ; the help: 8 for each 256th of a turn, at most HELP. The half of it
    adc #HELP / 8
    cmp #HELP / 4 + 1
    bcs _much
    txa
    asl
    asl
    jmp _helped
_much:
    lda #HELP / 2
    cpx #$80
    bcc _helped
    lda #<(256 - HELP / 2)
_helped:
    sta pull
    txa
    clc
    adc #$40
    bpl _right          ; less than a quarter of a turn
    lda wrong
    cmp #WRONG_N
    bcs _far
    adc #4
    sta wrong
    bne _far            ; always
_right:
    lda #0
    sta wrong
_far:
    inc late
    lda late
    cmp #TOO_LATE
    bcs _back
    lda surface
    cmp #K_WATER
    bne _dry
    lda lift+1
    bne _r
    inc wet
    lda wet
    cmp #LOST
    bne _r
_back:                  ; onto the point before the next one, looking at the next one
    ldy nxt
    dey
    bpl +
    ldy way_n
    dey
+   lda way_x,y
    sta px_h
    lda way_y,y
    sta py_h
    ldy nxt
    lda way_x,y
    sec
    sbc px_h
    sta dx
    lda way_y,y
    sec
    sbc py_h
    sta dy
    jsr towards
    sta yaw+1
    sta course+1
    .if RING
    sta look+1
    .endif
    lda #0
    sta yaw
    sta course
    sta late
    sta px_l
    sta py_l
    sta speed+1
    sta turn
    sta turn+1
    sta drift
    sta charge
    sta boost
    lda #30             ; it falls from above
    sta lift+1
    lda #2
    jsr sound_on
_dry:
    lda #0
    sta wet
_r  rts
