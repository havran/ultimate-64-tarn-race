; Comes from the REU to TEXT, see event: x = who comes over the line for the last time. Its row of the table goes into the REU, to the end of the pages
; of the sky (0 to 7), from 200 on: 40 characters, then its time

    lda #$b5            ; the other steps of this picture are left out, and the table (step: bit 7) waits for the next one: on NTSC the sky would be too
    sta sky_lost        ; late. The other bits: the main loop puts it into $01
    ldy #0
    sty cnt_steps
    inc home_n
    lda home_n
    sta done,x
    cpx #0
    bne +
    sta place
+   ldy #39             ; made in the row of the times: nobody sees it now
    lda #10
-   sta ROW_1,y
    dey
    bpl -
    lda home_n
    sta ROW_1 + 2
    lda #52             ; its colour
    sta ROW_1 + 4
    sta ROW_1 + 5
    txa                 ; its name: as in "colours"
    ldy menu
    beq _named
    cmp #2
    beq _second
    bcs _named
    eor flip
    adc #8              ; the carry is clear
    bne _named          ; always
_second:
    lda #1
_named:
    asl
    asl
    asl
    adc #<_names - TEXT ; the carry is clear
    tay
    lda #<(ROW_1 + 7)
    ldx #>(ROW_1 + 7)
    jsr _from
    sty REU+4
    lda #$3e + ((_names - TEXT) >> 8)
    sta REU+5
    lda #8
    sta REU+7
    lda #0
    sta REU+8
    lda #FETCH
    sta REU+1
    ldx #race_t - total
    ldy #17
    jsr time
    lda home_n
    cmp #1
    bne _behind
    ldx #2              ; the winner
-   lda race_t,x
    sta win_t,x
    dex
    bpl -
    bmi _save           ; always
_behind:
    sec                 ; the others: how much later
    lda race_t
    sbc win_t
    bcs +
    adc #100
    clc
+   sta delta
    lda race_t+1
    sbc win_t+1
    bcs +
    adc #60
    clc
+   sta delta+1
    lda race_t+2
    sbc win_t+2
    sta delta+2
    ldx #delta - total
    ldy #29
    jsr time
    lda #55             ; +
    sta ROW_1 + 28
_save:
    ldy #STASH
    lda #<ROW_1
    ldx #>ROW_1
    jsr _from
    lda #200
    sta REU+4
    ldx home_n
    dex
    stx REU+5
    lda #40
    sta REU+7
    sty REU+1
    lda #<race_t        ; its place in the REU goes on
    ldx #0
    jsr _from
    lda #3
    sta REU+7
    sty REU+1
    lda begin
    cmp #2
    bne +
    lda #$40            ; the table is on the screen
    jmp cold_part
+   lda #<ROW_1         ; the row of the times again
    ldx #>ROW_1
    jsr _from
    lda split
    lsr
    lda #0
    ror
    sta REU+4
    lda #9
    sta REU+5
    lda #40
    sta REU+7
    lda #FETCH
    sta REU+1
    rts
_from:
    sta REU+2
    stx REU+3
    rts
    .cerror * > TEXT + COLD_SIZE, "too long", * - TEXT - COLD_SIZE
    .fill TEXT + COLD_SIZE - *
_names:                 ; stays in the REU
    .text "YOU     "
    .text "CINDER  "       ; red
    .text "BRINE   "       ; blue and green
    .text "THISTLE "       ; violet
    .text "SULPHUR "       ; yellow
    .text "BASALT  "       ; dark
    .text "CORAL   "       ; pink
    .text "GLACIER "       ; ice
    .text "PLAYER 1"
    .text "PLAYER 2"
