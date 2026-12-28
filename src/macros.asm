mov .macro              ; to, from
    lda \2
    sta \1
    lda \2+1
    sta \1+1
    .endm

add16 .macro            ; to, what
    clc
    lda \1
    adc \2
    sta \1
    lda \1+1
    adc \2+1
    sta \1+1
    .endm

neg .macro
    sec
    lda #0
    sbc \1
    sta \1
    lda #0
    sbc \1+1
    sta \1+1
    .endm

mva .macro              ; one byte
    lda \2
    sta \1
    .endm
