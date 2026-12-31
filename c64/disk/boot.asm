; The first file of the disk: LOAD "*",8,1 and RUN. It puts drive.asm into the drive and loads the first screen. No other drive than a 1541, a 1571 or one that has their processor (an Ultimate) can run that:
; if nobody answers it says so

    .cpu "6502"
    .include "../build/disk/loader.inc"
LINK_PART = LINK_ZP + 1
link    = LINK_ZP
CHROUT  = $ffd2
LINE    = $0400 + 11 * 40
SIZE    = 32            ; bytes in a command

    * = $0801
    .word _next, 2026
    .byte $9e
    .text format("%d", start)
    .byte 0
_next .word 0

start:
    lda #0
    sta $d031
    sta $d020
    sta $d021
    ldx #0
-   lda loading,x
    beq +
    jsr CHROUT
    inx
    bne -
+   ldx $ba             ; the drive that this came from
    cpx #8
    bcs +
    ldx #8
+   lda #15
    tay
    jsr $ffba
    lda #0
    jsr $ffbd
    jsr $ffc0
    bcs _none
_piece:
    ldx #15
    jsr $ffc9
    bcs _none
    ldx #0
-   lda command,x
    jsr CHROUT
    inx
    cpx #6
    bne -
    ldx #0
_from:
-   lda drive,x
    jsr CHROUT
    inx
    cpx #SIZE
    bne -
    jsr $ffcc
    lda _from+1
    clc
    adc #SIZE
    sta _from+1
    bcc +
    inc _from+2
+   lda command+3
    clc
    adc #SIZE
    sta command+3
    bcc +
    inc command+4
+   dec pieces
    bne _piece
    ldx #15
    jsr $ffc9
    ldx #0
-   lda command_go,x
    jsr CHROUT
    inx
    cpx #5
    bne -
    jsr $ffcc
    ldx #250            ; does it wake up? About 5 s
    lda $dd00
    ora #$10
    sta $dd00
_look:
    bit $dd00
    bpl _there
    lda $d012
    cmp #100
    bne _look
-   cmp $d012
    beq -
    dex
    bne _look
    lda $dd00
    and #$ef
    sta $dd00
_none:
    ldx #0
-   lda sorry,x
    beq +
    jsr CHROUT
    inx
    bne -
+   rts
_there:
    sei
    lda #$7f
    sta $dc0d
    lda $dc0d
    lda #$35
    sta $01
    lda #FIRST_SCREEN
    .include "stub.asm"
    .include "wake.asm"
    .include "link.asm"
disk_rti
    rti
    .enc "none"
loading   .byte 147, 5
    .fill 11, 17
    .fill 14, 29
    .text "loading ...", 13, 13, 0
sorry  .text 13, 13, " this disk needs a 1541 or 1571 drive.", 13, 13
    .text " an ultimate has one: switch it on.", 13, 0
command  .text "m-w"
    .word $0400
    .byte SIZE
command_go     .text "m-e"
    .word $0403
pieces .byte (drive_end - drive + SIZE - 1) / SIZE
drive:
    .binary "../build/disk/drive.bin"
drive_end:
