; The camera, the sprites and the ground

LOOK_X = 80             ; so many points the camera looks ahead, at most
LOOK_Y = 56

camera:                 ; off moves towards the direction in which we drive; the texel in the corner -> cam_x, cam_y
    ldy course+1
    lda sine,y
    sta m1l
    sta m1h
    eor #$ff
    sta m2l
    sta m2h
    ldy #LOOK_X
    jsr mul_y
    ldy course+1
    cpy #$80
    ldx #off_x
    jsr _toward
    ldy course+1
    lda cosine,y
    sta m1l
    sta m1h
    eor #$ff
    sta m2l
    sta m2h
    ldy #LOOK_Y
    jsr mul_y
    lda course+1        ; north is up: less
    clc
    adc #$40
    eor #$80
    cmp #$80
    ldx #off_y
    jsr _toward
    ldx #0
    jsr texel_x
    clc
    lda wa
    adc off_x+1
    sta wa
    lda off_x+1
    bmi +
    lda wa+1
    adc #0
    jmp _x
+   lda wa+1
    adc #$ff
_x  sta wa+1
    sec
    lda wa
    sbc #VIEW_W / 2
    sta cam_x
    lda wa+1
    sbc #0
    sta cam_x+1
    bpl +
    lda #0
    sta cam_x
    sta cam_x+1
+   lda cam_x
    cmp #<1024 - VIEW_W - 8
    lda cam_x+1
    sbc #>1024 - VIEW_W - 8
    bcc +
    lda #<1024 - VIEW_W - 8
    sta cam_x
    lda #>1024 - VIEW_W - 8
    sta cam_x+1
+   ldx #0
    jsr texel_y
    clc
    lda wa
    adc off_y+1
    sta wa
    lda off_y+1
    bmi +
    lda wa+1
    adc #0
    jmp _y
+   lda wa+1
    adc #$ff
_y  sta wa+1
    sec
    lda wa
    sbc #VIEW_H / 2
    sta cam_y
    lda wa+1
    sbc #0
    sta cam_y+1
    bpl +
    lda #0
    sta cam_y
    sta cam_y+1
+   lda cam_y
    cmp #<1024 - VIEW_H - 9
    lda cam_y+1
    sbc #>1024 - VIEW_H - 9
    bcc +
    lda #<1024 - VIEW_H - 9
    sta cam_y
    lda #>1024 - VIEW_H - 9
    sta cam_y+1
+   lda cam_y           ; not so that a row of characters begins in line 75: "open" needs its time
    and #7
    cmp #(VIEW_TOP - 3) & 7
    bne +
    inc cam_y           ; it is odd
+   rts
_toward:                ; the word x goes 1/16 of the way to wb+1 (carry set: to minus that)
    bcc +
    sec
    lda #0
    sbc wb
    sta wb
    lda #0
    sbc wb+1
    sta wb+1
+   sec
    lda wb
    sbc 0,x
    sta wa
    lda wb+1
    sbc 1,x
    ldy #4
-   cmp #$80
    ror
    ror wa
    dey
    bne -
    sta wa+1
    clc
    lda 0,x
    adc wa
    sta 0,x
    lda 1,x
    adc wa+1
    sta 1,x
    rts

texel .macro            ; place x -> wa: its texel, 0 to 1023
    lda \1_l,x
    sta wa+1
    lda \1_h,x
    asl wa+1
    rol
    rol wa
    asl wa+1
    rol
    rol wa
    ldy wa
    sta wa
    tya
    and #3
    sta wa+1
    rts
    .endm
texel_x:
    #texel px
texel_y:
    #texel py

