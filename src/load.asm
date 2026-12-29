; Comes from the REU to TEXT, see set_mode: the track, if it is another one, and what is in its page of numbers (tools/gen.py, info).
; A track in bank 2 of the REU: 32 pages, 16 of them the map, then the types: 4 pages with their tiles, 4 with what must be added; then the numbers

    lda joy             ; what is held now is no choice in the menu
    and #15
    sta stick
    ldx track
    inx
    cpx loaded
    stx loaded
    php
    beq _numbers
    lda #$0b            ; the screen is off meanwhile: it takes more than a frame
    sta $d011
    lda #$10
    ldx #>type_page
    ldy #8
    jsr _get
    lda #$1a            ; what stands beside the road
    ldx #>SCENE
    ldy #>SCENE_SIZE
    jsr _set
    lda #<SCENE
    sta REU+2
    lda #<SCENE_SIZE
    sta REU+7
    jsr _go
    lda #0              ; the map lies under the I/O
    sta cnt
-   lda cnt
    ldx #>where
    ldy #1
    jsr _get
    lda #$34
    sta $01
    ldy #0
-   lda where,y
_to sta MAP,y
    iny
    bne -
    lda #$35
    sta $01
    inc _to+2
    inc cnt
    lda cnt
    cmp #16
    bne --
_numbers:
    lda #$18
    ldx #>where
    ldy #1
    jsr _get
    lda #0
    sta REU+6
    lda #$ff            ; "where" must be made again
    sta quad
    ldx #2 * WAY_MAX - 1
-   lda where + I_way,x
    sta way_x,x
    dex
    bpl -
    ldx #4
-   lda where + I_numbers,x
    sta way_n,x
    dex
    bpl -
    plp
    bne _palette
    rts

; Our colours through the Command Interface of the Ultimate (it must be "Enabled"). Without it: the colours of the C64
UCI_CONTROL = $df1c
UCI_DATA    = $df1d

_palette:
    lda UCI_DATA        ; reads $c9 when it is there
    cmp #$c9
    bne _done
    lda #4              ; control target: set the palette
    sta UCI_DATA
    lda #$52
    sta UCI_DATA
    ldy #0
-   lda where + I_palette,y
    sta UCI_DATA
    iny
    cpy #48
    bne -
    lda #1
    sta UCI_CONTROL
    ldx #0
    ldy #0
    lda #10
    sta cnt
-   lda UCI_CONTROL
    and #$30
    cmp #$20
    beq +
    inx
    bne -
    iny
    bne -
    dec cnt
    bne -
    beq _done           ; always
+   lda #2
    sta UCI_CONTROL
    ldy #0
-   lda UCI_CONTROL
    and #$32
    beq _done
    iny
    bne -
_done:
    lda #251            ; go on where a frame begins for us
-   cmp $d012
    bne -
    lda #$1b
    sta $d011
    rts

_get:                   ; a: which page of the track, x: to this page, y: so many
    jsr _set
_go lda #FETCH
    sta REU+1
    rts
_set:
    sta wa
    lda #0
    sta REU+2
    stx REU+3
    sta REU+4
    sta REU+7
    sty REU+8
    lda #2
    sta REU+6
    lda track
    asl
    asl
    asl
    asl
    asl
    ora wa
    sta REU+5
    rts
