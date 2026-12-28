; What stands beside the road is solid

bump:                   ; a step of a player
    lda surface
    beq _r
    lda lift+1          ; it jumps over it
    bne _r
    ldx things_n
_next:
    dex
    cpx #ACTORS + OBJECTS
    bcc _r
    lda pos_x+2
    sec
    sbc obj_x - ACTORS,x
    sta wa
    clc
    adc #2
    cmp #5
    bcs _next
    lda pos_y+2
    sec
    sbc obj_y - ACTORS,x
    sta wb
    clc
    adc #2
    cmp #5
    bcs _next
    ldx #0              ; away from it, and slower
    lda wa
    jsr push
    ldx #3
    lda wb
    jsr push
    lda speed+1
    cmp #BUMP_SPEED
    bcc _r
    lda #BUMP_SPEED
    sta speed+1
    lda #4
    jmp sound_on
_r  rts
BUMP_SPEED = 60
