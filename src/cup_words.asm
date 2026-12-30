; Comes from the REU to TEXT, after result.asm: the rows below the points of the cup, and after the last race the cup itself, for the first three

    ldy #0
    sty REU+8
    lda cup
    cmp #TRACKS
    beq _end
    jsr _copy           ; _rows
    lda cup
    sta ROW_1 + 13
    lda track           ; the name of the next track
    clc
    adc #1
    asl
    asl
    asl
    asl
    asl
    ora #$18
    sta _next + 3
    ldy #_next - _tab
    jsr _copy
    jmp _back
_end:                   ; that was the last one
    lda saving          ; more points than ever? flash.asm
    ora #$80
    sta saving
    ldy #_last - _tab
    jsr _copy
    jsr _copy           ; _first
    lda menu
    beq _alone
    ldy #_beats - _tab
    ldx done
    cpx done + 1
    bcc +
    lda #<(NAMES + 72)  ; the second one is better
    sta _name_1 + 2
    lda #<(NAMES + 64)
    sta _name_2 + 2
    ldx done + 1
+   stx cnt
    jsr _copy           ; y goes on
    jsr _copy
    jsr _copy
    ldx #8              ; a short name: the words move to it
-   lda ROW_2,x
    cmp #10
    bne +
    dex
    bne -               ; always
+   ldy #9
-   inx
    lda ROW_2,y
    sta ROW_2,x
    iny
    cpy #40
    bne -
    ldx cnt
    bne _cup            ; always
_alone:
    ldx done
    stx ROW_2 + 14
    dex
    bne +
    ldy #_won - _tab
    jsr _copy
+   ldx done
_cup:                   ; x = our place, the better one of two
    cpx #4
    bcs _back
    lda _metal - 1,x
    sta $d027 + 5
    ldy #_sprite - _tab ; it stands where the first sprite of the left edge was, twice as big. record.asm puts all back
    jsr _copy
    lda #<(24 + 268)
    sta $d00a
    lda #$20
    sta $d010
    sta $d017
    sta $d01d
    sta $d015
_back:
    ldx #CRAFTS - 1
-   lda RACE,x
    sta done,x
    dex
    bpl -
    lda ORDER           ; the best of the others, for whom_to_beat.asm; nobody needs this time any more
    bne +
    lda ORDER + 1
+   sta win_t
    rts
_copy:                  ; y = which one
    ldx #0
-   lda _tab,y
    sta REU+2,x
    iny
    inx
    cpx #6
    bne -
    lda #FETCH
    sta REU+1
    lda #0
    sta REU+6
    rts
_metal  .byte YELLOW, WHITE, ORANGE
IN_REU = $4a00 - cup_data
_tab                    ; to, from, bank, how many
_rows   .word ROW_1, IN_REU + cup_rows
        .byte 0, 120
_next   .word ROW_2 + 8, I_text + 5
        .byte 2, 14
_last   .word ROW_1, IN_REU + cup_last
        .byte 0, 120
_first  .word ROW_1 + 17, 207
        .byte 0, 8
_beats  .word ROW_2, IN_REU + cup_beats
        .byte 0, 40
_name_1 .word ROW_2 + 1, NAMES + 64
        .byte 0, 8
_name_2 .word ROW_2 + 22, NAMES + 72
        .byte 0, 8
_won    .word ROW_1, IN_REU + cup_won
        .byte 0, 80
_sprite .word STRIP_AT[0], IN_REU + cup_sprite
        .byte 0, 64
