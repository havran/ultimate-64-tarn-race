; Comes from the REU to TEXT: the table after the race, at the place of the sky; below it the picture goes on. After cold.asm, when all of us are at the
; finish, and again when one more has come (arrive.asm). It changes the program at OVER, that is as always after the next set_mode

    ldy #0
    sty REU+8
    sty $d015           ; no left edge
    ldx #_end - _at - 1
-   ldy _at,x
    lda _what,x
    sta OVER,y
    dex
    bpl -
    ldx #_black_end - _black - 1
-   lda _black,x        ; no speed and lap: a gap instead
    sta one.hud,x
    dex
    bpl -
    lda #INK            ; record.asm puts these three back
    sta sky_1_is + 1
    sta sky_2_is + 1
    lda #menu
    sta colours_two + 1
    ldx #39             ; who is not there yet
    lda #10
-   sta ROW_1,x
    dex
    bpl -
    ldx home_n
_empty:
    cpx #CRAFTS
    bcs _rows
    lda #<ROW_1
    sta REU+2
    lda #>ROW_1
    sta REU+3
    lda #200
    sta REU+4
    stx REU+5
    lda #40
    sta REU+7
    lda #STASH
    sta REU+1
    inx
    bne _empty          ; always
_rows:                  ; we are yellow, the others white
    ldx #CRAFTS - 1
_who:
    ldy done,x
    beq _next
    lda _line_l - 1,y
    sta ptr
    lda _line_h - 1,y
    sta ptr+1
    lda #YELLOW
    cpx menu
    beq +
    bcc +
    lda #WHITE
+   ldy #39
-   sta (ptr),y
    dey
    bpl -
    lda _colours,x      ; two points as its hovercraft
    ldy menu
    beq +
    lda _colours_2,x
+   ldy #4
    sta (ptr),y
    iny
    sta (ptr),y
_next:
    dex
    bpl _who
    lda #$42            ; words.asm
    ldx begin
    cpx #3
    bne +
    lda #$48            ; cup_words.asm
+   jmp cold_part
_line_l .byte <($d800 + 40 * range(8))
_line_h .byte >($d800 + 40 * range(8))
_colours .byte ORANGE, RED, TEAL, VIOLET, YELLOW, ROAD2, PINK, ICE2
_colours_2 .byte ORANGE, TEAL, RED, VIOLET, YELLOW, ROAD2, PINK, ICE2
_black:                 ; two black lines below the table, as between two players (the wish of the user). After everything else is drawn
    ldx #COLUMNS - 1
    ldy #0
    sty ptr
-   txa
    jsr page
    sta ptr+1
    ldy buf_or
    lda #0
    sta (ptr),y
    iny
    sta (ptr),y
    dex
    cpx #$ff
    bne -
    rts
_black_end
_at .byte one.is_top + 1 - OVER                                                     ; the colour of the first rows
    .byte one.is_fine - OVER, one.is_fine + 1 - OVER, one.is_fine + 2 - OVER        ; characters in two colours that do not move
    .byte one.is_at - OVER, one.is_at + 1 - OVER, one.is_at + 2 - OVER              ; from column 200 on
    .byte one.is_rows + 1 - OVER, one.is_text - OVER                                ; eight rows; no message and no left edge
_end
_what .byte INK
    .byte $a9, $08, $ea
    .byte $a9, 200, $ea
    .byte 8, $60
    .cerror * - _what != _end - _at
