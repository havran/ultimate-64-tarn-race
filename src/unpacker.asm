; In front of the packed program (tools/pack.rs has the format). It puts the packed bytes to the end of the memory, unpacks the program to $0801 on
; and starts it. All of it at $0200, below everything

    .cpu "6502"
    * = $0801
    .word _next, 2026
    .byte $9e
    .text format("%d", start)
    .byte 0
_next .word 0
from = $02              ; the packed bytes
to = $04
source = $06
bits = $08
length = $09
offset = $0b
pages = $0d
start:
    sei
    lda #$8f            ; 64 MHz, if they are there already
    sta $d031
    lda #$34            ; only RAM
    sta $01
    ldx #0
-   lda at_200,x
    sta $0200,x
    lda at_200 + 256,x
    sta $0300,x
    inx
    bne -
    jmp begin
at_200
    .logical $0200
begin:
    lda ends            ; the last byte first: the places can overlap
    sta from
    lda ends+1
    sta from+1
    lda #$fa
    sta to
    lda #$ff
    sta to+1
    ldy #0
    ldx count+1
    inx
_move:
    lda from
    bne +
    dec from+1
+   dec from
    lda to
    bne +
    dec to+1
+   dec to
    lda (from),y
    sta (to),y
    lda count
    bne +
    dec count+1
    dex
+   dec count
    lda count
    ora count+1
    bne _move
    lda #<nmi
    sta $fffa
    lda #>nmi
    sta $fffb
    lda first
    sta from
    lda first+1
    sta from+1
    lda #$01
    sta to
    lda #$08
    sta to+1
    lda #$80
    sta bits
    sty offset+1        ; the first one is 1
    iny
    sty offset
    dey
literals:
    jsr gamma
-   lda (from),y
    sta (to),y
    inc from
    bne +
    inc from+1
+   jsr next_to
    bne -
    jsr bit
    bcs new
    jsr gamma           ; the same offset
copy:
    sec
    lda to
    sbc offset
    sta source
    lda to+1
    sbc offset+1
    sta source+1
-   lda (source),y
    sta (to),y
    inc source
    bne +
    inc source+1
+   jsr next_to
    bne -
    jsr bit
    bcc literals
new:
    jsr gamma
    lda length+1
    bne done
    lda (from),y        ; offset = high * 256 + low + 1, and high is 1 less than what came
    inc from
    bne +
    inc from+1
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
    bne copy
    inc length+1
    bne copy            ; always
done:
    lda #$37
    sta $01
    jmp (entry)
gamma:
    lda #1
    sta length
    sty length+1
-   jsr bit
    bcs +
    jsr bit
    rol length
    rol length+1
    jmp -
+   rts
bit:                    ; -> carry. y stays 0
    asl bits
    bne +
    lda (from),y        ; the carry is the marker
    inc from
    bne _in
    inc from+1
_in rol
    sta bits
+   rts
next_to:                ; one byte further -> Z: that was the last one
    inc to
    bne +
    inc to+1
+   lda length
    bne +
    dec length+1
+   dec length
    lda length
    ora length+1
    rts
nmi rti
ends    .word 0         ; pack.rs writes them: behind the packed bytes in the file,
first   .word 0         ; where they begin when they are moved,
count   .word 0         ; how many,
entry   .word 0         ; where the program starts
    .cerror * > $0400
    .here
