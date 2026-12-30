; The camera: 40 texels behind us, seen in the direction "look". What the drawing wants to know: camx, camy, k0; and the direction of each of the two frames of a picture

factor .macro           ; a = 0 to 255: for the products
    sta m1l
    sta m1h
    eor #$ff
    sta m2l
    sta m2h
    .endm

from_ .macro            ; \1 = half of \2: 1/32 texel; minus or plus 40 texels in the direction \3 (0 or 64: sine, cosine). Between two of the 256 directions too
    ldx look+1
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
    lda look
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
+   sec                 ; how much it turned since the last picture: half of it more in the second frame
    lda look
    sbc looked
    sta wa
    lda look+1
    sbc looked+1
    sta wa+1
    lda look
    sta looked
    lda look+1
    sta looked+1
    lda wa+1            ; only -2048 to 2047
    clc
    adc #8
    cmp #16
    ldy #0
    bcs +
    lda wa
    .for i = 0, i < 4, i += 1
    lsr wa+1
    ror
    .endfor
    tay
+   lda half_turn,y
    sta who             ; between the two frames
    cmp #$80            ; the middle of both, minus what is to the left of the middle of the picture
    ror
    clc
    ldy #0
    cmp #$80
    bcc +
    dey
    clc
+   adc wb
    sta wa
    tya
    adc wb+1
    sta wa+1
    sec
    lda wa
    sbc #MIDDLE
    sta wa
    lda wa+1
    sbc #0
    sta wa+1
    bpl +
    clc
    lda wa
    adc #<1440
    sta wa
    lda wa+1
    adc #>1440
    sta wa+1
+   lda wa+1
    cmp #>1440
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
    sta cnt
    lda wa+1
    lsr
    ror wa
    lsr
    ror wa
    lsr
    ror wa
    lda wa
    sta k0
    lda who             ; how far the picture is moved in the two frames: only 0 to 7 is possible
    cmp #$80
    ror
    sta wb
    sec
    lda cnt
    sbc wb
    jsr _bounds
    sta fine_a
    sec
    lda who
    sbc wb
    clc
    adc cnt
    jsr _bounds
    sta fine_b
    lda k0              ; the directions that are really in the middle
    sta wa
    lda #0
    asl wa
    rol
    asl wa
    rol
    asl wa
    rol
    sta wa+1
    clc
    lda wa
    adc #MIDDLE
    sta wa
    bcc +
    inc wa+1
    clc
+   adc fine_a
    sta qa
    lda wa+1
    adc #0
    sta qa+1
    clc
    lda wa
    adc fine_b
    sta qb
    lda wa+1
    adc #0
    sta qb+1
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
_bounds:
    bmi +
    cmp #8
    bcc ++
    lda #7
    rts
+   lda #0
+   rts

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

mountains:              ; two screens for the sky: they are written where nobody sees it
    ldx set
    beq +
    ldx #1
+   lda k0
    cmp last_k0,x
    beq _r
    sta last_k0,x
    sta _from_0 + 1
    sta _from_1 + 1
    sta _from_2 + 1
    sta _from_3 + 1
    lda _screens,x
    .for i in _to_0, _to_1, _to_2, _to_3
    sta i + 2
    .endfor
    ldx #38
-
_from_0 lda panorama,x
_to_0   sta $c000 + 3 * 40,x
_from_1 lda panorama + 256,x
_to_1   sta $c000 + 4 * 40,x
_from_2 lda panorama + 512,x
_to_2   sta $c000 + 5 * 40,x
_from_3 lda panorama + 768,x
_to_3   sta $c000 + 6 * 40,x
    dex
    bpl -
_r  rts
_screens .byte $c0, $cc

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
