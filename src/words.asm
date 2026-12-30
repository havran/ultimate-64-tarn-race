; Comes from the REU to TEXT, after lap.asm: who has won, and by how much

AT_NAME = 207           ; in a row of the table (arrive.asm)
AT_TIME = 240

    ldy #0
    sty REU+8
    ldx done            ; we and the one in front of us
    txa
    tay
    dey
    bne +
    ldy #2              ; or behind us
+   lda menu
    beq _both
    ldy done + 1        ; two players: the better one and the other one
    cpy done
    bcs _both
    ldx done + 1
    ldy done
_both:
    stx bw              ; their places ("time" uses wa, wb)
    sty bh
    lda menu
    beq _we
    lda #<(ROW_1 + 1)
    ldx bw
    jsr _name
    lda #<(ROW_1 + 9)
    ldx #<_wins - TEXT
    jsr _put
    ldx #8              ; a short name: the word moves to it
-   lda ROW_1,x
    cmp #10
    bne +
    dex
    bne -               ; always
+   ldy #9
-   inx
    lda ROW_1,y
    sta ROW_1,x
    iny
    cpy #22
    bne -
    beq _gap            ; always
_we:
    lda bw
    cmp #4
    bcc +
    lda #4
+   asl
    asl
    asl
    adc #<_heads - TEXT - 8     ; the carry is clear
    tax
    lda #<(ROW_1 + 2)
    jsr _put
    lda bw
    cmp #1
    beq _gap
    sta ROW_1 + 1
_gap:
    lda home_n
    cmp bh
    bcs +
    rts                 ; nobody else is there yet
+
    lda #<(ROW_1 + 32)
    ldx bh
    jsr _name
    ldx #<_ahead - TEXT
    lda bw
    cmp bh
    bcc +
    ldx #<_behind - TEXT
+   lda #<(ROW_1 + 23)
    jsr _put
    ldx bh              ; the one who came later, then the one before
    lda bw
    cmp bh
    bcc +
    ldx bw
    ldy bh
    sty bw
+   lda #delta
    jsr _time
    ldx bw
    lda #ahead
    jsr _time
    sec
    lda delta
    sbc ahead
    bcs +
    adc #100
    clc
+   sta delta
    lda delta+1
    sbc ahead+1
    bcs +
    adc #60
    clc
+   sta delta+1
    lda delta+2
    sbc ahead+2
    sta delta+2
    ldx #delta - total
    ldy #15
    jmp time

_time:                  ; the time of place x to the zero page, a
    sta REU+2
    lda #0
    sta REU+3
    lda #AT_TIME
    sta REU+4
    dex
    stx REU+5
    lda #3
    bne _count          ; always
_name:                  ; the name of place x to the screen, a
    ldy #AT_NAME
    sty REU+4
    dex
    stx REU+5
    jmp _screen
_put:                   ; 8 letters from below, x, to the screen, a
    jsr _words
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
_words:
    stx REU+4
    ldx #$42 + ((_heads - TEXT) >> 8)
    stx REU+5
    rts
    .cerror * > TEXT + COLD_SIZE, "too long", * - TEXT - COLD_SIZE
_heads  .text "YOU WIN!"
    .text "ND PLACE"
    .text "RD PLACE"
    .text "TH PLACE"
_wins   .text " WINS   "
_ahead  .text "AHEAD OF"
_behind .text "BEHIND  "
    .cerror (_heads - TEXT) >> 8 != (* - 1 - TEXT) >> 8            ; it stays in the REU
    .cerror (>ROW_1) != >(ROW_1 + 39)
