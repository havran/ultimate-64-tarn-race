; The interrupts of a frame: 251 the values for the next one - SEVEN_LINE the big number goes, sprite 7 is something in the race again - 108 the colours of the ground - the list of the ground:
; rows that are not 8 lines high, stripes of the kerbs - TEXT_LINE. Each can come with $01 = $35 (vector $fffe) and $37 (through the KERNAL, $0314)
    .cerror * & 255

irq_ram sta REG_A       ; the list of the ground: what $d022 gets, bit 7: next come the sprites, bit 6: next come the texts; then the line of the next one
    stx REG_X
    ldx EV
    lda rings.EVENTS + 256,x
    sta $d012
    dec $d019
    inc EV
    nop                 ; $d022 changes in the border
    nop
    nop
    nop
    nop
    nop
    lda rings.EVENTS,x
    sta $d022
    asl
    bcs to_things
    bmi to_text
out_ram ldx REG_X
    lda REG_A
    rti
to_things lda #<things_ram
    sta $fffe
    lda #<things_rom
    sta $0314
    bne out_ram         ; always
to_text lda #<text_ram
    sta $fffe
    lda #<text_rom
    sta $0314
    bne out_ram
irq_rom ldx EV
    lda rings.EVENTS + 256,x
    sta $d012
    lda rings.EVENTS,x
    sta $d022
    dec $d019
    inc EV
    asl
    bcs +
    bpl out_rom
    lda #<text_ram
    sta $fffe
    lda #<text_rom
    sta $0314
    bne out_rom
+   lda #<things_ram
    sta $fffe
    lda #<things_rom
    sta $0314
    bne out_rom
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
things_ram #special at_things_later
ground_ram #special at_ground
late_ram #special at_late
sky_ram #special at_sky
frame_ram #special at_frame
text_rom jsr at_text
    jmp out_rom
things_rom jsr at_things
    jmp out_rom
ground_rom jsr at_ground
    jmp out_rom
late_rom jsr at_late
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
    .cerror (>irq_ram) != (>nothing)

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
    lda #$04            ; matrix $c000, characters $d000
    sta $d018
ground_list:
    lda now_phase
    asl
    asl
    asl
    asl
    sta EV
    tax
    lda rings.EVENTS + 256 + 15,x
    sta $d012
    lda #<irq_ram
    sta $fffe
    lda #<irq_rom
    sta $0314
    dec $d019
    rts

at_late:                ; behind the finish, instead of at_ground: the rows of arrive.asm take the line of the sea too. The changes come while two lines are black (a mode that does not exist):
    jsr ground_list     ; so sprites that take the CPU here do no harm, and there is a gap between the rows and the ground
-   lda $d012
    cmp #rings.GROUND_TOP - 1
    bcc -
    lda now_fine
    sta $d016
    lda #$5b
    sta $d011
    lda is_road+1
    sta $d021
    lda is_snow+1
    sta $d023
    lda is_kerb+1
    sta $d022
    lda #$04
    sta $d018
-   lda $d012
    cmp #rings.GROUND_TOP + 1
    bcc -
    ldx #9
-   dex
    bne -
late_end lda #$1b
    sta $d011
nothing_else rts

at_things_later:        ; without the KERNAL the change would be in the middle of the line
    jsr nothing_else
    nop
at_things:              ; a line from 180 to 186 where the kerb does not change (or this is the change): the sprites 0 to 3, which showed things far away, are our hovercraft from here on
    ldx EV
    lda rings.EVENTS + 256,x
    sta $d012
    lda rings.EVENTS,x
    sta $d022
    dec $d019
    inc EV
    asl
    bmi +
    lda #<irq_ram
    ldx #<irq_rom
    bne ++              ; always
+   lda #<text_ram
    ldx #<text_rom
+   sta $fffe
    stx $0314
    ldy now_far
    bmi nothing_else
    jmp own_again

at_text:                ; the last line but one of the ground. The texts begin one line later than the row of characters would: between them is a line without characters, where nothing is fetched.
    lda #$18 | (rings.TEXT_LINE + 3) & 7
    sta $d011           ; there is time for the changes also when eight sprites take the CPU at the end of the last line
-   lda $d012           ; the end of the last line of the ground
    cmp #rings.TEXT_LINE + 1
    bne -
    ldx #9
-   dex
    bne -
    lda #SKY_D018
    stx $d021
    sta $d018
    lda #$08
    sta $d016
    lda #$f0            ; the things end here, only we stay
    sta $d010
    lda #$60
    sta $d008
    sta $d00a
    sta $d00c
    sta $d00e
    #vector frame, FRAME_LINE
    rts

at_sky:                 ; the colour changes at the start of a line, in the border: in the middle of it one sees the step, and the later VICs show a grey dot at each write to a colour that they are showing
    lda now_on          ; first, or sprite 7 shows one more line of the number at its new place
    sta $d015
    lda seven_y
    sta $d00f
is_low ldx #0           ; the lower half of the sky
    lda #SEVEN_LINE + 1
-   cmp $d012
    bcs -
    stx $d021
    lda seven_x
    sta $d00e
    lda now_big
    sta $d017
    sta $d01d
    lda now_msb
    sta $d010
    lda seven_p
    .for m in MATRICES
    sta m + $3ff
    .endfor
    lda seven_c
    sta $d02e
ground_at lda #GROUND_LINE    ; "vector ground"; sky_is (arrive.asm) writes three numbers here
    sta $d012
ground_v lda #<ground_ram
    sta $fffe
ground_v_2 lda #<ground_rom
    sta $0314
    dec $d019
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
    ldy now_set         ; a picture can stand for more than two frames: then its second set again, because at_text moved the things away
    ldx new_pic
    beq _load
    ldy newset
    dex
    beq +
    iny                 ; the second frame
    ldx #256 - 2
+   inx
    inx
    stx new_pic         ; 1 -> 2 -> 0
    sty now_set
_load:
    tya
    tax                 ; the set for this frame
    lda s_fine,x
    sta now_fine
    lda s_msb,x
    sta now_msb
    lda s_big,x
    sta now_big
    lda s_on,x
    sta now_on
    lda s_phase,x
    sta now_phase
    txa
    asl
    asl
    asl
    tay
    lda s_far,x
    bne _far            ; the sprites 0 to 3 are our hovercraft in the whole picture
    jsr own_sprites
    ldx #$ff
    bne _own            ; always
_far:
    .for i = 0, i < 4, i += 1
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
    tya
    tax
_own:
    stx now_far
    .for i = 4, i < 7, i += 1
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
fine_at lda now_fine     ; (sky_is)
    sta $d016
    lda #SKY_D018
    sta $d018
    lda #NUMBER_X       ; the big number: our place, or the countdown
    sta $d00e
number_at lda #NUMBER_Y  ; (sky_is)
    sta $d00f
    lda number_c
    sta $d02e
    lda number_p
    sta $c3ff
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
    #vector sky, SEVEN_LINE
    rts
text_fine .byte 0        ; (sky_is) here and not in arrive.asm: that lies under the BASIC ROM, and with $01 = $37 the interrupt read 34 there. The rows of who came when shook by 2 points
    .cerror * > $8000
ground_now:             ; here, because the program lies under the cartridge
    lda #$37
    sta $01
    lda rows_on
    bne +               ; the rows of arrive.asm are there
    ldx k0              ; the mountains: the beam has passed them, so one screen is enough
    cpx last_k0
    beq +
    stx last_k0
    ldy first_images+1
    dey
    sty $de00
    jsr $8400
+   jsr rings.draw
    lda #$35
    sta $01
    rts
