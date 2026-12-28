; The three rows of text below the picture.

ROW_1 = TEXT + 8 * 40
ROW_2 = ROW_1 + 40
ROW_3 = ROW_2 + 40
BAR = ROW_2 + 7

hud:
    ldx lap
    bne +
    inx
+   stx ROW_1 + 5
    ldx #0
    ldy #16
    jsr time
    lda best+2
    bmi +
    ldx #best - total
    ldy #31
    jsr time
+   lda speed+1         ; the bars
    lsr
    lsr
    lsr
    lsr
    sta wa              ; 0 to 15
    ldx #15
-   lda #10
    cpx wa
    bcs +
    lda #52
+   sta BAR,x
    dex
    bpl -
    jsr stage
    stx wa
    ldx #2
-   lda #53
    cpx wa
    bcs +
    lda #48
+   sta ROW_2 + 32,x
    dex
    bpl -
    ldx #0              ; the message
    lda state
    beq +
    ldx #2
    cmp #3
    beq +
    ldx #1
    cmp #1
    beq +
    ldx #3
    lda lapmsg
    bne +
    ldx #4
    lda boost
    bne +
    inx
    lda item
    beq +
    inx
+   lda wrong
    cmp #WRONG_N
    bcc +
    ldx #7
+   lda message_at,x
    sta message
    rts
message_at .byte 28 * range(8)
message .byte 0

time:                   ; total + x, to column y of row 1
    lda total+2,x
    and #15
    sta ROW_1,y
    lda total+1,x
    jsr _two
    sta ROW_1+2,y
    lda wa
    sta ROW_1+3,y
    lda total,x
    jsr _two
    sta ROW_1+5,y
    lda wa
    sta ROW_1+6,y
    lda #50             ; the signs, where "-" stood
    sta ROW_1+1,y
    lda #49
    sta ROW_1+4,y
    rts
_two:                   ; a -> tens in a, ones in wa
    sty wb
    ldy #$ff
    sec
-   iny
    sbc #10
    bcs -
    adc #10
    sta wa
    tya
    ldy wb
    rts

