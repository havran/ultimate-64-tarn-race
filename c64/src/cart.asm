; The cartridge (Magic Desk, 8 KB banks at $8000, $de00 = the bank, bit 7 = off): bank 0 looks what the machine can do and starts the race in 3D (../tarn-race: Ultimate 64
; with 64 MHz and REU) or in 2D (any C64). ../cart.py puts it together and writes build/cart.inc: where the two programs lie

    .cpu "6502"
    .include "../build/cart.inc"
BANK     = $de00
TURBO    = $d031
FAST     = $8f
REU      = $df00
SCREEN   = $0400
COLOURS  = $d800
PATIENCE = 6            ; so many seconds for the turbo: it comes some time after a reset (ue2emu: 2 s)
QUICK    = 3            ; so many when 3D is possible
AT_3D    = SCREEN + 40 * 13
AT_2D    = SCREEN + 40 * 15
AT_TURBO = SCREEN + 40 * 9 + 20
AT_REU   = SCREEN + 40 * 10 + 20

ptr      = $fb
col      = $fd
cnt      = $02
chosen   = $03          ; 0 3D, 1 2D
seconds  = $04          ; $ff: the choice was made by hand, nothing starts by itself
frames   = $05
turbo_in = $06          ; 1: 64 MHz
reu_in   = $07          ; 1: it is there
held     = $08          ; the joystick before
said     = $09
probe    = $0a
pages    = $0b
ticks    = $0c          ; for the tests: the timer, high byte

    .enc "cart"
    .cdef " ?", 32
    .cdef "AZ", 1
    .cdef "@@", $a0     ; a block of the logo

at  .macro row, column, colour
    .byte \colour
    .word SCREEN + 40 * \row + \column
    .endm
print .macro what
    lda #<\what
    ldy #>\what
    jsr print_it
    .endm

    * = $8000
    .word cold, $febc   ; RESTORE does nothing
    .byte $c3, $c2, $cd, $38, $30
cold:
    sei
    cld
    ldx #$ff
    txs
    inx
    stx $d016
    jsr $fda3           ; the I/O
    jsr $fd50           ; the memory
    jsr $fd15           ; the vectors
    jsr $ff5b           ; the screen
    lda #<ram_from      ; all the rest runs in RAM: no bank in the way, no slow ROM
    sta ptr
    lda #>ram_from
    sta ptr+1
    lda #>launcher
    sta col+1
    ldx #>(ram_end - ram_from + 255)
    ldy #<launcher
    sty col
-   lda (ptr),y
    sta (col),y
    iny
    bne -
    inc ptr+1
    inc col+1
    dex
    bne -
    jmp launcher
ram_from:
    .logical $c000
    .cerror * & $ff
launcher:
    ldx #0
    stx $d020
    stx $d021
    stx turbo_in
    stx reu_in
    stx frames
    stx said
    lda #$1f
    sta held
    lda #PATIENCE
    sta seconds
    lda #1
    sta chosen
    #print words
    cli

loop:                   ; once in a picture
-   bit $d011
    bpl -
-   bit $d011
    bmi -
    lda reu_in          ; what is found stays found
    bne +
    jsr reu_test
+   lda turbo_in
    bne +
    lda frames
    and #$0f
    bne +
    jsr speed_test
+   jsr show
    lda turbo_in           ; found: 3D, if nobody has chosen
    and reu_in
    beq _keys
    lda said
    bne _keys
    inc said
    lda seconds
    bmi _keys
    lda #QUICK
    sta seconds
    lda #0
    sta frames
    sta chosen
_keys:
    jsr $ffe4
    cmp #$33            ; 3
    beq _up
    cmp #$32            ; 2
    beq _down
    cmp #13
    beq _go
    lda $dc00
    and #$1f
    cmp held
    beq _time
    sta held
    lsr
    bcc _up
    lsr
    bcc _down
    lsr
    lsr
    lsr
    bcc _go
_time:
    inc frames
    lda seconds
    bmi loop
    lda frames
    cmp #50
    bcc loop
    lda #0
    sta frames
    dec seconds
    bne loop
_go lda chosen
    bne start_it
    lda turbo_in
    and reu_in
    bne start_it
    #print words_needs  ; 3D by hand, but the machine is not ready for it. Goes on looking: the settings can change now
    lda #$ff
    sta seconds
    jmp loop
_up lda #0
    beq +
_down:
    lda #1
+   sta chosen
    lda #$ff
    sta seconds
    jmp loop

start_it:               ; the program of "chosen" from its banks to $0801, the cartridge off, go
    #print words_loading
    sei
    ldx chosen
    lda first_bank,x
    sta BANK
    sta cnt
    lda pages_of,x
    sta pages
    ldy #0
    sty ptr
    sty TURBO           ; 1 MHz
    iny
    sty col
    lda #$80
    sta ptr+1
    lda #$08
    sta col+1
    ldy #0
_byte:
    lda (ptr),y
    sta (col),y         ; into the RAM, also below the bank and the BASIC
    iny
    bne _byte
    inc col+1
    inc ptr+1
    lda ptr+1
    cmp #$a0
    bcc +
    lda #$80
    sta ptr+1
    inc cnt
    lda cnt
    sta BANK
+   dec pages
    bne _byte
    lda #$80            ; off until the next reset
    sta BANK
    ldx chosen
    lda start_lo,x
    sta ptr
    lda start_hi,x
    sta ptr+1
    ldx #$ff
    txs
    jmp (ptr)
first_bank .byte FIRST_3D, FIRST_2D
pages_of   .byte PAGES_3D, PAGES_2D
start_lo   .byte <START_3D, <START_2D
start_hi   .byte >START_3D, >START_2D

