; The interrupts of a frame: 251 the values for the next one - 94 the big number goes, sprite 7 is something in the race again - 108 the colours of the ground - the list of the ground:
; rows that are not 8 lines high, stripes of the kerbs - TEXT_LINE. Each can come with $01 = $35 (vector $fffe) and $37 (through the KERNAL, $0314)
    .cerror * & 255

irq_ram sta REG_A       ; $d018 must change between the last character of the line and the first one of the next: cycle 55 to 14. Its bit 0: the last event
    stx REG_X
    ldx EV
list_1 lda EVENTS,x
    sta $d011
list_3 lda EVENTS + 64,x
    sta $d022
list_4 lda EVENTS + 96,x
    sta $d012
    dec $d019
list_2 lda EVENTS + 32,x
    sta $d018
    inc EV
    lsr
    bcs +
    ldx REG_X
    lda REG_A
    rti
+   lda #<text_ram
    sta $fffe
    lda #<text_rom
    sta $0314
    ldx REG_X
    lda REG_A
    rti
irq_rom ldx EV
rom_1 lda EVENTS,x
    sta $d011
rom_2 lda EVENTS + 32,x
    sta $d018
    lsr
rom_3 lda EVENTS + 64,x
    sta $d022
rom_4 lda EVENTS + 96,x
    sta $d012
    dec $d019
    bcc +
    lda #<text_ram
    sta $fffe
    lda #<text_rom
    sta $0314
+   inc EV
    jmp out_rom
special .macro
    sta REG_A
    stx REG_X
    sty REG_Y
    jsr \1
    ldy REG_Y
    ldx REG_X
    lda REG_A
    rti
    .endm
text_ram #special at_text
ground_ram #special at_ground
sky_ram #special at_sky
frame_ram #special at_frame
text_rom jsr at_text
    jmp out_rom
ground_rom jsr at_ground
    jmp out_rom
sky_rom jsr at_sky
    jmp out_rom
frame_rom jsr at_frame
out_rom pla
    tay
    pla
    tax
    pla
nothing rti
    .cerror >irq_ram != >nothing

vector .macro           ; who is next, and its line
    lda #\2
    sta $d012
    lda #<\1_ram
    sta $fffe
    lda #<\1_rom
    sta $0314
    dec $d019
    .endm

at_ground:
is_road lda #0          ; begin_show writes the colours of the track here
    sta $d021
is_snow lda #0
    sta $d023
is_kerb lda #0
    sta $d022
    lda #rings.FIRST_D018
    sta $d018
first_line lda EVENTS + 127
    sta $d012
    lda #0
    sta EV
    lda #<irq_ram
    sta $fffe
    lda #<irq_rom
    sta $0314
    dec $d019
    rts

at_text:                ; the last line but one of the ground
    lda #$10 | (TEXT_LINE + 4) & 7
    sta $d011
-   lda $d012
    cmp #TEXT_LINE + 1
    bne -
    ldx #8
-   dex
    bne -
    nop
    nop
    nop
    stx $d021           ; two black lines: nothing is fetched there, so there is time for the rest
    lda #SKY_D018
    sta $d018
    lda #$f0            ; the things end here, only we stay
    sta $d010
    lda #$60
    sta $d008
    sta $d00a
    sta $d00c
    sta $d00e
    lda #$08
    sta $d016
    #vector frame, FRAME_LINE
    rts

at_sky:
    lda seven_x
    sta $d00e
    lda seven_y
    sta $d00f
    lda now_msb
    sta $d010
    lda now_big
    sta $d017
    sta $d01d
    lda now_on
    sta $d015
    lda seven_c
    sta $d02e
    lda seven_p
    .for m in MATRICES
    sta m + $3ff
    .endfor
    #vector ground, GROUND_LINE
is_low lda #0           ; the lower half of the sky
    sta $d021
    rts

at_frame:
    inc grounds
    lda #$1b
    sta $d011
is_high lda #0          ; the colours of the sky
    sta $d021
is_top lda #1
    sta $d022
is_grey lda #12
    sta $d023
    ldx new_pic
    bne +
    jmp same
+   dex
    bne +
    ldx #2
    stx new_pic
    ldx newset
    jmp ++
+   lda #0
    sta new_pic
    ldx newset
    inx
+                       ; x = the set for this frame
    lda s_fine,x
    sta now_fine
    lda sky_of,x
    sta now_sky
    lda s_msb,x
    sta now_msb
    lda s_big,x
    sta now_big
    lda s_on,x
    sta now_on
    ldy s_phase,x
    lda lists_lo,y
    sta list_1 + 1
    sta rom_1 + 1
    ora #32
    sta list_2 + 1
    sta rom_2 + 1
    eor #32 | 64
    sta list_3 + 1
    sta rom_3 + 1
    ora #32
    sta list_4 + 1
    sta rom_4 + 1
    ora #31
    sta first_line + 1
    lda lists_hi,y
    .for i in list_1, list_2, list_3, list_4, rom_1, rom_2, rom_3, rom_4, first_line
    sta i + 2
    .endfor
    txa
    asl
    asl
    asl
    tay
    .for i = 0, i < 7, i += 1
    lda s_x + i,y
    sta $d000 + 2 * i
    lda s_y + i,y
    sta $d001 + 2 * i
    lda s_c + i,y
    sta $d027 + i
    lda s_p + i,y
    .for m in MATRICES
    sta m + $3f8 + i
    .endfor
    .endfor
    lda s_x + 7,y
    sta seven_x
    lda s_y + 7,y
    sta seven_y
    lda s_c + 7,y
    sta seven_c
    lda s_p + 7,y
    sta seven_p
same:
    lda now_fine
    sta $d016
    lda now_sky
    sta $d018
    lda #NUMBER_X       ; the big number: our place, or the countdown
    sta $d00e
    lda #NUMBER_Y
    sta $d00f
    lda number_c
    sta $d02e
    lda number_p
    sta $c3ff
    sta $cfff
    lda now_msb
    and #$7f
    sta $d010
    lda now_big
    ora #$80
    sta $d017
    sta $d01d
    lda now_on
    ora #$80
    sta $d015
    #vector sky, 94
    rts
sky_of .byte SKY_D018, SKY_D018, SKY_D018 | $30, SKY_D018 | $30
ground_now:             ; here, because the program lies under the cartridge
    lda #$37
    sta $01
    jsr rings.draw
    lda #$35
    sta $01
    rts
lists_lo .byte <(EVENTS + 128 * range(16))
lists_hi .byte >(EVENTS + 128 * range(16))
