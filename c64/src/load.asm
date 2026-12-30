; The start, and unpacking of a track

boot:
    lda #$0b
    sta $d011
    lda #0
    sta $d020
    sta $d01a
    sta $d015
    lda #<stop_key      ; before the ROMs are off
    sta $fffa
    lda #>stop_key
    sta $fffb
    lda #$34            ; only RAM
    sta $01
    ldx #0
    ldy #(>high_end - 1) - $c8 + 1
_page:
_a  lda high_from,x
_b  sta $c800,x
    inx
    bne _page
    inc _a+2
    inc _b+2
    dey
    bne _page
-   .for i = 0, i < 4, i += 1
    lda low_from + 256 * i,x
    sta $0400 + 256 * i,x
    .endfor
    inx
    bne -
    lda #$35
    sta $01
    ldx #2
    lda #0
    sta BOOK            ; nothing is there yet
-   sta 0,x
    inx
    bne -
-   sta $0200,x
    sta $0300,x
    inx
    bne -
_pal:
    lda $d012           ; PAL or NTSC: the low byte of the last line, 55 or 5 to 6
-   cmp $d012
    beq -
    bmi _pal
    cmp #$20
    lda #0
    rol
    eor #1
    sta ntsc
    jsr start_timer
    ldx #24             ; the SID
    lda #0
-   sta $d400,x
    dex
    bpl -
    jmp make_tables

; ---- the format is in tools/pack.rs. Only when no race runs: the variables are in its place
u_from  = zp_race
u_to    = zp_race + 2
u_source = zp_race + 4
u_bits  = zp_race + 6
u_length = zp_race + 7
u_offset = zp_race + 9
unpack:                 ; what begins at a/x (low, high) to u_to
    sta u_from
    stx u_from+1
    sei
    lda #$34
    sta $01
    lda #$80
    sta u_bits
    ldy #0
    sty u_offset+1      ; the first one is 1
    iny
    sty u_offset
    dey
_literals:
    jsr _gamma
-   lda (u_from),y
    sta (u_to),y
    inc u_from
    bne +
    inc u_from+1
+   jsr _next_to
    bne -
    jsr _bit
    bcs _new
    jsr _gamma          ; the same offset
_copy:
    sec
    lda u_to
    sbc u_offset
    sta u_source
    lda u_to+1
    sbc u_offset+1
    sta u_source+1
    ldx u_length        ; most of the bytes come from here
    beq +
    inc u_length+1
+
-   lda (u_source),y
    sta (u_to),y
    iny
    bne +
    inc u_source+1
    inc u_to+1
+   dex
    bne -
    dec u_length+1
    bne -
    tya
    clc
    adc u_to
    sta u_to
    bcc +
    inc u_to+1
+   ldy #0
    jsr _bit
    bcc _literals
_new:
    jsr _gamma
    lda u_length+1
    bne _done
    lda (u_from),y      ; offset = high * 256 + low + 1, and high is 1 less than what came
    inc u_from
    bne +
    inc u_from+1
+   ldx u_length
    dex
    clc
    adc #1
    sta u_offset
    bcc +
    inx
+   stx u_offset+1
    jsr _gamma
    inc u_length
    bne _copy
    inc u_length+1
    bne _copy           ; always
_done:
    lda #$35
    sta $01
    rts
_gamma:
    lda #1
    sta u_length
    sty u_length+1
-   jsr _bit
    bcs +
    jsr _bit
    rol u_length
    rol u_length+1
    jmp -
+   rts
_bit:                   ; -> carry. y stays 0
    asl u_bits
    bne +
    lda (u_from),y      ; the carry is the marker
    inc u_from
    bne _in
    inc u_from+1
_in rol
    sta u_bits
+   rts
_next_to:               ; one byte further -> Z: that was the last one
    inc u_to
    bne +
    inc u_to+1
+   lda u_length
    bne +
    dec u_length+1
+   dec u_length
    lda u_length
    ora u_length+1
    rts

people_in:              ; names and records: people.asm to its place. In the dark; no race runs any more
    jsr dark
    lda #<PEOPLE_AT
    sta u_to
    lda #>PEOPLE_AT
    sta u_to+1
    ldy #0
-   sty cnt
    lda _from_l,y
    ldx _from_h,y
    jsr unpack          ; one behind the other
    ldy cnt
    iny
    cpy #len(PEOPLE_PARTS)
    bne -
    rts
_from_l .byte <PEOPLE_PARTS
_from_h .byte >PEOPLE_PARTS

load_track:             ; track -> its characters, tables and map
    lda #<CHARS
    sta u_to
    lda #>CHARS
    sta u_to+1
    ldy track
    ldx _track_h,y
    lda _track_l,y
    jsr unpack
    lda #<MAP
    sta u_to
    lda #>MAP
    sta u_to+1
    ldy track
    ldx _map_h,y
    lda _map_l,y
    jsr unpack
    lda #0              ; points on the road, marks in the ice, waves: about 1 of 6 characters, at random
    sta ptr
    lda #>MAP
    sta ptr+1
_page:
    lda #46
    sta cnt
_one:
    jsr random
    tay
    lda (ptr),y
    beq _road
    cmp #C_PLAIN_ICE
    beq _ice
    cmp #C_PLAIN_WATER
    bne _next
    tya
    and #127
    cmp #127
    beq _next
    iny
    lda (ptr),y
    cmp #C_PLAIN_WATER
    bne _next
    lda #C_PLAIN_WATER + 2      ; a wave has two
    sta (ptr),y
    dey
    lda #C_PLAIN_WATER + 1
    bne _put            ; always
_road:
    lda cnt
    lsr
    and #3
    adc #1
    cmp #5
    bcc _put
    lda #1
    bne _put            ; always
_ice:
    lda cnt
    and #1
    adc #C_PLAIN_ICE    ; the carry is set
_put:
    sta (ptr),y
_next:
    dec cnt
    bne _one
    inc ptr+1
    lda ptr+1
    cmp #>MAP + $4000
    bne _page
    rts
_track_l .byte <track_1, <track_2, <track_3, <track_4
_track_h .byte >track_1, >track_2, >track_3, >track_4
_map_l  .byte <map_1, <map_2, <map_3, <map_4
_map_h  .byte >map_1, >map_2, >map_3, >map_4
