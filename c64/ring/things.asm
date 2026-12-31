; All that is seen beside the ground: sprites. A thing has a number: 0 we, 1 to 7 rivals, 8 and 9 shots, then the boxes, the mines, what stands beside the road (up to 48).
; The picture shows 8 points for 2 degrees, so a quarter of a degree is a point: x on the screen is only the direction from the camera. Direction and distance come from logarithms.

N_BOXES = ACTORS
N_MINES = N_BOXES + BOXES
N_SCENE = N_MINES + MINES
THINGS  = N_SCENE + 48
IN_SIGHT = 8
OBJECTS_FROM = 4        ; sprites 0 to 3 are we
WIDEST  = 188           ; so far beside the middle something can be seen, points
LOWEST  = 150           ; lines below the horizon: nearer things are not shown
HORIZON = 107           ; the line on the screen
OWN_X   = 160
OWN_Y   = 226 - 21      ; ours: its last line is the last one but one of the ground

moves:                  ; behind the steps of a picture: the rivals move
    lda ran
    sta ran_
    beq _r
_more:
    lda state
    ldy #0              ; behind the finish we (0) are one of them
    cmp #3
    beq +
    iny
+   sty cnt
    ldx #CRAFTS - 1
    lda ran
    sec
    sbc #2
    bcc _one
    sta ran
-   #by_step px, vx2
    #by_step py, vy2
    dex
    cpx cnt
    bpl -
    lda ran
    bne _more
_r  rts
_one:
-   jsr one_step
    dex
    cpx cnt
    bpl -
    lda #0
    sta ran
    rts
by_step .macro
    clc
    lda \1_l,x
    adc \2_l,x
    sta \1_l,x
    lda \1_h,x
    adc \2_h,x
    sta \1_h,x
    .endm
ran_ .byte 0

objects:                ; a thing that was not in the picture the last time is asked only in each fourth one
    lda pic_no
    sta last_pic
    inc pic_no
    lda #0
    sta seen_n
    sta in_wind
    lda look+1          ; which eighths of the world are in the picture
    lsr
    lsr
    lsr
    tax
    lda eighths,x
    sta view_mask
    clc                 ; the second frame looks a little to the side
    lda qa
    sbc qb
    tax
    lda qa+1
    sbc qb+1
    tay
    sec
    txa
    sbc #40 - 1         ; one_sprite adds 40
    sta swing_40
    tya
    sbc #0
    sta swing_40+1
    ldx #CRAFTS - 1     ; ---- the rivals
_rival:
    lda r_on,x
    cmp last_pic
    beq +
    txa
    adc pic_no
    and #3
    bne _no_rival
+   jsr at_place
    bcs +
    jsr wind
    jsr into_list
+   ldx who
_no_rival:
    dex
    bne _rival
    lda life
    beq +
    ldx #CRAFTS
    jsr at_place
    bcs +
    jsr into_list
+   lda life+1
    beq +
    ldx #CRAFTS + 1
    jsr at_place
    bcs +
    jsr into_list
+   lda mines_out
    beq _no_mines
    ldy #MINES - 1
_mine:
    lda mine_on,y
    beq +
    sty make_x
    tya
    clc
    adc #N_MINES
    sta who
    lda mine_x,y
    pha
    lda mine_y,y
    tay
    pla
    jsr at_tile
    bcs _far
    jsr into_list
_far:
    ldy make_x
+   dey
    bpl _mine
_no_mines:              ; ---- what stands still: near each point of the way there are at most 8 of them
    lda #0
    sta ptr+1
    lda nxt
    asl
    rol ptr+1
    asl
    rol ptr+1
    asl
    rol ptr+1
    adc #<t_near
    sta ptr
    lda ptr+1
    adc #>t_near
    sta ptr+1
    ldy #0
_next:
    lda (ptr),y
    bmi _all
    tax                 ; 0 to 8 the boxes, then the scenery
    cpx #BOXES
    lda r_on + N_BOXES,x
    bcc +
    lda r_on + N_SCENE - BOXES,x
+   cmp last_pic
    beq +
    txa
    adc pic_no
    and #3
    bne _none
