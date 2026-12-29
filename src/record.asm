; Comes from the REU to TEXT, see set_mode, before load.asm. The best lap on each track: with the track in the REU, "best" for the one that we have

    lda split           ; two players: the gaps between the views, one player has the ground there
    beq _no_gaps
    ldx #COLUMNS - 1
    lda #0
    sta ptr
-   txa
    jsr page
    sta ptr+1
    lda #0
    .for y in LINES_2 - 2, LINES_2 - 1, LINES + LINES_2 - 2, LINES + LINES_2 - 1
    ldy #y
    sta (ptr),y
    .endfor
    dex
    cpx #$ff
    bne -
_no_gaps:
; ---- after a race: the speeds go round. All get a little faster when we have won, slower when we were far behind
    lda begin
    cmp #2
    beq _stay
    lda done            ; the better one of us
    ldx menu
    beq +
    cmp done + 1
    bcc +
    lda done + 1
+   tax
    beq _stay           ; it was not finished
    ldy #LEVEL_BY       ; we have won
    cmp #2
    bcc +
    ldy #256 - LEVEL_BY
    cmp #6
    bcs +
    ldx speeds          ; 2nd to 5th: slower only when they are faster than at the start
    cpx #PILOT_SPEED + 1
    bcs +
    ldy #0
+   sty wa
    lda speeds          ; our own behind the finish changes too: so it tells how much it is
    clc
    adc wa
    cmp #PILOT_SPEED - LEVEL_MOST
    bcc _turn
    cmp #PILOT_SPEED + LEVEL_MOST + 1
    bcs _turn
    ldx #CRAFTS - 1
-   lda speeds,x
    clc
    adc wa
    sta speeds,x
    dex
    bpl -
_turn:                  ; each gets the speed and the place in the field of the next one
    lda speeds + 1
    pha
    lda slots + 1
    pha
    ldx #1
-   lda speeds + 1,x
    sta speeds,x
    lda slots + 1,x
    sta slots,x
    inx
    cpx #CRAFTS - 1
    bne -
    pla
    sta slots,x
    pla
    sta speeds,x
_stay:
    lda #YELLOW
    sta $d027 + 5
    lda #SKY            ; what result.asm has changed
    sta sky_1_is + 1
    lda #AQUA
    sta sky_2_is + 1
    ldx #200            ; the rows of the mountains
    lda #8 + VIOLET
-   sta $d800 + 119,x
    dex
    bne -
    lda #split
    sta colours_two + 1
    lda loaded          ; after the title: its program stood where the tiles belong
    bne +
    sta REU+2
    sta REU+4
    sta REU+7
    lda #>TILES
    sta REU+3
    lda #>$2800
    sta REU+5
    lda #>TILES_SIZE
    sta REU+8
    lda #FETCH
    sta REU+1
+   lda #<best
    sta REU+2
    lda #>best
    sta REU+3
    lda #0
    sta REU+4
    sta REU+8
    sta $d010           ; the sprite is part of the left edge again, cup_words.asm
    sta $d017
    sta $d01d
    lda #3
    sta REU+7
    ldx track
    lda _pages,x        ; behind its numbers
    sta REU+5
    lda #2
    sta REU+6
    ldy #STASH
    inx
    cpx loaded          ; another track: its record; the old one was stored when we came back to the menu
    beq +
    ldy #FETCH
+   sty REU+1
    lda #0
    sta REU+6
    rts
_pages  .byte $20 * range(TRACKS) + $19
