; The title, the same as that of the 3D race: a picture (tools/title.py) in multicolour, three rows of text in hires, the logo as sprites. No interrupts: it waits for the lines.
; The place of the map is free here: load_track brings a new one. And what the other text screens need too

T_SCREEN = MAP              ; the VIC sees $8000 to $bfff
T_COLOURS = MAP + $400      ; not in the colour RAM, a second time
T_SPRITES = MAP + $800
T_BOXES = MAP + $900        ; rows 19 and 20 when they are chosen: screen, colours; and when they are not
T_LINE = MAP + $a80         ; the text about the track
T_BITS = MAP + $2000
TEXT_18 = ((SCREEN_A & $3fff) / $400) << 4 | ((LETTERS & $3fff) / $800) << 1
SHINE = 7                   ; the frame of what is chosen; it blinks
PALE = 12
PEOPLE_AT = MAP + $1000     ; people.asm: names and records. It is there while the title and the table are, and does this:
P_BEFORE = PEOPLE_AT        ; before the title: who plays, a question if nobody was asked yet
P_LIST = PEOPLE_AT + 3      ; the list
P_LAP = PEOPLE_AT + 6       ; after a race: is "best" new? -> fresh, RECORD of "track"; the name of the player in "names"
P_CUP = PEOPLE_AT + 9       ; after a cup: are the points new? And P_SAVE
P_SAVE = PEOPLE_AT + 12     ; into the memory of the Ultimate, if anything is new
P_RECORD = PEOPLE_AT + 15   ; x = track -> RECORD; TRACKS: the most points in the cup and whose they are
RECORD = PEOPLE_AT + 18     ; 1/100, seconds, minutes ($ff: none), the name of who has it, 8 letters
LOGO_X = 88
LOGO_Y = 54

print .macro            ; text
    lda #<\1
    ldx #>\1
    jsr print_it
    .endm
at .macro               ; row, column, colour: before a text
    .word SCREEN_A + 40 * \1 + \2
    .byte \3
    .endm

title:
    jsr dark
    .if !TURNING            ; there it was loaded together with this
    ldx #3
-   txa                 ; the picture
    pha
    lda title_to_h,x
    sta u_to+1
    lda title_to_l,x
    sta u_to
    ldy title_from_l,x
    lda title_from_h,x
    tax
    tya
    jsr unpack
    pla
    tax
    dex
    bpl -
    .endif
    lda $dd00
    and #$fc
    ora #1
    sta $dd00
    lda #$08
    sta $d018
    ldx #0
    stx $d01b
    stx $d01c
    stx $d010
-   .for i = 0, i < 4, i += 1
    lda T_COLOURS + $100 * i,x
    sta $d800 + $100 * i,x
    .endfor
    inx
    bne -
    ldx #7
-   txa
    asl
    tay
    lda logo_x_of,x
    sta $d000,y
    lda logo_y_of,x
    sta $d001,y
    txa
    and #3
    clc
    adc #(T_SPRITES & $3fff) / 64
    sta T_SCREEN + $3f8,x
    lda #0              ; the shadow
    sta $d027,x
    dex
    bpl -
    lda #1              ; unpack has used the places of these
    sta fired
    jsr read_joy
    lda joy
    and #15
    sta upped
    ldx track
    lda cup
    beq +
    ldx #0
    stx track
    ldx #TRACKS
+   stx chosen
    lda #0
    sta beat
    sta beat+1
    lda BOOK + 4        ; who plays
    asl
    asl
    asl
    tax
    ldy #0
-   lda BOOK + 8,x
    sta keys_words + 72,y
    inx
    iny
    cpy #8
    bne -
    jsr about_line
    jsr choice
    lda #$3f            ; all the texts
    sta due
-   jsr one_text
    lda due
    bne -
    lda #251
    jsr wait_line
    ldx #$ff
    stx $d015
    stx $d017
    stx $d01d
    lda #$3b
    sta $d011
_frame:                 ; we are behind the picture
    lda #$18
    sta $d016
    lda #1
    sta $d021
    ldx #3
    lda #7
-   sta $d027,x
    dex
    bpl -
    jsr read_joy
    lda press
    bne _start
    lda #$ef            ; the key N
    sta $dc00
    ldx $dc01
    lda #$ff
    sta $dc00
    txa
    bmi +
    jsr P_LIST
    jmp title
+   jsr title_move
    lda #74             ; the lower half of the logo
    jsr wait_line
    ldx #7
-   dex
    bne -
    lda #8
    sta $d027
    sta $d028
    sta $d029
    sta $d02a
    lda #110            ; the roads on the maps
    jsr wait_line
    lda #11
    sta $d021
    jsr one_text
    lda #190
    jsr wait_line
    lda #0
    sta $d021
    lda #225            ; the texts
    jsr wait_line
    lda #$08
    sta $d016
    lda #251
    jsr wait_line
    jmp _frame
