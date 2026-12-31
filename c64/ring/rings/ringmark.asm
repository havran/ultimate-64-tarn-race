; The marks on the ground: boost pads, ramps, the line. rings.py puts this into the bank behind the rings, with its tables (SINE ... COL); ringcode.asm calls it before the rows are drawn.
; find: which marks do we see, and which cells of which rows are they? A mark is a rectangle on the ground that we see from the front. ringpaint.asm paints them when a row is ready.
; Piece n (0 to 3) of a row has the number row + 16 * n. Zero page behind PZ, which is not in use yet
c_l     = PZ                    ; pointers into the table of squares: sum and difference, lower and upper bytes, with the cosine
c_h     = PZ + 2
cd_l    = PZ + 4
cd_h    = PZ + 6
s_l     = PZ + 8                ; and with the sine
s_h     = PZ + 10
sd_l    = PZ + 12
sd_h    = PZ + 14
xb      = PZ + 16               ; where the mark is, from us, + 128; and 255 - that
xn      = PZ + 17
yb      = PZ + 18
yn      = PZ + 19
z_l     = PZ + 20               ; turned: in front of us
z_h     = PZ + 21
o_l     = PZ + 22               ; to the right
o_h     = PZ + 23
cx_l    = PZ + 24               ; our place - 128
cx_h    = PZ + 25
cy_l    = PZ + 26
cy_h    = PZ + 27
lx      = PZ + 28               ; the first one that can be near enough
ly      = PZ + 29
wx      = PZ + 30               ; and how many
wy      = PZ + 31
size_of = PZ + 46               ; 4 bytes: tiles side by side in x, in y, only one, a piece of the line
size    = PZ + 33
mk      = PZ + 34
left    = PZ + 35
right   = PZ + 36
last    = PZ + 37               ; the last row, and how much of it (0 to 3)
last_e  = PZ + 38
up      = PZ + 39               ; how much of the first row is free (0 to 3), * 4
row     = PZ + 40
table_p     = PZ + 41
at_left    = PZ + 43
rows_p  = PZ + 44
plain   = PZ + 32
this    = PZ + 40 + 13          ; the character of this row
at_right = PZ + 40 + 14
straight = PZ + 40 + 15          ; $80: we look straight at the line
o_8     = PZ + 40 + 16          ; o without its sign, texels
wide_l  = PZ + 50
wide_h  = PZ + 51

find    lda has                 ; what the last picture had has to go
        sta any
        beq +
        lda #0
        sta has
        .for i = FIRST_MARK_ROW, i < ROWS, i += 1
        sta N_ITEMS + i
        .endfor
+       lda #$ff
        sta size_of
        ldy RAY0                ; the box around what can be seen in this direction, in steps of 8 texels; for y it is that of the direction 90 degrees before
        lda SIZE_K,y
        lsr
        lsr
        tax
        sec
        lda OWN_X+1
        adc BOX_FROM,x
        sta lx
        clc
        lda OWN_Y+1
        adc BOX_FROM + 15,x
        sta ly                  ; one less than lx would be: the carry is clear below
        lda BOX_WIDE,x
        sta wx
        lda BOX_WIDE + 15,x
        sta wy
        ldx MARKS
        dex
        bmi _end
_loop   lda MARK_X8,x
        sec
        sbc lx
        cmp wx
        bcs _next
        lda MARK_Y8,x           ; the carry is clear
        sbc ly
        cmp wy
        bcs _next
        jsr near
_next   dex
        bpl _loop
_end    lda has
        ora any
        sta any
        rts

none_   ldx mk
        rts
near    stx mk
        lda size_of             ; the first one that is near: sine and cosine
        bpl ready
        jsr prepare
ready   sec
        lda MARK_XL,x
        sbc cx_l
        tay
        lda MARK_XH,x
        sbc cx_h
        bne none_
        tya
        beq none_
        sta xb
        eor #255
        sta xn
        sec
        lda MARK_YL,x
        sbc cy_l
        tay
        lda MARK_YH,x
        sbc cy_h
        bne none_
        tya
        beq none_
        sta yb
        eor #255
        sta yn
        ; z = x * cos + y * sin
        sec
        ldy xb
        lda (c_l),y
        ldy xn
        sbc (cd_l),y
        sta z_l
        ldy xb
        lda (c_h),y
        ldy xn
        sbc (cd_h),y
        sta z_h
        clc
        ldy yb
        lda z_l
        adc (s_l),y
        sta z_l
        lda z_h
        adc (s_h),y
        sta z_h
        sec
        ldy yn
        lda z_l
        sbc (sd_l),y
        sta z_l
        lda z_h
        sbc (sd_h),y
        bmi none_
        asl z_l                 ; 256ths of nearly a texel
        rol
        cmp #16
        bcc none_
        sta z_h
        ; o = y * cos - x * sin
        sec
        ldy yb
        lda (c_l),y
        ldy yn
        sbc (cd_l),y
        sta o_l
        ldy yb
        lda (c_h),y
        ldy yn
        sbc (cd_h),y
        sta o_h
        sec
        ldy xb
        lda o_l
        sbc (s_l),y
        sta o_l
        lda o_h
        sbc (s_h),y
        sta o_h
        clc
        ldy xn
        lda o_l
        adc (sd_l),y
        sta o_l
        lda o_h
        adc (sd_h),y
        sta o_h
        clc
        adc #55
        cmp #110
        bcc +
        jmp none
+
        asl o_l
        rol o_h
        lda o_h
        bpl +
        eor #255
        clc
        adc #1
+       cmp z_h
        bcc +
        jmp none
