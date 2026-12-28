; Parts of the driving that stand where there is room

direction:              ; ang -> sn, cs, sn_s, cs_s
    lda ang
    asl
    lda ang+1
    rol
    sta wa
    lda ang
    asl
    asl
    lda wa
    rol                 ; bits 6 to 13
    sta wa
    lda ang+1
    sta sn_s
    asl
    eor ang+1           ; the cosine is negative in quarters 1 and 2
    sta cs_s
    lda wa
    jsr _sine
    tay
    lda wa
    eor #$ff
    jsr _sine
    bit ang+1
    bvs +
    sty sn
    sta cs
    rts
+   sty cs
    sta sn
    rts
_sine:                  ; the table has every other one
    lsr
    tax
    lda sin_q,x
    bcc +
    adc sin_q+1,x
    ror
+   rts
