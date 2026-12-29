; The cartridge of the map that turns (Magic Desk, up to 512 KB: the Ultimate has 6 bits for the bank): bank 0 this, from 1 on the program ($0800 ...), then for each track a stream of packed blocks for the
; REU or (RAM = 1) for the memory: where it goes (3 bytes), how long it is (2 bytes), the packed bytes (tools/pack.rs). The place $ff.... ends it.
    .include "../build/turn/cart.inc"       ; RAM, BEGIN, PAGES (of the program), TRACKS, their names and the first bank of each stream
REU  = $df00
TURBO = $d031           ; of an Ultimate 64, if its "Turbo Control" is "U64 Turbo Registers": only for loading
LINE = $0400 + 11 * 40
ptr  = $fb
    .if RAM
HERE = $c000            ; a block is unpacked here, 4 KB at most. The last one stays there
LOADER = $0200          ; this runs there
    .else
HERE = $2000
LOADER = $c000
    .endif

from    = $20           ; into the bank at $8000
bank    = $22
to      = $23
source  = $25
length  = $27
offset  = $29
bits    = $2b
place   = $2c           ; in the REU
size    = $2f
done    = $31
chosen  = $32
held    = $33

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
cold:
    sei
    cld
    ldx #$ff
    txs
    stx $8000           ; (the 6510 needs nothing here: a place to stop at for the tests)
    inx
    stx $d01a
    stx $d015
    stx $d020
    stx $d021
    lda #<$fec1
    sta $0318
    lda #>$fec1
    sta $0319
    jsr $fda3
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
    lda copier,x
    sta LOADER,x
    lda copier + $100,x
    sta LOADER + $100,x
    .if !RAM
    lda copier + $200,x
    sta LOADER + $200,x
    .endif
    inx
    bne -
    ldx #0
    stx chosen
    .if TRACKS > 1
-
    .for k = 0, k < TRACKS, k += 1
    lda name_texts + 16 * k,x
    sta LIST + 80 * k + 12,x
    .endfor
    inx
    cpx #16
    bne -
    stx held
show_list:
    ldx chosen
    ldy list_places,x
    lda #">"
    sta LIST + 9,y
listed:
    lda $d012           ; once a frame: a button bounces
    cmp #$f0
    bne listed
-   cmp $d012
    beq -
    lda $dc00
    and #$1f
    cmp held
    sta held
    beq listed
    lsr
    bcc list_up
    lsr
    bcc list_down
    lsr
    lsr
    lsr
    bcs listed
    lda #32             ; fire
    ldx #79
-   sta LIST,x
    sta LIST + 80,x
    sta LIST + 160,x
    sta LIST + 240,x
    dex
    bpl -
    bmi list_go
list_up ldx chosen
    dex
    bpl list_set
    ldx #TRACKS - 1
    bne list_set
list_down:
    ldx chosen
    inx
    cpx #TRACKS
    bne list_set
    ldx #0
list_set:
    ldy chosen
    stx chosen
    lda list_places,y
    tay
    lda #32
    sta LIST + 9,y
    bne show_list
list_places .byte 80 * range(TRACKS)
list_go
    .endif
picked:
    ldx chosen
    lda first_bank,x
    sta chosen          ; the first bank
    jmp run
first_bank
    #first_banks
name_texts
    .enc "screen"
    #names
LIST = $0400 + 8 * 40

copier:
    .logical LOADER
run:
    ldx #0
-   lda wait_text,x
    sta LINE + 10,x
    inx
    cpx #wait_end - wait_text
    bne -
    .if RAM
    jsr image
    .else
    lda #0
    sta REU + 9
    sta REU + 10
    ldx #1              ; 1 MB? What is written at the end of it must not be seen 512 KB before
-   txa
    sta ptr
    ldy _where,x
    jsr _byte
    lda #$90
    sta REU + 1
    dex
    bpl -
    ldx #1
-   lda #$ff
    sta ptr
    ldy _where,x
    jsr _byte
    lda #$91
    sta REU + 1
    cpx ptr
    beq +
    jmp _no_reu
+   dex
    bpl -
    .endif
    lda #0
    sta from
    sta done
    lda #$80
    sta from+1
    ldx chosen
    stx bank
    stx $de00
_block:
    lda #$8f            ; again and again: it is there only some seconds after a reset
    sta TURBO
    ldx #0
-   jsr next
    sta place,x
    inx
    cpx #5
    bne -
    lda place+2
    cmp #$ff
    beq _all
    lda #<HERE
    sta to
    lda #>HERE
    sta to+1
    jsr unpack
    .if RAM
    lda place+1         ; into the screen
    cmp #4
    bne +
    lda #$0b
    sta $d011
+   lda #<HERE
    sta ptr
    lda #>HERE
    sta ptr+1
    ldy #0
-   lda (ptr),y
    sta (place),y
    iny
    bne +
    inc ptr+1
    inc place+1
+   lda size
    bne +
    dec size+1
+   dec size
    lda size
    ora size+1
    bne -
    .else
    ldx #2
-   lda place,x
    sta REU + 4,x
    dex
    bpl -
    lda #<HERE
    sta REU + 2
    lda #>HERE
    sta REU + 3
    lda size
    sta REU + 7
    lda size+1
    sta REU + 8
    lda #$90
    sta REU + 1
    .endif
    lda done            ; a bar
    lsr
    tay
    lda #160
    sta LINE + 80 + 2,y
    inc done
    jmp _block
_all:
    lda #$0b
    sta $d011
    .if !RAM
    jsr image
    .endif
    sei
    lda #$80            ; the cartridge off
    sta $de00
    lda #$35
    sta $01
    ldx #0
    stx TURBO           ; the race itself is for 1 MHz
    jmp BEGIN

    .if !RAM
_byte:                  ; "ptr", and the last byte of the bank y
    lda #ptr
    sta REU + 2
    lda #0
    sta REU + 3
    sta REU + 8
    lda #$ff
    sta REU + 4
    sta REU + 5
    sty REU + 6
    lda #1
    sta REU + 7
    rts
_where .byte $07, $0f
_no_reu:
    ldx #0
-   lda none_text,x
    sta LINE + 5,x
    inx
    cpx #none_end - none_text
    bne -
-   jmp -

    .endif

image:                  ; the program
    ldx #1
    stx $de00
    stx bank
    ldy #0
    sty from
    sty to
    lda #$80
    sta from+1
    lda #$08
    sta to+1
    ldx #PAGES
_copy:
    lda (from),y
    sta (to),y
    iny
    bne _copy
    jsr next_page
    inc to+1
    dex
    bne _copy
    rts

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

unpack:                 ; the format is in tools/pack.rs
    lda #$80
    sta bits
    ldy #0
    sty offset+1
    iny
    sty offset
    dey
_literals:
    jsr _gamma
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
    jsr _gamma          ; the same offset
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
    jsr _gamma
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
    jsr _gamma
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
_gamma:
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
    .enc "screen"
wait_text .text "loading ..."
wait_end
    .if !RAM
none_text .text "this needs a reu of 1 mb or more"
none_end
    .cerror * > LOADER + $300
    .else
    .cerror * > LOADER + $200
    .endif
    .here
    .cerror * > $a000
    .fill $a000 - *, $ff
