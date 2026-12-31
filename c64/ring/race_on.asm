; The race: what stands at $8000 while it runs

race_on:
    jsr begin_race
    ldx #push_end - push_from - 1
    lda #0
-   sta push_from,x
    dex
    bpl -
    jsr begin_show
main:                   ; a picture has as many steps as frames went by, but at most two while we are late: the others come when there is time. Else each picture that takes three frames
                        ; has more to do in the next one, which takes three frames again ...
    lda grounds
    tax
    sec
    sbc before_
    stx before_
    clc
    adc owed
    beq stepped
    cmp #STEPS_MOST + 1
    bcc +
    lda #STEPS_MOST
+   sta owed
    ldx #2
    ldy rings.hurry
    dey
    beq +
    inx
+   stx steps
_step:
    lda ntsc            ; 60 frames, 50 steps
    beq +
    dec fifth
    bpl +
    lda #5
    sta fifth
    bne _done           ; always
+   jsr step
    inc ran
    dec steps
    beq _enough
_done:
    dec owed
    bne _step
    beq stepped         ; always
_enough:
    dec owed
stepped:
    jsr moves
    jsr camera
seen:
    jsr objects
shown:
    jsr are_we_late     ; then the panel waits for the next picture, but only once
    bne +
    dec no_hud
    beq ++
+   jsr hud
    lda #1
    sta no_hud
+   jsr noises
made:
    jsr are_we_late     ; for the drawing and the steps of the next picture
-   lda grounds         ; wait until the beam has passed the top of the ground two frames after the last time
    sec
    sbc target
    bmi -
    bit $d011
    bmi -
    lda $d012
    cmp #BEGIN
    bcc -
    cmp begin_by         ; the later, the more of the last rows can come too late for the beam: one frame with a row of the picture before
    bcs -
    sta began
    lda grounds
    clc
    adc #2
    sta target
    lda set             ; the interrupt takes these at the next line 251
    sta newset
    lda #1
    sta new_pic
drawing:
    jsr ground_now
drawn:                  ; how late may the next one begin? If it takes as long as this one, it ends at the line IN_TIME, before the beam comes to the last row
    lda grounds
    sec
    sbc target
    cmp #255
    bne _long           ; more than a frame
    lda $d011
    bmi _short
    lda #IN_TIME - RESTS    ; if the next one is late it does less (rested), but not twice
    ldx rings.rested
    bne +
    lda #IN_TIME + RESTS
+   sec
    sbc $d012
    bcs _early
    adc began           ; we were later than that
    bcc _long
    cmp #EARLIEST
    bcs _set
_long:
    lda #EARLIEST
    bne _set            ; always
_early:
    clc
    adc began
    bcs _short
    cmp #EARLIEST       ; never less: an empty window would never let us begin
    bcc _long
    cmp #LATEST
    bcc _set
_short:
    lda #LATEST
_set:
    sta begin_by
    jmp main

are_we_late:            ; -> zero flag: yes. rings.hurry: 1 yes, 0 no, $80 there is time for all rows: we came more than BEGIN lines too early
    ldx #$80
    lda grounds
    sec
    sbc target
    bmi _it
    bit $d011
    bmi _it
    lda $d012
    cmp #FRAME_LINE
    bcs _it
    ldx #0
    cmp #HURRY
    bcc _it
    inx
_it:
    stx rings.hurry
    dex
    rts

begin_show:
    ldx turned          ; the speeds and the places in the field go round
    beq _in_place
-   lda speeds + 1
    pha
    lda slots + 1
    pha
    ldy #1
-   lda speeds + 1,y
    sta speeds,y
    lda slots + 1,y
    sta slots,y
    iny
    cpy #CRAFTS - 1
    bne -
    pla
    sta slots,y
    pla
    sta speeds,y
    dex
    bne --
_in_place:
    lda #>SQ_L          ; the upper halves never change
    sta m1l+1
    lda #>SQ_H
    sta m1h+1
    lda #>SQ2_L
    sta m2l+1
    lda #>SQ2_H
    sta m2h+1
    lda t_sea           ; the colours of the characters
    ora #8
    ldx #0
