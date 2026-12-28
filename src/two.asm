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
    lda tables,y
    pha
    lda tables+1,y
    sta tables,y
    pla
    sta tables+1,y
    dex
    bpl -
    lda flip
    eor #1
    sta flip
both_r rts
both_go jmp $ffff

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
event:                  ; a = page in the REU: a small program for something that is rare. It comes to the place of the sky, which is put back after the steps.
    ldy #$35            ; Only from a step: that is just after line 251. x stays until it begins, $01 = $34 before and after
    sty $01
    sty sky_lost
    sei                 ; the interrupts use the REU too,
    jsr part
    lda #0              ; all other transfers are short
    sta REU+8
    cli
    jsr TEXT
    lda #$34
    sta $01
    rts
sky_lost .byte 0
cold_part:
    jsr part
    jmp TEXT
part:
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
    rts

ROW_1 = TEXT + 8 * 40
ROW_2 = ROW_1 + 40
took    .fill 3
skip    .byte 0
pics    .byte 0
