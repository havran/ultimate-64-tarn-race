; All tracks into bank 2 of the REU (load.asm has the layout). How they are packed: tools/gen.py, "pack"

unpack:
    lda #<tracks_data
    sta ptr
    lda #>tracks_data
    sta ptr+1
    lda #0
    sta track
_track:
    lda #0
    sta acc             ; for the dots in the ice
    sta who             ; 16 rows of the map
_region:
    ldx #0              ; the plain tiles, and nothing behind the types
-   txa
    cpx #PLAIN
    bcc +
    lda #0
+   clc
    adc #TILE_PAGE
    sta _tiles,x
    lda #0
    sta _adds,x
    inx
    bne -
    ldx #pairs_end - pairs - 1
-   lda pairs,x         ; lies at the end of one of these tables
    sta _adds + 224,x
    dex
    bpl -
    lda #<_map
    sta tp
    lda #>_map
    sta tp+1
    lda #PLAIN
    sta cnt             ; the next new type
_run:
    jsr _next
    cmp #$ff
    beq _old
    tay
    lsr
    lsr
    lsr
    tax
    tya
    and #7
    sta group
_one:
    lda group
    cmp #7
    bne +
    lda cnt
    inc cnt
    bne _put            ; always
+   cmp #T_ICE
    bne _put
    lda acc
    asl
    asl
    clc
    adc acc
    clc
    adc #17
    sta acc
    cmp #77
    lda #T_ICE
    bcs _put
    lda #T_ICE2
_put:
    jsr _store
    dex
    bpl _one
    bmi +               ; always
_old:
    jsr _next
    jsr _store
+   lda tp+1
    cmp #>(_map + 1024)
    bne _run
    ldx #PLAIN          ; the types
-   jsr _next
    sta _adds,x
    inx
    cpx cnt
    bne -
    ldx #PLAIN
-   jsr _next
    pha
    and #15
    clc
    adc #TILE_PAGE + PLAIN
    sta _tiles,x
    pla
    lsr
    lsr
    lsr
    lsr
    clc
    adc #TILE_PAGE + PLAIN
    sta _tiles+1,x
    inx
    inx
    cpx cnt
    bcc -
    lda who
    asl
    asl
    ldx #>_map
    ldy #4
    jsr _put_away
    lda who
    ora #$10
    ldx #>_tiles
    ldy #1
    jsr _put_away
    lda who
    ora #$14
    ldx #>_adds
    ldy #1
    jsr _put_away
    inc who
    lda who
    cmp #4
    beq +
    jmp _region
+   ldy #0              ; the page of numbers
-   lda (ptr),y
    sta _map,y
    iny
    bne -
    inc ptr+1
    lda #$18
    ldx #>_map
    ldy #1
    jsr _put_away
    ldy #0              ; no record yet
    lda #$ff
-   sta _map,y
    iny
    bne -
    lda #$19
    ldx #>_map
    ldy #1
    jsr _put_away
    inc track
    lda track
    cmp #TRACKS
    beq +
    jmp _track
+   lda #0
    sta track
    sta REU+6
    rts
_next:                  ; x stays
    ldy #0
    lda (ptr),y
    inc ptr
    bne +
    inc ptr+1
+   rts
_store:
    ldy #0
    sta (tp),y
    inc tp
    bne +
    inc tp+1
+   rts
_put_away:              ; a: which page of the track, x: from this page, y: so many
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
    lda #STASH
    sta REU+1
    rts
    .virtual $c800      ; behind everything
_map    .fill 1024
_tiles  .fill 256
_adds   .fill 256
    .endv
