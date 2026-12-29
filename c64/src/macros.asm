mov .macro              ; to, from: a word
    lda \2
    sta \1
    lda \2+1
    sta \1+1
    .endm
mark .macro             ; tools/timing.py
    .if MEASURE
    ldx #\1
    jsr marked
    .endif
    .endm
