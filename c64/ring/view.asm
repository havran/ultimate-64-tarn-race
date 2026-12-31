; The camera: 40 texels behind us, seen in the direction "look". What the drawing wants to know: camx, camy, k0; and the direction of each of the two frames of a picture

factor .macro           ; a = 0 to 255: for the products
    sta m1l
    sta m1h
    eor #$ff
    sta m2l
    sta m2h
    .endm

from_ .macro            ; \1 = half of \2: 1/32 texel; minus or plus 40 texels in the direction "looked" (\3: 0 or 64: sine, cosine). Between two of the 256 directions too
    ldx looked+1
    lda \2_h
    lsr
    tay
    lda \2_l
    ror
    .if \3 == 0
    sec
    sbc back_l,x
    sta \1
    tya
    sbc back_h,x
    sta \1+1
    .else
    clc
    adc back_l + \3,x
    sta \1
    tya
    adc back_h + \3,x
    sta \1+1
    .endif
    lda back_l + \3 + 1,x
    sec
    sbc back_l + \3,x
    jsr part_of
    .if \3 == 0
    sta wa
    sty wa+1
    sec
    lda \1
    sbc wa
    sta \1
    lda \1+1
    sbc wa+1
    .else
    clc
    adc \1
    sta \1
    tya
    adc \1+1
    .endif
    sta \1+1
    bpl _inside         ; outside of the world: at its edge
    lda #0
    ldy \2_h
    bpl _low
    lda #$ff
_low sta \1
    and #$7f
    sta \1+1
_inside:
    .endm

camera:
; ---- the direction in quarters of a degree, 0 = east
    ldx look+1
    ldy look
    clc
    lda quart_f,x
    adc part_f,y
    sta wa
    lda quart_l,x
    adc part_l,y
    sta wb
    lda quart_h,x
    adc #0
    sta wb+1
    asl wa
    bcc +
    inc wb
    bne +
    inc wb+1
+   sec                 ; the first direction in the picture
    lda wb
    sbc #MIDDLE
    sta wb
    bcs +
    dec wb+1
; ---- how far to turn. Both frames of a picture have the same characters, so between them only 0 to 7 points are possible, and not over the edge of a character. Even steps count more here than the right
; direction: what is missing comes a little at a time. The camera stands where this direction wants it, so the ground does not move under us for that
+   sec                 ; the speed: "look" goes a quarter of the way to "course" in each step, so in an even turn a step is a third of what is left. Two frames of it
    lda course
    sbc look
    sta wa
    lda course+1
    sbc look+1
    clc
    adc #8              ; -2048 to 2047
    cmp #16
    ldy #64
    bcs +
    asl wa              ; / 32, 64 in the middle
    rol
    asl wa
    rol
    asl wa
    rol
    and #127
    tay
+   lda ntsc
    beq +
    tya
    ora #128
    tay
+   lda turn_by,y
    sta who             ; points
    cmp #$80
    ror
    cmp #$80
    ror
    sta cnt             ; "look" is right between the two frames: a quarter of it more in the second one
    sec                 ; from the last frame to "look" -> a, y
    lda wb
    sbc stood
    tay
    lda wb+1
    sbc stood+1
    beq _forwards
    cmp #255
    beq _back
    tax                 ; the other way round
    bmi +
    tya                 ; the carry is set
    sbc #<1440
    tay
    txa
    sbc #>1440
    jmp _once
+   tya
    clc
    adc #<1440
    tay
    txa
    adc #>1440
_once:
    beq _forwards
    cmp #255
    bne _jump
_back:
    cpy #256 - 64
    bcs _near
_jump:                  ; too far: there at once
    lda wb
    sta wa
    lda wb+1
    sta wa+1
    lda #0
    sta wd
    beq _placed         ; always
_forwards:
    cpy #64
    bcs _jump
_near:
    tya                 ; what is missing after an even turn; the carry does not matter
    adc cnt
    sty cnt
    tay
    sec
    sbc who
    clc
    adc #16
    cmp #32
    bcs +               ; too much: all of it
    tax
    lda nudge,x
    adc who             ; the carry is clear
    tay
+   lda stood
    and #7
    sty who
    cpy #128
    bcs _left
    jsr split
    jmp _split
_left:
    eor #7              ; the same in the mirror
    tax
    lda #0
    sbc who             ; the carry is set
    sta who
    txa
    jsr split
    sec
    lda #0
    sbc wc
    sta wc
    sec
    lda #0
    sbc wd
    sta wd
_split:                 ; wc, wd = the two steps
    ldx #0
    clc
    lda wc
    bpl +
    dex
+
    adc stood
    sta wa
    txa
    adc stood+1
    sta wa+1
    lda wd              ; the middle of the picture, seen from "look"
    cmp #$80
    ror
    clc
    adc wc
    sec
    sbc cnt
_placed:                ; wa = the direction of the first frame, wd = the step to the second one, a = how far the picture is ahead of "look"
    and #63
    tay
    clc
    lda ahead_l,y
    adc look
    sta looked
    lda ahead_h,y
    adc look+1
    sta looked+1
    lda wa+1
    bpl +
    clc
    lda wa
    adc #<1440
    sta wa
    lda wa+1
    adc #>1440
    sta wa+1
