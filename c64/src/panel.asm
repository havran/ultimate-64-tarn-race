; The panel: two rows of text. Each picture a part of it.

HUD_1 = PANEL + 4       ; "LAP 1/3  POS 5/8  0:00.00  SHIELD"
HUD_2 = PANEL + 44      ; the message (MSG_W characters), "DRIFT ######"
MSG_W = 18
BAR_AT = HUD_2 + 26
BAR_W = 6

text .macro             ; the messages all have the same length
    .text \1
    .fill MSG_W - len(\1), 10
    .endm

start_hud:
    ldx #0
    lda #10
-   sta PANEL,x
    inx
    cpx #80
    bne -
    ldx #_len - 1
-   lda _all,x
    sta HUD_1,x
    dex
    bpl -
    ldx #4
-   lda _bar,x
    sta HUD_2+20,x
    dex
    bpl -
    lda #$ff
    sta said
    sta bar
    rts
_all .text "LAP 0/3  POS 8/8  0:00.00"
_len = * - _all
_bar .text "DRIFT"

hud:
    lda frames
    and #3
    bne +
    lda item            ; what we have
    asl
    sta wa
    asl
    adc wa
    tax
    ldy #0
-   lda _items,x
    sta HUD_1+27,y
    inx
    iny
    cpy #6
    bne -
    lda lap
    beq _first
    sta HUD_1+4
_first:
    lda place
    beq _none
    sta HUD_1+13
_none:
    rts
_items  .text "      SHOT  MINE  SHIELDTURBO "
+   cmp #2
    beq _time
    bcs drift_bar
    jmp message
_time:
    ldx #total
    ldy #18
time_at:                ; the time at x (zero page) to column y of the first row (+ 40: the second)
    lda 2,x
    sta HUD_1,y
    lda #37
    sta HUD_1+1,y
    lda 1,x
    jsr _two
    lda #38
    sta HUD_1+2,y
    lda 0,x
_two:                   ; two digits, y goes on
    iny
    iny
    stx cnt
    ldx #0
-   cmp #10
    bcc +
    sbc #10
    inx
    bcs -               ; always
+   sta HUD_1+1,y
    txa
    sta HUD_1,y
    ldx cnt
    iny
    rts
drift_bar:
    lda charge          ; 170 = all of it
    ldx #0
-   cmp #STAGE_3 / BAR_W
    bcc +
    sbc #STAGE_3 / BAR_W
    inx
    bcs -               ; always
+   cpx bar
    beq _r
    stx bar
    ldy #0
-   lda #41             ; "-"
    cpy bar
    bcs +
    lda #42
+   sta BAR_AT,y
    iny
    cpy #BAR_W
    bne -
    jsr stage
    lda _colours,x
    ldy #BAR_W - 1
-   sta $d800 + BAR_AT - PANEL,y
    dey
    bpl -
_r  rts
_colours .byte 12, 3, 7, 10

message:
    ldx #0              ; which one
    lda state
    cmp #2
    beq _race
    bcs _finish
    lda timer
    inx
    cmp #101
    bcs _found
    inx
    cmp #51
    bcs _found
    inx
    bne _found          ; always
_finish:
    ldx #9
    lda place
    cmp #1
    beq _found
    ldx #10
    bne _found          ; always
_race:
    ldx #5
    lda wrong
    cmp #WRONG_N
    bcs _found
    inx
    lda wet
    bne _found
    lda lapmsg
    beq +
    ldx #7
    lsr
    lsr
    lsr
    lsr
    lsr
    bcc _found          ; it changes with the next one
    lda lap
    cmp #LAP_COUNT
    bne _found
    ldx #8
    bne _found          ; always
+   ldx #4
    lda total+2
    bne +
    lda total+1
    cmp #1
    bcc _found
+   ldx #0
_found:
    cpx said
    beq _r
    stx said
    lda _colours,x
    ldy #MSG_W - 1
-   sta $d800 + HUD_2 - PANEL,y
    dey
    bpl -
    txa
    asl
    sta wa
    asl
    asl
    asl
    adc wa              ; 18 * the number, the carry was clear
    bcs _high
    tax
    ldy #0
-   lda messages,x
    sta HUD_2,y
    inx
    iny
    cpy #MSG_W
    bne -
_more:
    ldy #45
    ldx #best
    lda said
    beq _best
    cmp #7
    bne +
    ldx #lastlap
    jmp time_at
+   cmp #10
    bne _r
    lda place
    sta HUD_2+9
_r  rts
_best:
    lda best+2
    cmp #$ff
    bne _time
    ldy #MSG_W - 1      ; none yet
    lda #10
-   sta HUD_2,y
    dey
    bpl -
    rts
_time:
    jmp time_at
_high:
    tax
    ldy #0
-   lda messages+256,x
    sta HUD_2,y
    inx
    iny
    cpy #MSG_W
    bne -
    jmp _more
_colours .byte 15, 10, 7, 7, 13, 10, 14, 13, 7, 13, 7
messages:
    #text "BEST"        ; 0
    #text "3"
    #text "2"
    #text "1"
    #text "GO!"         ; 4
    #text "WRONG WAY!"
    #text "OUT OF THE WATER!"
    #text "LAP"         ; 7
    #text "FINAL LAP!"
    #text "YOU WIN!   FIRE"
    #text "FINISH:  /8  FIRE"
