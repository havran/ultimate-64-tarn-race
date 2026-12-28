; All hovercraft into the picture, the farthest first

turn_in:                ; delta, seen in the direction sn, cs -> ahead, aside
    ldx #0
    ldy #0
    tya
    jsr _part
    mov ahead, res
    ldx #2
    ldy #1
    lda #$80
    jsr _part
    ldx #ahead
    ldy #res
    jsr add_to
    ldx #0
    ldy #1
    txa
    jsr _part
    mov aside, res
    ldx #2
    ldy #0
    tya
    jsr _part
    ldx #aside
    ldy #res
    jmp add_to
_part:                  ; delta + x times sine (y = 0) or cosine (1), a = $80: negative -> res
    eor delta+1,x
    eor sn_s,y
    sta sign
    lda delta,x
    sta arg
    lda delta+1,x
    sta arg+1
    bpl +
    ldx #arg
    jsr negate
+   lda sn,y
    sta fac
    jsr mul
    bit sign
    bpl +
    ldx #res
    jsr negate
+   rts

THINGS = ACTORS + OBJECTS       ; first the racers, then the shots, then boxes and mines
IN_SIGHT = 22              ; so many of them in one picture
FARTHEST = 100          ; 4 texels
NEAREST = 6

racers:
    ldx #0
    stx visible
    stx who
    stx ahead
    lda one.c_camera    ; we are always there
    sta ahead+1
    bne _add            ; always
_where:                 ; how far are the others
    ldx who
    cpx #ACTORS
    bcs _object
    cpx #CRAFTS
    bcc +
    lda life - CRAFTS,x
    beq _skip
+   lda offset,x
    tax
    sec
    lda pos_x+1,x
    sbc view_x
    sta delta
    lda pos_x+2,x
    sbc view_x+1
    sta delta+1
    sec
    lda pos_y+1,x
    sbc view_y
    sta delta+2
    lda pos_y+2,x
    sbc view_y+1
    jmp _turn
_object:
    lda obj_t - ACTORS,x
_skip:
    bne _next
    cpx #ACTORS         ; a shot that does not fly
    bcc _next
    sec
    sbc view_x
    sta delta
    lda obj_x - ACTORS,x
    sbc view_x+1
    sta delta+1
    sec
    lda #0
    sbc view_y
    sta delta+2
    lda obj_y - ACTORS,x
    sbc view_y+1
_turn:
    sta delta+3
    clc                 ; far away: no need to turn it
    adc #FARTHEST
    cmp #2 * FARTHEST
    bcs _next
    lda delta+1
    adc #FARTHEST
    cmp #2 * FARTHEST
    bcs _next
    jsr turn_in
    lda ahead+1         ; too near or behind the camera, too far away
    cmp #NEAREST
    bcc _next
    cmp #FARTHEST
    bcs _next
    lda aside+1         ; beside the picture
    bpl +
    eor #$ff
+   sec
    sbc #8
    bcc _add
    cmp ahead+1
    bcs _next
_add:
    ldx visible
    lda ahead
    sta far_l,x
    lda ahead+1
    sta far_h,x
    lda aside
    sta side_l,x
    lda aside+1
    sta side_h,x
    lda who
    sta seen_who,x
    inc visible
    cpx #IN_SIGHT - 1       ; no more room: boxes are the last ones
    bcs _again
_next:
    inc who
    lda who
    cmp #THINGS
    bcs _again
    jmp _where
_again:                 ; the farthest that is left
    lda #0
    sta wa
    sta wa+1
    ldx visible
-   dex
    bmi +
    lda wa
    cmp far_l,x
    lda wa+1
    sbc far_h,x
    bcs -
    lda far_l,x
    sta wa
    lda far_h,x
    sta wa+1
    stx slot
    bcc -               ; always
+   lda wa+1
    bne +
    rts
+   ldx slot
    lda #0
    sta far_h,x
    lda seen_who,x
    sta who
    tax
    cpx #CRAFTS
    bcc +
    jsr project
    jsr thing
    jmp _again
+   jsr colours
    lda r_yaw_h,x       ; from which side -> picture 0 to 4, and turned round or not
    sta wb
    lda spun,x          ; it was hit: it turns 2 times
    asl
    asl
    adc spun,x
    asl
    adc wb
    sec
    sbc look+1
    ldy #0
    cmp #$80
    bcc +
    eor #$ff
    ldy #63
+   sty d_flip
    ldx #4
-   cmp _sides,x
    bcs +
    dex
    bpl -
+   txa
    asl
    asl
    asl
    asl
    asl
    sta d_first
    lda who
    bne _rival
    jsr shadow
    lda one.c_own
    sta wb
    jsr size
    lda one.c_left
    sta d_left
    lda #0
    sta d_left+1
    sec
    lda one.c_craft
    sbc lift+1
    bcs +
    lda #0
+   ldy boost           ; it shakes a little
    beq +
    sta wa
    jsr random
    and #1
    adc wa
+   sta d_top
    jsr draw
    jsr sparks
    jmp _again
_rival:
    jsr project
    lda wb              ; the upper line
    pha
    jsr size
    lda d_wide
    lsr
    sta wa
    sec
    lda d_left
    sbc wa
    sta d_left
    bcs +
    dec d_left+1
+   lda d_high          ; 7 / 8 of it is above the ground
    lsr
    lsr
    lsr
    sta wa
    pla
    sec
    sbc one.c_horizon
    clc
    adc wa
    sec
    sbc d_high
    bcs +
    lda #0
+   sta d_top
    cmp one.c_lines
    bcs _hidden
    clc                 ; not below the picture
    adc d_high
    cmp one.c_lines
    bcc +
    lda one.c_lines
    clc
    sbc d_top
    sta d_high
+   jsr draw
_hidden:
    jmp _again
_sides .byte 0, 4, 12, 34, 84

project:                ; wa = distance, slot -> wb = line of the ground, d_left = its middle on the screen
    ldy #4              ; line of the ground = height * 192 / distance
    jsr halve
    lda wa
    sta wb
    lda wa+1
    sta wb+1
    lda one.c_eye
    sta wa+1
    lda #0
    sta wa
    jsr divide
    lda wa
    sta wb
    ldx slot            ; the middle: 160 + aside * line / (64 * height)
    lda side_l,x
    sta arg
    lda side_h,x
    sta arg+1
    sta sign
    bpl +
    ldx #arg
    jsr negate
+   lda wb
    sta fac
    jsr mul
    mov arg, res
    lda one.c_mid
    sta fac
    jsr mul
    lsr res+1
    ror res
    lsr res+1
    ror res
    bit sign
    bpl +
    ldx #res
    jsr negate
+   clc
    lda res
    adc #160
    sta d_left
    lda res+1
    adc #0
    sta d_left+1
    rts
visible .byte 0         ; how many can be seen
slot    .byte 0         ; which of them we draw
