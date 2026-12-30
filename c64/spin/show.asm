; What the VIC shows. Interrupts of a frame (from the first version in turn/main.asm):
;   175 black:      the picture ends behind line 175: a forbidden mode (ECM and multicolour) shows black, or its lower edge would move with the scrolling.
;                   The screen of the panel has empty sprites, so the crafts end there too
;   186 panel_line: the panel in hires, the points on the small map; a new picture, when one is ready and the old one was seen for "pace" frames
;   250 next_one:   all for the picture of the next frame

BLACK_AT = 176          ; the first line that is black
BLACK_FROM = BLACK_AT - 1 ; the interrupt before it: with sprites at the lower border one line is not enough
PANEL_AT = 186
TEXT_FROM = 190         ; the row of characters begins in the next line

irq_to .macro           ; line, routine
    lda #\1
    sta $d012
    lda #<\2
    sta $fffe
    lda #>\2
    sta $ffff
    lda #1
    sta $d019
    .endm

start_show:
    sei
    lda #$35
    sta $01
    lda #$0b
    sta $d011
    jsr how_fast
    ldx #0
    lda #10             ; spaces, black
-   sta PANEL + (PANEL_ROW - 1) * 40,x      ; the last line of the row above is seen too
    sta PANEL + 1000 - 256,x
    inx
    bne -
    lda #8 + KERB_COLOUR
-   sta $d800,x
    sta $d900,x
    sta $d800 + 17 * 40 - 256,x
    inx
    bne -
    stx $d020
    stx $d017
    stx $d01b
    stx $d01d
    stx $d025
    dex
    stx $d01c
    stx $d015
    lda #1
    sta $d026
    lda #SNOW_COLOUR
    sta $d022
    lda #SEA_COLOUR
    sta $d023
    ldx #CRAFTS - 1
-   lda #FIRST_BLOCK + B_POINT
    sta PANEL + $3f8,x
    lda #0
    sta dot_x,x
    sta dot_y,x
    dex
    bpl -
    jsr start_panel
    jsr init_factors
    lda #>SCREEN_B
    sta draw_to
    lda #$ff            ; no angle yet
    sta angle
    sta turned_by
    lda #$34
    sta $01
    lda #0
    sta view
    sta view+1
    sta missed
    jsr dots            ; two of them each time
    jsr dots
    jsr dots
    jsr dots
    jsr camera          ; the first picture
    jsr other_screen
    jsr sprites_on
    jsr draw
    lda #$35
    sta $01
    jsr take_over
    #irq_to BLACK_FROM, black
    lda now_d011
    sta $d011
    lda #1
    sta $d01a
    lda #$34
    sta $01
    cli
    rts

how_fast:               ; with the turbo of an Ultimate 64 a picture for each frame, else for each second one
    lda #$8f
    sta $d031
    ldy #2              ; how many times 1280 cycles in 8 lines? One at 1 MHz (it takes 20 of them)
    sty pace
    ldx #0
-   lda $d012
    bne -
-   lda $d012
    beq -
-   ldy #0
_loop:
    dey
    bne _loop
    inx
    beq _fast
    lda $d012
    cmp #9
    bcc -
    cpx #8
    bcc _r
_fast:
    lda #1
    sta pace
_r  rts

black:
    pha
    txa
    pha
    lda $01
    pha
    lda #$35
    sta $01
    lda now_d011        ; black, but the rows of characters stay where they are for now
    ora #$40
    ldx $d012
    cpx #BLACK_AT       ; already? Something stopped the CPU (the menu of an Ultimate, a reading over REST)
    bcs +
    ldx #BLACK_AT
-   cpx $d012
    bne -
+   sta $d011
    ldx #$57            ; from here on they begin at 183 and 191, wherever those of the map did. Not in the line in which a row begins, and not in the one before it:
-   clc                 ; the VIC would leave out a whole row, and the panel would jump
    lda $d012
    sbc now_d011
    and #7
    cmp #6
    bcs -
    stx $d011
    lda #PANEL_18
    sta $d018
    #irq_to PANEL_AT, panel_line
leave:
    pla
    sta $01
    pla
    tax
    pla
    rti

panel_line:             ; the next row begins at line 191
    pha
    txa
    pha
    lda $01
    pha
    lda #$35
    sta $01
    lda #0
    sta $d021
    .for i = 0, i < CRAFTS, i += 1
    lda dot_x + i
    sta $d000 + 2 * i
    lda dot_y + i
    sta $d001 + 2 * i
    .endfor
    lda #$ff
    sta $d010
-   lda $d012           ; both at the beginning of a line, and as late as possible: until then it is black
    cmp #TEXT_FROM
    bcc -
    lda #$17
    sta $d011
    lda #$08
    sta $d016
    #irq_to 250, next_one
    inc frames
    bne +
    inc frames+1
+   inc age
    lda age
    cmp pace
    bcc leave           ; not yet
    lda ready
    bne +
    inc missed
    jmp leave
+   jsr take_over
    jmp leave

take_over:              ; the next picture
    .for i = 0, i < CRAFTS, i += 1
    lda next_x + i
    sta now_x + i
    lda next_y + i
    sta now_y + i
    lda next_c + i
    sta $d027 + i
    .endfor
    lda next_msb
    sta now_msb
    lda next_d011
    sta now_d011
    lda next_d016
    sta now_d016
    lda next_d018
    sta now_d018
    lda #0
    sta ready
    sta age
    inc pictures
    bne +
    inc pictures+1
+   rts

next_one:
    pha
    txa
    pha
    lda $01
    pha
    lda #$35
    sta $01
    lda #ROAD_COLOUR
    sta $d021
    lda now_d018
    sta $d018
    lda now_d016
    sta $d016
    lda now_d011
    sta $d011
    lda now_msb
    sta $d010
    .for i = 0, i < CRAFTS, i += 1
    lda now_x + i
    sta $d000 + 2 * i
    lda now_y + i
    sta $d001 + 2 * i
    .endfor
    #irq_to BLACK_FROM, black
    lda now_d011        ; fine scrolling 7: line 175 begins a row of characters and takes the time of the CPU, so another line earlier
    and #7
    cmp #7
    bne +
    lda #BLACK_FROM - 1
    sta $d012
+   jmp leave
