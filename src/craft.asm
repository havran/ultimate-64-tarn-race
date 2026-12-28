; What is drawn over the ground: the hovercraft, its shadow, sparks and flames, big letters. y in memory = buf_or + line.

CRAFT_LINE = 79         ; its upper line when it stands
CRAFT_COLUMN = 64

random:                 ; -> a
    lda seed
    asl
    rol seed+1
    bcc +
    eor #$2d
+   sta seed
    eor seed+1
    rts

craft:
    sec                 ; how far it is turned against the camera -> picture 0 to 4
    lda yaw+1
    sbc look+1
    ldx #2
    cmp #$80
    bcs _left
    cmp #4
    bcc +
    inx
    cmp #11
    bcc +
    inx
    bne +               ; always
_left:
    cmp #256 - 4
    bcs +
    dex
    cmp #256 - 11
    bcs +
    dex
+   txa
    asl
    asl
    asl
    asl
    asl
    sta acc             ; its first column
    sec
    lda #CRAFT_LINE
    sbc lift+1
    bcs +
    lda #0
+   ldx boost           ; it shakes a little
    beq +
    sta wa
    jsr random
    and #1
    adc wa
+   clc
    adc buf_or
    sta _d1+1
    sta _d2+1
    lda #0
    sta cnt
_column:
    lda acc
    jsr page
    sta _s1+2
    sta _s2+2
    lda cnt
    clc
    adc #CRAFT_COLUMN
    jsr page
    sta _d1+2
    sta _d2+2
    ldy #31
_s1 lda $ff00 + 2 * LINES,y
    beq _next
    tax
_d1 lda $ff00,y
    and mask,x
_s2 ora $ff00 + 2 * LINES,y
_d2 sta $ff00,y
_next:
    dey
    bpl _s1
    inc acc
    inc cnt
    lda cnt
    cmp #32
    bne _column
    rts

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

