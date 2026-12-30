; Only if the maps are spread on the C64 (rings.py: with_maps does the same). Before a race: the maps of the track (out/maps_N.bin), which lie at (map_from), to their places; map_from is changed. $01 so that the RAM is seen there
map_from = PZ                   ; only while a track is made ready
map_to  = PZ + 2
spread  ldx #0
_part   lda _to_lo,x
        sta map_to
        lda _to_hi,x
        sta map_to + 1
        lda _rows,x
        sta wa
-       ldy _wide,x
        dey
-       lda (map_from),y
        sta (map_to),y
        dey
        bpl -
        clc
        lda map_from
        adc _wide,x
        sta map_from
        bcc +
        inc map_from + 1
+       clc
        lda map_to
        adc _step_lo,x
        sta map_to
        lda map_to + 1
        adc _step_hi,x
        sta map_to + 1
        dec wa
        bne --
        inx
        cpx #5
        bne _part
        rts
_to_lo  .byte <(MAP0 + 16), <(MAP0 + 96), <(MAP1 + 16), <(MAP1 + 64), <MARKS
_to_hi  .byte >(MAP0 + 16), >(MAP0 + 96), >(MAP1 + 16), >(MAP1 + 64), >MARKS
_rows   .byte 64, 64, 32, 32, 1
_wide   .byte 64, 64, 32, 32, MARKS_SIZE
_step_lo .byte 160, 160, 0, 0, 0
_step_hi .byte 0, 0, 1, 1, 0

