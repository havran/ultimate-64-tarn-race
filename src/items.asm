; Boxes on the road, and what is in them: 1 a shot that flies along the way to the one in front, 2 a mine, 3 a shield, 4 a boost. The stick up uses it.

BOXES = 9
MINES = 4
OBJECTS = BOXES + MINES
SHOT_SPEED = 250
SHOT_LIFE = 200         ; steps
GONE = $ff              ; obj_t: 0 = it is there, else a box comes back after so many steps
SPIN = 50
BOX_BACK = 40           ; steps, when a rival took it: short, or there is nothing left for us
BOX_OURS = 150

items:                  ; a step
    ldx #CRAFTS - 1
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
    lda #CRAFTS - 1
    sta who
_one:
    ldx who
    lda item,x
    beq _none
    cpx split
    beq _we
    bcc _we
    dec wait,x
    bne _none
    jsr use
    ldx who             ; no place for a shot: later
    inc wait,x
_none:
    dec who
    bpl _one
    bmi _boxes          ; always
_we lda using,x
    beq _none
    jsr use
    jmp _none
_boxes:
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
    ldy #CRAFTS - 1
-   ldx offset,y
    jsr near
    bcs +
    ldx cnt
    cpx #BOXES
    bcs _mine
    lda #BOX_BACK       ; a box
    sta obj_t,x
    cpy split
    beq _ours
    bcc _ours
    lda gifts,y
    sta item,y
    jsr random
    and #127
    adc #30
    sta wait,y
    bne +               ; always
_ours:
    lda #BOX_OURS
    sta obj_t,x
    lda item,y
    bne +
_roll:
    jsr random
    and #3
    tax
    bne _good
    lda place           ; a shot, but nobody is in front of us
    cmp #1
    beq _roll
_good:
    inx
    txa
    sta item,y
    lda #2
    jsr sound_on
    bne +               ; always
_mine:
    lda above,y          ; it jumps over it
    bne +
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
    lda #SPIN + 100     ; not again soon
    sta shield,x
    lda #40
    sta r_speed_h,x
    lda #4
    jmp sound_on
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
    sta rush,x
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
    sta ang+1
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
    ldy #CRAFTS
    lda life
    beq +
    cpx split           ; the second one is for us only
    beq _ours
    bcs _r2
_ours:
    iny
    lda life+1
    bne _r2             ; both fly: keep it
+   sty cnt
    lda #0
    sta item,x
    lda #SHOT_LIFE
    sta life - CRAFTS,y
    txa
    sta owner - CRAFTS,y
    lda nxt,x
    sta nxt,y
    lda r_yaw_l,x
    sta r_yaw_l,y
    lda r_yaw_h,x
    sta r_yaw_h,y
    lda #GONE           ; the nearest one in front
    sta goal - CRAFTS,y
    sta wa+1
    ldy #CRAFTS - 1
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
    sta goal - CRAFTS,x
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
    lda #ACTORS - 1
    sta who
_one:
    ldx who
    lda life - CRAFTS,x
    bne +
    jmp _next
+
    dec life - CRAFTS,x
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
    ldy goal - CRAFTS,x
    bmi _steer
    lda nxt,y           ; near its goal: straight to it
    clc
    adc #1
    sec
    sbc nxt,x
    cmp #3
    bcs _steer
    cpy split           ; we are warned
    beq _warn
    bcs +
_warn:
    lda life - CRAFTS,x
    and #7
    bne +
    lda #1
    sta sound
    lda #4
    sta sound_t
+   lda offset,y
    tay
    jsr aim_at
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
    ldy #CRAFTS - 1
-   tya
    ldx who
    cmp owner - CRAFTS,x
    beq +
    ldx offset,y
    jsr near
    bcs +
    ldx who
    lda #0
    sta life - CRAFTS,x
    lda above,y         ; it can be jumped over
    bne _next
    tya
    tax
    jsr hit
    jmp _next
+   dey
    bpl -
_next:
    dec who
    lda who
    cmp #CRAFTS
    bcc +
    jmp _one
+   rts

aim_at:                 ; the place y behind pos_x -> wa, wb. x stays
    lda pos_x+1,y
    sta wa
    lda pos_x+2,y
    sta wa+1
    lda pos_y+1,y
    sta wb
    lda pos_y+2,y
    sta wb+1
    rts
gifts   = * - 1         ; what rival 1 to 7 find in a box
    .byte 4, 3, 1, 3, 2, 1, 4
goal    .fill 2         ; of the shots: to whom, GONE: nobody
owner   .fill 2
mine_n  .byte 0
