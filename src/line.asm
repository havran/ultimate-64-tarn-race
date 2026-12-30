; Comes from the REU to TEXT, see event: number 0 drives over the line and has been at the other end of the track

over_line:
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
    ldx #_end - _zero - 1       ; the finish: it steers itself from now on (player)
    lda #0
-   ldy _zero,x
    sta 0,y
    dex
    bpl -
    sta item
    lda #3
    sta state
+   ldx #2
    stx sound
    lda #14
    sta sound_t
_new:
    lda #0
    sta laptime
    sta laptime+1
    sta laptime+2
    lda state
    cmp #3
    bne _r
    ldx #0
    lda #$3e            ; arrive.asm
    jmp event
_r  rts
_best:                  ; is it his best lap?
    lda flip            ; who he is: wa
    clc
    adc #B_WHO
    ldx #wa
    ldy #1
    jsr _book
    ldx track           ; his best one: wb = where it stands
    lda wa
    asl
    adc wa              ; the carry is clear
    adc _laps,x
    sta wb
    ldx #delta
    ldy #3
    jsr _book
    ldx #delta
    jsr _faster
    bcs _r
    lda #1              ; it is saved with the table or in the title
    sta saving
    lda #STASH
    sta _how+1
    lda wb
    ldx #laptime
    ldy #3
    jsr _book
    ldx #best           ; and the best one of all?
    jsr _faster
    bcs _r
    ldx #2
-   lda laptime,x
    sta best,x
    dex
    bpl -
    lda #1
    sta fresh
    lda #FETCH          ; his name
    sta _how+1
    lda wa
    asl
    asl
    asl
    adc #B_NAMES        ; the carry is clear
    ldx #delta          ; and "ahead", "aside"
    ldy #8
    jsr _book
    lda #STASH          ; both to the track, for record.asm and lap.asm
    sta _how+1
    lda track
    asl
    asl
    asl
    asl
    asl
    ora #$19
    sta REU+5
    lda #2
    sta REU+6
    lda #0
    sta REU+4
    ldx #best
    ldy #3
    jsr _go
    ldx #delta          ; behind it
    ldy #8
    jsr _go
    lda #0
    sta REU+6
    rts
_faster:                ; than x -> carry clear
    lda laptime+2
    cmp 2,x
    bne +
    lda laptime+1
    cmp 1,x
    bne +
    lda laptime
    cmp 0,x
+   rts
_book:                  ; a = where in the book, x = where in the zero page, y = how many
    sta REU+4
    lda #BOOK
    sta REU+5
_go stx REU+2
    lda #0
    sta REU+3
    sty REU+7
_how lda #FETCH
    sta REU+1
    rts
_laps   .byte B_LAPS + 3 * PEOPLE * range(TRACKS)
    .cerror aside != delta + 6
_zero .byte lift, lift+1, lift_v, lift_v+1, boost, drift, charge
_end