+   sty make_x
    cpx #BOXES
    bcs _scene
    lda spot_there,x
    beq _none
    txa
    adc #N_BOXES        ; the carry is clear
    sta who
    ldy spot_y,x
    lda spot_x,x
    jmp +
_scene:
    txa
    adc #N_SCENE - BOXES - 1        ; the carry is set
    sta who
    ldy t_scene_y - BOXES,x
    lda t_scene_x - BOXES,x
+   jsr at_tile
    bcs +
    jsr into_list
+   ldy make_x
_none:
    iny
    cpy #8
    bne _next
_all:
    jmp make_sprites

wind:                   ; the slipstream: 16 to 56 texels in front of us and nearly straight on
    lda at_i
    cmp #WIND_FROM
    bcc _r
    cmp #WIND_TO
    bcs _r
    lda rel
    adc #WIND_WIDE
    tay
    lda rel+1
    adc #0
    bne _r
    cpy #2 * WIND_WIDE + 1
    bcs _r
    inc in_wind
_r  rts

log16 .macro            ; \2 = 128 * log2 of \1 (16 bits, below $6400), a = its upper half
    lda \1+1
    beq _small
    .for i = 14, i > 7, i -= 1
    asl \1
    rol
    .if i > 8
    bpl +
    .endif
    tax
    lda log_of - 128,x
    .if i & 1
    ora #128
    .endif
    sta \2
    lda #i >> 1
    bne _done           ; always
+
    .endfor
_small:
    ldy #7
    lda \1
    bmi _there
    bne _shift
    lda #1
_shift:
    dey
    asl
    bpl _shift
_there:
    tax
    lda log_of - 128,x
    ora low_of,y
    sta \2
    lda high_of,y
_done:
    sta \2+1
    .endm

no_way:
    sec
    rts
at_tile:                ; who = a thing at a, y (4 texels): where is it?
    sty wb+1
    sta wa+1
    ldy #0
    sec
    lda #0
    sbc cam_x
    sta wa
    lda wa+1
    sbc cam_x+1
    sta wa+1
    bcs +
    iny
    #negate wa
+   cmp #100            ; 400 texels
    bcs no_way
    sec
    lda #0
    sbc cam_y
    sta wb
    lda wb+1
    sbc cam_y+1
    jmp where_is
at_place:               ; racer or shot x: where is it?
    stx who
    ldy #0
    sec
    lda px_l,x
    sbc cam_x
    sta wa
    lda px_h,x
    sbc cam_x+1
    sta wa+1
    bcs +
    iny
    #negate wa
+   cmp #100
    bcs no_way
    sec
    lda py_l,x
    sbc cam_y
    sta wb
    lda py_h,x
    sbc cam_y+1

; wa = how far it is from the camera to the east or west (y: 0, 1), wb, a and the carry = to the south, 1/64 texel; who. -> carry set: not in the picture. Else rel = points to the right of the middle of the first frame,
; at_q = direction, quarters of a degree, 0 = east, clockwise; at_i = how far
where_is:
    sta wb+1
    bcs +
    iny
    iny
    #negate wb
+   cmp #100
    bcs no_way
    cmp wa+1            ; which one is longer?
    bcc _x_axis
    bne _y_axis
    lda wa
    cmp wb
    bcs _x_axis
_y_axis:
    lda wa
    ldx wb
    stx wa
    sta wb
    lda wa+1
    ldx wb+1
    stx wa+1
    sta wb+1
    iny
    iny
    iny
    iny
_x_axis:                ; it is wa
    sty quad
    lda view_mask
    and bits,y
    beq _out
    #log16 wa, la
    #log16 wb, lb
    ldy quad
    sec
    lda la
    sbc lb
    tax
    lda la+1
    sbc lb+1
    cmp #4
    bcs _flat
    adc #>angle_of
    sta _get+2
_get lda angle_of,x
    jmp +
_flat:
    lda #0
+   sta wa              ; the angle, 0 to 180
    tax
    clc                 ; how far: the longer one and what the angle adds
    lda la
    adc log_sec,x
    tax
    lda la+1
    adc #0
    sta wb+1
    sec
    txa
    sbc #<NEAREST_LOG
    sta wb
    lda wb+1
    sbc #>NEAREST_LOG
    bcc _out
    lsr
    bne _out
    ror wb
    lda part_way,y      ; forward or back from the axis
    bne +
    lda base_l,y        ; the carry does not matter
    adc wa
    sta at_q
    lda base_h,y
    adc #0
    sta at_q+1
    jmp ++
