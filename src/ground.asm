; The ground: for each line one goes along a straight line over the map, 160 steps, one for 2 pixels. From line DOUBLE on two lines are the same.
;
; A place on the map has 16 bits: 6 for the tile, 4 for the texel, 6 behind it. ul, vl: texel and 1/16. When they overflow, the next tile begins
; (cross_u, cross_v). When a direction is negative they count backwards ("where" turns them round), so there is only one kind of overflow.
; What the tile has is not a colour: "add" of its type is added, and "ramp" has the colour. So the tiles of the edges are distances (tools/gen.py).
; Steps are 1/4096 texel; 8 points side by side get steps of 1/16 texel each that are right together.

mul:                    ; arg * fac / 256 -> res
    lda #0
    sta res
    sta res+1
    ldy #4
_loop:
    .for i = 0, i < 2, i += 1
    lsr fac
    bcc +
    clc
    lda res
    adc arg
    sta res
    lda res+1
    adc arg+1
    sta res+1
+   ror res+1
    ror res
    .endfor
    dey
    bne _loop
    rts

signed .macro           ; \1 = \2 + \3, or - when bit 7 of \4 (eor \5) is set
    lda \4
    .if \5
    eor #$80
    .endif
    bmi +
    clc
    lda \2
    adc \3
    sta \1
    lda \2+1
    adc \3+1
    sta \1+1
    jmp ++
+   sec
    lda \2
    sbc \3
    sta \1
    lda \2+1
    sbc \3+1
    sta \1+1
+
    .endm

view:                   ; the camera stands 40 texels behind the hovercraft
    mov ang, look
    jsr direction
    mov view_x, pos_x+1
    mov view_y, pos_y+1
    lda sn
    jsr _ten
    #signed view_x, view_x, wa, sn_s, 1
    lda cs
    jsr _ten
    #signed view_y, view_y, wa, cs_s, 0
    lda look+1          ; the panorama: 1280 pixels around
    sta wa
    lda #0
    sta wa+1
    lda look
    sta arg
    lda look+1
    sta arg+1           ; 5 * look / 256
    asl
    rol wa+1
    asl
    rol wa+1
    clc
    adc wa
    sta wa
    bcc +
    inc wa+1
+   lda look
    sta fac
    lda #0
    sta arg+1
    lda #5
    sta arg
    jsr mul
    clc
    lda res
    adc wa
    sta wa
    bcc +
    inc wa+1
+   lda wa
    and #7
    eor #$1f            ; multicolour, 40 columns, 7 - x
    sta sky_fine
    lsr wa+1
    ror wa
    lsr wa+1
    ror wa
    lsr wa+1
    ror wa
    lda wa
    sta sky_x
    rts
_ten:                   ; 10 * a -> wa
    sta wa
    ldx #0
    stx wa+1
    asl
    rol wa+1
    asl
    rol wa+1
    clc
    adc wa
    bcc +
    inc wa+1
+   asl
    rol wa+1
    sta wa
    rts

cross_u:                ; carry set. One tile further
    lda mp
_1  adc #0
    eor mp              ; in the same row: at the end of the world it begins again
    and #63
    eor mp
    sta mp
    ldy #0
    lda (mp),y
    tay
    lda (pages),y
    sta tp+1
    lda (adds),y
    sta add
    ldy ul
    clc
    rts
region:                 ; 16 rows of tiles have their own types
    lda mp+1
    and #$0c
    lsr
    lsr
    clc
    adc #>type_page
    sta pages+1
    adc #4
    sta adds+1
    rts
cross_v:
    lda mp
_1  adc #63
    sta mp
    lda mp+1
_2  adc #0
    and #>$0fff
    ora #>MAP
    sta mp+1
    jsr region
    ldy #0
    lda (mp),y
    tay
    lda (pages),y
    sta tp+1
    lda (adds),y
    sta add
    ldy ul
    lda vl
    clc
    rts

ground:
    lda cs_s            ; u runs with the cosine, v with the sine
    and #$80
    lsr
    sta wa
    lda sn_s
    and #$80
    ora wa
    ora #1
    cmp quad
    beq +
    sta quad
    jsr make_where
+   lda #0
    sta tp
    sta li
