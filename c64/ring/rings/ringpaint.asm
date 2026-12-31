; The marks on the ground, the second part: when a row is ready they are painted over it, characters and colours. rings.py makes paint.bin of it, for the bank with the mountains (../pan.py)
; x = the row, all marks come here row by row, from the top. A row remembers which cells of the colour RAM are not the sea: from, to, the kind of mark; kind 0: nothing or more than one
paint   ldy N_ITEMS,x
        dey
        bmi nothing
        beq +
        jmp more_
+       jsr chars_of            ; one piece
        ldy ITEM_CHAR,x
        lda kind_of - MARK_0,y
        cmp WAS_KIND,x
        bne new_kind
        lda ITEM_FROM,x         ; the same colour: only what changes
        cmp WAS_FROM,x
        bne at_left
        lda ITEM_TO,x
        cmp WAS_TO,x
        bne at_right
        rts

nothing lda WAS_TO,x            ; nothing here now: and before?
        beq _clean
        jsr sea_again
        lda #0
        sta WAS_FROM,x
        sta WAS_TO,x
        sta WAS_KIND,x
_clean  rts

apart   lda kind_of - MARK_0,y
        bne all_new             ; always
new_kind ldy ITEM_FROM,x
        sty first
        ldy ITEM_TO,x
        sty behind
all_new sta kind
        jsr sea_again
        ldy kind
        lda mark_colour - 1,y
        jsr colour_all
remember lda first
        sta WAS_FROM,x
        lda behind
        sta WAS_TO,x
        lda kind
        sta WAS_KIND,x
        rts

at_left sta first
        lda ITEM_TO,x
        sta behind
        bne edges               ; always
at_right sta behind
        lda ITEM_FROM,x
        sta first
edges   lda first               ; (y = the character)
        cmp WAS_TO,x
        bcs apart
        lda WAS_FROM,x
        cmp behind
        bcs apart
        lda kind_of - MARK_0,y
        tay
        lda mark_colour - 1,y
        sta colour
        lda row_lo,x
        sta colr
        lda row_col,x
        sta colr + 1
        ldy WAS_FROM,x
        cpy first
        beq _right
        bcs +
        lda first               ; the sea at the left of it
        sta end
        lda sea_colour
        jsr few
        jmp ++
+       sty end                 ; it is wider at the left
        ldy first
        lda colour
        jsr few
+       lda first
        sta WAS_FROM,x
_right  ldy WAS_TO,x
        cpy behind
        beq _same
        bcs +
        lda behind              ; wider at the right
        sta end
        lda colour
        jsr few
        jmp ++
+       sty end
        ldy behind
        lda sea_colour
        jsr few
+       lda behind
        sta WAS_TO,x
_same   rts
few     sta (colr),y
        iny
        cpy end
        bne few
        rts

more_   stx row_now             ; more than one piece
        lda N_ITEMS,x
        sta count
-       jsr chars_of
        txa
        clc
        adc #16
        tax
        dec count
        bne -
        ldx row_now             ; the colours: are they one piece?
        lda N_ITEMS,x
        sta count
        lda ITEM_FROM,x
        sta first
        lda ITEM_TO,x
        sta behind
        ldy ITEM_CHAR,x
        lda kind_of - MARK_0,y
        sta kind
_more   dec count
        beq _one
        txa
        clc
        adc #16
        tax
        ldy ITEM_CHAR,x
        lda kind_of - MARK_0,y
        cmp kind
        bne several
        lda behind
        cmp ITEM_FROM,x
        bcc several
        lda ITEM_TO,x
        cmp first
        bcc several
        cmp behind
        bcc +
        sta behind
+       lda ITEM_FROM,x
        cmp first
        bcs _more
        sta first
        bcc _more               ; always
_one    ldx row_now
        lda kind
        cmp WAS_KIND,x
        bne +
        ldy ITEM_CHAR,x
        lda first
        cmp WAS_FROM,x
        bne ++
        lda behind
        cmp WAS_TO,x
        bne ++
        rts
+       jmp all_new
+       jmp edges
several ldx row_now             ; more than one colour, or something between them
        jsr sea_again
        lda N_ITEMS,x
        sta count
        lda #COLS
        sta first
        lda #0
        sta behind
        sta kind
-       lda ITEM_FROM,x
        cmp first
        bcs +
        sta first
+       lda ITEM_TO,x
        cmp behind
        bcc +
        sta behind
+       ldy ITEM_CHAR,x
        lda kind_of - MARK_0,y
        tay
        lda mark_colour - 1,y
        sta colour
        lda ITEM_TO,x
        sec
        sbc ITEM_FROM,x
        ldy ITEM_FROM,x
        jsr colours
        txa
        clc
        adc #16
        tax
        dec count
        bne -
        ldx row_now
        jmp remember

sea_again                       ; what the last picture had here
        lda sea_colour
        sta colour
        lda WAS_TO,x
        beq +
        sec
        sbc WAS_FROM,x
        ldy WAS_FROM,x
        jmp colours
+       rts
colour_all                      ; a = the colour of first ... behind - 1
        sta colour
        lda behind
        sec
        sbc first
        ldy first
colours sty at_y                ; a cells from y on get the colour. x stays
        tay
        lda ends_lo,x           ; the carry is set
        sbc trip,y
        sta jump
        lda ends_hi,x
        sbc #(>CHAINS) - (>COLOUR_CHAINS)    ; and again
        sta jump + 1
        ldy at_y
        lda colour
        jmp (jump)
chars_of lda ITEM_TO,x          ; the characters of piece x
        sec
        sbc ITEM_FROM,x
        tay
        lda ends_lo,x           ; the carry is set
        sbc trip,y
        sta jump
        lda ends_hi,x
        sta jump + 1
        ldy ITEM_FROM,x
        lda ITEM_CHAR,x
        jmp (jump)

kind_of .byte 1,1,1,1,1,1,1, 2,2,2,2,2,2,2, 3,3,3,3,3,3,3
trip    .byte 3 * range(COLS + 1)
row_lo  .byte <(SCREEN + 40 * range(ROWS))
row_col .byte >(SCREEN + $1800 + 40 * range(ROWS))
end_of  .function r             ; the rts of a chain
        .endfunction CHAINS + 128 * r + 3 * COLS
ends_lo .for n = 0, n < 4, n += 1
        .byte 0, 0, 0
        .for r = 0, r < ROWS - 3, r += 1
        .byte <end_of(r)
        .endfor
        .byte 0, 0
        .endfor
ends_hi .for n = 0, n < 4, n += 1
        .byte 0, 0, 0
        .for r = 0, r < ROWS - 3, r += 1
        .byte >end_of(r)
        .endfor
        .byte 0, 0
        .endfor
        .cerror FIRST_MARK_ROW != 3

        .align 256
CHAINS
        .for r = 3, r < ROWS, r += 1    ; for each row 39 cells, the last one first: it is entered so that the last one that it writes is cell y
        .for c = COLS - 1, c >= 0, c -= 1
        sta SCREEN + 40 * r + c,y
        .endfor
        rts
        .fill 128 - 3 * COLS - 1
        .endfor
        .cerror * > $a000