+   sec
    lda base_l,y
    sbc wa
    sta at_q
    lda base_h,y
    sbc #0
    sta at_q+1
+   sec
    lda at_q
    sbc qa
    sta rel
    lda at_q+1
    sbc qa+1
    sta rel+1           ; -1440 to 1440
    cmp #4
    bcc _short
    cmp #$fc
    bcs _short
    asl
    bcs _less
    sec
    lda rel
    sbc #<1440
    sta rel
    lda rel+1
    sbc #>1440
    sta rel+1
    jmp _short
_less:
    clc
    lda rel
    adc #<1440
    sta rel
    lda rel+1
    adc #>1440
    sta rel+1
_short:
    lda rel             ; is it in the picture?
    clc
    adc #WIDEST
    tax
    lda rel+1
    adc #0
    beq +
    cmp #1
    bne _out
    cpx #<(2 * WIDEST)
    bcs _out
+   lda wb
    sta at_i
    clc
    rts
_out:
    sec
    rts
negate .macro           ; -> a = the upper half
    sec
    lda #0
    sbc \1
    sta \1
    lda #0
    sbc \1+1
    sta \1+1
    .endm
bits    .byte 1, 2, 4, 8, 16, 32, 64, 128
; x is the longer one: dx > 0, dy > 0: 0 + a; dx < 0: 720 - a; dy < 0: 1440 - a; both: 720 + a. y is the longer one: 360 - a; 360 + a; 1080 + a; 1080 - a
base_l  .byte <0, <720, <1440, <720, <360, <360, <1080, <1080
base_h  .byte >0, >720, >1440, >720, >360, >360, >1080, >1080
part_way .byte 0, 1, 1, 0, 1, 0, 0, 1

into_list:              ; the nearest 8 stay
    ldx at_i
    lda line_of,x
    sta wb+1            ; the line
    cmp #LOWEST
    bcc +
    ldx who             ; too near, but it was in the picture
    lda pic_no
    sta r_on,x
    lda #128
    sta r_q,x
    rts
+   lda at_i
    ldx seen_n          ; which slot
    cpx #IN_SIGHT
    bcc _room
    ldy order + IN_SIGHT - 1
    cmp seen_i,y
    bcs _known
    dex
    bne _place          ; always
_room:
    txa
    tay
    lda at_i
    inc seen_n
_place:                 ; y = the slot, a = at_i, in front of x
    sty slot
    sta seen_i,y
    dex
    bmi _put
-   ldy order,x
    cmp seen_i,y
    bcs _put
    sty order + 1,x
    dex
    bpl -
_put:
    ldy slot
    sty order + 1,x     ; x can be $ff: the zero page goes round
    ldx who
    txa
    sta seen_id,y
    lda rel
    sta seen_xl,y
    lda rel+1
    sta seen_xh,y
    lda wb+1
    sta seen_y,y
    lda r_on,x          ; how much its direction and its line changed since the last picture
    cmp last_pic
    bne _new
    sec
    lda at_q
    sbc r_q,x
    sta seen_mq,y
    sec
    lda wb+1
    sbc r_y,x
    sta seen_my,y
_known:
    ldx who
_keep:
    lda pic_no
    sta r_on,x
    lda at_q
    sta r_q,x
    lda wb+1
    sta r_y,x
    rts
_new:
    lda #0
    sta seen_mq,y
    sta seen_my,y
    beq _keep           ; always

; ---- the two sets of sprites
make_sprites:
    lda set             ; 8 values for each sprite in a set
    asl
    asl
    asl
    sta make_s
    ldx #0
    stx msb_a
    stx msb_b
    stx big
    lda #15
    sta on_a
    sta on_b
    jsr own
    sec                 ; more things than sprites: first what stands beside the road is left out, the farthest one first. Rivals, boxes and mines are more important
    lda seen_n
    sbc #8 - OBJECTS_FROM
    beq _enough
    bcc _enough
    sta wb
    ldx seen_n