; ---- the sprites: number x is racer x
sprites_on:             ; the camera as a place, 1/64 texel; then only the difference counts
    sec
    lda cam_x
    sbc #31 - 12
    sta wa
    lda cam_x+1
    sbc #0
    sta wb+1
    lda #0
    lsr wb+1
    ror wa
    ror
    lsr wb+1
    ror wa
    ror
    sta wb
    lda wa
    sta wb+1
    sec
    lda cam_y
    sbc #VIEW_TOP - 1 - 10
    sta wa
    lda cam_y+1
    sbc #0
    sta wc+1
    lda #0
    lsr wc+1
    ror wa
    ror
    lsr wc+1
    ror wa
    ror
    sta wc
    lda wa
    sta wc+1
    ldx #CRAFTS - 1
_one:
    sec
    lda py_l,x
    sbc wc
    tay
    lda py_h,x
    sbc wc+1
    cmp #63
    bcs _off
    asl
    asl
    ora quarters,y
    sta make_y,x
    sec
    lda px_l,x
    sbc wb
    tay
    lda px_h,x
    sbc wb+1
    cmp #84
    bcs _off
    asl
    asl
    ora quarters,y
    sta make_x,x
    rol make_msb        ; bit x at the end
    lda spun,x
    ora rush,x
    bne _more
    ldy yaw_h,x
    lda block_of,y
    sta make_p,x
_next:
    lda craft_colours,x
    ldy shield,x
    beq +
    pha
    lda frames
    and #4
    cmp #1
    pla
    bcc +
    lda #1
+   sta make_c,x
    dex
    bpl _one
    bmi _hop            ; always
_off:
    lda #0
    sta make_y,x
    clc
    rol make_msb
    dex
    bpl _one
_hop:                   ; we are in the air: higher and larger
    lda lift+1
    beq _shots
    lsr
    sta wa
    lda make_y
    beq _shots
    sec
    sbc wa
    sta make_y
    lda lift+1
    cmp #3
    bcc _shots
    lda make_p
    sec
    sbc #FIRST_BLOCK
    and #31
    lsr
    clc
    adc #FIRST_BLOCK + B_HIGH
    sta make_p
_shots:                 ; a shot takes a sprite that nobody needs now; if there is none, that of 7 in each second picture
    ldx #CRAFTS
    lda life
    beq +
    jsr _shot
+   ldx #CRAFTS + 1
    lda life+1
    beq _r
_shot:
    sec
    lda py_l,x
    sbc wc
    tay
    lda py_h,x
    sbc wc+1
    cmp #63
    bcs _r
    asl
    asl
    ora quarters,y
    sta wa
    sec
    lda px_l,x
    sbc wb
    tay
    lda px_h,x
    sbc wb+1
    cmp #84
    bcs _r
    asl
    asl
    ora quarters,y
    sta wa+1
    lda #0
    rol
    sta cnt
    ldx #CRAFTS - 1
-   lda make_y,x
    beq _free
    dex
    bne -
    lda frames
    lsr
    bcs _r
    ldx #CRAFTS - 1
_free:
    lda wa
    sta make_y,x
    lda wa+1
    sta make_x,x
    lda #FIRST_BLOCK + B_SHOT
    sta make_p,x
    lda #2
    sta make_c,x
    lda bit_of,x
    eor #$ff
    and make_msb
    ldy cnt
    beq +
    ora bit_of,x
+   sta make_msb
_r  rts
_more:                  ; it turns when it was hit; flames
    lda spun,x
    asl
    asl
    asl
    clc
    adc yaw_h,x
    tay
    lda block_of,y
    ldy rush,x
    beq +
    tay
    lda frames
    and #2
    cmp #1
    tya
    bcc +
    adc #B_FLAMES - 1
+   sta make_p,x
    jmp _next
bit_of  .byte 1, 2, 4, 8, 16, 32, 64, 128
quarters .for i = 0, i < 256, i += 1
    .byte i >> 6
    .endfor
block_of .for i = 0, i < 256, i += 1
    .byte FIRST_BLOCK + (((i + 4) >> 3) & 31)
    .endfor

