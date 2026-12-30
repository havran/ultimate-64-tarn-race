; Comes from the REU to TEXT, after result.asm: the three rows below the picture without what words.asm writes, the record of the track and who has it

    ldy #0
    sty REU+8
    lda #<ROW_1
    ldx #<_rows - TEXT
    jsr _put
    lda #120 - 8        ; both places go on
    jsr _count
    ldx #best - total
    ldy #40 + 12
    jsr time
    lda #<(ROW_2 + 20)
    ldy fresh
    beq +
    lda #<(ROW_2 + 19)
    ldx #<_new - TEXT
    jsr _put
    lda #<(ROW_2 + 27)
+   pha
    lda track           ; the name stands behind the time
    asl
    asl
    asl
    asl
    asl
    ora #$19
    sta REU+5
    lda #3
    sta REU+4
    lda #2
    sta REU+6
    pla
    jsr _screen
    lda #0
    sta REU+6
    lda #$42            ; words.asm
    jmp cold_part
_put:                   ; 8 letters from below, x, to the screen, a
    stx REU+4
    ldx #LAP_PAGE + ((_rows - TEXT) >> 8)
    stx REU+5
_screen:
    sta REU+2
    lda #>ROW_1
    sta REU+3
    lda #8
_count:
    sta REU+7
    lda #FETCH
    sta REU+1
    rts
_rows:                  ; this stays in the REU
    .text "                                        "
    .text " LAP RECORD                             "
fire_row = *            ; the title writes it: in the cup it is another one
    .fill 40
    .cerror * - _rows != 120
_new    .text " - NEW! "
    .cerror (_rows - TEXT) >> 8 != (* - 1 - TEXT) >> 8
    .cerror (>ROW_1) != >(ROW_2 + 35)
