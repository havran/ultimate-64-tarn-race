; The cartridge (Magic Desk, 8 KB banks at $8000, $de00 = the bank, bit 7 = off): bank 0 looks what the machine can do and starts the race in 3D (../tarn-race: Ultimate 64
; with 64 MHz and REU) or in 2D (any C64). ../cart.py puts it together and writes build/cart.inc: where the two programs lie, our letters.
; Nothing starts by itself, and 2D is chosen first on each machine (the wishes of the user).
; It looks like the titles of both (tools/title.py): 13 rows in multicolour, below them text in hires. No interrupts: it waits for the lines

    .cpu "6502"
    .include "../build/cart.inc"
BANK     = $de00
TURBO    = $d031
FAST     = $8f
REU      = $df00
SCREEN   = $0400
SPRITES  = $0800        ; and the boxes in front of them
BITS     = $2000
COLOURS  = $d800
PATIENCE = 8            ; so many seconds for the turbo until it says "not found": it comes some time after a reset (ue2emu: 2 s, the real Ultimate 64-II: 4.4 s)
SHINE    = 7            ; the frame of what is chosen; it blinks
PALE     = 12
LOGO_X   = 88
LOGO_Y   = 54
BOX_ROW  = 9

cnt      = $02
chosen   = $03          ; 0 3D, 1 2D
seconds  = $04          ; for the turbo, 0: over. It goes on looking also then
frames   = $05
turbo_in = $06          ; so often in a row 64 MHz: 3 are enough
reu_in   = $07          ; 1: it is there
held     = $08          ; the joystick before
probe    = $0a
pages    = $0b
ticks    = $0c          ; for the tests: the timer
beat     = $0d
due      = $0e          ; rows of text that are new, a bit for each
tone     = $0f
left     = $10
half     = $11          ; of a row of text: the second one comes next
ptr      = $fb
col      = $fd
wa       = $f7
wb       = $f9

copy .macro             ; from, to, bytes: whole pages
    lda #<\1
    sta ptr
    lda #>\1
    sta ptr+1
    lda #<\2
    sta col
    lda #>\2
    sta col+1
    ldx #>(\3 + 255)
    jsr copy_pages
    .endm

    * = $8000
    .word cold, $febc   ; RESTORE does nothing
    .byte $c3, $c2, $cd, $38, $30
    .byte $54, $41      ; "TA": RUN/STOP with RESTORE in both races looks for it and comes back to "cold" (stop_key in main.asm, leave.asm in ../tarn-race)
cold:
    sei
    cld
    lda #<$fec1         ; RESTORE: an rti in the KERNAL
    sta $0318
    lda #>$fec1
    sta $0319
    lda #$0b
    sta $d011
    ldx #$ff
    txs
    inx
    stx TURBO           ; 1 MHz
    stx $d015
    stx $d01a
    stx $d020
    stx $d418
    jsr $fda3           ; the I/O
    lda #$7f
    sta $dc0d
    lda $dc0d
    lda $df1d           ; the Command Interface of an Ultimate: its own colours again, the 3D race has changed them
    cmp #$c9
    bne _colours
    lda #4              ; control target: the palette as it is set in the menu
    sta $df1d
    lda #$54
    sta $df1d
    lda #1
    sta $df1c
    ldx #0
    ldy #0
-   lda $df1c           ; at most 0.6 s
    and #$30
    cmp #$20
    beq +
    inx
    bne -
    iny
    bne -
+   lda #2
    sta $df1c
_colours:
    #copy ram_from, launcher, ram_end - ram_from        ; the program runs in RAM: no bank in the way
    #copy picture, BITS, 4160
    ldx #0
-   lda #0              ; the rest of the picture
    .for i = 16, i < 31, i += 1
    sta BITS + $100 * i + 64,x
    .endfor
    sta BITS + $1e40,x
    lda #$10
    sta SCREEN + 13 * 40,x
    sta SCREEN + 1000 - 256,x
    lda picture + 4160,x
    sta SCREEN,x
    lda picture + 4160 + 256,x
    sta SCREEN + 256,x
    lda picture + 4680,x
    sta COLOURS,x
    lda picture + 4680 + 256,x
    sta COLOURS + 256,x
    lda picture + 5200,x
    sta SPRITES - 320 + 1024,x
    lda picture + 5200 + 320,x
    sta SPRITES + 1024,x
    inx
    bne -
    ldx #63
-   lda picture + 5200 + 256,x
    sta SPRITES + 1024 - 64,x
    dex
    bpl -
    ldx #7
-   lda picture + 4160 + 512,x
    sta SCREEN + 512,x
    lda picture + 4680 + 512,x
    sta COLOURS + 512,x
    dex
    bpl -
    jmp launcher
copy_pages:
    ldy #0
-   lda (ptr),y
    sta (col),y
    iny
    bne -
    inc ptr+1
    inc col+1
    dex
    bne -
    rts
ram_from:
    .logical $c000
