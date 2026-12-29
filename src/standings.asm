; Comes from the REU to TEXT, after cup.asm: the rows of the table with the points. Then result.asm gives them their colours

    ldx #CRAFTS - 1     ; record.asm wants to know the places in the race, cup_words.asm puts them back
-   lda done,x
    sta RACE,x
    dex
    bpl -
    inx
    stx REU+8
_row:
    stx cnt
    ldy #39
    lda #10
-   sta ROW_1,y
    dey
    bpl -
    lda #<(ROW_1 + 7)   ; the name
    sta REU+2
    lda #>(ROW_1 + 7)
    sta REU+3
    lda ORDER,x
    ldy menu
    beq _named
    cmp #2
    beq _second
    bcs _named
    adc #8              ; the carry is clear
    bne _named          ; always
_second:
    lda #1
_named:
    asl
    asl
    asl
    adc #<COLD_SIZE     ; behind arrive.asm. The carry is clear
    sta REU+4
    lda #$3e + (COLD_SIZE >> 8)
    sta REU+5
    lda #8
    sta REU+7
    lda #FETCH
    sta REU+1
    lda #52             ; the colour
    sta ROW_1 + 4
    sta ROW_1 + 5
    ldy ORDER,x
    lda points,y
    ldx #18
    jsr _number
    ldx #5
-   lda _points,x
    sta ROW_1 + 21,x
    dex
    bpl -
    lda points,y
    cmp #1
    bne +
    lda #10             ; 1 POINT
    sta ROW_1 + 26
+   ldx done,y
    lda _gets - 1,x
    ldx #30
    jsr _number
    cmp #10             ; one digit: the sign stands beside it
    beq +
    dex
+   lda #55             ; +
    sta ROW_1,x
    ldx cnt             ; from now on "done" is the row in this table
    inx
    stx ROW_1 + 2
    txa
    sta done,y
    dex
    lda #<ROW_1
    sta REU+2
    lda #>ROW_1
    sta REU+3
    lda #200
    sta REU+4
    stx REU+5
    lda #40
    sta REU+7
    lda #STASH
    sta REU+1
    inx
    cpx #CRAFTS
    beq +
    jmp _row
+
    lda done            ; the big number too
    sta place
    lda #$40            ; result.asm
    jmp cold_part
_number:                ; a, two digits, to column x. y stays
    sec
-   sbc #10
    bcc +
    inc ROW_1,x
    bcs -               ; always
+   adc #10
    sta ROW_1 + 1,x
    lda ROW_1,x         ; there was a blank, 10
    sec
    sbc #10
    bne +
    lda #10
+   sta ROW_1,x
    rts
_gets   .byte GETS
_points .text "POINTS"
