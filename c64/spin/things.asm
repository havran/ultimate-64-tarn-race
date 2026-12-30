; The camera and the sprites: number x is racer x, we (0) stand at the same place of the picture

REACH   = 60            ; farther away than this (4 texels) in x or y nobody is seen
OWN_X   = 172           ; our sprite
OWN_Y   = 133
LEFT_X  = 8             ; from here on something of a sprite is seen
RIGHT_X = 335
TOP_Y   = 36
NO_Y    = 200           ; a sprite that is not seen: this line comes while the sprites belong to the panel. At 0 they would take time from the CPU in the upper border
LOW_Y   = 172           ; lower, and the points on the small map would come too soon behind it

moves:                  ; behind the steps of a picture: the view follows the hovercraft by 1/8 of the way for each, the rivals move
    lda ran
    beq _r
    cmp #2
    lda #3
    sbc #0              ; 2 or more: 1/4
    eor #1
    ldx #view
    ldy #yaw
    jsr toward
_more:
    lda state
    ldy #0              ; behind the finish we (0) are one of them
    cmp #3
    beq +
    iny
+   sty cnt
    ldx #CRAFTS - 1
    lda ran
    sec
    sbc #2
    bcc _one
    sta ran
-   #moved px, vx2
    #moved py, vy2
    dex
    cpx cnt
    bpl -
    lda ran
    bne _more
_r  rts
_one:
-   jsr one_step
    dex
    cpx cnt
    bpl -
    lda #0
    sta ran
    rts
moved   .macro
    clc
    lda \1_l,x
    adc \2_l,x
    sta \1_l,x
    lda \1_h,x
    adc \2_h,x
    sta \1_h,x
    .endm

camera:                 ; the nearest of the 256 angles, and where in its picture we are
    lda view
    asl
    lda view+1
    adc #0
    tax
    sec
    sbc #64             ; the tables of the map begin with a view to the east
    ldy turned_by       ; the first picture of all?
    bmi _new
    cmp angle
    beq _same
_new:
    stx look
    sta angle
    jsr turned
    jsr look_there
_same:
    jmp anchor

look_there:             ; the factors for the sprites: cosine and sine of the view, and .6 of them
    ldy look
    lda cosine,y
    #factor by_cos
    ldy look
    lda sine,y
    #factor by_sin
    lda #154            ; the tilt
    #times
    ldy look
    lda cosine,y
    tay
    jsr mul_y
    lda wb+1
    #factor by_low_cos
    ldy look
    lda sine,y
    tay
    jsr mul_y
    lda wb+1
    #factor by_low_sin
    lda look            ; bit 7: the sine is negative
    sta sin_sign
    clc
    adc #64
    sta cos_sign
    rts
factor .macro           ; a = 0 to 255: from now on each number can be multiplied by it
    sta \1
    sta \1 + 2
    eor #$ff
    sta \1 + 4
    sta \1 + 6
    .endm
init_factors:           ; the upper halves never change
    ldx #by_low_sin - by_cos + 1
-   lda #>SQ_L
    sta by_cos,x
    lda #>SQ_H
    sta by_cos + 2,x
    lda #>SQ2_L
    sta by_cos + 4,x
    lda #>SQ2_H
    sta by_cos + 6,x
    txa
    sec
    sbc #8
    tax
    bpl -
    rts

product .macro          ; far_x or far_y (y) * a factor, whole numbers, added to the sum \2 or taken away from it. \3 ^ \4: the sign, \5: turned round, \6: 0 rounded down, 1 up
    lda \3
    eor \4
    .if \5
    bpl _less
    .else
    bmi _less
    .endif
    lda (\1),y
    cmp (\1 + 4),y
    lda (\1 + 2),y
    sbc (\1 + 6),y      ; the carry is set
    .if !\6
    clc
    .endif
    adc \2
    sta \2
    bcc _done
    inc \2 + 1
    bcs _done           ; always
_less:
    lda (\1),y
    cmp (\1 + 4),y
    lda (\1 + 2),y
    sbc (\1 + 6),y
    eor #$ff
    .if !\6
    clc
    .endif
    adc \2
    sta \2
    bcs _done
    dec \2 + 1
_done:
    .endm

distance .macro         ; from us to racer x: \1 = how far (texels), \2 = bit 7: to the west or north. Too far: to "outside"
    sec
    lda \3_l,x
    sbc \3_l
    sta wa
    lda \3_h,x
    sbc \3_h
    bcc _less
    cmp #REACH
    bcs outside
    ldy #0
    beq _there          ; always
_less:
    cmp #256 - REACH
    bcc outside
    sta wa+1
    lda #0              ; the carry is set
    sbc wa
    sta wa
    lda #0
    sbc wa+1
    ldy #$80
_there:
    sty \2
    asl wa
    rol
    asl wa
    rol
    asl wa
    adc #0
    sta \1
    .endm

outside:
    sec
    rts