+
        tax
        stx o_8
        ; how far away it is, as a logarithm: which lines
        ldy z_h
        lda LOG_1,y
        sec
        sbc LOG_1,x
        tax
        lda LOG_2,y
        clc
        adc HYP,x
        tay
        ldx mk
        lda MARK_LIES,x
        tax
        lda size_of,x
        sta size
        tax
        lda deep_hi,x
        sta table_p + 1
        adc #3                  ; the carry is clear
        sta rows_p + 1
        lda #0
        sta table_p
        sta rows_p
        lda (rows_p),y          ; the last pair of lines + 1
        bne +
        jmp none
+
        sta last
        lda (table_p),y             ; the first one
        cmp last
        bcc +
        jmp none
+
        tay
        lsr
        lsr
        sta row
        tya
        and #3
        asl
        asl
        sta up
        ldy last
        dey
        tya
        lsr
        lsr
        sta last
        tya
        and #3
        sta last_e
        ; its left and its right border
        ldy mk
        lda MARK_WH,y           ; the line knows how wide it is, the others from the direction in which we see them
        beq +
        sta wide_h
        lda MARK_WL,y
        sta wide_l
        bit straight              ; the line is the last three marks, the middle one behind the others: seen from the front all three are one
        bpl ++
        iny
        cpy MARKS
        bne ++
        ldy o_8                 ; (or it would not fit into the tables)
        cpy #80
        bcs ++
        ldy wide_h              ; three times as wide
        asl
        rol wide_h
        clc
        adc wide_l
        sta wide_l
        tya
        adc wide_h
        sta wide_h
        dec mk                  ; go on behind the other two
        dec mk
        jmp ++
+       lda wide_hi,x
        sta wide_h
        lda wide_lo,x
        sta wide_l
+
        lda o_l
        sec
        sbc wide_l
        lda o_h
        sbc wide_h
        eor #128
        sta left
        lda o_l
        clc
        adc wide_l
        lda o_h
        adc wide_h
        eor #128
        sta right
        ldy mk
        lda MARK_CHAR,y         ; the character of a whole row
        sta plain
        ldx up                  ; the first row
        lda row
        cmp last
        bne +
        txa
        ora last_e
        jmp ++
+       txa
        ora #3
+       tax
        clc
        lda shape_of,x
        adc plain
        sta this
        ldx row
        txa
        clc
        adc #(>COL) - FIRST_MARK_ROW
        sta table_p + 1         ; its lower half is 0
next_row
        ldy right               ; which cells
        lda (table_p),y
        ldy left
        cmp (table_p),y
        beq skip_row
        bcc skip_row
        sta at_right
        lda (table_p),y
        ldy N_ITEMS,x
        bne another
        inc N_ITEMS,x
        sta ITEM_FROM,x
        lda at_right
        sta ITEM_TO,x
        lda this
        sta ITEM_CHAR,x
        sta has
skip_row
        lda plain
        sta this
        inc table_p + 1
        inx
        cpx last
        bcc next_row
        beq last_row
none    ldx mk
        rts
last_row ldy last_e
        clc
        lda shape_of,y
        adc plain
        sta this
        bne next_row            ; always
another cpy #SLOTS
        bcs skip_row
        inc N_ITEMS,x
        sta at_left
        txa
        ora times_16,y
        tay
        lda at_left
        sta ITEM_FROM,y
        lda at_right
        sta ITEM_TO,y
        lda this
        sta ITEM_CHAR,y
        bne skip_row            ; always
prepare lda OWN_X+1              ; our place - 128, texels
        sta cx_l
        lda OWN_Y+1
        sta cy_l
        lda #0
        sta cx_h
        sta cy_h
        lda OWN_X
        .rept 3
        asl
        rol cx_l
        rol cx_h
        .endrept
        lda OWN_Y
        .rept 3
        asl
        rol cy_l
        rol cy_h
        .endrept
        .for i in cx_l, cy_l
        sec
        lda i
        sbc #128
        sta i
        lda i + 1
        sbc #0
        sta i + 1
        .endfor
        ldy RAY0
        lda COSINE,y
        sec
        sbc #128 - ACROSS
        cmp #2 * ACROSS + 1
        ror                     ; the carry is clear: we look along y, over the line
        eor #128
        sta straight
        lda SIZE_K,y
        and #3
        tax
        stx size_of
        lda two_less,x
        sta size_of + 1
        lda #3
        sta size_of + 2
        sta size_of + 3
        .for i, t in (0, COSINE), (8, SINE)
        lda t,y                 ; + 128
        sta c_l + i
        sta c_h + i
        clc
        adc #1
        sta cd_l + i
        sta cd_h + i
        lda #>SQ_LO
        sta c_l + i + 1
        adc #0
        sta cd_l + i + 1
        adc #2                  ; the carry is clear
        sta cd_h + i + 1
        lda #>SQ_HI
        sta c_h + i + 1
        .endfor
        ldx mk
        rts

; ---- small tables: rings.py puts them behind the tables with 180 numbers
small_1 .segment
deep_hi .byte >TOP_16, >TOP_11, >TOP_8, >TOP_8
wide_lo .byte <WIDE_0, <WIDE_1, <WIDE_2, <WIDE_3
wide_hi .byte >WIDE_0, >WIDE_1, >WIDE_2, >WIDE_3
times_16 .byte 0, 16, 32, 48
; first pair of lines * 4 + last one -> 0 whole, 1 to 3 without the first ones, 4 to 6 only the first ones
shape_of .byte 4, 5, 6, 0,  0, 4, 5, 1,  0, 0, 3, 2,  0, 0, 0, 3

two_less .byte 2, 1, 0
        .endsegment
small_2 .segment                ; for each 18 degrees: where the box begins, less 1, and how wide it is
BOX_FROM .byte BOX_FROM_
BOX_WIDE .byte BOX_WIDE_
        .endsegment
