; The ground: for each line one goes along a straight line over the map, 160 steps, one for 2 pixels. From line c_double on two lines are the same.
;
; A place on the map has 16 bits: 6 for the tile, 4 for the texel, 6 behind it. x and vl: texel and 1/16. They always count down; when one goes below 0, the
; next tile begins (cross_u, cross_v). In a positive direction they are turned round, and "where" turns them back.
; What the tile has is not a colour: "add" of its type (rp) is added, and "ramp" has the colour. So the tiles of the edges are distances (tools/gen.py).
; Steps are 1/4096 texel; 8 points side by side get steps of 1/16 texel each that are right together.
;
; "body" draws 8 points. All that stays the same in a line is written into its code: the steps, the line, and for each 8 points the pages. For the lines
; that are drawn once it is another one than for two at a time (once, twice): the same places, so all else need not know.

mul:                    ; arg * fac / 256 -> res. x stays
    lda #0
    sta res
    ldy #4
_loop:
    .for i = 0, i < 2, i += 1
    lsr fac
    bcc +
    sta res+1
    clc
    lda res
    adc arg
    sta res
    lda res+1
    adc arg+1
+   ror
    ror res
    .endfor
    dey
    bne _loop
    sta res+1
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

view:                   ; the camera stands 40 texels (with two players 56) behind the hovercraft
    mov ang, look
    jsr direction
    mov view_x, pos_x+1
    mov view_y, pos_y+1
    lda #0
    sta arg
    lda one.c_camera
    sta arg+1
    lda sn
    sta fac
    jsr mul
    #signed view_x, view_x, res, sn_s, 1
    lda cs
    sta fac
    jsr mul
    #signed view_y, view_y, res, cs_s, 0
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
    ldx flip
    sta one.sky_fine,x
    lsr wa+1
    ror wa
    lsr wa+1
    ror wa
    lsr wa+1
    ror wa
    lda wa
    sta one.sky_x,x
    rts

cross_u:                ; one tile further. The carry is clear, afterwards set. x stays
    lda mp
_1  adc #1
    eor mp              ; in the same row: at the end of the world it begins again
    and #63
    eor mp
    sta mp
tile_u:
    ldy #0
    lda (mp),y
    tay
    lda (pages),y
    sta tp+1
    lda (adds),y
    sta rp
    sec
    rts
cross_v:                ; the same, and a = vl
    lda mp
_1  adc #64
    sta mp
_3  bcc _tile           ; or bcs
    lda mp+1
_2  adc #0
    and #>$0fff
    ora #>MAP
    sta mp+1
    jsr region
_tile:
    ldy #0
    lda (mp),y
    tay
    lda (pages),y
    sta tp+1
    lda (adds),y
    sta rp
    lda vl
    sec
    rts
region:                 ; 16 rows of tiles have their own types. a = mp+1
    and #$0c
    lsr
    lsr
    clc
    adc #>type_page
    sta pages+1
    adc #4
    sta adds+1
    rts

POINT = 36              ; bytes for a point
STEP_U = body + 2
PUT_1 = body + 31      ; where the first line is written, only "twice"
PUT_2 = body + 34
once                    ; the bytes from 4 on
    .byte 6             ; of bcs
    jsr cross_u
    bit $ffff           ; never comes here
    lda vl
ONCE_V = * + 1 - once + 4
    sbc #0
    sta vl
    bcs +
    jsr cross_v
+   and #$f0
    eor where,x
    tay
    lda (tp),y
    tay
    lda (rp),y          ; never more than 255
    sta $ffff
twice
    .byte 3
    jsr cross_u
    lda vl
TWICE_V = * + 1 - twice + 4
    sbc #0
    sta vl
    bcs +
    jsr cross_v
+   and #$f0
    eor where,x
    tay
    lda (tp),y
    tay
    lda (rp),y
    sta $ffff
    sta $ffff
    .cerror twice - once != POINT - 4 || * - twice != POINT - 4

ground:
    lda #>ramp
    sta rp+1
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
+   jsr products
    lda #0
    sta tp
    sta li
    lda #<once
    ldy #>once
    jsr make_body
    mva at_v, #ONCE_V - 2
    lda #<one_page
    ldy #>one_page
    sta next_page+1
    sty next_page+2
_line:
    ldx li
    cpx one.c_double
    bne +
    lda #<twice
    ldy #>twice
    jsr make_body
    mva at_v, #TWICE_V - 2
    lda #<two_pages
    ldy #>two_pages
    sta next_page+1
    sty next_page+2
    ldx li
+   lda scale_l,x       ; the step of this line * cosine and sine: the four digits
    tay
    and #15
    sta wa
    tya
    lsr
    lsr
    lsr
    lsr
    sta wa+1
    lda scale_h,x
    tay
    and #15
    sta wb
    tya
    lsr
    lsr
    lsr
    lsr
    tax
    ldy wb
    clc
    lda times_16,x
    adc times_l,y
    sta du
    lda times_h16,x
    adc times_h,y
    sta du+1
    lda times_16+16,x
    adc times_l+16,y
    sta dv
    lda times_h16+16,x
    adc times_h+16,y
    sta dv+1
    ldx wa+1
    ldy wa
    lda times_h16,x
    adc times_h,y
    adc du
    sta du
    bcc +
    inc du+1
    clc
+   lda times_h16+16,x
    adc times_h+16,y
    adc dv
    sta dv
    bcc +
    inc dv+1
