; Comes from the REU to TEXT, see event: x = who uses its item. When there is no place for a shot it keeps it

use_it:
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
    cpx split           ; not for the others: this sound warns us of a shot
    beq +
    bcs _r2
+   lda #1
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
