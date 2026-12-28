; Comes from the REU to TEXT, see set_mode, before load.asm. The best lap on each track: with the track in the REU, "best" for the one that we have

    lda #<best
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
