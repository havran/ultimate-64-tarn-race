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
    ldx who             ; no place for a shot: later. Not in the next step: this is an event each time
    lda #12
    sta wait,x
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
    jsr random          ; a rival finds each of them equally often
    and #3
    clc
    adc #1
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
    cpy #1
    bne _its
    lda other + place - speed
_its:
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
    ldy #0              ; and nobody else
    beq +               ; always
+   dey
    bpl -
    ldx cnt
    jmp _next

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
    lda #$38            ; use.asm
    jmp event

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
    jsr to_point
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
goal    .fill 2         ; of the shots: to whom, GONE: nobody
owner   .fill 2
mine_n  .byte 0
