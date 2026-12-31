; The cartridge (Magic Desk, 8 KB banks at $8000, $de00 = the bank, bit 7 = off): bank 0 looks what the machine can do and starts one of the four: 2D from above, 2D on the map
; that turns (spin/), 3D (ring/), all three on any C64, or 3D for an Ultimate 64 with 64 MHz and REU (the folder above). ../cart.py puts it together and writes build/cart.inc: where they lie, our letters.
; Nothing starts by itself, and 2D is chosen first on each machine (the wishes of the user).
; It looks like the titles of all (tools/title.py): 15 rows in multicolour, below them text in hires. No interrupts: it waits for the lines

    .cpu "6502"
    .weak
DISK     = 0            ; 1: for the disk (../disk/disk.py): no 3D for any C64, no cartridge; ../disk/stub.asm loads
    .endweak
    .if DISK
    .include "../build/disk/cart.inc"
    .else
    .include "../build/cart.inc"
    .endif
BANK     = $de00
TURBO    = $d031
FAST     = $8f
REU      = $df00
PICTURE  = $8000        ; in bank 1
SCREEN   = $0400
SPRITES  = $0c00
BOXES    = SPRITES - 640        ; for each of the four rows in the boxes 40 bytes of the screen as they are when chosen and 40 when not; then the same for COLOURS
BITS     = $2000
COLOURS  = $d800
PATIENCE = 8            ; so many seconds for the turbo until it says "not found": it comes some time after a reset (ue2emu: 2 s, the real Ultimate 64-II: 4.4 s)
SHINE    = 7            ; the frame of what is chosen; it blinks
PALE     = 12
LOGO_X   = 88
LOGO_Y   = 54
BOX_ROW  = 9
MANY     = 4 - DISK

cnt      = $02
chosen   = $03          ; 0 2D from above, 1 2D on the map that turns, 2 3D (not on the disk), the last one 3D with 64 MHz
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

copy .macro             ; from, to, pages
    lda #>\1
    ldx #>\2
    ldy #\3
    jsr copy_pages
    .endm

    .if DISK
    * = $c000
    .else
    * = $8000
    .word cold, $febc   ; RESTORE does nothing
    .byte $c3, $c2, $cd, $38, $30
    .byte $54, $41      ; "TA": RUN/STOP with RESTORE in both races looks for it and comes back to "cold" (stop_key in main.asm, "leave" in ../../src/people.asm)
    .endif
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
    .if !DISK
    ldx #0              ; the program runs in RAM: no bank in the way
-   .for i = 0, i < ram_end - ram_from, i += 256
    lda ram_from + i,x
    sta launcher + i,x
    .endfor
    inx
    bne -
    jmp launcher
    .endif
ram_from:
    .logical DISK ? * : $c000
launcher:
    lda #0
    sta turbo_in
    sta reu_in
    sta frames
    sta beat
    sta half
    sta chosen
    lda #$1f
    sta held
    lda #PATIENCE
    sta seconds
    .if !DISK
    lda #1
    sta BANK
    .endif
    #copy PICTURE, BITS, 19
    #copy PICTURE + $1300, SCREEN, 4
    #copy PICTURE + $1700, COLOURS, 4
    #copy PICTURE + $1b00, SPRITES - $300, 4
    lda #0
    .if !DISK
    sta BANK
    .endif
    tay
    ldx #>(BITS + $1300)        ; the rest of the picture
    stx ptr+1
    sty ptr
-   sta (ptr),y
    iny
    bne -
    inc ptr+1
    ldx ptr+1
    cpx #>(BITS + $2000)
    bne -
    jsr reu_test
    lda #$ff
    sta due
-   jsr one_text
    lda due
    ora half
    bne -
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
    ora #SPRITES / 64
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
    ldx #MANY - 1
-   jsr draw_box
    ldx cnt
    dex
    bpl -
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
    lda #169            ; the texts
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
    .cerror (SPRITES / 64) & 3

copy_pages:             ; a, x = the pages from and to, y = how many
    sta ptr+1
    stx col+1
    sty pages
    ldy #0
    sty ptr
    sty col
-   lda (ptr),y
    sta (col),y
    iny
    bne -
    inc ptr+1
    inc col+1
    dec pages
    bne -
    rts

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
    bcc _left
    lsr
    bcc _right
    lsr
    bcc _left
    lsr
    bcc _right
    lsr
    bcs _time
_go lda chosen
    cmp #MANY - 1
    bne +
    lda turbo_in
    cmp #3
    bcc _cannot
    lda reu_in
    beq _cannot
+   jmp start_it
_cannot:                ; 3D with 64 MHz, but the machine is not ready for it. It goes on looking: the settings can change now
    lda #<text_needs
    sta texts_l + 5
    lda #>text_needs
    sta texts_h + 5
    lda #<(text_needs + 40)
    sta texts_l + 6
    lda #>(text_needs + 40)
    sta texts_h + 6
    lda #<(text_needs + 80)
    sta texts_l + 7
    lda #>(text_needs + 80)
    sta texts_h + 7
    lda #%11100000
    ora due
    sta due
    rts
_left:
    ldx chosen
    dex
    bpl _choose
    ldx #MANY - 1
    bne _choose
_right:
    ldx chosen
    inx
    cpx #MANY
    bne _choose
    ldx #0
_choose:
    lda chosen
    pha
    stx chosen
    lda #0
    sta beat
    jsr draw_box
    pla
    tax
    jmp draw_box
_time:
    lda beat
    and #15
    bne +
    ldx chosen
    jsr draw_box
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
    ora #%100
    sta due
