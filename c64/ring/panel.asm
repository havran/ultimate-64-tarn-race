; Three rows of text, and the big number in the sky. Each picture a part of it. As in the 3D race (../../src/one.asm)

ROW_1   = MATRIX + 880
ROW_2   = ROW_1 + 40
ROW_3   = ROW_2 + 40
MSG     = ROW_3 + 6
MSG_W   = 28

start_hud:              ; begin_race calls it: too early here
    rts
start_panel:
    ldx #79
-   lda _words,x
    sta ROW_1,x
    dex
    bpl -
    ldx #39
    lda #10
-   sta ROW_3,x
    dex
    bpl -
    lda #0
    sta turn_of
    jmp whom
_words  .text " LAP 1/3   TIME 0:00.00   BEST -:--.--  "
    .text " SPEED                    DRIFT ---     "
    .cerror * - _words != 80

hud:
    jsr number
    inc turn_of
    lda turn_of
    lsr
    bcs _odd
    lsr
    bcs +
    ldx #total          ; ---- 0: the time
    ldy #16
    jmp time_at
+   jmp message         ; ---- 2
_odd:
    lsr
    bcs _three
    lda speed+1         ; ---- 1: the bar of the speed, 0 to 15
    lsr
    lsr
    lsr
    lsr
    sta wa
    ldx #14
-   lda #10
    cpx wa
    bcs +
    lda #42
+   sta ROW_2 + 7,x
    dex
    bpl -
    rts
_three:                 ; ---- 3: lap, drift, best lap
    ldx lap
    bne +
    inx
+   stx ROW_1 + 5
    jsr stage
    stx wa
    lda _colours,x
    ldy #2
-   sta $d800 + ROW_2 - MATRIX + 32,y
    dey
    bpl -
    ldx #2
-   lda #41
    cpx wa
    bcs +
    lda #42
+   sta ROW_2 + 32,x
    dex
    bpl -
    lda best+2
    bmi _r
    ldx #best
    ldy #31
    jmp time_at
_r  rts
_colours .byte 1, 3, 7, 10

time_at:                ; the time at x (zero page) to ROW_1 + y
    lda 2,x
    sta ROW_1,y
    lda #37
    sta ROW_1+1,y
    lda 1,x
    jsr _two
    lda #38
    sta ROW_1+1,y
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
+   sta ROW_1+1,y
    txa
    sta ROW_1,y
    ldx cnt
    iny
    rts

number:                 ; the big one: 3, 2, 1, then our place
    ldx #1
    lda state
    cmp #1
    bne _place
    lda timer
    cmp #51
    bcc +
    inx
    cmp #101
    bcc +
    inx
+   lda #2              ; red
    bne _it             ; always
_place:
    ldx place
    bne +
    inx
+   lda #1
    cpx #1
    bne _it
    lda #7              ; the first one is yellow
_it sta number_c
    txa
    clc
    adc #NUMBER_IMAGES - 1
    jsr image_block
    sta number_p
    rts

message:
    ldx #0              ; which one
    lda state
    cmp #2
    beq _race
    bcs _finish
    ldx #1
    lda timer
    cmp #100
    bcs _found
    inx
    bne _found          ; always
_finish:
    ldx #11
    lda place
    cmp #1
    beq _found
    inx
    bne _found          ; always
_race:
    ldx #3
    lda wrong
    cmp #WRONG_N
    bcs _found
    inx
    lda lapmsg
    beq +
    lda lap
    cmp #LAP_COUNT
    beq _found
    inx
    bne _found          ; always
+   ldx #6
    lda boost
    bne _found
    lda item
    beq +
    clc
    adc #6
    tax
    bne _found          ; always
+   ldx #0
_found:
    cpx said
    beq _r
    stx said
    lda _low,x
    sta ptr
    lda _high,x
    sta ptr+1
    ldy #MSG_W - 1
-   lda (ptr),y
    sta MSG,y
    dey
    bpl -
    cpx #12
    bne _r
    lda place
    sta MSG + 14
_r  rts
_low    .byte <range(panel_texts, panel_texts + 13 * MSG_W, MSG_W)
_high   .byte >range(panel_texts, panel_texts + 13 * MSG_W, MSG_W)
panel_texts  .text "                            "
    .text "HOLD FIRE AND STEER - DRIFT "      ; 1
    .text "FIRE JUST BEFORE GO - BOOST "
    .text "   WRONG WAY - TURN AROUND  "      ; 3
    .text "          LAST LAP!         "
    .text "          NEW LAP!          "      ; 5
    .text "           BOOST!           "
    .text "      STICK UP - SHOT       "      ; 7: the items
    .text "      STICK UP - MINE       "
    .text "     STICK UP - SHIELD      "
    .text "      STICK UP - BOOST      "
    .text "       YOU WIN!   FIRE      "      ; 11
    .text "      FINISH:    /8   FIRE  "
    .cerror * - panel_texts != 13 * MSG_W