+   cmp #>1440
    bcc +
    lda wa
    cmp #<1440
    bcc +
    sbc #<1440
    sta wa
    lda #0
    sta wa+1
+   lda wa
    and #7
    sta fine_a
    clc
    adc wd
    sta fine_b
    lda wa
    and #$f8
    ora fine_b
    sta stood
    clc                 ; the directions that are really in the middle
    adc #MIDDLE
    sta qb
    lda wa+1
    sta stood+1
    adc #0
    sta qb+1
    lda wa
    adc #MIDDLE
    sta qa
    lda wa+1
    adc #0
    sta qa+1
    lda wa+1
    lsr
    ror wa
    lsr
    ror wa
    lsr
    lda wa
    ror
    sta k0
    lda looked
    #factor
    #from_ camx, px, 0
    #from_ camy, py, 64
    lda camx            ; for the things: 1/64 texel
    asl
    sta cam_x
    lda camx+1
    rol
    sta cam_x+1
    lda camy
    asl
    sta cam_y
    lda camy+1
    rol
    sta cam_y+1
    lda set
    eor #2
    sta set
    tax
    lda #$17
    sec
    sbc fine_a
    sta s_fine,x
    lda #$17
    sec
    sbc fine_b
    sta s_fine+1,x
; ---- the stripes of the kerbs: the speed times 1.3 for each step, 256 = a phase of 3 texels
    lda speed+1
    lsr
    lsr
    sta wa
    lsr
    lsr
    clc
    adc wa
    adc speed+1
    bcc +
    lda #255
+   sta wb
    ldy ran_
    dey
    bmi +
    beq +
-   jsr _along
    dey
    bne -
+   jsr _along
    lda way+1
    sta s_phase,x
    lda way             ; the second frame
    clc
    adc wb
    lda way+1
    adc #0
    and #15
    sta s_phase+1,x
    rts
_along:
    clc
    lda way
    adc wb
    sta way
    lda way+1
    adc #0
    and #15
    sta way+1
    rts

split:                  ; a turn of "who" points to the right, a = 0 to 7: where we are in the character -> wc = the step to the first frame, wd = from there to the second one
    sta wc
    lda who
    lsr
    clc
    adc wc
    ora #7              ; the last point of the character in which the first frame would be
    sec
    sbc wc
    cmp who
    bcs _all            ; the second one is there too
    sta wd
    lsr
    clc
    adc wd
    cmp who
    lda wd
    bcs _half           ; at least two thirds of the way: as far as that
    adc #1              ; else the first frame begins the next character
    sta wc
    lda who
    lsr
    adc #0
    cmp #8
    bcc +
    lda #7
+   sta wd
    rts
_all:
    lda who
_half:
    sta wc
    lsr
    adc #0
    cmp #8
    bcc +
    lda #7
+   sta wd
    sec
    lda wc
    sbc wd
    sta wc
    rts

part_of:                ; a (-32 to 32) times the factor / 256 -> a, y = its upper half
    cmp #$80
    bcs +
    tay
    sec
    lda (m1l),y
    sbc (m2l),y
    lda (m1h),y
    sbc (m2h),y
    ldy #0
    rts
+   eor #255
    tay
    iny
    sec
    lda (m1l),y
    sbc (m2l),y
    lda (m1h),y
    sbc (m2h),y
    eor #255
    ldy #255
    clc
    adc #1
    bne +
    ldy #0
+   rts

below:                  ; tile and surface under the hovercraft, from the map of the ground
    lda py_h
    lsr
    lsr
    tax
    lda rings.ROWT + 16,x
    sta ptr
    lda rings.ROWT + 96 + 16,x
    sta ptr+1
    lda px_h
    lsr
    lsr
    clc
    adc #16
    tay
    lda (ptr),y
    bmi _edge
    tax
    lda tiles,x
    sta tile
    cmp #K_WATER + 1
    bcc +
    lda #K_ROAD
+   sta surface
    rts
_edge:                  ; how far the edge is, 1/2 texel; and what the place in the entry adds
    sta wa
    tya
    clc
    adc #80
    tay
    lda (ptr),y
    sta wa+1
    lda px_l
    asl
    rol
    rol
    and #3
    sta wb
    lda px_h
    asl
    asl
    and #12
    ora wb
    sta wb
    lda py_l            ; the same * 16
    lsr
    lsr
    and #$30
    ora wb
    sta wb
    lda py_h
    asl
    asl
    asl
    asl
    asl
    asl
    ora wb
    tax
    lda rings.CP,x
    sta ptr
    lda rings.CP + 256,x
    sta ptr+1
    ldy wa
    clc
    lda (ptr),y
    adc wa+1
    adc #24             ; the bias of the other part
    ldx #K_WATER
    cmp #SHORE_AT
    bcs +
    dex
    cmp #EDGE_AT
    bcs +
    dex
+   stx surface
    stx tile
    rts
tiles   .byte K_ROAD, K_ROAD, K_SNOW, K_WATER, K_PAD, K_RAMP, K_RAMP, K_ROAD     ; 6: a ramp on the snow
    .cerror K_ROAD != 0 || K_SNOW != 1 || K_WATER != 2
