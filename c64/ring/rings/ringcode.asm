; The ground of the 3D race for a plain C64: draw. It needs out/rings.inc before it (rings.py), the tables of out/ram.bin in the memory, the maps of a track (spread) and the rings in the cartridge.
; Before: camx, camy = the camera, 1/32 of a texel (0 to 32767), k0 = the direction of the first column, 2 degrees each (0 to 179), $01 = $37 (interrupts are allowed, through $0314).
; hurry: not 0 when it comes late; then it does less. It writes $c140 to $c36f and the colour RAM of the marks, nothing above or below. Zero page: $02 to $1a, $30 to $3a, $40 to $81. This code must lie below $8000, the cartridge is over the rest:
; it begins where it is included, and goes on at $6c00.

fill    .macro          ; pointers to the rows of the map around the camera: \1 table of the rows (lower, upper), \2 how many
        .for i = 0, i < 33, i += 1
        lda \1 + 32 - i,y
        adc cu
        sta PZ + 2 * (32 - i)
        lda \1 + \2 + 32 - i,y
        adc #0
        sta PZ + 2 * (32 - i) + 1
        .endfor
        rts
        .endm
PIECE   = 14
do_fill .macro          ; \1 the fill, \2 its places in DVT
        ldx RAY0
        ldy DVT + 512 + 256 * \2,x
        lda at_lo,y
        clc
        adc #<\1
        sta wa
        lda at_hi,y
        adc #>\1
        sta wa+1
        ldy #0
        lda #$60
        sta (wa),y
        lda DVT + 256 * \2,x
        tax
        lda at_lo,x
        adc #<\1                ; the carry is clear
        sta go + 1
        lda at_hi,x
        adc #>\1
        sta go + 2
        ldy cv
        jsr go
        ldy #0
        lda #$b9
        sta (wa),y
        .endm
go      jmp $ffff
at_lo   .byte <(PIECE * range(34))
at_hi   .byte >(PIECE * range(34))

row_2   .macro                  ; a row with its code in two banks
        ldx part
        lda bank_0 + \1,x
        sta $de00
        ldy RAY0
        lda ENTLO,y
        sta go + 1
        lda ENTHI,y
        sta go + 2
        ldx shift
        clc
        jsr go
        lda more
        beq +
        ldx part_2
        lda bank_0 + \1,x
        sta $de00
        ldx shift_2
        clc
        jsr START_2
+
        .endm
row_1   .macro
        lda bank_0 + \1
        sta $de00
        jsr first_group
        lda more
        bpl +
        ldx shift_2
        clc
        jsr START_1
+
        .endm
move    .macro                  ; a row that is not drawn in this picture
        ldx turned_by
        beq +
        ldy to_side             ; one direction stands in the bank of the first half of the rays, the other one in that of the second half
        lda bank_0 + \1,y
        sta $de00
        jsr MOVE_ROW
+
        .endm
marks_  .macro
        lda any
        beq +
        ldx bank_0 + ROWS - 1   ; the second bank behind the last ring
        inx
        inx
        stx $de00
        ldx #\1
        jsr MARK_PAINT
+
        .endm

draw    lda k0
        sta RAY0
        .for i = 0, i < 2, i += 1
        lda camx + i
        sta OWN_X + i
        lda camy + i
        sta OWN_Y + i
        .endfor
        ldx bank_0 + ROWS - 1
        inx
        stx $de00
        jsr MARK_FIND
        lda #215
        sec
        sbc RAY0
        sta shift
        sta shift_2
        ldx #0                  ; the bank for rays 0 to 89 (0) or that for the others (ROWS); does the row go on in the other one?
        stx more
        lda RAY0
        cmp #90
        bcc +
        ldx #ROWS
        cmp #180 - COLS + 1
        bcc ++
        lda shift
        adc #180 - 1            ; the carry is set
        sta shift_2
        lda #$80
        sta more
        bne ++
+       cmp #90 - COLS + 1
        bcc +
        lda #1
        sta more
+       stx part
        txa
        eor #ROWS
        sta part_2
        ; ---- how far did we turn since the last picture? Of rows 0 to 3 only two are drawn in a picture, the others are moved, the next time it is the other way round. After a wide turn all are drawn
        ldx last_ray
        lda RAY0
        sta last_ray
        cpx #180                ; 255: there is no picture yet
        bcs _all
        stx wa
        sec
        sbc wa
        bcs +
        adc #180
+       ldy #0
        cmp #5
        bcc _some               ; to the right, 0 to 4 cells
        cmp #177
        bcc _all
        sbc #176                ; to the left: x for the code that moves, 4 - so many cells, 1 to 3
        ldy #ROWS
_some   sta turned_by
        sty to_side
        lda stays
        eor #3
        cmp #3
        bcc +
        lda #1
+       ldx hurry               ; $80: all rows, there is time. 1, the program is late: rows 4 to 6 too are only moved, if they were not the last time
        bmi _all
        beq +
        ldx rested
        beq _rest
        ldx #0
        beq +                   ; always
_rest   inx
        bne +
_all    lda #0
        tax
+       stx rested
        sta stays               ; 0: no row, 1: rows 0 and 1, 2: rows 2 and 3
        lsr
        bcc +
        jmp nearer
