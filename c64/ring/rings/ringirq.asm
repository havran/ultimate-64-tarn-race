; The interrupts of a picture: line 251 frame -> 98 sky -> 108 ground -> the kerb (out/events.bin, up to 8) with the switch of the sprites among them -> 225 text -> 251.
; Each comes with $01 = $35 (vector $fffe) and with $37 (through the KERNAL, $0314), so it can come while draw runs. It lies in the block of ringcode.asm and needs from the program
;   at_frame    line 251: everything for the next picture: fine, kerb_phase, the sprites of the upper half, $d018 and colours of the sky ...
;   at_sky      line 98: for the sprites, or free (up to 9 lines); the colours of the ground come after it, in line 108
;   at_sprites  a line from 188 to 194, whichever has no change of the kerb: about 250 cycles are free there
;   at_text     line 226, its end: $d021, $d018 and $d016 have been set just before, in the border
; subroutines with rts, that may use a, x and y. irq_start once, with sei and $01 = $35 or $37.
reg_a   = $1b
reg_x   = $1c
reg_y   = $1e
ev      = $1d
FRAME_LINE = 251
SKY_LINE = 98
GROUND_LINE = 108
GROUND_D018 = $04               ; matrix $c000, characters $d000

next_is .macro                  ; \1 the next interrupt, \2 its line
        lda #\2
        sta $d012
        lda #<\1_ram
        sta $fffe
        lda #<\1_rom
        sta $0314
        dec $d019
        .endm

        .align 256
list_ram sta reg_a              ; the kerb changes its colour in the border: here from cycle 55 on
        stx reg_x
        ldx ev
        lda EVENTS + 256,x
        sta $d012
        dec $d019
        inc ev
        nop
        nop
        nop
        nop
        nop
        lda EVENTS,x
        sta $d022
        asl
        bcs to_spr_1
        bmi to_txt_1
out_ram ldx reg_x
        lda reg_a
        rti
to_spr_1 lda #<sprites_ram
        sta $fffe
        lda #<sprites_rom
        sta $0314
        bne out_ram
to_txt_1 lda #<text_ram
        sta $fffe
        lda #<text_rom
        sta $0314
        bne out_ram
list_rom ldx ev
        lda EVENTS + 256,x
        sta $d012
        lda EVENTS,x
        sta $d022
        dec $d019
        inc ev
        asl
        bcs to_spr_2
        bmi to_txt_2
out_rom pla
        tay
        pla
        tax
        pla
        rti
to_spr_2 lda #<sprites_ram
        sta $fffe
        lda #<sprites_rom
        sta $0314
        bne out_rom
to_txt_2 lda #<text_ram
        sta $fffe
        lda #<text_rom
        sta $0314
        bne out_rom
special .macro
        sta reg_a
        stx reg_x
        sty reg_y
        jsr \1
        ldy reg_y
        ldx reg_x
        lda reg_a
        rti
        .endm
frame_ram #special frame
sky_ram #special sky
ground_ram #special ground
sprites_ram #special sprites
text_ram #special text
frame_rom jsr frame
        jmp out_rom
sky_rom jsr sky
        jmp out_rom
ground_rom jsr ground
        jmp out_rom
sprites_rom jsr sprites
        jmp out_rom
text_rom jsr text
        jmp out_rom
        .cerror (>list_ram) != (>(* - 1))

frame   #next_is sky, SKY_LINE
        jmp at_frame
sky     #next_is ground, GROUND_LINE
        jmp at_sky
ground  lda #GROUND_D018        ; in this line everything is sea (character 255), so nothing is seen of the change
        sta $d018
        lda road_colour
        sta $d021
        lda kerb_colour
        sta $d022
        lda ice_colour
        sta $d023
        lda kerb_phase
        asl
        asl
        asl
        asl
        sta ev
        tax
        lda EVENTS + 256 + 15,x
        sta $d012
        lda #<list_ram
        sta $fffe
        lda #<list_rom
        sta $0314
        dec $d019
        ldx fine
        lda $d012               ; the fine shift only in the border: elsewhere a few points of $d021 are seen
-       cmp $d012
        beq -
        stx $d016
        rts
sprites ldx ev                  ; it may be a change of the kerb too
        lda EVENTS + 256,x
        sta $d012
        lda EVENTS,x
        sta $d022
        dec $d019
        inc ev
        asl
        bmi +
        lda #<list_ram
        sta $fffe
        lda #<list_rom
        sta $0314
        jmp at_sprites
+       lda #<text_ram
        sta $fffe
        lda #<text_rom
        sta $0314
        jmp at_sprites
text    #next_is frame, FRAME_LINE
        ldy text_colour
-       lda $d012
        cmp #TEXT_LINE + 1
        bne -
        ldx #9
-       dex
        bne -
        lda text_d018
        sty $d021
        sta $d018
        lda text_d016
        sta $d016
        jmp at_text

irq_start
        #next_is frame, FRAME_LINE
        lda #>frame_ram
        sta $ffff
        lda #>frame_rom
        sta $0315
        lda #1
        sta $d01a
        lda $d011
        and #$7f
        sta $d011
        rts
kerb_phase .byte 0              ; the way that we have gone in steps of 3 texels, 0 to 15
fine    .byte $10               ; $d016 for the ground: $10 + 0 to 7 (38 columns)
road_colour .byte 11
ice_colour .byte 10
kerb_colour .byte 10, 2, 1      ; far away, and the two of the stripes: kerb_colours puts them into the lists
text_colour .byte 0
text_d018 .byte $08
text_d016 .byte $18

kerb_colours                    ; once for each track
        ldx #0
-       lda EVENTS,x
        and #$f0
        sta reg_a
        lsr
        lsr
        lsr
        lsr
        and #3
        tay
        lda kerb_colour,y
        ora reg_a
        sta EVENTS,x
        inx
        bne -
        rts
