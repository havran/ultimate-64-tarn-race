; What the VIC shows. Interrupts of a frame:
;   248 bottom: the panel for the next frame; the new picture (places of the sprites, scrolling, screen, colours of the spots)
;    66 gap:    behind the two rows of the panel. Bad lines are put off (FLD), so the ground begins 0 to 7 lines later: that is its fine scrolling.
;               Meanwhile a forbidden mode (ECM and multicolour) shows black
;    72 open:   the ground is seen from line 76 on, and the sprites: before, their pointers show an empty one, so they are cut off at the panel

PANEL_18 = ((PANEL & $3fff) / $400) << 4 | ((LETTERS & $3fff) / $800) << 1
A_18 = ((SCREEN_A & $3fff) / $400) << 4 | ((CHARS & $3fff) / $800) << 1
B_18 = ((SCREEN_B & $3fff) / $400) << 4 | ((CHARS & $3fff) / $800) << 1
NONE = FIRST_BLOCK + B_NONE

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
    lda #$0b
    sta $d011
    lda $dd00
    and #$fc
    ora #2              ; the VIC sees $4000 to $7fff
    sta $dd00
    lda #0
    sta $d020
    sta $d021
    sta $d017
    sta $d01b
    sta $d01d
    sta $7fff
    lda c_water
    sta $d022
    lda c_ice
    sta $d023
    lda #$ff
    sta $d01c
    sta $d015
    lda #0
    sta $d025
    lda #1
    sta $d026
    ldx #7
-   lda craft_colours,x
    sta $d027,x
    lda #NONE
    sta PANEL+$3f8,x
    sta SCREEN_A+$3f8,x
    sta SCREEN_B+$3f8,x
    lda #FIRST_BLOCK
    sta now_p,x
    sta next_p,x
    sta make_p,x
    dex
    bpl -
    ldx #0
    lda c_kerb
-   sta $d800+80,x
    sta $d900,x
    sta $da00,x
    sta $db00-24,x
    inx
    bne -
    ldx #39
-   lda #1              ; the panel
    sta $d800,x
    lda #7
    sta $d800+40,x
    dex
    bpl -
    lda #$1b
    sta now_d011
    lda #$10
    sta now_d016
    lda #A_18
    sta now_d018
    lda #1
    sta front           ; so the first picture goes to A
    sta dirty
    #irq_to 248, bottom
    lda #0
    sta ready
    lda #1
    sta $d019
    sta $d01a
    cli
    rts

bottom:
    pha
    txa
    pha
    tya
    pha
    lda #$1b
    sta $d011
    lda #PANEL_18
    sta $d018
    lda #$08
    sta $d016
    lda #0
    sta $d021
    #irq_to 66, gap
    ldx #7
    lda #NONE
-   sta SCREEN_A+$3f8,x
    sta SCREEN_B+$3f8,x
    dex
    bpl -
    inc frames
    lda ntsc            ; 50 pictures a second: NTSC shows each 5th for two frames
    beq _new
    inc skip
    lda skip
    cmp #6
    bne _new
    lda #0
    sta skip
    beq _old            ; always
_new:
    lda ready
    bne +
    inc missed
    bne _old            ; always
+
    .for i = 0, i < CRAFTS, i += 1
    lda next_x + i
    sta $d000 + 2 * i
    lda next_y + i
    sta $d001 + 2 * i
    lda next_p + i
    sta now_p + i
    lda next_c + i
    sta $d027 + i
    .endfor
    lda next_msb
    sta $d010
    lda next_d011
    sta now_d011
    lda next_d016
    sta now_d016
    lda next_d018
    sta now_d018
    lda next_new
    beq +
    jsr spots
+   lda #0
    sta ready
_old:
    pla
    tay
    pla
    tax
    pla
    rti

hand_over:              ; the picture that was made is the next one
    .for i = 0, i <= next_new - next_x, i += 1
    lda make_x + i
    sta next_x + i
    .endfor
    rts

gap:
    pha
    lda #$59            ; ECM, and no bad line before line 73
    sta $d011
    .if MEASURE
    lda $d012
    cmp #67
    bcc +
    inc gap_late
+
    .endif
    #irq_to 72, open
    lda #67             ; line 66 is still the panel
