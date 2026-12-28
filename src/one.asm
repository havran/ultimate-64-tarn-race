; One player: this lies at OVER. The same names are in second.asm
    jmp first           ; at the beginning of a frame
    jmp panorama
    jmp last
    jmp hud
c_lines  .byte LINES - DARK       ; that we draw; below them it is black
c_double .byte DOUBLE
c_camera .byte 10       ; how far it stands behind us, 4 texels
c_eye    .byte EYE_1 * 3       ; its height * 192 * 4 / 256
c_mid    .byte 171       ; 1024 * 4 / height
c_horizon .byte HORIZON_1
c_size   .word 29491       ; a hovercraft: 256 * (height * 192) / distance
c_own    .byte 115       ; ours: line of the ground below the horizon,
c_craft  .byte 79       ; its upper line,
c_left   .byte 128       ; its left edge,
c_below  .byte 24       ; from its upper line to the shadow,
c_flame  .byte 18       ; to the flames,
c_in     .byte 0       ; columns that the shadow is shorter at each side
c_per    .byte PER_PIC
c_shown  .byte LINES     ; lines of the ground on the screen in one piece
sky_x    .fill 2        ; for the next picture
sky_fine .fill 2
message  .byte 0
region   .byte 0

first:
fine = * + 1
    lda #$1f
    sta $d016
    lda #BLUE
    sta $d021
    ldx #0              ; the same as in sky_end
-   dex
    bne -
    #irq_to 75, sky_1
    rts

last:                   ; behind the last line of the picture
    lda #$08
    sta $d016
    #irq_to 251, bottom
    rts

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
    jsr to_text
    lda sky_fine        ; the left edge: three sprites
    and #7
    sta $d00a
    sta $d00c
    sta $d00e
    ldx #1
    stx REU+6
    dex
    lda sky_x
    sta REU+5
-   lda _strips_l,x
    sta REU+2
    lda _strips_h,x
    sta REU+3
    lda _from,x
    sta REU+4
    lda #64
    sta REU+7
    lda #FETCH
    sta REU+1
    inx
    cpx #3
    bne -
    ldx #0
    stx REU+6
    rts
_strips_l .byte <STRIP_AT[0], <STRIP_AT[1], <STRIP_AT[2]
_strips_h .byte >STRIP_AT[0], >STRIP_AT[1], >STRIP_AT[2]
_from   .byte 0, 64, 128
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

choose:                 ; the menu, each step: up or down chooses between one player and two, left or right the track
    lda joy
    and #15
    cmp stick
    sta stick
    beq _r
    tay                 ; pressed just now, not let go
    beq _r
    cpy #4
    bcs _track
    lda menu
    eor #TWO_PLAYERS
    sta menu
_r  rts
_track:
    lda track
    cpy #8
    bcc +
    adc #1              ; right: 2 more, the carry is set
+   sbc #0              ; 1 less, the carry is clear
    and #TRACKS - 1
    .cerror TRACKS & (TRACKS - 1)
    sta track
    jmp to_title

hud:
    lda state           ; the title: cold.asm wrote the rows
    bne _race
    lda best+2
    bmi +
    ldx #best - total
    ldy #32
    jsr time
+   lda menu
    jmp _message
_race:
    ldx lap
    bne +
    inx
+   stx ROW_1 + 5
    ldx #0
    ldy #16
    jsr time
    lda best+2
    bmi +
    ldx #best - total
    ldy #31
    jsr time
+   lda speed+1         ; the bars
    lsr
    lsr
    lsr
    lsr
    sta wa              ; 0 to 15
    ldx #15
-   lda #10
    cpx wa
    bcs +
    lda #52
+   sta ROW_2 + 7,x
    dex
    bpl -
    jsr stage
    stx wa
    ldx #2
-   lda #53
    cpx wa
    bcs +
    lda #48
+   sta ROW_2 + 32,x
    dex
    bpl -
    ldx #0              ; the message
    ldx #2
    lda state
    cmp #3
    beq +
    ldx #1
    cmp #1
    beq +
    ldx #3
    lda lapmsg
    bne +
    ldx #4
    lda boost
    bne +
    inx
    lda item
    beq +
    inx
+   lda wrong
    cmp #WRONG_N
    bcc +
    ldx #7
+   lda message_at,x
_message:
    sta message
    rts
message_at .byte 28 * range(8)
