; After a race: who came when, and the points of the cup. The columns and the words are those of the 3D race (../src/arrive.asm, words.asm, standings.asm)

    .if RING
LEVEL_BY = 3
LEVEL_MOST = 12
    .else
LEVEL_BY = 4
LEVEL_MOST = 16
    .endif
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
    .if !TURNING
    jsr rest
    .endif
    ldx #$ff
    txs
    .if !TURNING
    jsr people_in
    .endif
    jsr P_LAP           ; the best lap on this track?
    jsr text_screen
    ldx #CRAFTS - 1     ; first who was at the finish before us, then we, then the others, all by their times; then who never came
_time:
    ldy #4
    lda before,x
    bne _there
    dey                 ; 3: we
    txa
    beq _there
    dey                 ; 2: behind us
    lda home_h,x
    cmp #$ff
    bne +
    lda key_l,x         ; by its way
    sta sort_l,x
    lda key_h,x
    sta sort_m,x
    ldy #0
    beq _kind           ; always
+   lda home_l,x        ; the time of a rival can be wrong by two steps: behind us it is not less than ours
    cmp home_l
    lda home_h,x
    sbc home_h
    bcs _there
    lda home_l
    sta home_l,x
    lda home_h
    sta home_h,x
_there:
    lda home_l,x        ; the first one is who has most
    eor #$ff
    sta sort_l,x
    lda home_h,x
    eor #$ff
    sta sort_m,x
_kind:
    tya
    sta sort_h,x
    dex
    bpl _time
    jsr rank
    ldx #255            ; all rivals get a little faster when we have won, slower after 6th to 8th place; after 2nd to 5th they lose what they had more
-   inx
    lda order,x
    bne -
    stx our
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
    lda gets_of,x
    sta got,y
    clc
    adc points,y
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
    jsr our_race
    jsr P_SAVE
    ldx #50             ; one still steers when it comes
-   jsr next_frame
    dex
    bne -
    inx
    stx fired           ; a new press is needed
    jsr read_joy
    lda joy
    sta upped
    lda cup
    bne _fire           ; there only fire counts: the tracks have their order
_ask:
    jsr next_frame
    jsr read_joy
    lda press
    bne once_more
    lda joy             ; what is pressed just now
    tax
    eor upped
    stx upped
    and upped
    lsr
    lsr
    bcc +
    jmp restart         ; down
+   and #2              ; right
    beq _ask
    ldx track
    inx
    txa
    and #TRACKS - 1
    sta track
    bpl once_more       ; always
_fire:
    jsr wait_fire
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
    jsr wait_long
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
    .if RING
    jsr trophy
    .endif
    jsr P_CUP
    jsr wait_long
    .if RING
    lda #0
    sta $d015
    .endif
    jmp restart
    .if RING
TROPHY_AT = SCREEN_A + $400     ; nothing is there outside of a race
trophy:                 ; the cup itself for the first three, right of the rows: gold, silver, bronze (../src/cup_words.asm)
    ldx #2
-   lda order,x
    beq +
    dex
    bpl -
    rts
+   lda _metal,x
    sta $d027
    ldx #63
-   lda _cup,x
    sta TROPHY_AT,x
    dex
    bpl -
    lda #(TROPHY_AT & $3fff) / 64
    sta SCREEN_A + $3f8
    lda #<(24 + 34 * 8)
    sta $d000
    lda #70
    sta $d001
    lda #1              ; with the colours of the 3D race
    sta $d025
    lda #12
    sta $d026
    lda #0
    sta $d01b
    lda #1
    sta $d01c
    sta $d010
    sta $d017
    sta $d01d
    sta $d015
    rts
_metal  .byte 7, 1, 8
_cup    .binary "../../build/cup.bin"
    .endif
our_race:               ; below the table: before whom, behind whom, our best lap, the best one on this track
    #print words_below
    lda our             ; 0: we have won
    cmp #3
    bcc +
    lda #3
+   asl
    asl
    asl
    adc #heads - names  ; the carry is clear
    tax
    ldy #2
    jsr eight
    ldx our
    beq _won
    inx
    stx LINE_19 + 1
    dex
    dex                 ; the one before us
    ldy #behind_ - names
    bne +               ; always
_won:
    inx                 ; the one behind us
    ldy #ahead_ - names
+   stx who
    tya
    tax
    ldy #23
    jsr eight
    ldx who
    lda order,x
    asl
    asl
    asl
    tax
    ldy #32
    jsr eight
    ldx who
    ldy order,x
    lda home_h,y
    cmp #$ff
    beq _laps           ; it never came
    sec                 ; the time between us
    lda home_l,y
    sbc home_l
    sta ptr
    lda home_h,y
    sbc home_h
    sta ptr+1
    bcs +
    sec
    lda #0
    sbc ptr
    sta ptr
    lda #0
    sbc ptr+1
    sta ptr+1
+   lda #<LINE_19
    sta wa
    lda #>LINE_19
    sta wa+1
    ldy #15
    jsr steps_to
_laps:
    ldx #best
    ldy #2 * 40 + 12
    jsr time_to
    ldx #2
-   lda RECORD,x
    sta lastlap,x
    dex
    bpl -
    ldx #lastlap
    ldy #3 * 40 + 12
    jsr time_to
    ldy #3 * 40 + 20
    lda fresh
    beq +
    dey
    ldx #new_ - names
    jsr eight
