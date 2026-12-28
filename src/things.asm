; All that is no hovercraft: boxes, mines, shots and what stands beside the road. Pictures of up to 24 x 24 cells (tools/scenery.py), a cell is 1/32 of the
; way from the ground up to the horizon. Each column has runs from the ground up: length * 16 + colour, 0 = nothing more

MARGIN = 76             ; columns left of the picture where a thing can begin

thing:                  ; wb = line of the ground, d_left = its middle, who
    ldy #3              ; which picture: a shot,
    lda who
    sec
    sbc #ACTORS
    bcc _have
    ldy #0              ; a box,
    cmp #BOXES
    bcc _have
    cmp #OBJECTS
    bcs _place
    iny                 ; a mine: it blinks,
    lda frames
    and #8
    beq _have
    iny
    bne _have           ; always
_place:
    sbc #OBJECTS        ; or one beside the road
    ldy #3
-   iny
    cmp scene_ends - 4,y
    bcs -
_have:
    lda scene_l,y
    sta ptr
    lda scene_h,y
    sta ptr+1
    lda #0
    cpy #5              ; the board to the left is the one to the right, turned round
    bne +
    lda #$ff
+   sta d_flip
    ldy #1
    lda (ptr),y
    sta cnt             ; its rows
    dey
    lda (ptr),y
    sta d_wide          ; its columns
    sta fac
    sty arg+1           ; on the screen: columns * wb / 64
    sty wa+1
    sty wb+1
    lda wb
    asl
    rol arg+1
    asl
    rol arg+1
    sta arg
    jsr mul
    lsr res
    lda d_left+1        ; its left edge, columns
    cmp #$80
    ror
    tax
    lda d_left
    ror
    clc
    adc #MARGIN
    bcc +
    inx
+   cpx #0
    bne _r1
    sec
    sbc res
    bcs +
_r1 rts
+   sta d_left
    lda wb              ; "rows": where each row of cells ends, inside of the picture
    asl
    rol wa+1
    asl
    rol wa+1
    asl
    rol wa+1
    sta wa
    lda wb
    sec
    sbc one.c_horizon
    tay
    ldx #0
    lda #$80
    sta acc
_row:
    tya
    cmp one.c_lines
    bcc +
    lda one.c_lines
    clc
+   adc buf_or
    sta rows,x
    sec
    lda acc
    sbc wa
    sta acc
    tya
    sbc wa+1
    bcs +
    lda #0
    sta acc
+   tay
    inx
    dec cnt
    bpl _row
    ldx #0              ; cells for a column of the screen: 64 / wb
    stx wa
    lda #$40
    sta wa+1
    jsr divide
    mov d_step, wa
    lsr wa+1
    ror wa
    mov d_at, wa
_column:
    lda d_at+1
    cmp d_wide
    bcs _r
    bit d_flip
    bpl +
    eor #$ff
    clc
    adc d_wide
+   tay
    iny
    iny
    lda d_left
    cmp #MARGIN + COLUMNS
    bcs _r
    sbc #MARGIN - 1     ; the carry is clear
    bcc _next
    jsr page
    sta _to+2
    lda (ptr),y
    tay
    lda rows
    sta bh
    ldx #0
_run:
    lda (ptr),y
    beq _next
    iny
    sty cnt
    sta bc
    lsr
    lsr
    lsr
    lsr
    stx bw
    clc
    adc bw
    tax
    ldy bh
    lda rows,x
    sta bh              ; there the next one begins
    sta _end+1
    lda bc
    and #15
    beq _nothing
    sta bc
    asl
    asl
    asl
    asl
    ora bc
_end
-   cpy #0
    beq _nothing
    dey
_to sta $ff00,y
    bcs -               ; always
_nothing:
    ldy cnt
    bne _run            ; always
_next:
    inc d_left
    #add16 d_at, d_step
    jmp _column
_r  rts
