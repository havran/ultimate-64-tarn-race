; Boxes on the road, and what is in them: 1 a shot that flies along the way to the one in front, 2 a mine, 3 a shield, 4 a boost. The stick up uses it.
; Boxes and mines are characters of the map, so nobody has to look where they are: one sees them under oneself.

BOXES = 9
MINES = 4
SHOT_SPEED = 250
SHOT_LIFE = 200         ; steps
SPIN = 50
BOX_BACK = 3            ; 16 steps, when a rival took it: short, or there is nothing left for us
BOX_OURS = 9

begin_items:
    ldx #size(spot_there) - 1
    lda #1
-   sta spot_there,x
    dex
    bpl -
    rts

items:                  ; a step, for us
    lda shield
    beq +
    dec shield
+   ldx #0
    lda lift+1
    bne _air
    .if RING
    lda parity              ; in one of two steps
    lsr
    bcs _air
    jsr under_it
    cmp #K_BOX
    bcc _air
    bne +
    jsr take_box
    jmp _air
+   jsr take_mine
    .else
    lda tile
    cmp #K_BOX
    bne +
    jsr take_box
+   lda tile
    cmp #K_MINE
    bne _air
    jsr take_mine
    .endif
_air:
    lda joy             ; up, just now
    and #1
    tay
    eor upped
    sty upped
    beq +
    cpy #0
    beq +
    lda item
    beq +
    jsr use
+   lda parity          ; is a box there again? One of them in a step
    and #15
    cmp #BOXES
    bcs _r
    tax
    lda box_t,x
    beq _r
    dec box_t,x
    bne _r
    inc spot_there,x
    .if RING
    .elsif TURNING
    jsr corner_of
    lda #C_BOX
    ldx #3
-   jsr put_square
    dex
    bpl -
    .else
    ldy #C_BOX
    jsr corner_of
    ldx #0
-   tya
    pha
    ldy square,x
    sta (ptr),y
    pla
    tay
    iny
    inx
    cpx #4
    bne -
    stx dirty
    .endif
_r  rts

    .if RING                ; there are no characters: a list, as in the 3D race
under_it:               ; what is under racer x -> a: K_BOX, K_MINE or less; wa: which one. y is gone
    ldy nxt,x           ; boxes are only at some points of the way: three beside each other
    lda t_row,y
    bmi _mines
    tay
    lda #3
    sta wb
_box:
    lda spot_there,y
    beq _next
    #is_near spot_x, spot_y
    bcs _next
    sty wa
    lda #K_BOX
    rts
_next:
    iny
    dec wb
    bne _box
_mines:
    lda mines_out
    beq _none
    ldy #MINES - 1
    txa
    bne _mine
    lda parity          ; for us it is asked in each step: one of them is enough
    and #MINES - 1
    tay
    lda mine_on,y
    beq _none
    #is_near mine_x, mine_y
    lda #0
    bcs _none
    sty wa
    lda #K_MINE
    rts
_mine:
    lda mine_on,y
    beq +
    #is_near mine_x, mine_y
    bcs +
    sty wa
    lda #K_MINE
    rts
+   dey
    bpl _mine
    lda #0
_none:
    rts
is_near .macro          ; racer x and the thing y -> carry clear
    lda px_h,x
    sec
    sbc \1,y
    clc
    adc #2
    cmp #5
    bcs _far
    lda py_h,x
    sec
    sbc \2,y
    clc
    adc #2
    cmp #5
_far:
    .endm
take_mine:              ; x = who is on it, wa = which one
    ldy wa
    lda #0
    sta mine_on,y
    dec mines_out
    jmp hit
take_box:               ; x = who, wa = which one
    stx who
    ldy wa
    lda #0
    sta spot_there,y
    jmp box_taken
    .else
corner_of:              ; box x -> ptr
    lda spot_x,x
    sta wa
    lda spot_y,x
at_map:                 ; wa, a: a character of the map -> ptr. x, y stay
    .if TURNING             ; ptr_2: the row below it
    sty _y
    tay
    lda page_of,y
    sta ptr+1
    lda page_of + 1,y
    sta ptr_2+1
    lda wa
    sta ptr
    sta ptr_2
    ldy _y
    rts
_y  .byte 0
put_square:             ; a: the character number x of the 2 x 2 at ptr. a, x stay
    ldy square,x
    cpx #2
    bcs +
    sta (ptr),y
    rts
+   sta (ptr_2),y
    rts
get_square:             ; -> a
    ldy square,x
    cpx #2
    bcs +
    lda (ptr),y
    rts
+   lda (ptr_2),y
    rts
square  .byte 0, 1, 0, 1
    .else
    lsr
    ora #>MAP
    sta ptr+1
    lda #0
    ror
    ora wa
    sta ptr
    rts
square  .byte 0, 1, 128, 129
    .endif

under_it:               ; what is under racer x -> a: K_...; wa, wa+1: its character. y is gone
    lda px_h,x
    lsr
    sta wa
    lda py_h,x
    lsr
    sta wa+1
    jsr at_map
    ldy #0
    lda (ptr),y
    .if TURNING
    bpl +
    lda #K_MIXED        ; an edge
    rts