_start:
    ldx #0
    lda chosen
    cmp #TRACKS
    bne +
    txa                 ; the cup
    ldy #CRAFTS - 1
-   sta points,y
    dey
    bpl -
    inx
+   sta track
    stx cup
loading:                ; the next thing is a race
    jsr text_screen
    #print ready_words
    rts
title_move:
    lda joy
    and #15
    tay
    eor upped
    sty upped
    beq _same
    ldx chosen
    tya
    beq _same
    cmp #4
    bcs _side
    cpx #TRACKS         ; up, down: one race or the cup
    beq +
    stx track
    ldx #TRACKS
    bne _new            ; always
+   ldx track
    jmp _new
_side:
    cmp #8
    bcs _right
    dex
    bpl _new
    ldx #TRACKS
    bne _new            ; always
_right:
    inx
    cpx #TRACKS + 1
    bcc _new
    ldx #0
_new:
    stx chosen
    cpx #TRACKS
    beq +
    stx track
+   lda #0
    sta beat
    jmp choice
_same:
    inc beat
    bne +
    inc beat+1          ; every 5 seconds another text about the keys
    lda due
    ora #$30
    sta due
+   lda beat
    cmp #1              ; the text about what was just chosen: a frame later, both at once take too long
    beq _about
    and #15
    beq choice
    rts
_about:
    lda due
    ora #$0f
    sta due
    jmp about_line

wait_line:              ; a = line
-   cmp $d012
    bne -
    rts

choice:                 ; the frames and the boxes
    lda beat
    and #16
    beq +
    lda #(SHINE ^ 1) << 4
+   eor #SHINE << 4
    sta wa              ; now
    ldx #TRACKS - 1
_card:
    ldy wa
    lda chosen
    cmp #TRACKS
    beq +
    cpx chosen
    beq +
    ldy #PALE << 4
+   tya
    pha
    txa
    pha
    tay
    lda tens_of,y
    tax
    pla
    tay
    pla
    .for i = 9, i < 17, i += 1
    sta T_SCREEN + 40 * i,x
    sta T_SCREEN + 40 * i + 9,x
    .endfor
    sty wb
    ldy #10
-   sta T_SCREEN + 40 * 8,x
    sta T_SCREEN + 40 * 17,x
    inx
    dey
    bne -
    ldx wb
    dex
    bpl _card
    ldx #0              ; the boxes: 0 the left one
_box:
    ldy #0
    lda chosen
    cmp #TRACKS
    rol                 ; the carry: the cup
    and #1
    stx wb
    eor wb
    beq +
    ldy #160
+   sty wc
    lda wa
    cpy #0
    beq +
    lda #PALE << 4
+   sta wc+1
    lda twenties_of,x
    tax
    clc
    adc wc
    tay
    lda #20
    sta cnt
-   lda T_BOXES,y
    sta T_SCREEN + 40 * 19,x
    lda T_BOXES + 40,y
    sta T_SCREEN + 40 * 20,x
    lda T_BOXES + 80,y
    sta $d800 + 40 * 19,x
    lda T_BOXES + 120,y
    sta $d800 + 40 * 20,x
    lda wc+1
    sta T_SCREEN + 40 * 18,x
    sta T_SCREEN + 40 * 21,x
    iny
    inx
    dec cnt
    bne -
    sta T_SCREEN + 40 * 19 - 1,x
    sta T_SCREEN + 40 * 20 - 1,x
    sta T_SCREEN + 40 * 19 - 20,x
    sta T_SCREEN + 40 * 20 - 20,x
    ldx wb
    inx
    cpx #2
    bne _box
    rts

one_text:               ; half a row of text, if one is new. due: bits 0 and 1 the first row, 2 and 3 the second ...
    ldx #0
    lda due
    beq _r
-   lsr
    bcs +
    inx
    bne -               ; always
+   lda due
    eor _bits,x
    sta due
    lda _bits_l,x
    sta wb
    lda _bits_h,x
    sta wb+1
    lda _words_l,x
    sta wa
    lda _words_h,x
    sta wa+1
    cpx #4
    bcc +
    lda beat+1
    lsr
    bcc +
    lda wa
    adc #40 - 1         ; the carry is set
    sta wa
    bcc +
    inc wa+1
+   lda #20
    sta cnt
    ldy #0
_char:
    sty wc
    lda (wa),y
    sta ptr
    lda #0
    asl ptr
    asl ptr
    rol
    asl ptr
    rol
    adc #>LETTERS
    sta ptr+1
    ldy #7
-   lda (ptr),y
    sta (wb),y
    dey
    bpl -
    lda wb
    clc
    adc #8
    sta wb
    bcc +
    inc wb+1
