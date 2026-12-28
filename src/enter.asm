; Comes from the REU to TEXT, see to_title: brings the title to the place of the tiles and starts it. It comes back with a = 1 for two players

    lda #$0b            ; the screen is off until it is ready
    sta $d011
    lda #0
    sta REU+2
    sta REU+4
    sta REU+7
    lda #>TILES
    sta REU+3
    lda #>$1800
    sta REU+5
    lda #>(TITLE_SIZE + 255)
    sta REU+8
    lda #FETCH
    sta REU+1
    jmp TILES
