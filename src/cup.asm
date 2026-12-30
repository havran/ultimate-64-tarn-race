; Comes from the REU to TEXT, see event: the points after a race of the cup, in the rows of the table

ORDER = $0180           ; free between two pictures, as "rows": who has which place in the cup, from 0 on,
RACE = $0188            ; and "done" as it was

    lda #75             ; so long fire does nothing: one still presses it, and the next race came at once (found by the user)
    ldx cup
    cpx #TRACKS
    bne +
    lda #100            ; the cup itself
+   sta timer
_rest:                  ; who is not at the finish yet: as they drive now
    lda home_n
    cmp #CRAFTS
    beq _all
    lda #0
    sta wa
    sta wa+1
    ldy #CRAFTS - 1
-   lda done,y
    bne +
    lda key_l,y
    cmp wa
    lda key_h,y
    sbc wa+1
    bcc +
    lda key_l,y
    sta wa
    lda key_h,y
    sta wa+1
    tya
    tax
+   dey
    bpl -
    inc home_n
    lda home_n
    sta done,x
    bne _rest           ; always
_all:
    ldx #CRAFTS - 1
-   ldy done,x
    txa
    sta ORDER - 1,y
    lda points,x
    clc
    adc _gets - 1,y
    sta points,x
    dex
    bpl -
    ldx #1              ; who has more goes up; with as many the one who was better in this race stays above
_sort:
    stx cnt
    ldy ORDER,x
    sty wb
    lda points,y
    sta wa
-   ldy ORDER - 1,x
    lda points,y
    cmp wa
    bcs +
    tya
    sta ORDER,x
    dex
    bne -
+   lda wb
    sta ORDER,x
    ldx cnt
    inx
    cpx #CRAFTS
    bne _sort
    lda #$46            ; standings.asm
    jmp cold_part
_gets   .byte GETS
