; Saves the book (book.asm) in the memory of the Ultimate: a step, in table.asm and title.asm one in each picture until "saving" is 0. The Ultimate gets
; three commands: open the file, write these pages of the REU into it, close it. It answers when it is ready, so nobody has to wait here.
; saving: bit 7: a cup is over, its points may belong into the book. 1 to 3: the next command, 4: the last one was sent, 0: nothing to do

step:
    lda saving
    bpl +
    jsr _cup
    lda saving
    beq _r
+   lda UCI_DATA
    cmp #$c9
    bne _done           ; no Command Interface: nothing is saved
    lda UCI_CONTROL
    and #$30
    beq _next
    cmp #$10
    beq _busy
    lda #2              ; the answer is there: we do not read it
    sta UCI_CONTROL
_r  rts
_busy:
    inc patience
    bne _r
    lda #4              ; no answer for five seconds: give up
    sta UCI_CONTROL
_done:
    lda #0
    sta saving
    rts
_next:
    sta patience        ; 0
    ldx saving
    cpx #4
    beq _done
    inc saving
    ldy _firsts - 1,x
-   lda _bytes,y
    bmi _go
    sta UCI_DATA
    iny
    bne -               ; always
_go lda #1
    sta UCI_CONTROL
    rts
_firsts .byte 0, _write - _bytes, _close - _bytes
_bytes  .byte 1, 2, $0a     ; $0a: to write, also when it is there already. $0e, as the documentation says, does not work then
    .enc "ascii"
    .text "/Flash/tarnrace.sav"
    .enc "race"
    .byte $ff
_write  .byte 1, $22, 0, BOOK, 0, 0, 0, 2, 0, 0, $ff            ; from, how many, 32 bits each
_close  .byte 1, 3, $ff

_cup:                   ; the most points that he ever had?
    and #$7f
    sta saving
    lda #0
    sta REU+3
    sta REU+6
    sta REU+8
    lda #BOOK
    sta REU+5
    ldx menu
_who:
    txa                 ; whose points: wa
    clc
    adc #B_WHO
    ldy #FETCH
    jsr _byte
    lda wa
    clc
    adc #B_CUP
    sta wb
    jsr _byte
    lda wa
    cmp points,x
    bcs +
    lda points,x
    sta wa
    lda #1
    sta saving
    lda wb
    ldy #STASH
    jsr _byte
+   dex
    bpl _who
    rts
_byte:                  ; a = where in the book, y = to or from wa. x stays
    sta REU+4
    lda #wa
    sta REU+2
    lda #1
    sta REU+7
    sty REU+1
    rts
