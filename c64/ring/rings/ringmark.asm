; The marks on the ground: boost pads, ramps, the line. rings.py puts this into the bank behind the rings, with its tables (SINE ... COL); ringcode.asm calls it.
; find: which marks do we see, and which cells of which rows are they? A mark is a rectangle on the ground that we see from the front. paint: when a row is ready, over it.
        jmp find
        jmp paint

; ---- find: zero page behind PZ, which is not in use yet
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
lx      = PZ + 28               ; the first eighth that can be near enough
ly      = PZ + 29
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
wide_l  = PZ + 50
wide_h  = PZ + 51

find    lda #0
        .for i = FIRST_MARK_ROW, i < ROWS, i += 1
        sta N_ITEMS + i
        .endfor
        lda has                 ; what the last picture had has to go
        sta any
        lda #0
        sta has
        lda #$ff
        sta size_of
        sec
        lda OWN_X+1
        sbc #16
        sta lx
        sec
        lda OWN_Y+1
        sbc #16
        sta ly
        ldx MARKS
        dex
        bmi _end
_loop   lda MARK_X8,x
        sec
        sbc lx
        cmp #33
        bcs _next
        lda MARK_Y8,x           ; the carry is clear
        sbc ly
        cmp #32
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
        jmp ++
+       lda wide_hi,x
        sta wide_h
        lda wide_lo,x
+       sta wide_l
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
next_row lda row
        clc
        adc #(>COL) - FIRST_MARK_ROW
        sta table_p + 1
        ldy left
        lda (table_p),y
        sta at_left
        ldy right
        lda (table_p),y
        cmp at_left
        beq skip_row
        bcc skip_row
        pha
        ldx row
        ldy N_ITEMS,x
        cpy #SLOTS
        bcs full_row
        inc N_ITEMS,x
        tya
        adc row_4,x
        tax
        pla
        sta ITEM_TO,x
        lda at_left
        sta ITEM_FROM,x
        lda up
        ldy row
        cpy last
        bne +
        ora last_e
        bcs ++                  ; the carry is set
+       ora #3
+       tay
        lda shape_of,y
        ldy mk
        clc
        adc MARK_CHAR,y
        sta ITEM_CHAR,x
        lda #1
        sta has
skip_row   lda #0
        sta up
        lda row
        inc row
        cmp last
        bcc next_row
none    ldx mk
        rts
full_row   pla
        jmp skip_row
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
        ldx SIZE_K,y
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

; ---- paint: x = the row. A row remembers which cells of the colour RAM are not the sea (from, to, the colour; 0: more than one)
paint   lda N_ITEMS,x
        ora WAS_TO,x
        bne +
        rts
+       stx row_now
        lda row_lo,x
        sta scr
        lda #>chars
        sta mid + 1
        lda N_ITEMS,x
        bne +
        lda row_hi,x
        ora #$d8
        sta scr + 1
        jsr sea_again           ; nothing here any more
        ldx row_now
        lda #0
        sta WAS_FROM,x
        sta WAS_TO,x
        sta WAS_COL,x
        rts
+       sta count
        lda row_hi,x
        sta scr + 1
        lda row_4,x
        sta item
_item   ldy item                ; the characters
        lda ITEM_TO,y
        sec
        sbc ITEM_FROM,y
        tax
        lda into_chars,x
        sta mid
        lda ITEM_FROM,y
        tax
        lda ITEM_CHAR,y
        sta end                 ; (only for a moment)
        txa
        tay
        lda end
        jsr go_on
        inc item
        dec count
        bne _item
        lda scr + 1             ; the colours: is it one piece?
        ora #$d8
        sta scr + 1
        ldy row_now
        lda N_ITEMS,y
        sta count
        ldx row_4,y
        lda ITEM_FROM,x
        sta first
        lda ITEM_TO,x
        sta behind
        jsr colour_x
        sta colour
_more   dec count
        beq _one
        inx
        jsr colour_x
        cmp colour
        beq +
        jmp several
+       lda behind
        cmp ITEM_FROM,x
        bcs +
        jmp several