-   cmp $d012
    bne -
    lda now_d018
    sta $d018
    lda now_d016
    sta $d016
    lda c_road
    sta $d021
    lda #68
-   cmp $d012
    bne -
    lda now_d011
    cmp #$5c            ; this one would begin at once
    bne _now
    lda #69
-   cmp $d012
    bne -
    lda now_d011
_now:
    sta $d011
    pla
    rti

open:                   ; $d011 has to change between line 75 and line 76, behind what is seen of the one and before what is seen of the other: at an exact cycle
    pha
    txa
    pha
    tya
    pha
    #irq_to 248, bottom
    lda now_d011
    and #$17            ; 24 rows: the border begins at line 247. From line 248 on no row of characters can begin, so there would be holes
    tax
    lda #74             ; so late already? Something has stopped the CPU: RESTORE, the menu of an Ultimate, a DMA
    cmp $d012
    bcc _late
    lda #75
-   cmp $d012
    bne -
    pha                 ; until the sprites have what they need: from cycle 11 on nothing stops the CPU (line 75 is never a bad one: camera)
    pla
    bit seen
    lda seen            ; now the timer says where in the line we are: cycle 21 to 31
    sec
    sbc $dc04
    cmp #29             ; it was stopped in between: no jump to somewhere (that was a crash), only one line is wrong
    bcs _late
    sta _wait+1
    .page
_wait:
    bcc _slide          ; always
_slide:
    .fill 28, $c9       ; from the n-th byte on: 31 - n cycles
    .byte $c5, $ea
    .endp
_late:
    stx $d011
open_done:              ; (tools/test_edge.py)
    .for i = 0, i < CRAFTS, i += 1
    lda now_p + i
    sta SCREEN_A + $3f8 + i
    sta SCREEN_B + $3f8 + i
    .endfor
    pla
    tay
    pla
    tax
    pla
    rti

; The timer A of CIA 1 has the length of a line. Its value is found out in cycle 6 of a line (0 = the first one that shows the new line in $d012).
; $d011 is written in cycle 55 (in 54 the last pixel of line 75 was seen already): 6 + (value then - value now) + 15 for the instructions + 31 - n = 55,
; so n = value then - 3 - value now
start_timer:            ; the screen is off, no sprites
    ldx ntsc
    lda _lines,x
    sta $dc04
    lda #0
    sta $dc05
    lda $d012
-   cmp $d012
    beq -
    ldy #8              ; so it begins again near the end of the lines, where nobody looks
-   dey
    bne -
    lda #$11
    sta $dc0e
    ldx #0              ; 256 lines: the earliest is right
    stx seen
_one:
    txa
    and #7
    tay
-   dey                 ; each time from another cycle on
    bpl -
    lda $d012
-   cmp $d012
    beq -
    lda $dc04           ; 6 cycles after the change was seen. It counts down: more is earlier
    cmp seen
    bcc +
    sta seen
+   inx
    bne _one
    lda seen
    sec
    sbc #3
    sta seen
    rts
_lines  .byte 63 - 1, 65 - 1

spots:                  ; those of the other screen get the colour of the kerb again, then those of this one their own
    lda front
    eor #1
    tax
    ldy spots_k,x
    beq _own
    sty _n
    ldy spot_ends,x
-   ldx spots_1,y
    lda spots_lo,y
    sta spot
    lda spots_hi,y
    sta spot+1
    sty _at
    lda c_kerb
    jsr _four
    ldy _at
    iny
    dec _n
    bne -
_own:
    ldx front
    ldy spots_k,x
    beq _r
    sty _n
    ldy spot_ends,x
-   ldx spots_1,y
    lda spots_lo,y
    sta spot
    lda spots_hi,y
    sta spot+1
    sty _at
    lda spots_c,y
    jsr _four
    ldy _at
    iny
    dec _n
    bne -
_r  rts
_four:                  ; x: 0 both rows, 1 the upper one, 40 the lower one
    ldy #0
    cpx #40
    beq +
    sta (spot),y
    iny
    sta (spot),y
    cpx #1
    beq _r
+   ldy #40
    sta (spot),y
    iny
    sta (spot),y
    rts
_n  .byte 0
_at .byte 0
spot_ends .byte 0, SPOTS_MOST
craft_colours .byte 7, 2, 5, 4, 8, 3, 10, 13     ; we are yellow