_less:
    dex
    bmi _enough
    ldy order,x
    lda seen_id,y
    cmp #N_SCENE
    bcc _less
    tay
    lda last_pic        ; it is asked as rarely as those that are not in the picture
    sta r_on,y
    stx make_n
-   lda order + 1,x
    sta order,x
    inx
    cpx seen_n
    bne -
    dec seen_n
    ldx make_n
    dec wb
    bne _less
_enough:
    ldx #0
_next:
    cpx seen_n
    beq _all
    cpx #8 - OBJECTS_FROM
    beq _hidden
    stx make_n
    lda order,x
    sta slot
    txa
    clc
    adc #OBJECTS_FROM
    tay
    lda bit_of,y
    sta make_bit
    tya
    clc
    adc make_s
    sta make_x
    jsr one_sprite
    ldx make_n
    inx
    bne _next           ; always
_hidden:                ; no sprite is left for the others
    ldy order,x
    lda seen_id,y
    tay
    lda last_pic
    sta r_on,y
    inx
    cpx seen_n
    bne _hidden
_all:
    ldx set
    lda msb_a
    sta s_msb,x
    lda msb_b
    sta s_msb+1,x
    lda big
    sta s_big,x
    sta s_big+1,x
    lda on_a
    sta s_on,x
    lda on_b
    sta s_on+1,x
    rts
bit_of  .byte 1, 2, 4, 8, 16, 32, 64, 128

one_sprite:             ; slot -> sprite make_x
    ldx slot
    lda seen_id,x
    tay
    jsr kind_of         ; -> kind, a = the colour. y = who
    ldx make_x
    sta s_c,x
    sta s_c + 8,x
    ldx slot
    lda seen_i,x
    lsr
    lsr
    lsr
    lsr
    sta class
    ldy kind
    cmp #FAR_VIEWS
    bcc +
    cpy #RIVAL_VIEWS
    bcs +
    ldy #0
+   lda t_first,y       ; the first class with a picture; the four in front of it: twice as large
    sta wa
    lda class
    cmp wa
    bcs _single
    adc #4
    cmp wa
    bcs +
    lda wa
+   clc
    adc t_base,y
    sta image
    lda big
    ora make_bit
    sta big
    lda #24
    ldy #42
    bne +               ; always
_single:
    clc
    adc t_base,y
    sta image
    lda #12
    ldy #21
+   sta wide
    sty wa
    lda image
    jsr image_block
    ldx make_x
    sta s_p,x
    sta s_p + 8,x
    ldy slot
    sec                 ; HORIZON + its line is the first line behind the thing
    lda seen_y,y
    sbc wa
    clc
    adc #HORIZON
    sta s_y,x
    sta wa+1
    lda seen_my,y       ; half of its movement more in the second frame
    cmp #$80
    ror
    clc
    adc wa+1
    sta s_y + 8,x
    sec
    lda #<184
    sbc wide
    clc                 ; its left edge
    adc seen_xl,y
    sta s_x,x
    lda seen_xh,y
    adc #0
    sta wa+1
    beq _a_done
    bmi _a_off
    lda s_x,x
    cmp #<344
    bcs _a_off
    lda msb_a
    ora make_bit
    sta msb_a
_a_done:
    lda on_a
    ora make_bit
    sta on_a
_a_off:
    lda seen_mq,y       ; the picture is moved, and half of its own movement, if that is less than 80
    clc
    adc #80
    cmp #160
    bcc +
    lda #80
+   lsr
    adc #0              ; the carry does not matter
    clc
    adc s_x,x
    bcc +
    inc wa+1
    clc
+   adc swing_40        ; the swing - 40
    sta s_x + 8,x
    lda wa+1
    adc swing_40+1
    beq _b_done
    bmi _r
    lda s_x + 8,x
    cmp #<344
    bcs _r
    lda msb_b
    ora make_bit
    sta msb_b
_b_done:
    lda on_b
    ora make_bit
    sta on_b
_r  rts

