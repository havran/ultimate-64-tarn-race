; Comes from the REU to TEXT, see set_mode, before load.asm. The best lap on each track: with the track in the REU, "best" for the one that we have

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
    lda #3
    sta REU+7
    lda track
    asl
    asl
    asl
    asl
    asl
    ora #$19            ; the page behind its numbers
    sta REU+5
    lda #2
    sta REU+6
    ldy #STASH
    ldx track
    inx
    cpx loaded          ; another track: its record; the old one was stored when we came back to the menu
    beq +
    ldy #FETCH
+   sty REU+1
    lda #0
    sta REU+6
    rts