+
    .endif
    tay
    lda kinds,y
    rts

take_box:               ; x = who
    stx who
    jsr under_it        ; for wa
    ldy #BOXES - 1
_one:
    lda wa
    sec
    sbc spot_x,y
    cmp #2
    bcs _next
    lda wa+1
    sec
    sbc spot_y,y
    cmp #2
    bcc _this
_next:
    dey
    bpl _one
    rts
_this:
    lda spot_there,y
    beq _next
    lda #0
    sta spot_there,y
    tya
    pha
    tax
    jsr corner_of
    txa
    asl
    asl
    tax
    ldy #0
    jsr put_back
    pla
    tay
    .endif
box_taken:
    ldx who
    beq _ours
    lda #BOX_BACK
    sta box_t,y
    lda item,x
    bne _r
    jsr random          ; a rival finds each of them equally often
    and #3
    clc
    adc #1
    sta item,x
    jsr random
    and #127
    adc #30
    sta wait,x
_r  rts
_ours:
    lda #BOX_OURS
    sta box_t,y
    lda item
    bne _r
_roll:
    jsr random
    and #3
    bne +
    ldy place           ; a shot, but nobody is in front of us
    cpy #1
    beq _roll
+   clc
    adc #1
    sta item
    lda #2
    jmp sound_on

    .if !RING
put_back:               ; the four of box x / 4 (its first in x) to ptr
    .if TURNING
    txa
    tay                 ; the four in y to y + 3
    ldx #0
-   sty cnt
    lda box_under,y
    jsr put_square
    ldy cnt
    iny
    inx
    cpx #4
    bne -
    rts
    .else
-   lda box_under,x
    sty cnt
    pha
    lda square,y
    tay
    pla
    sta (ptr),y
    ldy cnt
    inx
    iny
    cpy #4
    bne -
    sty dirty
    rts
    .endif

take_mine:              ; x = who is on it
    stx who
    jsr under_it
    ldy #MINES - 1
_one:
    lda mine_on,y
    beq _next
    lda wa
    sec
    sbc mine_x,y
    cmp #2
    bcs _next
    lda wa+1
    sec
    sbc mine_y,y
    cmp #2
    bcs _next
    jsr mine_off
    ldx who
    jmp hit
_next:
    dey
    bpl _one
    rts

mine_off:               ; mine y: what was there before
    lda #0
    sta mine_on,y
    lda mine_x,y
    sta wa
    lda mine_y,y
    jsr at_map
    tya
    asl
    asl
    .if TURNING
    tay
    ldx #0
-   sty cnt
    lda under,y
    jsr put_square
    ldy cnt
    iny
    inx
    cpx #4
    bne -
    rts
    .else
    tax
    ldy #0
-   sty cnt
    lda square,y
    tay
    lda under,x
    sta (ptr),y
    ldy cnt
    inx
    iny
    cpy #4
    bne -
    sty dirty
    rts
    .endif

    .endif
hit:                    ; x = who
    lda spun,x
    bne _r
    lda shield,x
    beq +
    lda #0
    sta shield,x
    rts
+   lda #SPIN
    sta spun,x
    lda #SPIN + 100     ; not again soon
    sta shield,x
    lda #40
    sta spd_h,x
    lda #4
    jmp sound_on
_r  rts

use:                    ; x = who. When there is no place for a shot or a mine it stays
    ldy item,x
    dey
    beq _shot
    dey
    beq _mine
    lda #0
    sta item,x
    dey
    beq _shield
    lda #80             ; the boost
    sta rush,x
    cpx #0
    bne +
    jmp boost_on
+   rts
_shield:
    lda #250
    sta shield,x
    lda #1
    cpx #0
    bne +
    jmp sound_on
+   rts
_mine:
    jmp put_mine
_shot:
    ldy #0
    txa
    beq +
    iny                 ; the second one is for the rivals
+   lda life,y
    bne _r
    sta item,x
    lda #SHOT_LIFE
    sta life,y
    txa
    sta owner,y
    lda nxt,x
    sta nxt + CRAFTS,y
    lda yaw_h,x
    sta yaw_h + CRAFTS,y
    lda px_l,x
    sta px_l + CRAFTS,y
    lda px_h,x
    sta px_h + CRAFTS,y
    lda py_l,x
    sta py_l + CRAFTS,y
    lda py_h,x
    sta py_h + CRAFTS,y
    sty cnt
    lda #$ff            ; the nearest one in front
    sta goal,y
    sta wb
    sta wb+1
    ldy #CRAFTS - 1
-   lda key_l,x
    cmp key_l,y
    lda key_h,x
    sbc key_h,y
    bcs +
    lda key_l,y
    cmp wb
    lda key_h,y
    sbc wb+1
    bcs +
    lda key_l,y
    sta wb
    lda key_h,y
    sta wb+1
    stx wa
    ldx cnt
    tya
    sta goal,x
    ldx wa
+   dey
    bpl -
    lda cnt
    clc
    adc #CRAFTS
    tax
    lda #SHOT_SPEED
    jsr step_of
    lda #3
    jmp sound_on
