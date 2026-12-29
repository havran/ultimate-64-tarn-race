; The panel: seven rows of text and the small map. Each picture a part of it. The messages are those of src/panel.asm

PANEL_AT_ = PANEL + PANEL_ROW * 40
HUD_MSG  = PANEL_AT_ + 2
HUD_LAP  = PANEL_AT_ + 2 * 40 + 2       ; "LAP 0/3    POS 8/8"
HUD_TIME = PANEL_AT_ + 4 * 40 + 2       ; "TIME 0:00.00  BEST 0:00.00"
HUD_ITEM = PANEL_AT_ + 6 * 40 + 2       ; "ITEM ------  DRIFT ------"
TIME_X  = HUD_TIME + 5
BEST_X  = HUD_TIME + 19
ITEM_X  = HUD_ITEM + 5
BAR_X   = HUD_ITEM + 20
MSG_W   = 18
BAR_W   = 6

text .macro             ; the messages all have the same length
    .text \1
    .fill MSG_W - len(\1), 10
    .endm

start_hud:              ; begin_race calls it: too early here
    rts
start_panel:            ; with the I/O
    ldx #_end - _words - 1
-   lda _words,x
    ldy _where,x
    sta HUD_LAP - 2,y
    dex
    bpl -
    ldx #0              ; the small map
    lda #SMALL_AT
    clc
-
    .for r = 0, r < SMALL, r += 1
    sta PANEL_AT_ + r * 40 + 38 - SMALL,x
    adc #SMALL
    .endfor
    sbc #SMALL * SMALL - 2
    clc
    inx
    cpx #SMALL
    bne -
    ldx #0              ; colours
    lda #15
-   sta $d800 + PANEL_ROW * 40,x
    inx
    bne -
    ldx #7 * 40 - 256 - 1
-   sta $d800 + PANEL_ROW * 40 + 256,x
    dex
    bpl -
    lda #1
    ldx #6
-   sta $d800 + HUD_LAP - PANEL + 4,x
    sta $d800 + TIME_X - PANEL,x
    sta $d800 + BEST_X - PANEL,x
    sta $d800 + ITEM_X - PANEL,x
    dex
    bpl -
    ldx #2
-   sta $d800 + HUD_LAP - PANEL + 15,x
    dex
    bpl -
    ldx #SMALL - 1
    lda #14
-
    .for r = 0, r < SMALL, r += 1
    sta $d800 + (PANEL_ROW + r) * 40 + 38 - SMALL,x
    .endfor
    dex
    bpl -
    lda #$ff
    sta said
    sta bar
    rts
_words  .text "LAP0/3POS8/8TIME0:00.00BESTITEMDRIFT"
_end
_where  .byte 2, 3, 4, 6, 7, 8, 13, 14, 15, 17, 18, 19, 82, 83, 84, 85, 87, 88, 89, 90, 91, 92, 93, 96, 97, 98, 99
    .byte 162, 163, 164, 165, 176, 177, 178, 179, 180

hud:                    ; with the I/O
    inc turn_of
    lda turn_of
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
    sta ITEM_X,y
    inx
    iny
    cpy #6
    bne -
    lda lap
    beq _first
    sta HUD_LAP+4
_first:
    lda place
    beq _none
    sta HUD_LAP+15
_none:
    rts
_items  .text "------SHOT  MINE  SHIELDTURBO "
+   cmp #2
    beq hud_best
    bcs drift_bar
    ldx #total
    ldy #TIME_X - PANEL_AT_
time_at:                ; the time at x (zero page) to PANEL_AT_ + y
    lda 2,x
    sta PANEL_AT_,y
    lda #37
    sta PANEL_AT_+1,y
    lda 1,x
    jsr _two
    lda #38
    sta PANEL_AT_+1,y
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
+   sta PANEL_AT_+1,y
    txa
    sta PANEL_AT_,y
    ldx cnt
    iny
    rts
hud_best:
    jsr message
    lda best+2
    bmi _r
    ldx #best
    ldy #BEST_X - PANEL_AT_
    jmp time_at
_r  rts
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
+   sta BAR_X,y
    iny
    cpy #BAR_W
    bne -
    jsr stage
    lda _colours,x
    ldy #BAR_W - 1
-   sta $d800 + BAR_X - PANEL,y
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
-   sta $d800 + HUD_MSG - PANEL,y
    dey
    bpl -
    txa
    asl
    sta wa
    asl
    asl
    asl
    adc wa              ; 18 * the number, the carry was clear
    tax
    ldy #0
-   lda messages,x
    sta HUD_MSG,y
    inx
    iny
    cpy #MSG_W
    bne -
    lda said
    cmp #7
    bne +
    ldx #lastlap        ; the time of the lap
    ldy #HUD_MSG + 4 - PANEL_AT_
    jmp time_at
+   cmp #10
    bne _r
    lda place
    sta HUD_MSG+9
_r  rts
_colours .byte 15, 10, 7, 7, 13, 10, 14, 13, 7, 13, 7
messages:
    #text " "           ; 0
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
    .cerror * - messages > 256, "too many messages"