; racer or shot x -> carry clear: sum_x (2 bytes), sum_y: the place of its sprite
where_is:
    #distance far_x, sign_x, px
    #distance far_y, sign_y, py
    lda #OWN_Y
    sta sum_y
    lda #0
    sta sum_y+1
    ldy far_x
    #product by_low_sin, sum_y, sign_x, sin_sign, 1, 0
    ldy far_y
    #product by_low_cos, sum_y, sign_y, cos_sign, 0, 1
    lda sum_y+1         ; is it in the picture?
    bne outside
    lda sum_y
    cmp #TOP_Y
    bcc outside
    cmp #LOW_Y
    bcs _r
    lda #OWN_X
    sta sum_x
    lda #0
    sta sum_x+1
    #product by_sin, sum_x, sign_y, sin_sign, 0, 0
    ldy far_x
    #product by_cos, sum_x, sign_x, cos_sign, 0, 1
    lda sum_x+1
    beq _left
    cmp #1
    bne outside
    lda sum_x
    cmp #<RIGHT_X
_r  rts
_left:
    lda #LEFT_X - 1     ; -> carry clear: more than that
    cmp sum_x
    rts

sprites_on:             ; the picture of a sprite belongs to the screen, so other_screen comes before this
    ldx #CRAFTS - 1
_one:
    txa
    beq _we
    jsr where_is
    bcs _off
    lda sum_x
    sta next_x,x
    lda sum_y
    sta next_y,x
    lsr sum_x+1
_seen:
    rol next_msb        ; bit x at the end
    sec
    lda yaw_h,x
    sbc look
    ldy spun,x
    beq +
    sta wa              ; it turns when it was hit
    tya
    asl
    asl
    asl
    adc wa
+   clc
    adc #4
    lsr
    lsr
    lsr
    ldy rush,x
    beq +
    sta wa              ; flames
    lda frames
    and #2
    asl
    asl
    asl
    asl
    ora wa
+   clc
    adc #FIRST_BLOCK
    jsr sprite_block
    lda craft_colours,x
    ldy shield,x
    beq +
    tay
    lda frames
    and #4
    beq _dark
    ldy #1
_dark:
    tya
+   sta next_c,x
    dex
    bpl _one
    bmi _hop            ; always
_off:
    lda #NO_Y
    sta next_y,x
    clc
    rol next_msb
    dex
    bpl _one            ; always
_we:
    lda #OWN_X
    sta next_x
    lda #OWN_Y
    sta next_y
    clc
    bcc _seen           ; always
_hop:                   ; we are in the air: higher and larger
    lda lift+1
    beq _shots
    lsr
    sta wa
    lda next_y
    sec
    sbc wa
    sta next_y
    lda lift+1
    cmp #3
    bcc _shots
    lda own_block
    sec
    sbc #FIRST_BLOCK
    and #31
    lsr
    clc
    adc #FIRST_BLOCK + B_HIGH
    ldx #0
    jsr sprite_block
_shots:                 ; a shot takes a sprite that nobody needs now; if there is none, that of 7 in each second picture
    ldx #CRAFTS
    lda life
    beq +
    jsr _shot
+   ldx #CRAFTS + 1
    lda life+1
    beq no_shot
_shot:
    jsr where_is
    bcs no_shot
    ldx #CRAFTS - 1
-   lda next_y,x
    cmp #NO_Y
    beq _free
    dex
    bne -
    lda pictures
    lsr
    bcs no_shot
    ldx #CRAFTS - 1
_free:
    lda sum_y
    sta next_y,x
    lda sum_x
    sta next_x,x
    lda bit_of,x
    eor #$ff
    and next_msb
    ldy sum_x+1
    beq +
    ora bit_of,x
+   sta next_msb
    lda #2
    sta next_c,x
    lda #FIRST_BLOCK + B_SHOT
sprite_block:           ; a = the picture of sprite x. The screen: other_screen
    sta SCREEN_A + $3f8,x
    cpx #0
    bne no_shot
    sta own_block
no_shot:
    rts
bit_of  .byte 1, 2, 4, 8, 16, 32, 64, 128
own_block .byte 0
craft_colours .byte 7, 2, 5, 4, 8, 3, 10, 13     ; we are yellow, as in src/show.asm

; ---- the points on the small map: two of the eight in a picture
dots:
    lda dot_next
    clc
    adc #2
    and #7
    sta dot_next
    tax
    ldy #2
-   lda px_h,x
    #seven_32nds
    adc #SMALL_X
    sta dot_x,x
    lda py_h,x
    #seven_32nds
    adc #SMALL_Y
    sta dot_y,x
    inx
    dey
    bne -
    rts
seven_32nds .macro      ; a * 7 / 32: 56 points for the world. The carry is clear then
    lsr
    lsr
    sta wa
    lsr
    lsr
    lsr
    sta wa+1
    lda wa
    clc
    sbc wa+1            ; 1 less
    clc
    .endm
dot_next .byte 0
