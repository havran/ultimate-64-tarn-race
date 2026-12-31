; The C64's end of the line to the disk drive; the other end is drive.asm. One bit for each edge of CLK, which is ours; DATA belongs to the one who talks. The drive waits for each edge, so interrupts, sprites and
; bad lines do no harm here; only faster than 1 MHz it must not be. $01 shows the I/O. x and y stay everywhere.
; "link" is a byte in the zero page. $dd00: bits 4 and 5 pull CLK and DATA low, bit 7 is DATA
drive_ready:            ; before each sector: it has to be read. CLK is low before and after it
    jsr drive_quiet
    ora #$10
    sta $dd00
    jsr drive_pause
    jmp drive_pause
drive_quiet:            ; CLK and DATA high, until the drive is ready. This is also the end
    lda #20             ; it needs some time to say that it is not
    sec
-   sbc #1
    bne -
    lda $dd00
    and #$cf
    sta $dd00
-   bit $dd00
    bpl -
    rts
from_drive:             ; -> a: a byte
    jsr drive_pause
    lda #$80
    sta link
-   nop
    nop
    nop
    nop
    nop
    lda $dd00           ; this bit
    cmp #$80
    eor #$10            ; and the next one, please: 22 cycles from here to the lda above, the drive needs 13
    sta $dd00
    ror link
    bcc -
    lda link
drive_pause:
    rts