+   ldx #0              ; whose it is
-   lda RECORD + 3,x
    sta LINE_19,y
    iny
    inx
    cpx #8
    bne -
    rts
eight:                  ; 8 characters of "names" from x on
    lda #8
    sta cnt
-   lda names,x
    sta LINE_19,y
    inx
    iny
    dec cnt
    bne -
    rts
LINE_19 = SCREEN_A + 40 * 19

time_to:                ; the time at x (zero page: 1/100, seconds, minutes)
    lda 2,x
    sta LINE_19,y
    lda #37
    sta LINE_19+1,y
    lda 1,x
    jsr _two
    lda #38
    sta LINE_19+1,y
    lda 0,x
_two:
    iny
    iny
    stx cnt
    jsr digits
    sta LINE_19+1,y
    txa
    sta LINE_19,y
    ldx cnt
    iny
    rts

steps_to:               ; ptr: steps, 1/50 second -> 0:00.00 at (wa),y
    lda #<3000
    ldx #>3000
    jsr _in_it
    txa
    sta (wa),y
    lda #37
    jsr _sign
    lda #50
    ldx #0
    jsr _in_it
    txa
    jsr _two
    lda #38
    jsr _sign
    lda ptr
    asl
_two:
    jsr digits
    pha
    txa
    jsr _sign
    pla
_sign:
    iny
    sta (wa),y
    rts
_in_it:                 ; how often a + 256 * x is in ptr: x. The rest stays there
    sta _low + 1
    stx _high + 1
    ldx #0
-   sec
    lda ptr
_low:
    sbc #0
    pha
    lda ptr+1
_high:
    sbc #0
    bcc +
    sta ptr+1
    pla
    sta ptr
    inx
    bne -               ; always
+   pla
    rts

gets_of   .byte GETS
words_race:
    #at 1, 14, 7
    .text "THE FINISH"
    .byte $ff
    #at 24, 1, 7
    .text "FIRE - AGAIN  RIGHT - NEXT  DOWN - MENU"
    .byte $ff, 0, 0
words_cup:
    #at 1, 10, 7
    .text "THE CUP - RACE   OF 4"
    .byte $ff
    #at 24, 11, 7
    .text "FIRE - THE POINTS"
    .byte $ff, 0, 0
words_below:
    #at 19, 1, 1
    .fill 39, 10
    .byte $ff
    #at 21, 1, 1
    .text "BEST LAP"
    .fill 30, 10
    .byte $ff
    #at 22, 1, 1
    .text "LAP RECORD"
    .fill 28, 10
    .byte $ff, 0, 0
words_after:
    #at 1, 11, 7
    .text "THE CUP AFTER   OF 4"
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

wait_long:              ; the points: one still presses fire, and the next race came at once
    ldx #75
-   jsr next_frame
    dex
    bne -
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

table_rows:                 ; the eight, from row 3 on. a = 1: with their times, 0: with their points in the cup
    sta _what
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
+   ldy #39
-   sta (wb),y
    dey
    bpl -
    ldy order,x
    lda craft_colours,y
    ldy #4
    sta (wb),y
    iny
    sta (wb),y
    lda #42
    sta (wa),y
    dey
    sta (wa),y
    inx
    txa
    ldy #2
    sta (wa),y
    lda order - 1,x     ; the name
    asl
    asl
    asl
    tax
    ldy #7
-   lda names,x
    sta (wa),y
    inx
    iny
    cpy #15
    bne -
    ldx who
    ldy order,x
    lda _what
    beq _points
    lda home_h,y
    cmp #$ff
    beq _done           ; it never came
    sta ptr+1
    lda home_l,y
    sta ptr
    ldy #17
    jsr steps_to
    ldx who
    beq _done
    ldy order,x         ; how much later than the first one
    ldx order
    sec
    lda home_l,y
    sbc home_l,x
    sta ptr
    lda home_h,y
    sbc home_h,x
    sta ptr+1
    ldy #28
    lda #44
    sta (wa),y
    iny
    jsr steps_to
    jmp _done
_points:
    lda got,y
    pha
    lda points,y
    ldy #19
    jsr _number
    ldy #26
    ldx #5
-   lda _word,x
    sta (wa),y
    dey
    dex
    bpl -
    pla
    ldy #32
    jsr _number
    dey
    lda #44
    sta (wa),y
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
    beq _r
    jmp _row
_number:                ; a, its last digit at column y. y: the first one
    jsr digits
    sta (wa),y
    txa
    beq _r
    dey
    sta (wa),y
_r  rts
_word   .text "POINTS"
_what   .byte 0
our     .byte 0         ; our place, 0 to 7
fresh   .byte 0         ; our best lap is a record
got     .fill CRAFTS, 0 ; the points for this race

digits:                 ; a -> x, a. y stays
    ldx #0
-   cmp #10
    bcc +
    sbc #10
    inx
    bcs -               ; always
+   rts
names   .text "YOU     CINDER  BRINE   THISTLE SULPHUR GLACIER CORAL   LICHEN  "
heads   .text "YOU WIN!"
        .text "ND PLACE"
        .text "RD PLACE"
        .text "TH PLACE"
ahead_  .text "AHEAD OF"
behind_ .text "BEHIND  "
new_    .text " - NEW! "
