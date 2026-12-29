; Two players, one above the other: 4 rows of sky, 56 lines, 4 rows, 56 lines. This comes from the REU to OVER, the same names are in one.asm
    jmp first           ; at the beginning of a frame
    jmp panorama
    jmp last
    jmp hud
c_lines  .byte LINES_2 - DARK
c_double .byte DOUBLE_2
c_camera .byte 14       ; how far it stands behind us, 4 texels
c_eye    .byte EYE_2 * 3       ; its height * 192 * 4 / 256
c_mid    .byte 255       ; 1024 * 4 / height
c_horizon .byte HORIZON_2
c_size   .word 19661       ; a hovercraft: 256 * (height * 192) / distance
c_own    .byte 55       ; ours: line of the ground below the horizon,
c_craft  .byte 31       ; its upper line,
c_left   .byte 137       ; its left edge,
c_below  .byte 17       ; from its upper line to the shadow,
c_flame  .byte 10       ; to the flames, up to 13 lines long
c_in     .byte 4       ; columns that the shadow is shorter at each side
c_per    .byte PER_PIC
c_far    .byte 60        ; boxes and what stands beside the road is drawn up to here, 4 texels
c_shown  .byte LINES_2   ; lines of the ground on the screen in one piece
sky_x    .fill 2        ; for the next picture
sky_fine .byte $1f, $1f
message  .byte 0
region   .byte 0

first:
    lda #0
    sta region
at_1 = * + 1            ; the left edge of the first sky; "last" and "top" have changed it
    lda #0
    sta $d00c
    sta $d00e
    lda #STRIP_AT[1] / 64
    sta TEXT + $3fe
    lda #50
    sta $d00d
    lda #61
    sta $d00f
    ldx #1
    ldy #0
    jsr strip
fine_1 = * + 1
    lda #$1f
    sta $d016
    lda #SKY
    sta $d021
    ldx #0
-   dex
    bne -
    #irq_to 81, top
    rts

last:
    lda region
    bne +
    inc region
fine_2 = * + 1          ; the sky of the second one begins here
    lda #$1f
    sta $d016
    lda #SKY
    sta $d021
    lda #STRIP_AT[0] / 64
    sta TEXT + $3fe
at_2 = * + 1
    lda #0
    sta $d00c
    sta $d00e
    ldx #2
    ldy #1
    jsr strip
    #irq_to 169, top
    rts
+   lda #$08
    sta $d016
    #irq_to 251, bottom
    rts

panorama:               ; rows 3 to 6 for each
    lda sky_fine
    sta fine_1
    and #7
    sta at_1
    lda sky_fine + 1
    sta fine_2
    and #7
    sta at_2
    lda sky_x           ; for the frames until the next picture
    sta seen_x
    lda sky_x + 1
    sta seen_x + 1
    lda #<TEXT
    sta REU+2
    lda #>TEXT
    sta REU+3
    ldx #0
-   txa
    lsr
    lsr
    tay
    lda sky_x,y
    sta REU+4
    txa
    and #3
    clc
    adc #3
    sta REU+5
    lda #40
    sta REU+7
    lda #FETCH
    sta REU+1
    inx
    cpx #8
    bne -
    jsr to_text
    ldx #0
    ldy #0
    jsr strip
    ldx #3
    iny
strip:                  ; x = which piece of the left edge, y = for whom
    lda _to_l,x
    sta REU+2
    lda _to_h,x
    sta REU+3
    lda _from,x
    sta REU+4
    lda seen_x,y
    sta REU+5
    lda #1
    sta REU+6
    lda #64
    sta REU+7
    lda #FETCH
    sta REU+1
    lda #0
    sta REU+6
    rts
seen_x .fill 2
_to_l .byte <STRIP_AT[1], <STRIP_AT[2], <STRIP_AT[2], <STRIP_AT[0]
_to_h .byte >STRIP_AT[1], >STRIP_AT[2], >STRIP_AT[2], >STRIP_AT[0]
_from .byte 64, 128, 128, 64
BLANK = 28 * 5
to_text:                ; the message
    lda #<(TEXT + 10 * 40 + 6)    ; writing one half of an address also puts back the other one
    sta REU+2
    lda #>(TEXT + 10 * 40 + 6)
    sta REU+3
    lda message
    sta REU+4
    lda #8
    sta REU+5
    lda #28
    sta REU+7
    lda #FETCH
    sta REU+1
    rts

hud:                    ; a row for each
    ldy #0
    lda flip
    beq +
    ldy #40
+   sty offs
    lda lap
    bne +
    lda #1
+   sta ROW_1 + 7,y
    jsr stage
    stx acc
    ldx #0
-   lda #48
    cpx acc
    bcc +
    lda #53
+   sta ROW_1 + 36,y
    iny
    inx
    cpx #3
    bne -
offs = * + 1
    lda #0
    clc
    adc #12
    tay
    ldx #0
    jsr time
    lda best+2
    bmi +
    lda offs
    clc
    adc #26
    tay
    ldx #best - total
    jsr time
+   lda #BLANK
    ldx state
    dex
    bne _race
    lda #8 * 28
    bne _set            ; always
_race:
    ldx lapmsg
    beq _none
    ldx lap
    cpx #LAP_COUNT
    bne _none
    lda #2 * 28
    bne _set            ; always
_none:
    ldx flip            ; what the first one has said stays
    bne _r
_set:
    sta message
_r  rts