_r  rts

    .if RING
put_mine:               ; 24 texels behind racer x
    lda mine_n
    clc
    adc #1
    and #MINES - 1
    sta mine_n          ; the oldest one goes away
    tay
    lda mine_on,y
    bne +
    lda #1
    sta mine_on,y
    inc mines_out
+   sty cnt
    lda #6
    #times
    ldy yaw_h,x
    lda sine,y
    tay
    jsr mul_y
    lda yaw_h,x
    asl                 ; it looks to the east: the mine is in the west
    lda wb+1
    bcs +
    eor #$ff
    adc #1
    clc
+   clc
    adc px_h,x
    ldy cnt
    sta mine_x,y
    ldy yaw_h,x
    lda cosine,y
    tay
    jsr mul_y
    lda yaw_h,x
    clc
    adc #$40
    asl                 ; to the north: it is in the south
    lda wb+1
    bcc +
    eor #$ff
    adc #0
+   clc
    adc py_h,x
    ldy cnt
    sta mine_y,y
    lda #0
    sta item,x
    rts
    .else
put_mine:               ; 24 texels behind racer x
    stx who
    lda #6
    #times
    ldy yaw_h,x
    lda sine,y
    tay
    jsr mul_y
    lda yaw_h,x
    bmi +
    lda wb+1
    eor #$ff
    clc
    adc #1
    jmp _x
+   lda wb+1
_x  clc
    adc px_h,x
    sec
    sbc #1
    lsr
    sta wa
    ldy yaw_h,x
    lda cosine,y
    tay
    jsr mul_y
    lda yaw_h,x
    clc
    adc #$40
    bpl +               ; it looks to the north: the mine is in the south
    lda wb+1
    eor #$ff
    clc
    adc #1
    jmp _y
+   lda wb+1
_y  clc
    adc py_h,x
    sec
    sbc #1
    lsr
    sta wa+1
    jsr at_map
    ldx #3              ; not on a box or another mine
-
    .if TURNING
    jsr get_square
    bmi +               ; an edge
    .else
    ldy square,x
    lda (ptr),y
    .endif
    tay
    lda kinds,y
    cmp #K_BOX
    bcs _r
+   dex
    bpl -
    lda wa+1
    pha
    lda wa
    pha
    inc mine_n
    lda mine_n
    and #MINES - 1
    tay
    lda mine_on,y       ; the oldest one goes away
    beq +
    tya
    pha
    jsr mine_off
    pla
    tay
+   pla
    sta wa
    sta mine_x,y
    pla
    sta mine_y,y
    jsr at_map
    lda #1
    sta mine_on,y
    tya
    asl
    asl
    .if TURNING
    tay
    ldx #0
-   sty cnt
    jsr get_square
    ldy cnt
    sta under,y
    lda #C_MINE
    jsr put_square
    ldy cnt
    iny
    inx
    cpx #4
    bne -
    .else
    tax
    ldy #0
-   sty cnt
    lda square,y
    tay
    lda (ptr),y
    sta under,x
    lda cnt
    clc
    adc #C_MINE
    sta (ptr),y
    ldy cnt
    inx
    iny
    cpy #4
    bne -
    sty dirty
    .endif
    ldx who
    lda #0
    sta item,x
_r  rts

    .endif
shots:                  ; a step
    ldx #CRAFTS
    jsr _shot
    ldx #CRAFTS + 1
_shot:
    lda life - CRAFTS,x
    beq _r
    dec life - CRAFTS,x
    jsr one_step
    txa
    eor parity
    lsr
    bcs _look
    jsr way_point       ; steering, each second step
    ldy goal - CRAFTS,x
    bmi _way
    lda nxt,y           ; near its goal: straight to it
    clc
    adc #1
    sec
    sbc nxt,x
    cmp #3
    bcs _way
    lda px_h,y
    sbc px_h,x          ; the carry is clear: 1 less does not matter
    sta dx
    lda py_h,y
    sec
    sbc py_h,x
    sta dy
    tya
    bne _aim
    lda life - CRAFTS,x ; we are warned
    and #6
    bne _aim
    lda #1
    sta sound
    lda #4
    sta sound_t
    bne _aim            ; always
_way:
    ldy nxt,x
    lda way_x,y
    sec
    sbc px_h,x
    sta dx
    lda way_y,y
    sec
    sbc py_h,x
    sta dy
_aim:
    jsr towards
    sta yaw_h,x
    lda #SHOT_SPEED
    jmp step_of
_look:                  ; does it hit?
    lda px_h,x
    clc
    adc #2
    sta wa
    lda py_h,x
    clc
    adc #2
    sta wb
    ldy #CRAFTS - 1
-   lda wa
    sec
    sbc px_h,y
    cmp #5
    bcs +
    lda wb
    sbc py_h,y          ; the carry is clear: 1 less
    cmp #5
    bcs +
    tya
    cmp owner - CRAFTS,x
    bne _there
+   dey
    bpl -
_r  rts
_there:
    lda #0
    sta life - CRAFTS,x
    tya
    tax
    bne _hit
    lda lift+1          ; we can jump over it
    bne _r
_hit:
    jmp hit
