; The four hovercraft. One routine draws them all: a picture of 64 x 32 points in any size, turned round, with other colours.

CRAFT_LINE = 79         ; the upper line of ours when it stands
OWN_FAR = $0a00         ; our distance from the camera

draw:                   ; d_left, d_wide, d_high, d_top, d_step, d_first, d_flip, rows, tint_l, tint_r
    lda d_top
    clc
    adc buf_or
    sta _d1+1
    sta _d2+1
    lda #0
    sta d_at
    sta d_at+1
_point:
    lda d_left+1        ; is it on the screen?
    cmp #2
    bcs _next
    lsr
    lda d_left
    ror
    cmp #COLUMNS
    bcs _next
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
    ldx #3              ; which half of the original: and #15, or 4 times lsr
-   lda _low,x
    plp
    php
    bcc +
    lda #$4a
+   sta _half,x
    dex
    bpl -
    plp
    ldx d_high
_line:
    ldy rows,x
_s  lda $ff00,y
_half
    and #15
    nop
    nop
    beq _clear
    tay
_d1 lda $ff00,x
_m  and #$f0
_t  ora tint_l,y
_d2 sta $ff00,x
_clear:
    dex
    bpl _line
_next:
    inc d_left
    bne +
    inc d_left+1
+   #add16 d_at, d_step
    cmp #64
    bcc _point
    rts
_low .byte $29, $0f, $ea, $ea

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
    sta bw
    lda cnt
    clc
    adc #CRAFT_LINE + 24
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
    cmp bw
    bcs -
    dec cnt
    bpl _line
    rts
_from .byte 72, 70, 69, 69, 70, 72

