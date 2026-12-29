; After a race: who came when, and the points of the cup

LEVEL_BY = 4
LEVEL_MOST = 16
GETS = [10, 8, 6, 5, 4, 3, 2, 1]
    .if !TURNING
sort_h  = make_x        ; what counts most,
sort_m  = make_y        ; then this,
sort_l  = make_p        ; then this
order   = make_c        ; who is first, second ...
    .endif

    .if TURNING
table_on:               ; spin/main.asm loads this first
    .else
results:
    .endif
    ldx #$ff
    txs
    ldx track           ; the best lap on this track
    lda best
    cmp best_h,x
    lda best+1
    sbc best_s,x
    lda best+2
    sbc best_m,x
    bcs +
    lda best
    sta best_h,x
    lda best+1
    sta best_s,x
    lda best+2
    sta best_m,x
+
    jsr text_screen
    ldx #CRAFTS - 1     ; first who was at the finish before us, then we, then the others
-   lda #0
    cpx #1
    rol
    eor #1
    sta sort_h,x        ; 1: us
    lda before,x
    beq +
    lda #2
    sta sort_h,x
+   lda key_h,x
    sta sort_m,x
    lda key_l,x
    sta sort_l,x
    dex
    bpl -
    jsr rank
    ldx #255            ; all rivals get a little faster when we have won, slower after 6th to 8th place; after 2nd to 5th they lose what they had more
-   inx
    lda order,x
    bne -
    lda level
    cpx #0
    beq _won
    cpx #5
    bcs _slower
    cmp #0
    beq _same
    bmi _same
_slower:
    sec
    sbc #LEVEL_BY
    cmp #256 - LEVEL_MOST
    bcs _same           ; -LEVEL_MOST to -1
    cmp #LEVEL_MOST + 1
    bcs _stay
    bcc _same           ; always
_won:
    clc
    adc #LEVEL_BY
    cmp #256 - LEVEL_MOST
    bcs _same
    cmp #LEVEL_MOST + 1
    bcs _stay
_same:
    sta level
_stay:
    lda cup
    beq _single
    ldx #CRAFTS - 1
-   ldy order,x
    lda points,y
    clc
    adc gets_of,x
    sta points,y
    dex
    bpl -
    #print words_cup
    lda cup
    sta SCREEN_A + 40 + 25
    jmp _rows
_single:
    #print words_race
_rows:
    lda #1
    jsr table_rows
    ldy #14             ; our times
    ldx #total
    jsr time_to
    ldy #30
    ldx #best
    jsr time_to
    jsr wait_fire
    lda cup
    bne _cup
    lda joy             ; down: the title
    and #2
    beq +
    jmp restart
+   jmp once_more
_cup:                   ; the points until now
    jsr text_screen
    ldx #CRAFTS - 1
-   lda points,x
    sta sort_h,x
    lda #0
    sta sort_m,x
    sta sort_l,x
    dex
    bpl -
    jsr sort            ; those with as many stay as they were in the race
    ldx cup
    cpx #TRACKS
    beq cup_end
    #print words_after
    lda cup
    sta SCREEN_A + 40 + 25
    lda #0
    jsr table_rows
    jsr wait_fire
    ldx cup
    stx track
    inc cup
once_more:
    jsr loading
    jmp again
cup_end:
    lda order
    bne +
    #print words_won
    jmp _last
+   #print words_over
_last:
    lda #0
    jsr table_rows
    jsr wait_fire
    jmp restart
time_to:                  ; the time at x to column y of row 20
    lda 2,x
    cmp #$ff
    beq _r
    sta _to,y
    lda #37
    sta _to+1,y
    lda 1,x
    jsr _two
    lda #38
    sta _to+1,y
    lda 0,x
_two:
    iny
    iny
    stx cnt
    jsr digits
    sta _to+1,y
    txa
    sta _to,y
    ldx cnt
    iny
_r  rts
_to = SCREEN_A + 40 * 20
gets_of   .byte GETS
words_race:
    #at 1, 14, 7
    .text "THE FINISH"
    .byte $ff
    #at 24, 3, 7
    .text "FIRE - AGAIN   DOWN AND FIRE - MENU"
    .byte $ff
