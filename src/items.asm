; Boxes on the road, and what is in them: 1 a shot that flies along the way to the one in front, 2 a mine, 3 a shield, 4 a boost. The stick up uses it.

BOXES = 9
MINES = 4
OBJECTS = BOXES + MINES
SHOT_SPEED = 250
SHOT_LIFE = 200         ; steps
GONE = $ff              ; obj_t: 0 = it is there, else a box comes back after so many steps
SPIN = 50

items_new:
    lda #0
    ldx #items_end - items_start - 1
-   sta items_start,x
    dex
    bpl -
    ldx #OBJECTS - 1
-   lda #GONE
    cpx #BOXES
    bcs +
    lda box_x,x
    sta obj_x,x
    lda box_y,x
    sta obj_y,x
    lda #0
+   sta obj_t,x
    dex
    bpl -
    rts

items:                  ; a step
    ldx #3
-   lda shield,x
    beq +
    dec shield,x
+   lda spun,x
    beq +
    dec spun,x
+   lda rush,x
    beq +
    dec rush,x
+   dex
    bpl -
; ---- we
    lda state
    cmp #2
    bne _rivals
    lda use_now
    beq _rivals
    ldx #0
    jsr use
_rivals:
    lda #3
    sta who
-   ldx who
    lda item,x
    beq +
    dec wait,x
    bne +
    jsr use
    ldx who             ; no place for a shot: later
    inc wait,x
+   dec who
    bne -
; ---- the boxes and mines
    ldx #OBJECTS - 1
_object:
    lda obj_t,x
    beq _there
    cpx #BOXES
    bcs _next
    dec obj_t,x
_next:
    dex
    bpl _object
    jmp shots
_there:
    stx cnt
    lda obj_x,x
    sta wa
    lda obj_y,x
    sta wb
    ldy #3
-   ldx offset,y
    jsr near
    bcs +
    ldx cnt
    cpx #BOXES
    bcs _mine
    lda #200            ; a box
    sta obj_t,x
    lda item,y
    bne +
    jsr random
    and #3
    clc
    adc #1
    sta item,y
    jsr random
    and #127
    adc #30
    sta wait,y
    cpy #0
    bne +
    lda #2
    jsr sound_on
    bne +               ; always
_mine:
    cpy #0
    bne _bang
    lda lift+1          ; we jump over it
    bne +
_bang:
    lda #GONE
    sta obj_t,x
    tya
    tax
    jsr hit
    ldx cnt
    bpl _next           ; always
+   dey
    bpl -
    ldx cnt
    bpl _next           ; always

near:                   ; x: a place behind pos_x, wa, wb: another one, 4 texels -> carry clear: near
    sec
    lda pos_x+2,x
    sbc wa
    clc
    adc #2
    cmp #5
    bcs +
    sec
    lda pos_y+2,x
    sbc wb
    clc
    adc #2
    cmp #5
+   rts

hit:                    ; x = who. y stays
    lda spun,x
    bne _r
    lda shield,x
    beq +
    lda #0
    sta shield,x
    rts
+   lda #SPIN
    sta spun,x
    lda #40
    sta r_speed_h,x
    lda #4
    jsr sound_on
    txa
    bne _r
    sta drift
    sta charge
    sta boost
    lda #40
    sta speed+1
_r  rts

use:                    ; x = who
    ldy item,x
    beq _r
    dey
    bne +
    jmp _shot
+
    dey
    beq _mine
    lda #0
    sta item,x
    dey
    beq _shield
    lda #80             ; the boost
    cpx #0
    beq +
    sta rush,x
    rts
+   jsr boost_on
_r  rts
_shield:
    lda #250
    sta shield,x
    lda #1
    jmp sound_on
_mine:
    tya
    sta item,x
    lda r_yaw_h,x
    cpx #0
    bne +
    lda yaw+1
+   sta ang+1
    ldy offset,x
    sty off
    jsr direction
    lda #6              ; 24 texels behind it
    sta arg+1
    lda sn
    sta fac
    jsr mul
    inc mine_n
    lda mine_n
    and #MINES - 1
    tax
    ldy off
    lda res+1
    bit sn_s
    bmi +
    eor #$ff
    clc
    adc #1
+   clc
    adc pos_x+2,y
    sta obj_x + BOXES,x
    lda cs
    sta fac
    jsr mul
    ldy off
    lda res+1
    bit cs_s
    bpl +
    eor #$ff
    clc
    adc #1
+   clc
    adc pos_y+2,y
    sta obj_y + BOXES,x
    lda #0
    sta obj_t + BOXES,x
_r2 rts
_shot:
    ldy #4
    lda life
    beq +
    iny
    lda life+1
    bne _r2             ; both fly: keep it
+   sty cnt
    lda #0
    sta item,x
    lda #SHOT_LIFE
    sta life - 4,y
    txa
    sta owner - 4,y
    lda nxt,x
    sta nxt,y
    lda r_yaw_l,x
    sta r_yaw_l,y
    lda r_yaw_h,x
    cpx #0
    bne +
    lda yaw+1
+   sta r_yaw_h,y
    lda #GONE           ; the nearest one in front
    sta goal - 4,y
    sta wa+1
    ldy #3
-   lda key_l,x
    cmp key_l,y
    lda key_h,x
    sbc key_h,y
    bcs +
    lda key_l,y
    cmp wa
    lda key_h,y
    sbc wa+1
    bcs +
    lda key_l,y
    sta wa
    lda key_h,y
    sta wa+1
    stx wb
    ldx cnt
    tya
    sta goal - 4,x
    ldx wb
+   dey
    bpl -
    ldy offset,x
    ldx cnt
    lda offset,x
    tax
    lda #6
    sta cnt
-   lda pos_x,y
    sta pos_x,x
    inx
    iny
    dec cnt
    bne -
    lda #3
    jmp sound_on

shots:
    lda #5
    sta who
_one:
    ldx who
    lda life - 4,x
    bne +
    jmp _next
+
    dec life - 4,x
    jsr advance
    ldx who
    ldy nxt,x
    lda way_x,y
    sta wa+1
    lda way_y,y
    sta wb+1
    lda #0
    sta wa
    sta wb
    ldy goal - 4,x
    bmi _steer
    lda nxt,y           ; near its goal: straight to it
    clc
    adc #1
    sec
    sbc nxt,x
    cmp #3
    bcs _steer
    cpy #0              ; we are warned
    bne +
    lda life - 4,x
    and #7
    bne +
    lda #1
    jsr sound_on
    lda #4
    sta sound_t
+   lda offset,y
    tay
    lda pos_x+1,y
    sta wa
    lda pos_x+2,y
    sta wa+1
    lda pos_y+1,y
    sta wb
    lda pos_y+2,y
    sta wb+1
_steer:
    jsr steer_to
    lda #0
    sta arg
    lda #SHOT_SPEED
    sta arg+1
    lda offset,x
    tax
    jsr go
    ldx who
    lda offset,x
    tay
    lda pos_x+2,y
    sta wa
    lda pos_y+2,y
    sta wb
    ldy #3
-   tya
    ldx who
    cmp owner - 4,x
    beq +
    ldx offset,y
    jsr near
    bcs +
    ldx who
    lda #0
    sta life - 4,x
    tya
    tax
    jsr hit
    jmp _next
+   dey
    bpl -
_next:
    dec who
    lda who
    cmp #4
    bcc +
    jmp _one
+   rts