+   ldy wc
    iny
    dec cnt
    bne _char
_r  rts
_bits   .byte 1, 2, 4, 8, 16, 32
_bits_l .byte <range(T_BITS + 22 * 320, T_BITS + 25 * 320, 160)
_bits_h .byte >range(T_BITS + 22 * 320, T_BITS + 25 * 320, 160)
_words  = [T_LINE, T_LINE + 20, keys_words, keys_words + 20, keys_words + 40, keys_words + 60]
_words_l .byte <_words
_words_h .byte >_words
about_line:             ; the text about the track to T_LINE, with the best lap; whose it is: into the next row
    lda chosen
    asl
    asl
    adc chosen
    tax                 ; 5 * 8 = 40
    lda #0
    sta ptr+1
    txa
    asl
    asl
    asl
    sta ptr
    lda #>about
    adc #0
    sta ptr+1
    ldy #39
-   lda (ptr),y
    sta T_LINE,y
    dey
    bpl -
    ldx chosen
    jsr P_RECORD
    lda chosen
    cmp #TRACKS
    beq _cup
    lda RECORD + 2
    bmi _whose
    sta T_LINE + 32
    lda RECORD + 1
    jsr digits
    sta T_LINE + 35
    stx T_LINE + 34
    lda RECORD
    jsr digits
    sta T_LINE + 38
    stx T_LINE + 37
_whose:
    ldx #7
-   lda RECORD + 3,x
    sta keys_words + 32,x
    dex
    bpl -
    rts
_cup:
    lda RECORD
    beq _whose          ; no cup yet
    jsr digits
    sta T_LINE + 33
    txa
    bne +
    lda #10
+   sta T_LINE + 32
    jmp _whose
    .if !TURNING
title_to_l .byte <T_BITS, <(T_BITS + 2560), <(T_BITS + 5760), <T_SCREEN
title_to_h .byte >T_BITS, >(T_BITS + 2560), >(T_BITS + 5760), >T_SCREEN
title_from_l .byte <title_1, <title_2, <title_3, <title_4
title_from_h .byte >title_1, >title_2, >title_3, >title_4
    .endif
logo_x_of .byte range(LOGO_X, LOGO_X + 192, 48), range(LOGO_X + 3, LOGO_X + 195, 48)
logo_y_of .fill 4, LOGO_Y
    .fill 4, LOGO_Y + 3
tens_of   .byte 0, 10, 20, 30
twenties_of .byte 0, 20
keys_words:
    .text " LEFT RIGHT - TRACK/CUP                 "    ; the last 8 letters: who has the record, who plays
    .text " JOY 2  FIRE - START   N - NAME         "
    .text " FIRE - DRIFT  UP - ITEM  DOWN - BRAKE  "    ; in turn with the one above
    .cerror * - keys_words != 120
ready_words:
    #at 12, 15, 7
    .text "GET READY!"
    .byte $ff, 0, 0
chosen  .byte 0
due     .byte 0
beat    .word 0

dark:                   ; silence, no interrupts, nothing on the screen
    sei
    ldx #0
    stx $d01a
    stx $d015
    stx $d017
    stx $d01d
    stx $d020
    stx $d021
    stx upped
    inx
    stx fired           ; as if it was held: a new press is needed
    lda #$0b
    sta $d011
    jmp silence

text_screen:            ; an empty one with our letters
    jsr dark
    lda #$08
    sta $d016
    lda $dd00
    and #$fc
    ora #2              ; the VIC sees $4000 to $7fff
    sta $dd00
    lda #TEXT_18
    sta $d018
    ldx #0
-   lda #10
    sta SCREEN_A,x
    sta SCREEN_A+$100,x
    sta SCREEN_A+$200,x
    sta SCREEN_A+$2e8,x
    inx
    bne -
    lda #$1b
    sta $d011
    rts

print_it:               ; a, x: the texts, each: where, colour, characters, $ff. The last one begins with 0, 0
    sta ptr
    stx ptr+1
_one:
    ldy #1
    lda (ptr),y
    beq _r
    sta wa+1
    clc
    adc #>$d800 - SCREEN_A
    sta wb+1
    dey
    lda (ptr),y
    sec
    sbc #3              ; as many as the characters are behind the beginning
    sta wa
    sta wb
    bcs +
    dec wa+1
    dec wb+1
+   ldy #2
    lda (ptr),y
    sta wc
-   iny
    lda (ptr),y
    bmi +
    sta (wa),y
    lda wc
    sta (wb),y
    bne -               ; always
+   tya
    sec
    adc ptr
    sta ptr
    bcc _one
    inc ptr+1
    bcs _one            ; always
_r  rts

next_frame:
    lda #251
-   cmp $d012
    beq -
-   cmp $d012
    bne -
    rts