; ---- the ground: 23 rows of 40 characters come from the map, when the corner is in another one
picture:
    lda cam_x           ; fine scrolling
    and #7
    eor #7
    ora #$10
    sta make_d016
    lda cam_y
    and #7
    sta wa
    lda #VIEW_TOP & 7
    sec
    sbc wa
    and #7
    ora #$58
    sta make_d011
    lda #0
    sta make_new
    lda cam_x           ; the character in the corner
    sta wa
    lda cam_x+1
    lsr
    ror wa
    lsr
    ror wa
    lsr
    ror wa
    lda cam_y
    sta wb
    lda cam_y+1
    lsr
    ror wb
    lsr
    ror wb
    lsr
    ror wb
    lda dirty
    bne +
    lda wa
    cmp at_x
    bne +
    lda wb
    cmp at_y
    bne +
    rts
+
-   lda ready           ; the other screen can be the next one: then it is not free yet
    bne -
    sta dirty
    lda wa
    sta at_x
    lda wb
    sta at_y
    lda front
    eor #1
    sta front
    tax
    lda _18,x
    sta make_d018
    jsr spots_of
    lda #1
    sta make_new
    lda at_y
    lsr
    ora #>MAP
    sta wb
    lda #0
    ror
    ora at_x
    sta wa
    lda front
    beq draw_a
    jmp draw_b
_18 .byte A_18, B_18

draw .macro             ; to
    lda wa
    .for r = 0, r < ROWS, r += 2
    sta _loop + 6 * r + 1
    .endfor
    eor #$80
    .for r = 1, r < ROWS, r += 2
    sta _loop + 6 * r + 1
    .endfor
    ldx wb
    lda at_y
    and #1
    bne _odd
    .for r = 0, r < ROWS, r += 1
    stx _loop + 6 * r + 2
    .if r & 1
    inx
    .endif
    .endfor
    jmp _go
_odd:
    .for r = 0, r < ROWS, r += 1
    stx _loop + 6 * r + 2
    .if !(r & 1)
    inx
    .endif
    .endfor
_go ldx #COLS - 2          ; the last column is never seen
_loop:
    .for r = 0, r < ROWS, r += 1
    lda MAP,x
    sta \1 + 40 * (r + 2),x
    .endfor
    dex
    bmi +
    jmp _loop
+   rts
    .endm
draw_a .block
    #draw SCREEN_A
    .bend
draw_b .block
    #draw SCREEN_B
    .bend

spots_of:               ; x: the screen. What in it has another colour
    lda spot_ends,x
    tay                 ; the next free place
    ldx spots_n
    dex
_one:
    lda spot_x,x
    clc                 ; - 1: the left half can be outside, that is column 39 of the row before, which is never seen
    sbc at_x
    clc
    adc #2
    cmp #COLS
    bcc _maybe
_next:
    dex
    bpl _one
    tya
    ldx front
    sec
    sbc spot_ends,x
    sta spots_k,x
    rts
_maybe:
    sta wc
    lda spot_y,x
    clc
    sbc at_y
    clc
    adc #2
    cmp #ROWS + 1
    bcs _next
    sta wc+1
    lda spot_there,x
    beq _next
    stx cnt
    lda spot_c,x
    sta spots_c,y
    ldx wc+1
    lda #0
    cpx #1
    bcs +
    lda #40             ; its upper row is in the panel
+   cpx #ROWS
    bne +
    lda #1              ; its lower row is below the screen: there are the registers of the CIA
+   sta spots_1,y
    clc
    lda row_lo,x
    adc wc
    sta spots_lo,y
    lda row_hi,x
    adc #0
    sta spots_hi,y
    iny
    ldx cnt
    jmp _next
row_lo  .for r = 1, r < 25, r += 1      ; one row and one column too early
    .byte <($d800 + 40 * r - 1)
    .endfor
row_hi  .for r = 1, r < 25, r += 1
    .byte >($d800 + 40 * r - 1)
    .endfor
