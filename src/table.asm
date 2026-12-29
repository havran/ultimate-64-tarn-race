; A step with a table on the screen: "begin" is 2 with the times of the race, 3 with the points of the cup

table:
    lda joy             ; what is pressed just now: he still steers when it comes
    tax
    eor stick
    stx stick
    and stick
    ldx timer
    bne _r
    ldx press
    bne _fire
    lsr
    lsr
    bcs _title          ; down
    and #2              ; right
    beq _r
    lda cup             ; there the tracks have their order
    bne _r
_next:
    ldx track
    inx
    txa
    and #TRACKS - 1
    sta track
_again:
    lda menu
    jmp start_race
_fire:
    ldx cup
    beq _again
    lda begin
    cmp #3
    beq _on
    inc begin
    lda #$44            ; cup.asm
    jmp event
_on:
    inc cup
    cpx #TRACKS
    bne _next
_title:
    jmp to_title
_r  rts