kind_of:                ; thing y -> kind, a = its colour
    cpy #CRAFTS
    bcs _thing
    sec                 ; a hovercraft: from which side
    lda yaw_h,y
    sbc look+1
    sta wa
    ldx spun,y          ; it turns when it was hit
    beq +
    txa
    asl
    asl
    adc spun,y
    asl
    adc wa
    sta wa
+   jsr view_of
    sta kind
    lda craft_colours,y
    ldx shield,y
    beq +
    lda grounds
    and #4
    beq _dark
    lda #1
    rts
_dark:
    lda craft_colours,y
+   rts
_thing:
    cpy #N_BOXES
    bcs +
    lda #K_IMAGE_SHOT   ; a shot
    sta kind
    lda #2
    rts
+   cpy #N_MINES
    bcs +
    lda #K_IMAGE_BOX
    sta kind
    lda #7
    rts
+   cpy #N_SCENE
    bcs +
    lda grounds         ; a mine blinks
    and #8
    cmp #8
    lda #K_IMAGE_MINE
    adc #0
    sta kind
    lda #2
    rts
+   lda t_scene_k - N_SCENE,y
    sta kind
    tax
    lda t_tints,x
    rts

view_of:                ; wa = how far a hovercraft is turned to the right, seen by the camera -> a = the number of its picture. y stays
    lda wa
    ldx #0
    cmp #$80
    bcc +
    eor #$ff
    ldx #4
+   stx wa+1
    ldx #4
-   cmp _sides,x
    bcs +
    dex
    bne -
+   txa
    beq +
    clc
    adc wa+1
+   rts
_sides  .byte 0, 4, 12, 34, 84

own:                    ; our hovercraft: two sprites beside each other, two on each other. Where they are and their colours do not change (begin_show)
    lda yaw+1
    sec
    sbc look+1
    ldx spun
    beq +
    sta wa
    txa
    asl
    asl
    adc spun
    asl
    adc wa
+   sta wa
    jsr view_of
    asl
    asl
    adc #OWN_IMAGES
    ldx set
    cmp own_was,x
    beq _same
    sta own_was,x
    sta image
    ldx make_s
    lda #4
    sta make_n
-   stx make_x
    lda image
    jsr image_block
    ldx make_x
    sta s_p,x
    sta s_p + 8,x
    inc image
    inx
    dec make_n
    bne -
    beq _it             ; always
_same:                  ; they stay in the memory
    ldx make_s
    lda pic_no
    .for i = 0, i < 4, i += 1
    ldy s_p + i,x
    sta age - FIRST_BLOCK,y
    .endfor
_it ldx make_s
    lda #OWN_Y
    sec
    sbc lift+1
    ldy boost           ; it shakes a little
    beq +
    sta wa
    lda grounds
    and #1
    eor wa
+   .for i = 0, i < 4, i += 1
    sta s_y + i,x
    sta s_y + 8 + i,x
    .endfor
    ldy #7              ; the lower ones shine with a shield
    lda shield
    beq +
    lda grounds
    and #4
    beq +
    ldy #3
+   tya
    sta s_c + 2,x
    sta s_c + 3,x
    sta s_c + 8 + 2,x
    sta s_c + 8 + 3,x
    rts
x_of_own .byte OWN_X, OWN_X + 24, OWN_X, OWN_X + 24
image_block:            ; a = the number of an image -> a = the block where it is. There are 95 of them in the memory; one that is not there comes from the cartridge
    tax
    ldy block_of,x
    beq _bring
_have:
    lda pic_no
    sta age - FIRST_BLOCK,y
    tya
    rts
_bring:
    ldy next_block      ; the next one that is not in a picture
-   iny
    cpy #LAST_BLOCK + 1
    bcc +
    ldy #FIRST_BLOCK
+   sec
    lda pic_no
    sbc age - FIRST_BLOCK,y
    cmp #4
    bcc -
    sty next_block
    stx image_
    ldx in_block - FIRST_BLOCK,y
    lda #0
    sta block_of,x
    ldx image_
    txa
    sta in_block - FIRST_BLOCK,y
    tya
    sta block_of,x
    jsr copy_image
    jmp _have
image_  .byte 0
craft_colours .byte 7, 2, 5, 4, 8, 3, 10, 13     ; as in src/show.asm
