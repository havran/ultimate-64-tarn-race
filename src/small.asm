; Parts of the driving that stand where there is room

boost_on:               ; a: at least so many steps
    cmp boost
    bcc +
    sta boost
    lda #3
    sta sound
    lda #24
    sta sound_t
+   rts

stage:                  ; -> x: 0 to 3
    ldx #0
    lda charge
    cmp #STAGE_1
    bcc +
    inx
    cmp #STAGE_2
    bcc +
    inx
    cmp #STAGE_3
    bcc +
    inx
+   rts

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
    tax
    eor #$ff
    tay
    lda ang+1
    sta sn_s
    asl
    eor ang+1           ; the cosine is negative in quarters 1 and 2
    sta cs_s
    bit ang+1
    bvs _odd
    lda sin_q,x
    sta sn
    lda sin_q,y
    sta cs
    rts
_odd:
    lda sin_q,y
    sta sn
    lda sin_q,x
    sta cs
    rts

