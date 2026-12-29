; Comes from the REU to TEXT, see event, before the next race of the cup (table.asm). For one player: who must be beaten? This is said before the start, at
; the place of "HOLD FIRE AND STEER" (page 8, from MESSAGE on); the title puts that back

MESSAGE = 28            ; how long one is, and where the second one is

    jmp _start
_you    .text " YOU ARE"
_texts  .text "YOU ARE EVEN WITH           "
    .text "YOU ARE    BEHIND           "
    .text "YOU ARE    AHEAD OF         "
    .cerror * - _texts != 3 * MESSAGE
    .cerror (>_texts) != >(* - 1)
_start:
    lda menu
    beq +
    rts
+   ldx win_t           ; the best of the others, cup_words.asm
    ldy #0
    sec
    lda points
    sbc points,x
    beq _with
    ldy #2 * MESSAGE    ; we are ahead
    bcs _with
    ldy #MESSAGE
    eor #$ff
    adc #1              ; the carry is clear
_with:
    sta wa
    sty wb
    txa                 ; the name: behind arrive.asm
    asl
    asl
    asl
    adc #<COLD_SIZE     ; the carry is clear
    sta REU+4
    lda #$3e + (COLD_SIZE >> 8)
    sta REU+5
    tya
    clc
    adc #<(_texts + 18)
    cpy #2 * MESSAGE
    bne +
    adc #1              ; and the carry: 2
+   sta REU+2
    lda #>_texts
    sta REU+3
    lda #8
    sta REU+7
    lda #0
    sta REU+8
    lda #FETCH
    sta REU+1
    lda wa
    beq _store
    ldx #0
-   cmp #10
    bcc +
    sbc #10
    inx
    bne -               ; always
+   sta _texts + 9,y
    txa
    beq _one
    sta _texts + 8,y
    bne _store          ; always
_one:                   ; one digit: the words before it stand one letter further
    ldx #0
-   lda _you,x
    sta _texts,y
    iny
    inx
    cpx #8
    bne -
_store:
    lda wb
    clc
    adc #<_texts
    sta REU+2
    lda #>_texts
    sta REU+3
    lda #MESSAGE
    sta REU+4
    sta REU+7
    lda #8
    sta REU+5
    lda #STASH
    sta REU+1
    rts
