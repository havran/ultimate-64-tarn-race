; Shows the picture. A CIA timer runs one round for each raster line; its interrupt draws the line. An interrupt does not come exactly to the cycle,
; but $d031 = 1 MHz and back to 64 puts the CPU at the same place of a microsecond, and the timer tells which one it is: so many times 63 cycles are
; left to wait. From MELTWATER (mercenary-remake/src/upic/show.asm), there 240 pixels wide.
;
; A byte is 2 pixels, 16 cycles:  lax column,y / sta $d021 / lda high,x / sta $d021. There are only 63 cycles for 8 pixels, so one of 8 bytes comes
; from "ldx #", 2 cycles less; its number is put in before the line starts.
;
; Interrupts of a frame: bottom (251: the next picture, its panorama) - sky (75, 107: colours) - top (113) - 112 times line - text - bottom

PADDING = 760 + SHIFT - 63 - 45         ; cycles from the end of the wait to the first pixel, without the longer fetch
MICROS = PADDING / 63
SPARE = 4               ; so many microseconds a line waits: an interrupt can come later than usual
pad .macro              ; \1 cycles
    .if (\1) & 1
    bit line_a
    .endif
    .fill ((\1) - 3 * ((\1) & 1)) / 2, $ea
    .endm
entry .macro
    pha
    txa
    pha
    tya
    pha
    lda $01
    pha
    lda #$35
    sta $01
    .endm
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

bottom:
    #entry
    lda #$1b
    sta $d011
    lda due             ; not before its time
    beq _due
    dec due
    bne +
_due:
    lda pending
    beq +
    lda shown
    eor #1
    sta shown
    lda #0
    sta pending
    jsr panorama
+   inc frames
    ldx ntsc
    lda frames
    cmp second_of,x
    bne +
    lda #0
    sta frames
    lda pics
    sta rate
    lda #0
    sta pics
+   lda ntsc            ; 50 steps a second: NTSC leaves out every 6th
    beq _step
    inc skip
    lda skip
    cmp #6
    bne _step
    lda #0
    sta skip
    beq +
_step:
    inc ticks
+
fine = * + 1
    lda #$1f
    sta $d016
    lda #BLUE
    sta $d021
    ldx #0              ; the same as in sky_end
-   dex
    bne -
    #irq_to 75, sky_1
    jmp out

sky_1:
    pha
    lda $01
    pha
    lda #$35
    sta $01
    lda #SKY
    sta $d021
    lda #107
    sta $d012
    lda #<sky_2
    sta $fffe
    lda #>sky_2
    jmp sky_end
sky_2:
    pha
    lda $01
    pha
    lda #$35
    sta $01
    lda #AQUA
    sta $d021
    lda #C64_RASTER - 2
    sta $d012
    lda #<top
    sta $fffe
    lda #>top
    jmp sky_end

panorama:               ; 7 rows of the sky from column sky_x on, from the REU; they are not on the screen now
    lda sky_fine
    sta fine
    lda #<TEXT
    sta REU+2
    lda #>TEXT
    sta REU+3
    ldx #0
-   lda sky_x
    sta REU+4
    stx REU+5
    lda #40
    sta REU+7
    lda #FETCH
    sta REU+1
    inx
    cpx #7
    bne -
    lda #<(TEXT + 10 * 40 + 6)    ; and the message. Writing one half of an address also puts back the other one
    sta REU+2
    lda #>(TEXT + 10 * 40 + 6)
    sta REU+3
    lda message
    sta REU+4
    inx
    stx REU+5
    lda #28
    sta REU+7
    lda #FETCH
    sta REU+1
    jmp left_edge

top:                    ; two lines before the picture
    #entry
    lda $d019
    lsr
    bcs +
    lda $dc0d           ; a late one of the timer
    jmp out
+   ldx shown
    lda first_of,x
    sta row
    clc
    adc #LINES
    sta row_end
    lda #C64_RASTER - 1
-   cmp $d012
    bne -
    lda no_bad + 7
    sta $d011
    ldx #0              ; the interrupt of this line is over then: the next one is for the first line of the picture
-   dex
    bne -
    lda #1              ; not earlier: at 64 MHz the VIC would set it again in the same microsecond
    sta $d019
    lda $dc0d
    lda #<line
    sta $fffe
    lda #>line
    sta $ffff
    lda #$81
    sta $dc0d
out:
    pla
    sta $01
    pla
    tay
    pla
    tax
    pla
nothing:
    rti
line:
    sta line_a
    lda $01
    sta line_1
    lda #$35
    sta $01
    stx line_x
    sty line_y
    lda #$80
    ldx #FAST
    sta TURBO
    stx TURBO
    lda $dc04
    sec
    sbc target
    sta steps
    pha
    lda row             ; no bad line. The lines of B are 112 = 14 * 8 behind those of A
    and #7
    tay
    lda no_bad,y
    sta $d011
    pla
    ldy row
    cmp #0
    beq _late
    cmp #12             ; too late: only this line is wrong, not all that follow
    bcs _late
    sec
    jmp draw_line
_late:
    inc slips
    lda #1
    sec
draw_line:              ; a: so many times 63 cycles, at least 1. y: line of the picture in memory
_wait:
    ldx #11
-   dex
    bne -
    nop
    sbc #1              ; the carry is set
    bne _wait
    .cerror * / 256 != _wait / 256
    .for c = 0, c < COLUMNS, c += 8
    lda page_of(c) * 256,y
    sta pixels + (c / 8) * 95 + 1
    .endfor
    #pad PADDING % 63
pixels:
    .for c = 0, c < COLUMNS, c += 1
    .if c % 8 == 0
    ldx #0
    stx $d021
    .else
    lax page_of(c) * 256,y
    sta $d021
    .endif
    lda high,x
    sta $d021
    .if c % 8 == 0
    .cerror * - pixels != (c / 8) * 95 + 11
    .endif
    .endfor
    nop                 ; or the last pixel would be too short to be seen
    nop
    lda #0
    sta $d021
    iny
    sty row
    lda $dc0d           ; interrupt seen
    cpy row_end
    beq _last
_end:
    lda line_1
    sta $01
    lda line_a
    ldx line_x
    ldy line_y
    rti
_last:
    lda #$1b            ; the characters go on in the next line
    sta $d011
    lda #$08
    sta $d016
    lda #1              ; no more lines
    sta $dc0d
    #irq_to 251, bottom
    jmp _end

    .include "../build/way.inc"
    .include "touching.asm"
before_tables
    .align $100
high:   .for i = 0, i < 256, i += 1
        .byte i >> 4
    .endfor
sin_q:  .for i = 0, i < 256, i += 1
        .byte <int(255.4 * sin((i + 0.5) * 3.14159265 / 512) + 0.5)
    .endfor
where   .fill 256