+       lda ITEM_TO,x
        cmp first
        bcs +
        jmp several
+       cmp behind
        bcc +
        sta behind
+       lda ITEM_FROM,x
        cmp first
        bcs _more
        sta first
        bcc _more
_one    ldx row_now
        lda WAS_COL,x
        cmp colour
        beq _same
        jsr sea_again
        lda behind
        sta end
        ldy first
        lda colour
        jsr fill
        jmp remember
_same   lda WAS_FROM,x          ; the same colour: only what changes
        cmp first
        bne +
        lda WAS_TO,x
        cmp behind
        bne +
        rts
+       lda WAS_TO,x            ; the sea at the left of it
        cmp first
        bcc +
        lda first
+       sta end
        ldy WAS_FROM,x
        lda sea_colour
        jsr fill
        ldx row_now
        lda WAS_TO,x            ; and at the right
        sta end
        ldy WAS_FROM,x
        cpy behind
        bcs +
        ldy behind
+       lda sea_colour
        jsr fill
        ldx row_now
        lda WAS_FROM,x          ; what is new at the left
        cmp behind
        bcc +
        lda behind
+       sta end
        ldy first
        lda colour
        jsr fill
        ldx row_now
        lda behind              ; and at the right
        sta end
        ldy WAS_TO,x
        cpy first
        bcs +
        ldy first
+       lda colour
        jsr fill
remember ldx row_now
        lda first
        sta WAS_FROM,x
        lda behind
        sta WAS_TO,x
        lda colour
        sta WAS_COL,x
        rts
several ldx row_now             ; more than one colour, or something between them
        jsr sea_again
        ldx row_now
        lda N_ITEMS,x
        sta count
        lda row_4,x
        sta item
        lda #COLS
        sta first
        lda #0
        sta behind
-       ldx item
        lda ITEM_TO,x
        sta end
        cmp behind
        bcc +
        sta behind
+       jsr colour_x
        ldy ITEM_FROM,x
        cpy first
        bcs +
        sty first
+       jsr fill
        inc item
        dec count
        bne -
        lda #0
        sta colour
        beq remember

sea_again lda WAS_TO,x
        sta end
        ldy WAS_FROM,x
        lda sea_colour
fill    cpy end                 ; a into the colour RAM, cells y to end - 1; x is lost
        bcs +
        sty mid                 ; (only for a moment)
        pha
        lda end
        sbc mid                 ; the carry is clear: one less
        tax
        lda into_chars + 1,x
        sta mid
        pla
go_on   jmp (mid)
+       rts
colour_x ldy ITEM_CHAR,x        ; the colour of piece x
        lda kind_of - MARK_0,y
        tay
        lda mark_colour,y
        rts
        .cerror (* & 255) + 3 * COLS > 255, "the chain has to lie in one page"
chars   .rept COLS
        sta (scr),y
        iny
        .endrept
chars_end rts

; ---- small tables: rings.py puts them behind the tables with 180 numbers
small_1 .segment
deep_hi .byte >TOP_16, >TOP_11, >TOP_8, >TOP_8
wide_lo .byte <WIDE_0, <WIDE_1, <WIDE_2, <WIDE_3
wide_hi .byte >WIDE_0, >WIDE_1, >WIDE_2, >WIDE_3
row_4   .byte 4 * range(ROWS)
; first pair of lines * 4 + last one -> 0 whole, 1 to 3 without the first ones, 4 to 6 only the first ones
shape_of .byte 4, 5, 6, 0,  0, 4, 5, 1,  0, 0, 3, 2,  0, 0, 0, 3

two_less .byte 2, 1, 0
kind_of .byte 0,0,0,0,0,0,0, 1,1,1,1,1,1,1, 2,2,2,2,2,2,2
        .endsegment
small_2 .segment
row_lo  .byte <(SCREEN + 40 * range(ROWS))
row_hi  .byte >(SCREEN + 40 * range(ROWS))
into_chars .byte <(chars_end - 3 * range(COLS + 1))
        .endsegment