-   sta $d800,x
    sta $d900,x
    sta $da00,x
    sta $db00,x
    inx
    bne -
    lda t_mountain
    ora #8
    ldx #4 * 40
-   sta $d800 + 3 * 40 - 1,x
    dex
    bne -
    lda #1
    ldx #3 * 40
-   sta $d800 + 22 * 40 - 1,x
    dex
    bne -
    lda track           ; the images of its theme
    lsr
    sec
    adc first_images+1
    sta theme_bank+1
    lda track
    and #1
    lsr
    ror
    lsr
    lsr
    lsr
    ora #>$8000
    sta theme_at+1
    lda t_road
    sta is_road+1
    lda t_snow
    sta is_snow+1
    lda t_kerb
    sta is_kerb+1
    lda t_sea           ; the marks on the ground: pads, ramps, the line; and what the colour RAM has elsewhere
    ora #8
    sta rings.mark_colours+3
    jsr rings.marks_reset
    ldx #0              ; the colours of the kerb into the lists: far away, the two stripes
-   lda rings.EVENTS,x
    and #$f0
    sta wa
    lsr
    lsr
    lsr
    lsr
    and #3
    tay
    lda kerb_of,y
    ora wa
    sta rings.EVENTS,x
    inx
    bne -
    ldx #0
    jsr sky_is
    ldx #0
    txa
-   sta block_of,x      ; no image is there
    inx
    bne -
    ldx #BLOCKS - 1
-   lda #255
    sta in_block,x
    lda #128
    sta age,x
    dex
    bpl -
    lda #FIRST_BLOCK - 1
    sta next_block
    ldx #THINGS - 1
    lda #0
-   sta r_on,x
    dex
    bpl -
    ldx #31             ; the sprites of our hovercraft
-   txa
    and #3
    tay
    lda x_of_own,y
    sta s_x,x
    lda #8
    sta s_c,x
    dex
    bpl -
    lda #0
    ldx #3
-   sta s_on,x
    sta s_big,x
    sta s_msb,x
    sta s_phase,x
    lda #$17
    sta s_fine,x
    lda #$ff            ; no image is there yet; 0 is one of them
    sta own_was,x
    lda #0
    dex
    bpl -
    ldx #EARLIEST
    stx begin_by
    sta now_on
    sta now_big
    sta now_msb
    sta number_p
    sta new_pic
    sta set
    sta pic_no
    lda #255
    sta last_k0
    sta said
    lda yaw_h           ; north
    sta look+1
    lda #0
    sta look
    sta stood
    sta stood+1
    jsr start_panel
    ldx #46
-   lda vic,x
    sta $d000,x
    dex
    bpl -
    lda $dd00           ; the VIC sees $c000 to $ffff
    and #$fc
    sta $dd00
    lda #>nothing
    sta $ffff
    sta $0315
    lda #<frame_ram
    sta $fffe
    lda #<frame_rom
    sta $0314
    lda #<stop_key      ; with the KERNAL too
    sta $0318
    lda #>stop_key
    sta $0319
    lda #0
    sta owed
    sta no_hud
    lda grounds
    sta before_
    sta target
    lda #1
    sta $d01a
    sta $d019
    cli
    rts
kerb_of .byte 10, 2, 1
vic .fill 16
    .byte 0, $0b, FRAME_LINE, 0, 0, 0, $17, 0
    .byte SKY_D018, $0f, 0, 0, 255, 0, 0, 0
    .byte 0, 0, 1, 12, 0, 0, 1
    .fill 47 - (* - vic)

    .include "../src/finish.asm"
    .include "../src/race.asm"
    .include "../src/rivals.asm"
    .include "../src/items.asm"
    .include "../src/rest.asm"
    .include "../src/sound.asm"
    .include "../src/numbers.asm"
    .include "rules.asm"
    .include "view.asm"
    .include "things.asm"
    .include "panel.asm"
    .include "arrive.asm"
    .include "whom.asm"
code_end
    .align 256
SQ  .binary "../build/spin/squares.bin"
    .include "../build/ring/tables.inc"
