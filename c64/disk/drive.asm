; The program in the disk drive (1541, 1571 or the drive of an Ultimate): it stays there until the next reset. boot.asm writes it to $0400, the loader behind it, and starts it.
; It sleeps until CLK goes low. Then it sends the loader (loader.asm) and waits for a number: that part of the disk it sends sector by sector, before each of them how many bytes
; come. With bit 7 it takes 254 bytes for each sector of the part and writes them.
; The bits: link.asm. The ROM of the drive does its jobs in an interrupt: $00 and $01 are what they are and how they went

    .cpu "6502"
    .include "../build/disk/parts.inc"  ; tracks_of, sectors_of: where each part begins
BUS     = $1800         ; in: 0 DATA, 2 CLK; out: 1 DATA, 3 CLK. 1 = low
JOB     = $00           ; for the buffer at $0300
OURS    = $01           ; for the one at $0400: that is us
TRACK   = $06
SECTOR  = $07
OUR_TRACK = $08
OUR_SECTOR = $09
BUFFER  = $0300
LOADER  = $0600
byte    = $15           ; the drive uses them only for the files
count   = $1b

    * = $0400
    jmp send            ; the job
sleep:                  ; boot.asm starts it here
    lda #0
    sta BUS
    lda $1c00           ; the light
    and #$f7
    sta $1c00
    cli                 ; the ROM switches the motor off
-   lda BUS
    and #4
    beq -
    sei
    lda $1c00
    ora #8
    sta $1c00
    jsr busy
    jsr ready
    ldy #0
-   lda LOADER,y
    jsr put
    iny
    bne -
-   lda LOADER+256,y
    jsr put
    iny
    bne -
    jsr busy
    jsr listen
    jsr take            ; -> n
    php
    and #$7f
    tax
    lda tracks_of,x
    sta TRACK
    sta OUR_TRACK
    lda sectors_of,x
    sta SECTOR
    sta OUR_SECTOR
    jsr busy
    plp
    bmi _write
-   lda #$e0            ; our own job: as long as the track stays the same
    sta OURS
    cli
-   lda OURS
    bmi -
    sei
    cmp #1
    bne --              ; that sector again: somebody may put the disk back
    lda BUFFER
    bne --              ; on the next track
_end:
    jsr wait_high       ; the C64 has all of it
    jmp sleep
_write:
    lda #$80            ; the ROM reads it (until it is there), then it takes what comes
    jsr do
    cmp #1
    bne _write
    jsr listen
    ldy #2
-   jsr take
    sta BUFFER,y
    iny
    bne -
    jsr busy
    lda #$90
    jsr do              ; if it cannot be written, nothing helps
    lda BUFFER+1
    sta SECTOR
    lda BUFFER
    beq _end
    sta TRACK
    bne _write          ; always

; The job. The ROM has the head on the track and calls us in its interrupt; $f969 is the way back, a = 1: all went well. This is how the ROM reads too ($f4d1), but it looks for a job only 67 times a second
send:
    lda #>BUFFER
    sta $31
    jsr $f50a           ; the sector: comes back at its first byte, or there is none
-   bvc -
    clv
    lda $1c01
    sta ($30),y
    iny
    bne -
    ldy #$ba
-   bvc -
    clv
    lda $1c01
    sta $0100,y
    iny
    bne -
    jsr $f8e0           ; 325 bytes -> 256
    lda $38
    cmp $47
    bne _bad
    jsr $f5e9
    cmp $3a
    bne _bad
    lda #254
    ldx BUFFER
    bne +
    ldx BUFFER+1        ; the last one: where its last byte is
    dex
    txa
+   sta count
    jsr ready
    lda count           ; the C64 takes the first bit 58 cycles after its CLK: we need 43 at most
    jsr put
    ldy #2
-   lda BUFFER,y
    jsr put
    iny
    dec count
    bne -
    jsr busy
    ldx BUFFER
    beq _good
    lda BUFFER+1
    sta OUR_SECTOR
    cpx OUR_TRACK
    stx OUR_TRACK
    beq send
_good:
    lda #1
    .byte $2c
_bad:
    lda #5
    jmp $f969

do:
    sta JOB
    cli
-   lda JOB
    bmi -
    sei
    rts

busy:
    lda #2
    sta BUS
    rts
listen:                 ; CLK is high then
    jsr wait_high
    lda #0
    sta BUS
    rts
ready:                  ; CLK is low then
    jsr listen
-   lda BUS
    and #4
    beq -
    rts
wait_high:
-   lda BUS
    and #4
    bne -
    rts

put:                    ; a: to the C64. CLK is low before and after it. y stays
    eor #$ff            ; 1 = low
    sta byte
    asl a
    and #2
    tax
    .for bit = 0, bit < 8, bit += 1
    stx BUS             ; 13 cycles after the edge at the latest
    .if bit < 7
    .if bit > 0
    lsr byte
    .endif
    lda byte
    and #2
    tax
    .endif
    lda #4
-   bit BUS             ; the C64 has it
    .if bit & 1
    beq -
    .else
    bne -
    .endif
    .endfor
    rts

take:                   ; -> a: from the C64. CLK is high before and after it. y stays
    ldx #4
-   lda BUS
    and #4
    beq -
    lda BUS
    lsr a
    ror byte
-   lda BUS
    and #4
    bne -
    lda BUS
    lsr a
    ror byte
    dex
    bne --
    lda byte
    eor #$ff
    rts                 ; n: bit 7
tracks_of   .byte TRACKS_OF
sectors_of  .byte SECTORS_OF
ends
    .cerror * > LOADER
    .fill LOADER - *, 0
    .binary "../build/disk/loader.bin"
