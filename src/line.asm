; Comes from the REU to TEXT, see event: number 0 drives over the line and has been at the other end of the track

over_line:
    lda #0
    sta half
    inc lap
    lda lap
    cmp #1
    beq _new            ; the first time: only the start
    jsr _best
    lda #100
    sta lapmsg
    lda lap
    cmp #LAP_COUNT + 1
    bne +
    dec lap
    lda #3
    sta state
    lda #100
    sta timer
+   ldx #2
    stx sound
    lda #14
    sta sound_t
_new:
    lda #0
    sta laptime
    sta laptime+1
    sta laptime+2
_r  rts
_best:                  ; is it the best lap?
    lda laptime+2
    cmp best+2
    bne +
    lda laptime+1
    cmp best+1
    bne +
    lda laptime
    cmp best
+   bcs _r
    ldx #2
-   lda laptime,x
    sta best,x
    dex
    bpl -
    rts