launcher:
    lda #0
    sta turbo_in
    sta reu_in
    sta frames
    sta beat
    sta half
    lda #$1f
    sta held
    lda #PATIENCE
    sta seconds
    lda #1
    sta chosen
    lda #%01111111
    sta due
    ldx #7
-   txa
    asl
    tay
    lda _logo_x,x
    sta $d000,y
    lda _logo_y,x
    sta $d001,y
    txa
    and #3
    ora #(SPRITES + 1024) / 64
    sta SCREEN + $3f8,x
    lda #0              ; the shadow
    sta $d027,x
    dex
    bpl -
    ldx #0
    stx $d010
    stx $d01b
    stx $d01c
    lda #$18
    sta $d018
    jsr choice
    lda #251
    jsr wait_line
    ldx #$ff
    stx $d015
    stx $d017
    stx $d01d
    lda #$3b
    sta $d011
_frame:                 ; we are behind the picture
    lda #$18
    sta $d016
    lda #1
    sta $d021
    lda #7
    sta $d027
    sta $d028
    sta $d029
    sta $d02a
    jsr decide
    lda #74             ; the lower half of the logo
    jsr wait_line
    ldx #7
-   dex
    bne -
    lda #8
    sta $d027
    sta $d028
    sta $d029
    sta $d02a
    lda #110
    jsr wait_line
    lda #0
    sta $d021
    lda #153            ; the texts
    jsr wait_line
    lda #$08
    sta $d016
    lda beat            ; in turn: a row of text, the tests
    lsr
    bcs +
    jsr one_text
    jmp _next
+   lsr
    bcs _next
    jsr tests
_next:
    lda #251
    jsr wait_line
    jmp _frame
_logo_x .byte range(LOGO_X, LOGO_X + 192, 48), range(LOGO_X + 3, LOGO_X + 195, 48)
_logo_y .fill 4, LOGO_Y
    .fill 4, LOGO_Y + 3
    .cerror ((SPRITES + 1024) / 64) & 3

wait_line:              ; a = line
-   cmp $d012
    bne -
    rts

decide:                 ; once in a frame: joystick, time
    inc beat
    lda $dc00
    and #$1f
    cmp held
    beq _time
    sta held
    lsr
    bcc _other
    lsr
    bcc _other
    lsr
    bcc _left
    lsr
    bcc _right
    lsr
    bcs _time
_go lda chosen
    bne start_it
    lda turbo_in
    cmp #3
    bcc _cannot
    lda reu_in
    bne start_it
_cannot:                ; 3D by hand, but the machine is not ready for it. It goes on looking: the settings can change now
    lda #<text_needs
    sta texts_l + 4
    lda #>text_needs
    sta texts_h + 4
    lda #<(text_needs + 40)
    sta texts_l + 5
    lda #>(text_needs + 40)
    sta texts_h + 5
    lda #<(text_needs + 80)
    sta texts_l + 6
    lda #>(text_needs + 80)
    sta texts_h + 6
    lda #%01110000
    ora due
    sta due
    rts
_other:
    lda chosen
    eor #1
    jmp _choose
_left:
    lda #0
    beq _choose
_right:
    lda #1
_choose:
    sta chosen
    lda #0
    sta beat
    jmp choice
_time:
    lda beat
    and #15
    bne +
    jsr choice
+   inc frames
    lda frames
    cmp #50
    bcc _r
    lda #0
    sta frames
    lda seconds
    beq _r
    dec seconds
    bne _r
    lda due             ; "not found"
    ora #%10
    sta due
_r  rts

start_it:               ; the program of "chosen" from its banks to $0801, the cartridge off, go
    lda #$0b
    sta $d011
    lda #0
    sta $d015
    sta $d017
    sta $d01d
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

tests:                  ; what is found stays found
    lda reu_in
    bne +
    jsr reu_test
+   lda turbo_in
    cmp #3
    bcs _r
    lda #FAST           ; 3860 cycles: 61 to 64 ticks at 64 MHz, 80 at 48 (the first Ultimate 64: too slow for 3D)
    sta TURBO
    lda #$ff
    sta $dd04
    sta $dd05
    lda #$19
    sta $dd0e
    ldx #3
-   ldy #0
-   dey
    bne -
    dex
    bne --
    lda #$08
    sta $dd0e
    lda #0
    sta TURBO
    lda $dd04
    eor #$ff
    sta ticks
    ldx $dd05
    inx
    bne _no
    cmp #72
    bcs _no
    inc turbo_in
    lda turbo_in
    cmp #3
    bne _r
    lda #%10
    ora due
    sta due
_r  rts
_no lda #0
    sta turbo_in
    rts

reu_test:               ; a byte there and back, twice
    lda #$55
    jsr _one
    bne _no
    lda #$aa
    jsr _one
    bne _no
    inc reu_in
    lda #%100
    ora due
    sta due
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

