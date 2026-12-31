; What each program of the disk has in the memory: a = the number of a part. The drive sends the loader (loader.asm) to $0200, and that does the rest. No interrupts; $01 shows the I/O
; "disk_rti" is a place with an rti: RESTORE comes to it from now on
disk_load:
    sei
    sta LINK_PART
    lda #<disk_rti
    sta $fffa
    lda #>disk_rti
    sta $fffb
    lda #0
    sta $d031           ; 1 MHz
    jsr drive_wake
    ldy #0
-   jsr from_drive
    sta $0200,y
    iny
    bne -
-   jsr from_drive
    sta $0300,y
    iny
    bne -
    jmp $0200