+   lda dv+1            ; 1.5 * dv = the way to the middle of the line
    lsr
    sta res+1
    lda dv
    ror
    clc
    adc dv
    sta res
    lda res+1
    adc dv+1
    sta res+1
    #plus sign_1, wa, view_x
    lda du+1
    lsr
    sta res+1
    lda du
    ror
    clc
    adc du
    sta res
    lda res+1
    adc du+1
    sta res+1
    #plus sign_2, wb, view_y
    #half_line du
    #plus sign_3, wa, wa
    #half_line dv
    #plus sign_4, wb, wb
    lda wa+1            ; -> tile and place in it
    lsr
    ror wa
    lsr
    ror wa
    sta mp
    lda wa
    bit quad
    bvs +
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
    bmi +
    eor #$ff
+   sta vl
    mov wa, du
    ldy #0
    jsr phases
    mov wa, dv
    ldy at_v
    jsr phases
    lda mp+1
    jsr region
    jsr tile_u
    lda li              ; the lines
    clc
    adc buf_or
    ldy li
    cpy one.c_double
    bcc +
    .for k = 0, k < 8, k += 1
    sta PUT_1 + k * POINT
    .endfor
    inc li
    adc #0              ; the carry is set
+   .for k = 0, k < 8, k += 1
    sta PUT_2 + k * POINT
    .endfor
    inc li
    ldx ul
    lda #$40
    clc
    jmp next_page

two_pages:              ; the pages of 8 points, a = the first one. The carry is clear
    .for k = 0, k < 8, k += 1
    sta PUT_1 + 1 + k * POINT
    sta PUT_2 + 1 + k * POINT
    .if k < 7
    adc #1
    .endif
    .endfor
    jmp body
one_page:
    .for k = 0, k < 8, k += 1
    sta PUT_2 + 1 + k * POINT
    .if k < 7
    adc #1
    .endif
    .endfor
body:
    .for k = 0, k < 8, k += 1
    txa
    sbx #0
    .byte $b0           ; bcs
    .fill POINT - 4
    .endfor
    lda PUT_2 + 1 + 7 * POINT
    adc #0              ; the carry is set
end_at cmp #$d0
    beq gap
next_page:
    jmp one_page        ; or two_pages
gap:
    cmp #$f0
    beq +
    lda #$f0            ; $e0 follows $cf
    sta end_at+1
    lda #$e0
    clc
    bne next_page       ; always
+   lda #$d0
    sta end_at+1
    lda li
    cmp one.c_lines
    bcs +
    jmp ground._line
+   rts

make_body:              ; ay = once or twice
    sta _from+1
    sty _from+2
    ldy #POINT - 5
_from
    lda once,y
    .for k = 0, k < 8, k += 1
    sta body + 4 + k * POINT,y
    .endfor
    dey
    bpl _from
    rts

plus .segment             ; \1: label. \2 = \3 + res, or - ("signs" writes the instructions)
\1 clc
    lda \3
    adc res
    sta \2
    lda \3+1
    adc res+1
    sta \2+1
    .endm

half_line .macro        ; round the step to 1/128 texel, so that 8 of them are whole sixteenths; res = 80 of them
    clc
    lda \1
    adc #16
    and #$e0
    sta \1
    bcc +
    inc \1+1
+   lda \1+1
    lsr
    sta res+1
    lda \1
    ror
    lsr res+1
    ror                 ; -> carry clear
    adc \1
    sta res
    lda res+1
    adc \1+1
    sta res+1
    .endm

phases:                 ; wa -> 8 steps into the code
    ldx #$80
    clc
    .for k = 0, k < 8, k += 1
    txa
    adc wa
    tax
    lda wa+1
    adc #0
    sta STEP_U + k * POINT,y
    .endfor
    rts

products:               ; 0 to 15 times cosine, sine: / 1 (times_l, times_h), / 16 (times_h16), * 16 (times_16, the low byte)
    ldx #0
    lda cs
    jsr _one
    lda sn
_one:
    sta fac
    ldy #16
    lda #0
    sta wa
    sta wa+1
-   lda wa+1
    sta times_h,x
    asl
    asl
    asl
    asl
    sta wb
    lda wa
    sta times_l,x
    lsr
    lsr
    lsr
    lsr
    ora wb
    sta times_h16,x
    lda wa
    asl
    asl
    asl
    asl
    sta times_16,x
    clc
    lda wa
    adc fac
    sta wa
    bcc +
    inc wa+1
+   inx
    dey
    bne -
    rts

make_where:             ; the texel of x, and what turns vl round. And the steps of the tiles, and + or -
    ldx #0
-   txa
    lsr
    lsr
    lsr
    lsr
    bit quad
    bvs +
    eor #$0f
+   bit quad
    bmi +
    eor #$f0
+   sta where,x
    inx
    bne -
    lda #1
    bit quad
    bvc +
    lda #$ff
+   sta cross_u._1 + 1
    lda #64
    ldx #$90            ; bcc: no carry, the high byte stays
    ldy #0
    bit quad
    bpl +
    lda #192
    ldx #$b0
    ldy #$ff
+   sta cross_v._1 + 1
    stx cross_v._3
    sty cross_v._2 + 1
    ldx #$18            ; clc, adc
    ldy #$65
    bit quad
    bvs +
    ldx #$38            ; sec, sbc
    ldy #$e5
+   #signs sign_2
    #signs sign_3
    ldx #$18
    ldy #$65
    bit quad
    bmi +
    ldx #$38
    ldy #$e5
+   #signs sign_4
    txa
    eor #$20
    tax
    tya
    eor #$80
    tay
    #signs sign_1
    rts
signs .macro
    stx \1
    sty \1 + 3
    sty \1 + 9
    .endm
