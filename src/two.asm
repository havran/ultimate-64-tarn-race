; Two players: everything counts for number 0. For the second one 0 and 1 change places

both:                   ; xy = a routine: for the first one, then for the second one too
    stx both_go+1
    sty both_go+2
    jsr both_go
    lda split
    beq both_r
    jsr swap
    jsr both_go
swap:
    ldx #own_end - speed - 1
-   lda speed,x
    ldy other,x
    sta other,x
    sty speed,x
    dex
    bpl -
    ldx #5
-   lda pos_x,x
    ldy pos_x+6,x
    sta pos_x+6,x
    sty pos_x,x
    dex
    bpl -
    ldx #pairs_end - pairs - 1
-   ldy pairs,x
    lda @w 0,y
    pha
    lda @w 1,y
    sta @w 0,y
    pla
    sta @w 1,y
    dex
    bpl -
    lda flip
    eor #1
    sta flip
both_r rts
both_go jmp $ffff
other   .fill own_end - speed

set_mode:               ; a = 1: two players, y = 1: a race, 0: the title. Everything to the start. $01 = $34 before and after. Its programs come from the REU
    jsr set_all         ; to the place of the sky for a moment, so just after line 251, or it takes a picture
    cli
    rts
set_all:                ; the same, no interrupts after it
    sei
    sta split
    sty begin
    lda #$35
    sta $01
    lda #$14            ; record.asm
    jsr cold_part
    lda #$12            ; load.asm
    jsr cold_part
    lda #$10            ; cold.asm
    jsr cold_part
    jsr OVER + 3        ; the sky again
    lda #$34
    sta $01
    rts
cold_part:
    sta REU+5
    lda #<TEXT
    sta REU+2
    lda #>TEXT
    sta REU+3
    lda #0
    sta REU+4
    lda #<COLD_SIZE
    sta REU+7
    lda #>COLD_SIZE
    sta REU+8
    lda #FETCH
    sta REU+1
    jmp TEXT

ROW_1 = TEXT + 8 * 40
ROW_2 = ROW_1 + 40
took    .fill 3
skip    .byte 0
pics    .byte 0