_times:
    #at 20, 4, 3
    .text "YOUR TIME            LAP          "
    .byte $ff, 0, 0
words_cup:
    #at 1, 10, 7
    .text "THE CUP - RACE   OF 4"
    .byte $ff
    #at 24, 10, 7
    .text "FIRE - THE POINTS"
    .byte $ff
    #at 20, 4, 3
    .text "YOUR TIME            LAP          "
    .byte $ff, 0, 0
words_after:
    #at 1, 10, 7
    .text "THE CUP AFTER    OF 4"
    .byte $ff
    #at 24, 10, 7
    .text "FIRE - NEXT TRACK"
    .byte $ff, 0, 0
words_won:
    #at 1, 9, 7
    .text "THE CUP OF TARN IS YOURS!"
    .byte $ff
    #at 24, 14, 7
    .text "FIRE - MENU"
    .byte $ff, 0, 0
words_over:
    #at 1, 11, 7
    .text "THE CUP IS OVER"
    .byte $ff
    #at 24, 14, 7
    .text "FIRE - MENU"
    .byte $ff, 0, 0

wait_fire:
    lda #1
    sta fired
-   jsr next_frame
    jsr read_joy
    lda press
    beq -
    rts

rank:                   ; -> order: who has most comes first
    ldx #CRAFTS - 1
-   txa
    sta order,x
    dex
    bpl -
sort:                   ; the same, those that are equal stay in the order that is there
    ldx #1
_next:
    stx cnt
    ldy order,x
    sty wb
-   ldy order - 1,x
    sty wb+1
    lda sort_l,y        ; the one before: less?
    ldy wb
    cmp sort_l,y
    ldy wb+1
    lda sort_m,y
    ldy wb
    sbc sort_m,y
    ldy wb+1
    lda sort_h,y
    ldy wb
    sbc sort_h,y
    bcs +
    lda wb+1
    sta order,x
    dex
    bne -
+   lda wb
    sta order,x
    ldx cnt
    inx
    cpx #CRAFTS
    bne _next
    rts

table_rows:                 ; the eight, from row 3 on. a = 1: with what each has got for this race
    sta _new
    lda #<(SCREEN_A + 40 * 3)
    sta wa
    sta wb
    lda #>(SCREEN_A + 40 * 3)
    sta wa+1
    lda #>($d800 + 40 * 3)
    sta wb+1
    lda #0
    sta who
_row:
    ldx who
    ldy order,x
    lda craft_colours,y
    cpy #0              ; we: all of the line
    beq +
    lda #15
+   sta wc
    ldy #39
    lda wc
-   sta (wb),y
    dey
    bpl -
    ldx who
    ldy order,x
    lda craft_colours,y
    ldy #9
    sta (wb),y
    iny
    sta (wb),y
    lda #42
    sta (wa),y
    dey
    sta (wa),y
    ldx who
    inx
    txa
    ldy #6
    sta (wa),y
    lda order - 1,x     ; the name
    asl
    asl
    asl
    tax
    ldy #12
-   lda names,x
    sta (wa),y
    inx
    iny
    cpy #20
    bne -
    lda cup
    beq _done
    ldx who
    ldy order,x
    lda points,y
    jsr digits
    ldy #29
    sta (wa),y
    dey
    txa
    beq +
    sta (wa),y
+   lda _new
    beq _done
    ldx who
    lda gets_of,x
    jsr digits
    ldy #24
    sta (wa),y
    dey
    txa
    beq +
    sta (wa),y
+
_done:
    clc
    lda wa
    adc #80
    sta wa
    sta wb
    bcc +
    inc wa+1
    inc wb+1
+   inc who
    lda who
    cmp #CRAFTS
    beq +
    jmp _row
+   rts
_new    .byte 0

digits:                 ; a -> x, a. y stays
    ldx #0
-   cmp #10
    bcc +
    sbc #10
    inx
    bcs -               ; always
+   rts
names   .text "YOU     CINDER  BRINE   THISTLE SULPHUR GLACIER CORAL   LICHEN  "