_line:
    ldx li
    lda scale_l,x
    sta arg
    lda scale_h,x
    sta arg+1
    lda cs
    sta fac
    jsr mul
    mov du, res
    lda sn
    sta fac
    jsr mul
    mov dv, res
    lsr res+1           ; 1.5 * dv = the way to the middle of the line
    ror res
    #add16 res, dv
    #signed wa, view_x, res, sn_s, 0
    lda du+1
    lsr
    sta res+1
    lda du
    ror
    sta res
    #add16 res, du
    #signed wb, view_y, res, cs_s, 1
    #half_line du, wa, cs_s
    #half_line dv, wb, sn_s
    lda wa+1            ; -> tile and place in it
    lsr
    ror wa
    lsr
    ror wa
    sta mp
    lda wa
    bit quad
    bvc +
    eor #$ff
+   sta ul
    lda wb+1
    lsr
    ror wb
    lsr
    ror wb
    ldx #0              ; 64 * tile
    stx mp+1
    lsr
    ror mp+1
    lsr
    ror mp+1
    ora #>MAP
    ldx mp+1
    sta mp+1
    txa
    ora mp
    sta mp
    lda wb
    bit quad
    bpl +
    eor #$ff
+   sta vl
    mov wa, du
    ldy #0
    jsr phases
    mov wa, dv
    ldy #8
    jsr phases
    jsr region
    ldy #0
    lda (mp),y
    tay
    lda (pages),y
    sta tp+1
    lda (adds),y
    sta add
    lda li
    cmp #DOUBLE
    bcs _two
    clc
    adc buf_or
    tax
    clc
    jsr line_points
    inc li
    jmp _line
_two:
    clc
    adc buf_or
    tax
    clc
    jsr line_points
    lda li
    adc #2              ; the carry is clear
    sta li
    cmp #LINES
    bcs +
    jmp _line
+   rts

half_line .macro        ; round the step to 1/128 texel, so that 8 of them are whole sixteenths; \2 goes 80 of them back
    clc
    lda \1
    adc #16
    and #$e0
    sta \1
    lda \1+1
    adc #0
    sta \1+1
    lsr
    sta res+1
    lda \1
    ror
    lsr res+1
    ror
    sta res
    #add16 res, \1
    #signed \2, \2, res, \3, 1
    .endm

phases:                 ; wa -> 8 steps at pu + y
    ldx #$80
    clc
    .for k = 0, k < 8, k += 1
    txa
    adc wa
    tax
    lda wa+1
    adc #0
    sta pu + k,y
    .endfor
    rts
    .cerror pv != pu + 8

make_where:             ; the texel of ul, and what turns vl round. And the steps of the tiles
    ldx #0
-   txa
    lsr
    lsr
    lsr
    lsr
    bit quad
    bvc +
    eor #$0f
+   bit quad
    bpl +
    eor #$f0
+   sta where,x
    inx
    bne -
    lda #0
    bit quad
    bvc +
    lda #$fe            ; + carry = -1
+   sta cross_u._1 + 1
    lda #63
    ldy #0
    bit quad
    bpl +
    lda #$bf
    ldy #$ff
+   sta cross_v._1 + 1
    sty cross_v._2 + 1
    rts

points .macro           ; \1: stores for a point
    lda #19
    sta group
_group:
    ldy group
    lda _bases,y
    .for k = 0, k < 8, k += 1
    .for s = 0, s < \1, s += 1
    sta _points + k * (_end - _points) / 8 + (_end - _points) / 8 - 3 * (\1 - s) + 2
    .endfor
    .if k < 7
    adc #1
    .endif
    .endfor
_points
    .for k = 0, k < 8, k += 1
    lda ul
    adc pu + k
    sta ul
    tay
    bcc +
    jsr cross_u
+   lda vl
    adc pv + k
    sta vl
    bcc +
    jsr cross_v
+   and #$f0
    eor where,y
    tay
    lda (tp),y
    adc add             ; never more than 255
    tay
    lda ramp,y
    .for s = 0, s < \1, s += 1
    sta $ff00 + s,x
    .endfor
    .endfor
_end
    dec group
    bmi +
    jmp _group
+   rts
_bases
    .for g = 19, g >= 0, g -= 1
    .byte page_of(8 * g)
    .endfor
    .endm

line_points: #points 2       ; two lines, also where the next one covers the second: 0.6 ms (estimate), but 300 bytes less
