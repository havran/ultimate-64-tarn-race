; Comes from the REU to TEXT, see event: number 0 was in the water for too long. Back onto the way

rescue:
    ldy nxt             ; onto the point before the next one, looking at the next one
    dey
    bpl +
    ldy way_n
    dey
+   lda way_x,y
    sta pos_x+2
    lda way_y,y
    sta pos_y+2
    ldy nxt             ; the nearest of the four directions; from there it does not need long to turn
    ldx #0
    sec
    lda way_x,y
    sbc pos_x+2
    bcs +
    eor #$ff            ; to the left
    ldx #$80
+   sta wa
    stx wb
    ldx #0
    sec
    lda way_y,y
    sbc pos_y+2
    bcc +
    ldx #$80            ; to the south
    eor #$ff
+   eor #$ff
    cmp wa
    txa
    bcs +
    lda wb
    adc #$40
+   sta r_yaw_h
    lda #0
    sta pos_x+1
    sta pos_y+1
    sta speed+1
    sta drift
    sta charge
    sta boost
    sta turn
    sta turn+1
    lda #48             ; each time it turns a little
    sta wet
-   ldy nxt
    jsr to_point
    ldx #0
    jsr steer_to
    dec wet
    bne -
    lda r_yaw_l
    sta yaw
    sta course
    sta look
    lda r_yaw_h
    sta yaw+1
    sta course+1
    sta look+1
    lda #30             ; it falls from above
    sta lift+1
    lda #2
    jmp sound_on