speed_test:             ; the same as in the 3D race: 41 ms at 1 MHz, 0.6 ms at 64
    sei
    lda #FAST
    sta TURBO
    lda #$ff
    sta $dd04
    sta $dd05
    lda #$19
    sta $dd0e
    ldx #31
-   ldy #0
-   dey
    bne -
    dex
    bne --
    lda #$08
    sta $dd0e
    lda $dd05
    sta ticks
    cmp #$fd
    beq _yes
    lda #0              ; no turbo, or one that is too slow (the first Ultimate 64 has 48 MHz)
    sta TURBO
    cli
    rts
_yes:
    inc turbo_in
    cli
    rts

reu_test:               ; a byte there and back, twice
    lda #$55
    jsr _one
    bne _no
    lda #$aa
    jsr _one
    bne _no
    inc reu_in
_no rts
_one:
    sta probe
    pha
    ldy #$90            ; to the REU
    jsr _go
    pla
    pha
    eor #$ff
    sta probe
    ldy #$91            ; and back
    jsr _go
    pla
    cmp probe
    rts
_go:
    ldx #8
-   lda _set,x
    sta REU + 2,x
    dex
    bpl -
    sty REU + 1
    rts
_set .word probe, 0
    .byte 0
    .word 1
    .byte 0, 0

show:                   ; what was found, the choice, the seconds
    lda turbo_in
    ldy #<AT_TURBO
    jsr _found
    lda reu_in
    ldy #<AT_REU
    jsr _found
    ldx #27
-   lda chosen
    eor #1
    jsr _tone
    sta AT_3D + 6 + COLOURS - SCREEN,x
    lda chosen
    jsr _tone
    sta AT_2D + 6 + COLOURS - SCREEN,x
    dex
    bpl -
    ldx #32
    ldy #$a0
    lda chosen
    beq +
    ldx #$a0
    ldy #32
+   sty AT_3D + 4
    stx AT_2D + 4
    lda seconds
    bmi +
    ora #$30
    sta SCREEN + 40 * 18 + 19
    rts
+   #print words_fire
    rts
_tone:                  ; 1: chosen
    tay
    lda _tones,y
    rts
_tones .byte 11, 7
_found:                 ; a: found or not, y: the place
    sty ptr
    ldy #>AT_TURBO
    sty ptr+1
    ldx #0
    tay
    beq +
    ldx #10
+   ldy #0
-   lda _words,x
    sta (ptr),y
    inx
    iny
    cpy #10
    bne -
    rts
_words .text "NOT FOUND FOUND     "
    .cerror (>AT_TURBO) != (>AT_REU)

print_it:               ; parts: colour, place, text, $ff; behind the last one $ff again
    sta _get+1
    sty _get+2
_part:
    jsr _next
    cmp #$ff
    beq _r
    sta cnt
    jsr _next
    sta ptr
    sta col
    jsr _next
    sta ptr+1
    clc
    adc #>(COLOURS - SCREEN)
    sta col+1
    ldy #0
-   jsr _next
    cmp #$ff
    beq _part
    sta (ptr),y
    lda cnt
    sta (col),y
    iny
    bne -
_next:
_get lda $ffff
    inc _get+1
    bne _r
    inc _get+2
_r  rts

words:
    #at 2, 3, 1
    .text "@@@ @@@ @@@ @  @  @@@ @@@ @@@ @@@"
    .byte $ff
    #at 3, 3, 3
    .text " @  @ @ @ @ @@ @  @ @ @ @ @   @  "
    .byte $ff
    #at 4, 3, 3
    .text " @  @@@ @@  @ @@  @@  @@@ @   @@ "
    .byte $ff
    #at 5, 3, 3
    .text " @  @ @ @ @ @  @  @ @ @ @ @   @  "
    .byte $ff
    #at 6, 3, 6
    .text " @  @ @ @ @ @  @  @ @ @ @ @@@ @@@"
    .byte $ff
    #at 13, 4, 7
    .text " "
    .byte $ff
    #at 15, 4, 7
    .text " "
    .byte $ff
    #at 9, 6, 5
    .text "TURBO 64 MHZ"
    .byte $ff
    #at 10, 6, 5
    .text "REU"
    .byte $ff
    #at 9, 20, 5
    .text "          "
    .byte $ff
    #at 10, 20, 5
    .text "          "
    .byte $ff
    #at 13, 6, 11
    .text "3D RACE - ULTIMATE 64"
    .byte $ff
    #at 15, 6, 11
    .text "2D RACE - ANY C64"
    .byte $ff
    #at 18, 6, 1
    .text "IT STARTS IN   SECONDS "
    .byte $ff
    #at 20, 6, 1
    .text "JOYSTICK 2 CHOOSES"
    .byte $ff
    .byte $ff
words_fire:
    #at 18, 6, 1
    .text "FIRE STARTS            "
    .byte $ff
    .byte $ff
words_loading:
    #at 18, 6, 7
    .text "GET READY!             "
    .byte $ff
    .byte $ff
words_needs:
    #at 20, 6, 2
    .text "3D NEEDS AN ULTIMATE 64 ELITE II"
    .byte $ff
    #at 21, 6, 12
    .text "TURBO CONTROL: U64 TURBO REGISTERS"
    .byte $ff
    #at 22, 6, 12
    .text "RAM EXPANSION UNIT: ENABLED"
    .byte $ff
    .byte $ff
    .here
ram_end:
    .cerror ram_end - ram_from > $0f00, "too long for $c000"
    .cerror * > $a000
    .fill $a000 - *, $ff
