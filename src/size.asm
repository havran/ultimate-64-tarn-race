; Lies where there is room

size:                   ; wb = line of the ground below the horizon -> d_step, rows, d_high (- 1), d_wide
    lda #0
    sta wb+1
    lda one.c_size
    sta wa
    lda one.c_size+1
    sta wa+1
    jsr divide
    mov d_step, wa
    lsr wa+1
    ror wa
    ldx #0
    ldy #0
_line:                  ; rows: the line of the original for each on the screen; first_at: the other way round
    lda wa+1
    cmp #32
    bcc +
    lda #31
+   sta wb
-   cpy wb
    beq +
    bcs _row
+   txa
    sta first_at,y
    iny
    bne -               ; always
_row:
    lda wa+1
    cmp #32
    bcs +
    adc #2 * LINES - CRAFT_TOP
    sta rows,x
    #add16 wa, d_step
    inx
    bne _line           ; always
+   txa
    asl
    sta d_wide
    dex
    stx d_high
    rts
