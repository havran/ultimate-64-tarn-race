; Comes from the REU to TEXT, see set_mode

    lda split
    asl
    adc #>$0a00         ; the program
    ldx #<OVER
    ldy #>OVER
    jsr _to
    lda #<OVER_SIZE
    sta REU+7
    lda #>OVER_SIZE
    sta REU+8
    lda #FETCH
    sta REU+1
    lda split           ; the steps of the lines
    clc
    adc #>$0e00
    ldx #<SCALE
    ldy #>SCALE
    jsr _to
    ldx #2 * LINES
    stx REU+7
    ldx #0
    stx REU+8
    lda #FETCH
    sta REU+1
    lda split           ; two rows of text
    asl
    asl
    asl
    asl
    asl
    asl
    asl
    pha
    lda #>$0900
    ldx #<ROW_1
    ldy #>ROW_1
    jsr _to
    pla
    sta REU+4
    ldx #80
    stx REU+7
    lda #FETCH
    sta REU+1
    ldx #39             ; the first rows have planets, but not with two players
-   lda #10
    sta TEXT + 280,x
    lda #8 + YELLOW
    ldy split
    beq +
    lda #8 + VIOLET
+   sta $d800,x
    sta $d800 + 40,x
    sta $d800 + 80,x
    dex
    bpl -
    lda #$e0            ; three sprites or two
    ldy split
    beq +
    jsr dark_line       ; the start does it for one player
    lda #$c0
+   sta $d015
    ldx #STRIP_AT[1] / 64
    stx TEXT + $3fe
    ldx #50 + STRIP_LINES[1]
    stx $d00d
    ldx #50 + STRIP_LINES[2]
    stx $d00f
    jsr OVER
; ---- everything to the start
    ldx #0
    txa
-   sta pos_x,x
    inx
    cpx #cleared_end - pos_x
    bne -
    ldx #items_end - items_start - 1
-   sta items_start,x
    dex
    bpl -
    ldx #OBJECTS - 1
-   lda #GONE
    cpx #BOXES
    bcs +
    lda where + I_boxes,x
    sta obj_x,x
    lda where + I_boxes + BOXES,x
    sta obj_y,x
    lda #0
+   sta obj_t,x
    dex
    bpl -
; ---- everybody behind the line
    ldx #3
-   ldy offset,x
    lda where + I_start_x,x
    sta pos_x+2,y
    lda where + I_start_y,x
    sta pos_y+2,y
    lda #0
    sta r_yaw_l,x
    sta r_yaw_h,x
    sta r_speed_l,x
    sta r_speed_h,x
    dex
    bpl -
    lda #4
    sta place
    lda #180
    sta timer
    lda begin
    sta state
    bne +
    ldx #79             ; the title: the name of the track
-   lda where + I_text,x
    sta ROW_1,x
    dex
    bpl -
+   ldx #own_end - speed - 1
-   lda speed,x         ; the same for both players
    sta other,x
    dex
    bpl -
    rts
_to stx REU+2
    sty REU+3
    sta REU+5
    lda #0
    sta REU+4
    rts
