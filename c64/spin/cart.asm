; The cartridge of the race on the map that turns: Magic Desk, 8 KB banks at $8000, $de00 = bank, bit 7: off. Bank 0 is this, the others are streams of packed blocks, one for each part:
; 0 the program, 1 the title and the table, 2 the picture of the title, from 3 on the tracks. A block: where it goes (2 bytes), how long it is (2 bytes), the packed bytes (tools/pack.rs). The place $ff.. ends it.
; $8000 the start; $8009 "load" of the program: a = the number of a part. It comes back with the cartridge off and $01 = $35
; In the cartridge with all races (../cart.py) it does not begin at bank 0: "home" is the number of this bank; the program gets it in x and writes it into its "load"
    .weak
RING    = 0             ; 1: for ../ring, whose maps go to the place of the screen that shows how far it is
    .endweak
    .if RING
    .include "../build/ring/cart.inc"   ; START, LOADER_ZP, SCREEN_A, the first bank of each part
    .else
    .include "../build/spin/cart.inc"
    .endif
TURBO   = $d031         ; of an Ultimate 64, if its "Turbo Control" is "U64 Turbo Registers"
LINE    = $0400 + 11 * 40
HERE    = $c000         ; a block is unpacked here, 4 KB at most. The last one stays there
LOADER  = $0200         ; this runs there

    .virtual LOADER_ZP
from    .word ?         ; into the bank at $8000
bank    .byte ?
to      .word ?
source  .word ?
length  .word ?
offset  .word ?
bits    .byte ?
goes    .word ?
size    .word ?
done    .byte ?
part    .byte ?
base    .byte ?
line_at .word ?         ; the bar
    .endv

get_bit .macro          ; -> carry. y stays 0
    asl bits
    bne +
    lda (from),y
    inc from
    bne _in
    jsr next_page
_in sec                 ; the marker
    rol
    sta bits
+
    .endm

* = $8000
    .word cold, $febc
    .byte $c3, $c2, $cd, $38, $30
    jmp bring
home .byte 0
    .cerror home != $800c, "cart.py puts the number of the bank there"
cold:
    sei
    cld
    ldx #$ff
    txs
    inx
    stx $d01a
    stx $d015
    stx $d020
    stx $d021
    stx TURBO
    lda #<$fec1         ; RESTORE: an rti
    sta $0318
    lda #>$fec1
    sta $0319
    jsr $fda3
    lda #<rti_there     ; when the ROMs are off
    sta $fffa
    lda #>rti_there
    sta $fffb
    lda #$17
    sta $d018
    lda #3
    sta $dd00
    lda #$1b
    sta $d011
    lda #8
    sta $d016
    ldx #0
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
    sta LINE + 14,x
    inx
    cpx #wait_end - wait_text
    bne -
    lda #0
bring:
    pha
    ldx #0
-   lda copier,x
    sta LOADER,x
    lda copier + $100,x
    sta LOADER + $100,x
    inx
    bne -
    pla
    sta part
    tax
    lda home
    sta base
    clc
    adc bank_of,x
    sta bank
    lda #0
    sta done
    sta from
    lda #$80
    sta from+1
    lda bars_l,x
    sta line_at
    lda bars_h,x
    sta line_at+1
    jmp LOADER
    .enc "screen"
wait_text .text "loading ..."
wait_end
bank_of .byte FIRST_BANKS
    .if RING
bars    = [LINE + 80 + 4, SCREEN_A + 40 * 24, SCREEN_A + 40 * 24, SCREEN_A + 40 * 14 + 12] .. [SCREEN_A + 40 * 14 + 16] x (len(FIRST_BANKS) - 4)
    .else
bars    = [LINE + 80 + 4, SCREEN_A + 40 * 24, SCREEN_A + 40 * 24] .. [SCREEN_A + 40 * 14 + 12] x (len(FIRST_BANKS) - 3)
    .endif
bars_l  .byte <bars
bars_h  .byte >bars

