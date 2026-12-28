; The sounds, once in a picture

noises: 
    lda #$35
    sta $01
    lda #$0f
    sta $d418
    lda state           ; voice 1: the engine
    beq _silent
    lda speed+1
    sta wa
    lsr
    lsr
    lsr
    clc
    adc #3
    sta $d401
    lda wa
    asl
    asl
    asl
    asl
    asl
    sta $d400
    lda #$00
    sta $d405
    lda #$50
    sta $d406
    lda #$21
    sta $d404
    lda #$00            ; voice 2: drift, snow, water
    sta $d40c
    lda #$60
    sta $d40d
    lda lift+1
    bne _quiet
    lda speed+1
    cmp #30
    bcc _quiet
    ldx #$30
    lda drift
    bne +
    ldx #$08
    lda surface
    beq _quiet
    cmp #1
    beq +
    ldx #$14
+   stx $d408
    lda #$81
    bne _v2             ; always
_silent:
    lda #$20
    sta $d404
_quiet:
    lda #$80
_v2 sta $d40b
    lda #$00            ; voice 3: beeps, boost
    sta $d413
    lda #$a0
    sta $d414
    lda sound_t
    beq _off
    ldx sound
    cpx #3
    beq _boost
    lda _beeps,x
    sta $d40f
    lda _waves,x
    bne _v3             ; always
_boost:
    lda #40             ; rising
    sec
    sbc sound_t
    sta $d40f
    lda #$21
    bne _v3             ; always
_off:
    lda #$10
_v3 sta $d412
    lda #$34
    sta $01
    rts
_beeps .byte 0, 14, 28, 0, 9
_waves .byte 0, $11, $11, 0, $81
