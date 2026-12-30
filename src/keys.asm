; RUN/STOP and RESTORE: back to the menu. Lies where there is room

restore_key:            ; the NMI. Only a note: it can come in the middle of a line of the picture
    inc restore
    rti

stop:                   ; carry clear: both keys are pressed
    lda restore
    sec
    beq _r
    lda #$35
    sta $01
    lda #$7f            ; the row of RUN/STOP
    sta $dc00
    lda $dc01
    lda $dc01
    ldx #$bf            ; and back to the second and third button
    stx $dc00
    ldx #$34
    stx $01
    ldx #$80            ; for the title: it was this
    asl
    bcc +
    ldx #0
+   stx restore
_r  rts
