; The menu: up or down chooses between one player and two. Lies where there is room

choose:
    lda joy
    and #3
    cmp stick
    sta stick
    beq _r
    tay                 ; pressed just now, not let go
    beq _r
    lda state
    bne _r
    lda menu
    eor #TWO_PLAYERS
    sta menu
_r  rts