copier:
    .logical LOADER
    lda bank
    sta $de00
_block:
    lda #$8f            ; again and again: it is there only some seconds after a reset
    sta TURBO
    ldx #0
-   jsr next
    sta goes,x
    inx
    cpx #4
    bne -
    lda goes+1
    cmp #$ff
    beq _all
    lda #<HERE
    sta to
    sta source
    lda #>HERE
    sta to+1
    jsr unpack
    lda goes+1
    cmp #4              ; into the screen of the start
    .if RING
    beq _dark
    cmp #>MAPS          ; into that of the title: no bar any more
    bne +
    lda #<$dbe8
    sta line_at
    lda #>$dbe8
    sta line_at+1
_dark:
    .else
    bne +
    .endif
    lda #$0b
    sta $d011
+   lda #<HERE
    sta source
    lda #>HERE
    sta source+1
    lda #$34            ; the map lies under the I/O too
    sta $01
    ldy #0
    ldx size
    beq +
    inc size+1
+
-   lda (source),y
    sta (goes),y
    iny
    bne +
    inc source+1
    inc goes+1
+   dex
    bne -
    dec size+1
    bne -
    lda #$37
    sta $01
    ldy done            ; a bar
    ldx #160
    lda part
    beq +
    ldx #42
+   txa
    sta (line_at),y
    lda line_at+1       ; its colour
    pha
    and #3
    ora #$d8
    sta line_at+1
    lda #12
    sta (line_at),y
    pla
    sta line_at+1
    inc done
    jmp _block
_all:
    lda #$80            ; the cartridge off
    sta $de00
    lda #$35
    sta $01
    lda #0
    sta TURBO
    lda part
    bne +
    ldx base
    jmp START
+   rts

next:                   ; the next byte of the stream -> a. x stays
    ldy #0
    lda (from),y
    inc from
    bne +
next_page:              ; a stays
    inc from+1
    pha
    lda from+1
    cmp #$a0
    bne _in
    lda #$80
    sta from+1
    inc bank
    lda bank
    sta $de00
_in pla
+   rts

gamma:
    lda #1
    sta length
    sty length+1
-   #get_bit
    bcs +
    #get_bit
    rol length
    rol length+1
    jmp -
+   rts
rti_there:
    rti
    .cerror * > $0318, "the vector of RESTORE"
    .fill $0318 - *, 0
    .word $fec1

unpack:                 ; the format is in tools/pack.rs
    lda #$80
    sta bits
    ldy #0
    sty offset+1
    iny
    sty offset
    dey
_literals:
    jsr gamma
    ldx length
    beq +
    inc length+1
+
-   lda (from),y
    inc from
    bne +
    jsr next_page
+   sta (to),y
    inc to
    bne +
    inc to+1
+   dex
    bne -
    dec length+1
    bne -
    #get_bit
    bcs _new
    jsr gamma           ; the same offset
_copy:
    sec
    lda to
    sbc offset
    sta source
    lda to+1
    sbc offset+1
    sta source+1
    ldx length
    beq +
    inc length+1
+
-   lda (source),y
    sta (to),y
    iny
    beq _page
_on dex
    bne -
    dec length+1
    bne -
    tya
    clc
    adc to
    sta to
    bcc +
    inc to+1
+   ldy #0
    #get_bit
    bcc _literals
_new:
    jsr gamma
    lda length+1
    bne _end
    lda (from),y        ; offset = high * 256 + low + 1, and high is 1 less than what came
    inc from
    bne +
    jsr next_page
+   ldx length
    dex
    clc
    adc #1
    sta offset
    bcc +
    inx
+   stx offset+1
    jsr gamma
    inc length
    bne _copy
    inc length+1
    bne _copy           ; always
_page:
    inc source+1
    inc to+1
    bne _on
_end:
    rts
    .cerror * > LOADER + $200
    .here
    .cerror * > $a000
    .fill $a000 - *, $ff
