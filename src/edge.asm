; The left edge of the panorama: three sprites, made in boot.asm. A part of the interrupt "bottom"

left_edge:
    lda sky_fine        ; the left edge: three sprites
    and #7
    sta $d00a
    sta $d00c
    sta $d00e
    ldx #1
    stx REU+6
    dex
    lda sky_x
    sta REU+5
-   lda _strips_l,x
    sta REU+2
    lda _strips_h,x
    sta REU+3
    lda _from,x
    sta REU+4
    lda #64
    sta REU+7
    lda #FETCH
    sta REU+1
    inx
    cpx #3
    bne -
    ldx #0
    stx REU+6
    rts
_strips_l .byte <STRIP_AT[0], <STRIP_AT[1], <STRIP_AT[2]
_strips_h .byte >STRIP_AT[0], >STRIP_AT[1], >STRIP_AT[2]
_from   .byte 0, 64, 128