+
        ; ---- far rows: entries of 32 texels
        lda camx+1
        lsr
        lsr
        sta cu
        lda camy+1
        lsr
        lsr
        sta cv
        lda camx+1              ; (x >> 6) & 15
        sta wa
        lda camx
        asl
        rol wa
        asl
        rol wa
        lda wa
        and #15
        sta wa
        lda camy+1
        sta wa+1
        lda camy
        asl
        rol wa+1
        asl
        rol wa+1
        lda wa+1
        asl
        asl
        asl
        asl
        ora wa
        tax
        lda CP1,x
        sta CAMC+2
        lda CP1 + 256,x
        sta CAMC+3
        #do_fill fill_1, 1
        #row_2 0
        .for i = 0, i < 6, i += 1   ; behind row 1 up to six cells more can come: the first ones of row 2, which may stay
        lda SCREEN + 80 + i
        pha
        .endfor
        #row_2 1
        .for i = 5, i >= 0, i -= 1
        pla
        sta SCREEN + 80 + i
        .endfor
nearer  ; ---- the others: entries of 16 texels
        lda camx+1
        lsr
        sta cu
        lda camx                ; (x >> 5) & 15
        ror
        lsr
        lsr
        lsr
        lsr
        sta wa
        lda camy+1
        lsr
        sta cv
        lda camy
        ror
        and #$f0
        ora wa
        tax
        lda CP,x
        sta CAMC
        lda CP + 256,x
        sta CAMC+1
        #do_fill fill_0, 0
        lda stays
        lsr
        bcc _far_done
-       bit $d011               ; not before the beam has passed the row that is drawn next
        bmi +
        lda $d012
        cmp #SCREEN_LINE + 8 * SPLIT
        bcs +
        cmp #SCREEN_LINE - 16   ; (the next frame)
        bcs -
+       #move 0
        #move 1
_far_done
        lda stays
        and #2
        beq _draw_2
        #move 2
        jmp _is_2
_draw_2 #row_2 2
_is_2
        .cerror MOVED != 4 || SPLIT != 2 || FIRST_MARK_ROW != 3
        .for i = 3, i < WHOLE, i += 1
        .block
        .if i < MOVED
        lda stays
        and #2
        .else
        lda rested
        .endif
        beq draw_it
        lda N_ITEMS + i         ; marks have a colour, that does not move
        ora WAS_TO + i
        bne draw_it
        #move i
        jmp it_is
draw_it
        .if i < WHOLE - 1       ; its last group of cells goes on in the next row, which may stay
        lda rested
        beq +
        ldx #40 * (i - 3)
        jsr keep
+       #row_2 i
        lda rested
        beq +
        ldx #40 * (i - 3)
        jsr give
+
        .else
        #row_2 i
        .endif
        #marks_ i
it_is
        .bend
        .endfor
        .for i = WHOLE, i < ROWS, i += 1
        #row_1 i
        #marks_ i
        .endfor
        rts

keep    .for i = 0, i < 6, i += 1       ; the first cells of row 4 + x / 40
        lda SCREEN + 160 + i,x
        sta kept_6 + i
        .endfor
        rts
give    .for i = 0, i < 6, i += 1
        lda kept_6 + i
        sta SCREEN + 160 + i,x
        .endfor
        rts

first_group                     ; the view begins somewhere in a group of rays: what the code of a group does at its beginning, from tables, then to our cell
        ldy RAY0
        ldx GROUP,y
        ldy G_AT,x
        lda $0000,y
        sta wa
        lda $0001,y
        sta wa + 1
        ldy G_DU,x
        lda (wa),y
        bpl _plain
        sta WHAT
        lda G_LO,x
        sta mid
        lda G_HI,x
        sta mid + 1
        clc
        tya
        adc #80
        tay
        lda (wa),y
        ldy WHAT
        adc (CAMC),y
        adc (mid),y
        tay
        lda SC_1,y
        bmi _plain
        sta DD
        lda G_SG,x
        adc WHAT
        tay
        lda PTLO - 128,y
        sta PT
        lda PTHI - 128,y
        sta PT + 1
        ldy RAY0
        lda ELO_1,y
        sta mid
        lda EHI_1,y
        sta mid + 1
        ldx shift
        ldy WHAT
        jmp (mid)
_plain  sta DD
        ldy RAY0
        lda QLO_1,y
        sta mid
        lda QHI_1,y
        sta mid + 1
        ldx shift
        clc
        lda DD
        jmp (mid)

        .cerror * > $1000 && * < $6c00, "the first part of the drawing"
        .if * < $6c00
        * = $6c00
        .endif
fill_0  #fill ROWT, 96
fill_1  #fill ROWT + 192, 64

; ---- before a race, after the colour RAM of the ground was set to the sea: no marks on the screen; the colours of pads, ramps and the line, and of the sea (all + 8)
marks_reset
        lda #0
        ldx #ROWS - 1
-       sta WAS_FROM,x
        sta WAS_TO,x
        sta WAS_KIND,x
        sta N_ITEMS,x
        dex
        bpl -
        sta has
        sta hurry
        sta rested
        lda #255
        sta last_ray
        ldx #3
-       lda mark_colours,x
        sta mark_colour,x
        dex
        bpl -
        rts
mark_colours .byte 8 + 7, 8 + 4, 8 + 1, 8 + 3       ; put the sea of your track here
