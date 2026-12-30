; Rules of the 3D race that the two others do not have: the slipstream, solid things beside the road

BUMP_SPEED = 60
SLIP_FULL = 56          ; steps
WIND_WIDE = 32          ; points on the screen

extras:                 ; a step of us, behind guide
    lda in_wind         ; things.asm: somebody drives close in front of us
    beq _less
    inc draft
    lda draft
    cmp #SLIP_FULL
    bcc _bump
    lda #0
    sta draft
    lda #30
    jsr boost_on
    jmp _bump
_less:
    lda parity          ; it takes twice as long to be forgotten
    lsr
    bcs _bump
    lda draft
    beq _bump
    dec draft
_bump:                  ; ---- what stands beside the road is solid
    lda surface
    beq _r
    lda lift+1          ; it jumps over it
    bne _r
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
    bmi _r
    cmp #BOXES
    bcc _no
    tax
    lda px_h
    sbc t_scene_x - BOXES,x     ; the carry is set
    sta wa
    clc
    adc #2
    cmp #5
    bcs _no
    lda py_h
    sec
    sbc t_scene_y - BOXES,x
    sta wb
    clc
    adc #2
    cmp #5
    bcc _hit
_no iny
    cpy #8
    bne _next
_r  rts
_hit:                   ; away from it, and slower
    #away wa, px
    #away wb, py
    lda speed+1
    cmp #BUMP_SPEED
    bcc _r
    lda #BUMP_SPEED
    sta speed+1
    lda #4
    jmp sound_on
away .macro             ; \1: the side on which we are
    lda \1
    bmi _less
    clc
    lda \2_l
    adc #PUSH_BY
    sta \2_l
    bcc _there
    inc \2_h
    bcs _there          ; always
_less:
    sec
    lda \2_l
    sbc #PUSH_BY
    sta \2_l
    bcs _there
    dec \2_h
_there:
    .endm
