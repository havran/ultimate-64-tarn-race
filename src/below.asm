below:                  ; tile and surface under the hovercraft
    lda pos_y+2
    and #$0c
    asl
    asl
    asl
    asl
    sta ptr
    lda pos_x+2
    lsr
    lsr
    ora ptr
    sta ptr
    lda pos_y+2
    lsr
    lsr
    lsr
    lsr
    ora #>MAP
    sta ptr+1
    ldy #0
    lda (ptr),y
    sta tile
    lda ptr+1
    and #$0c
    lsr
    lsr
    clc
    adc #>type_page
    sta _page+2
    adc #4
    sta _more+2
    ldy tile
_page lda type_page,y
    sta ptr+1
_more lda type_add,y
    sta _add
    ldy #0
    sty ptr
    ldx #0
    jsr _bits
    lsr
    lsr
    lsr
    lsr
    sta wb
    ldx #3
    jsr _bits
    and #$f0
    ora wb
    tay
    lda (ptr),y
    clc
_add = * + 1
    adc #0
    tay
    lda ramp,y
    and #15
    tax
    lda kind,x
    sta surface
    rts
_bits:                  ; bits 2 to 9 of a place
    lda pos_x+1,x
    sta wa
    lda pos_x+2,x
    lsr
    ror wa
    lsr
    ror wa
    lda wa
    rts
tile .byte 0