_r  rts

start_it:               ; the program of "chosen" from its banks to $0801, the cartridge off, go. 1 and 2 have a loader of their own in their first bank
    lda #$0b
    sta $d011
    lda #0
    sta $d015
    sta $d017
    sta $d01d
    .if DISK
    ldx #$ff
    txs
    inx
    stx $d021
-   lda #32
    sta $0400,x
    sta $0500,x
    sta $0600,x
    sta $06e8,x
    lda #15
    sta $d800,x
    sta $d900,x
    sta $da00,x
    sta $dae8,x
    inx
    bne -
-   lda wait_text,x
    sta $0400 + 11 * 40 + 14,x
    inx
    cpx #wait_end - wait_text
    bne -
    lda #251
    jsr wait_line
    lda #8
    sta $d016
    lda #$15
    sta $d018
    lda #$1b
    sta $d011
    lda #$35
    sta $01
    ldx chosen
    lda parts,x
    .include "../disk/stub.asm"
    .include "../disk/wake.asm"
    .include "../disk/link.asm"
    .enc "screen"
wait_text .text "loading ..."
wait_end
disk_rti
    rti
parts   .byte PART_2D, PART_SPIN, PART_3D
    .else
    ldx chosen
    lda first_bank,x
    sta BANK
    sta cnt
    lda pages_of,x
    bne +
    jmp ($8000)
+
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
first_bank .byte FIRST_2D, FIRST_SPIN, FIRST_RING, FIRST_3D
pages_of   .byte PAGES_2D, 0, 0, PAGES_3D
start_lo   .byte <START_2D, 0, 0, <START_3D
start_hi   .byte >START_2D, 0, 0, >START_3D
    .endif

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
    lda #%100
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
    lda #%1000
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

draw_box:               ; x = which one
    stx cnt
    ldy columns,x
    lda #PALE << 4
    cpx chosen
    beq +
    sta tone
    tya
    clc
    adc #40
    tay
    lda #PALE << 4      ; its name
    bne _name
+   lda beat
    and #16
    beq +
    lda #(SHINE ^ 1) << 4
+   eor #SHINE << 4
    sta tone
    lda #$10
_name:
    pha
    lda columns,x
    tax
    lda #9
    sta left
-   .for i = 0, i < 4, i += 1
    lda BOXES + 80 * i,y
    sta SCREEN + 40 * (BOX_ROW + 1 + i),x
    lda BOXES + 320 + 80 * i,y
    sta COLOURS + 40 * (BOX_ROW + 1 + i),x
    .endfor
    lda tone
    sta SCREEN + 40 * BOX_ROW,x
    sta SCREEN + 40 * (BOX_ROW + 5),x
    pla
    pha
    sta SCREEN + 40 * (BOX_ROW + 6),x
    iny
    inx
    dec left
    bne -
    pla
    lda tone
    .for i = 1, i < 5, i += 1
    sta SCREEN + 40 * (BOX_ROW + i) - 1,x
    sta SCREEN + 40 * (BOX_ROW + i) - 9,x
    .endfor
    rts
    .if DISK
columns .byte 6, 16, 26 ; as in the call of title.launcher in ../disk/disk.py
    .else
columns .byte 1, 11, 21, 31 ; BOX_COLS in title.py
    .endif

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
    cpx #2
    bne +
    lda turbo_in
    cmp #3
    bcs _put
    lda seconds         ; not yet: the third one, not at all: the second one
    beq _second
    lda #80
    bne _other          ; always
+   cpx #3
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
    lda _rows_l,x
    sta wb
    lda _rows_h,x
    sta wb+1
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
_bits   .byte 1, 2, 4, 8, 16, 32, 64, 128
_rows   = [15, 16, 18, 19, 21, 22, 23, 24]
_rows_l .byte <(BITS + 320 * _rows)
_rows_h .byte >(BITS + 320 * _rows)
texts_l .byte <[text_names, text_under, text_turbo, text_reu, text_fire, text_keys, text_keys + 40, text_keys + 40]
texts_h .byte >[text_names, text_under, text_turbo, text_reu, text_fire, text_keys, text_keys + 40, text_keys + 40]
    .enc "race"
    .if DISK
text_names .text "          2D     2D TURN   3D TURBO     "
text_under .text "       ANY C64   ANY C64  64MHZ REU     "
    .else
text_names .text "     2D     2D TURN      3D     3D TURBO"
text_under .text "  ANY C64   ANY C64   ANY C64  64MHZ REU"
    .endif
text_turbo .text "   TURBO 64 MHZ      FOUND              "
           .text "   TURBO 64 MHZ      NOT FOUND          "
           .text "   TURBO 64 MHZ      WAITING...         "
text_reu   .text "   REU               FOUND              "
           .text "   REU               NOT FOUND          "
text_fire  .text "   LEFT RIGHT - CHOICE   FIRE - START   "
text_keys  .text "   JOYSTICK 2                           "
           .text "                                        "
text_needs .text "  3D TURBO NEEDS AN ULTIMATE 64 ELITE II"
           .text "  TURBO CONTROL - U64 TURBO REGISTERS   "
           .text "  RAM EXPANSION UNIT - ENABLED          "
    .cerror * - text_names != 40 * 13
    .align 256
letters:
    .binary "../build/font.bin"
    .here
ram_end:
    .if DISK
    .cerror * > $d000, * - $d000
    .else
    .cerror * > $a000, * - $a000
    .fill $a000 - *, $ff
    .endif
