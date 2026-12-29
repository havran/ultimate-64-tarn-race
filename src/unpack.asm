; All tracks into bank 2 of the REU (load.asm has the layout). How they are packed: tools/gen.py, "pack". And a small map of each one into bank 3

unpack:
    lda #<tracks_data
    sta ptr
    lda #>tracks_data
    sta ptr+1
    lda #<(SAMPLE / 2)  ; small map: which texels are looked at, 3 x 3 for a point
    sta wb
    ldx #0
    stx wb+1
    stx track
-   lda wb+1
    lsr
    lsr
    sta _tile_of,x
    lda wb
    sta wa
    lda wb+1
    and #3
    asl wa
    rol
    asl wa
    rol
    sta _texel_of,x
    clc
    lda wb
    adc #<SAMPLE
    sta wb
    lda wb+1
    adc #>SAMPLE
    sta wb+1
    inx
    cpx #216
    bne -
_track:
    lda track
    asl
    tay
    lda _lands,y
    sta _class + ICE
    sta _class + ICE2
    lda _lands+1,y
    sta _class + AQUA
    sta _class + TEAL
    lda #0
    sta acc             ; for the dots in the ice
    sta who             ; 16 rows of the map
_region:
    ldx #0              ; the plain ones, and nothing behind the types
    txa
-   sta _adds,x
    sta _tiles,x
    inx
    bne -
    ldx #PLAIN - 1
-   lda _plain_tiles,x
    sta _tiles,x
    lda _plain_adds,x
    sta _adds,x
    dex
    bpl -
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
    adc #TILE_PAGE + TEXTURES
    sta _tiles,x
    pla
    lsr
    lsr
    lsr
    lsr
    clc
    adc #TILE_PAGE + TEXTURES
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
    jsr _small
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
    lda #<_points       ; the small map
    sta REU+2
    lda #>_points
    sta REU+3
    lda track
    asl
    asl
    asl
    asl
    sta REU+5
    lda #3
    sta REU+6
    lda #<(36 * 72)
    sta REU+7
    lda #>(36 * 72)
    sta REU+8
    lda #STASH
    sta REU+1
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

_small:                 ; 18 lines of the small map, from the 16 rows of tiles that we have just now. The colour that most of the 9 texels have
    lda who             ; line = 18 * who
    asl
    asl
    asl
    adc who
    asl
    sta li
    lda #0
    sta bh              ; the first of its three rows of texels
_line:
    lda #<_points
    clc
    adc li
    sta rp
    lda #>_points
    adc #0
    sta rp+1
    lda #0
    sta bw              ; column of texels
_point:
    ldx #15
    lda #0
-   sta _counts,x
    dex
    bpl -
    sta bc              ; the highest number
    lda bh
    sta group
_row:
    ldx group
    lda _tile_of,x      ; the row of the map
    lsr
    lsr
    ora #>_map
    sta mp+1
    lda _tile_of,x
    lsr
    ror
    ror
    and #$c0
    sta mp
    lda _texel_of,x
    asl
    asl
    asl
    asl
    sta wa
    lda #0
    sta tp
    ldx bw
_texel:
    ldy _tile_of,x
    lda (mp),y
    tay
    lda #WHITE
    cpy #T_LINE
    beq _count
    lda _tiles,y
    sta tp+1
    lda _adds,y
    sta _add
    lda _texel_of,x
    ora wa
    tay
    lda (tp),y
    clc
_add = * + 1
    adc #0
    tay
    lda ramp,y
    and #15
    tay
    lda _class,y
_count:
    tay
    lda _counts,y
    clc
    adc #1
    sta _counts,y
    cmp bc
    bcc +
    beq +
    sta bc
    sty wb
+   inx
    txa                 ; three of them
    sec
    sbc bw
    cmp #3
    bne _texel
    inc group
    lda group
    sec
    sbc bh
    cmp #3
    bne _row
    lda bw              ; 3 * x: which half of a byte
    and #1
    bne _right
    lda wb
    sta arg
    jmp +
_right:
    lda wb
    asl
    asl
    asl
    asl
    ora arg
    ldy #0
    sta (rp),y
    clc
    lda rp
    adc #72
    sta rp
    bcc +
    inc rp+1
+   lda bw
    clc
    adc #3
    sta bw
    cmp #216
    beq +
    jmp _point
+
    inc li
    lda bh
    clc
    adc #3
    sta bh
    cmp #54
    beq +
    jmp _line
+   rts
SAMPLE = 303            ; 65536 / 216
_plain_tiles .byte PLAIN_TILES
_plain_adds .byte PLAIN_ADDS
_lands  .binary "../build/title.bin", 304, 2 * TRACKS
_class  .byte 0, ROAD, ROAD, 0, RED, 0, 0, YELLOW, YELLOW, ROAD, RED, ROAD, ROAD, 0, 0, 0
_tiles = (high_from + 255) & $ff00     ; whole pages; what stood there is at $f000 already
_adds = _tiles + 256
    .virtual $e000
_points .fill 36 * 72
_tile_of .fill 216
_texel_of .fill 216
_counts .fill 16
    .cerror * > $ec00
    * = $ec00
_map    .fill 1024
    .endv