choice:                 ; the two boxes. 0 the left one
    lda beat
    and #16
    beq +
    lda #(SHINE ^ 1) << 4
+   eor #SHINE << 4
    sta tone
    ldx #0
_box:
    stx cnt
    ldy _twenties,x     ; where in the box as it is when it is chosen
    lda tone
    cpx chosen
    beq +
    ldy _twenties + 2,x
    lda #PALE << 4
+   pha
    lda _twenties,x
    tax
    lda #20
    sta left
-   lda SPRITES + 1024 - 320,y
    sta SCREEN + 40 * (BOX_ROW + 1),x
    lda SPRITES + 1024 - 320 + 40,y
    sta SCREEN + 40 * (BOX_ROW + 2),x
    lda SPRITES + 1024 - 320 + 80,y
    sta COLOURS + 40 * (BOX_ROW + 1),x
    lda SPRITES + 1024 - 320 + 120,y
    sta COLOURS + 40 * (BOX_ROW + 2),x
    pla
    pha
    sta SCREEN + 40 * BOX_ROW,x
    sta SCREEN + 40 * (BOX_ROW + 3),x
    iny
    inx
    dec left
    bne -
    pla
    sta SCREEN + 40 * (BOX_ROW + 1) - 1,x
    sta SCREEN + 40 * (BOX_ROW + 2) - 1,x
    sta SCREEN + 40 * (BOX_ROW + 1) - 20,x
    sta SCREEN + 40 * (BOX_ROW + 2) - 20,x
    ldx cnt
    inx
    cpx #2
    bne _box
    rts
_twenties .byte 0, 20, 160, 180

one_text:               ; half a row, if one is new: there is no time for more
    ldy half
    bne _print
    lda due
    beq _r
    ldx #$ff
-   inx
    lsr
    bcc -
    lda _bits,x
    eor due
    sta due
    lda texts_l,x
    sta wa
    lda texts_h,x
    sta wa+1
    cpx #1
    bne +
    lda turbo_in
    cmp #3
    bcs _put
    lda seconds         ; not yet: the third one, not at all: the second one
    beq _second
    lda #80
    bne _other          ; always
+   cpx #2
    bne _put
    lda reu_in
    bne _put
_second:
    lda #40
_other:
    clc
    adc wa
    sta wa
    bcc _put
    inc wa+1
_put:
    lda _tones,x
    pha
    lda _rows_l,x
    sta wb
    lda _rows_h,x
    sta wb+1
    lda _cells_l,x
    sta col
    lda _cells_h,x
    sta col+1
    pla
    ldy #39
-   sta (col),y
    dey
    bpl -
    ldy #0
_print:
    lda #20
    sta left
_char:
    sty cnt
    lda (wa),y
    sta ptr
    lda #0
    asl ptr
    asl ptr
    rol
    asl ptr
    rol
    adc #>letters
    sta ptr+1
    ldy #7
-   lda (ptr),y
    sta (wb),y
    dey
    bpl -
    lda wb
    clc
    adc #8
    sta wb
    bcc +
    inc wb+1
+   ldy cnt
    iny
    dec left
    bne _char
    cpy #40
    bne +
    ldy #0
+   sty half            ; 20 or 0
_r  rts
_bits   .byte 1, 2, 4, 8, 16, 32, 64
_rows   = [13, 15, 16, 18, 20, 21, 22]
_tones  .byte $f0, $50, $50, $70, $10, $10, $10
_rows_l .byte <(BITS + 320 * _rows)
_rows_h .byte >(BITS + 320 * _rows)
_cells_l .byte <(SCREEN + 40 * _rows)
_cells_h .byte >(SCREEN + 40 * _rows)
texts_l .byte <[text_under, text_turbo, text_reu, text_fire, text_keys, text_keys + 40, text_keys + 40]
texts_h .byte >[text_under, text_turbo, text_reu, text_fire, text_keys, text_keys + 40, text_keys + 40]
    .enc "race"
text_under .text "   64 MHZ AND REU          ANY C64      "
text_turbo .text "   TURBO 64 MHZ      FOUND              "
           .text "   TURBO 64 MHZ      NOT FOUND          "
           .text "   TURBO 64 MHZ      WAITING...         "
text_reu   .text "   REU               FOUND              "
           .text "   REU               NOT FOUND          "
text_fire  .text "   LEFT RIGHT - CHOICE   FIRE - START   "
text_keys  .text "   JOYSTICK 2                           "
           .text "                                        "
text_needs .text "   3D NEEDS THE ULTIMATE 64 ELITE II    "
           .text "   TURBO CONTROL - U64 TURBO REGISTERS  "
           .text "   RAM EXPANSION UNIT - ENABLED         "
    .cerror * - text_under != 40 * 12 
    .align 256
letters:
    .binary "../build/font.bin"
    .here
ram_end:
picture:
    .binary "../build/launcher.bin"
    .cerror * > $a000, * - $a000
    .fill $a000 - *, $ff
