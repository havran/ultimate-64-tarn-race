; The four hovercraft. One routine draws them all: a picture of 64 x 32 points in any size, turned round, with other colours.

draw:                   ; d_left, d_wide, d_high, d_top, d_step, d_first, d_flip, rows, tint_l, tint_r
    lda d_top
    clc
    adc buf_or
    tax
    bne +
    inx
+   dex                 ; x counts from 1 on: a loop down to 0 would not end
    stx _d1+1
    stx _d2+1
    lda #0
    sta ptr
    sta d_at
    sta d_at+1
_point:
    lda d_left+1        ; is it on the screen?
    cmp #2
    bcs +
    lsr
    lda d_left
    ror
    cmp #COLUMNS
    bcc _seen
+   jmp _next
_seen:
    jsr page
    sta _d1+2
    sta _d2+2
    ldx #$f0            ; the left point of a byte is the low half
    ldy #<tint_l
    lda d_left
    lsr
    bcc +
    ldx #$0f
    ldy #<tint_r
+   stx _m+1
    sty _t+1
    lda d_at+1
    eor d_flip
    lsr
    php
    clc
    adc d_first
    jsr page
    sta _s+2
    sta ptr+1
    ldy #252            ; behind the picture: where this column of points begins and ends
    ldx #3
    plp
    bcc +
    ldy #254
    ldx #7
+   sty wb
    ldy #3              ; which half of the original
-   lda _halves,x
    sta _half,y
    dex
    dey
    bpl -
    ldy wb
    lda (ptr),y
    tax
    lda first_at,x
    tax
    inx
    stx _from+1
    iny
    lda (ptr),y
    tax
    lda first_at,x
    tax
    cpx d_high          ; or cut off below
    bcc _from
    beq _from
    ldx d_high
    inx
    bne _from           ; always
_line:
    ldy rows-1,x
_s  lda $ff00,y
_half
    and #15
    bpl _tint
_tint
    tay
_d1 lda $ff00,x
_m  and #$f0
_t  ora tint_l,y
_d2 sta $ff00,x
    dex
_from
    cpx #0
    bcs _line
_next:
    inc d_left
    bne +
    inc d_left+1
+   #add16 d_at, d_step
    cmp #64
    bcs +
    jmp _point
+   rts
_halves .byte $29, $0f, $10, 0, $a8, $b9, <high, >high      ; and #15, bpl, or tay, lda high,y

page:                   ; a = column -> its page
    cmp #144
    bcc +
    adc #$0f            ; and the carry
+   clc
    adc #$40
    rts

shadow:                 ; an ellipse of every other point
    lda #0
    sta ptr
    lda #5
    sta cnt
_line:
    ldx cnt
    lda _from,x
    clc
    adc one.c_in
    sta bw
    lda cnt
    adc one.c_craft
    adc one.c_below
    adc buf_or
    tay
-   lda bw
    jsr page
    sta ptr+1
    lda cnt
    lsr
    lda (ptr),y
    bcs +
    and #$f0
    ora #INK
    bne ++
+   and #$0f
    ora #INK << 4
+   sta (ptr),y
    inc bw
    ldx cnt
    lda #159
    sec
    sbc _from,x
    sbc one.c_in
    cmp bw
    bcs -
    dec cnt
    bpl _line
    rts
_from .byte 72, 70, 69, 69, 70, 72

