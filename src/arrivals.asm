; Who comes over the line

LAP_COUNT = 3

arrivals:               ; a step: a rival at the end of its last lap? One in a step is enough
    ldx #CRAFTS - 1
-   lda round,x
    cmp #LAP_COUNT
    bcc _next
    lda done,x
    bne _next
    cpx split           ; the second player: line.asm
    beq _next
    ldy offset,x
    jsr at_line
    bcs _next
    lda #$3e            ; arrive.asm
    jmp event
_next:
    dex
    bne -
    rts

at_line:                ; y = whose place (behind pos_x). Carry clear: it is just behind the line. x stays
    lda pos_y+2,y
    cmp fin_y
    bcs _r
    cmp fin_y2
    bcc _no
    lda pos_x+2,y
    cmp fin_x2
_r  rts
_no sec
    rts
