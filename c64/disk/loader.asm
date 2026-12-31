; The loader: the drive has it in its memory and sends it to $0200 each time (stub.asm). It takes a part from the disk and unpacks it. A part is a stream as in ../spin/cart.asm: blocks with a place (2 bytes), a length (2)
; and the packed bytes (../tools/pack.rs). The place $ff.. is the end, then the length is where to start; 0: back to the program that called.
; A sector comes at once to "buffer"; while it is unpacked, the drive reads the next one. No ROM: $01 is $35, or $34 while it unpacks, because the map lies under the I/O too

    .cpu "6502"
    .include "../build/disk/loader.inc" ; LINK_ZP, PLAIN, BARS, BUFFERS

    .virtual LINK_ZP
link    .byte ?
part    .byte ?
left    .byte ?         ; of the sector. It lies upside down in the buffer
buffer  .word ?
to      .word ?
start   .word ?
source  .word ?
length  .word ?
offset  .word ?
bits    .byte ?
done    .byte ?
line_at .word ?         ; the bar
old     .word ?
    .endv

get_bit .macro          ; -> carry. y stays 0
    asl bits
    bne +
    jsr refill
+
    .endm

    * = $0200
    lda #$35
    sta $01
    ldx #1
-   lda $fffa,x         ; a RESTORE waits
    sta old,x
    lda _rti,x
    sta $fffa,x
    dex
    bpl -
    inx
    stx left
    stx done
    stx buffer
    jsr drive_quiet
    ldx part
    lda bars_l,x
    sta line_at
    lda bars_h,x
    sta line_at+1
    lda #>BUFFER_1
    cpx #TURNING
    bcc +
    lda #>BUFFER_2
+   sta buffer+1
    txa
    jsr to_drive
_block:
    ldx #0
-   jsr next
    sta to,x
    inx
    cpx #4
    bne -
    lda to+1
    cmp #$ff
    beq _all
    cmp #4              ; into the screen of the start
    bne +
    lda #$0b
    sta $d011
+   dec $01
    jsr unpack
    inc $01
    ldy done            ; a bar
    lda #160
    ldx part
    cpx #PLAIN
    bcc +
    lda #42
+   sta (line_at),y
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
    bne _block          ; always
_all:
    jsr drive_quiet
    ldx #1
-   lda old,x
    sta $fffa,x
    dex
    bpl -
    lda start+1
    beq +
    lda #$37
    sta $01
    jmp (start)
+   rts
_rti .word _r
_r  rti
    .include "link.asm"
bars_l  .byte <[BARS]
bars_h  .byte >[BARS]

next:                   ; the next byte of the stream -> a. x stays, y = 0
    ldy left
    bne +
    lda $01
    pha
    lda #$35
    sta $01
    jsr drive_ready
    jsr from_drive      ; so many come
    sta left
    tay
-   dey
    jsr from_drive
    sta (buffer),y
    tya
    bne -
    pla
    sta $01
    ldy left
+   dey
    sty left
    lda (buffer),y
    ldy #0
    rts

refill:                 ; the next 8 bits, the first one -> carry
    jsr next
    sec                 ; the marker
    rol a
    sta bits
    rts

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
-   jsr next
    sta (to),y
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
    jsr next            ; offset = high * 256 + low + 1, and high is 1 less than what came
    ldx length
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
    .include "put.asm"
    .cerror * > $0400, "the loader is too long"
