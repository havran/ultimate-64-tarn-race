; The map that turns: the C64 looks for the character of each of the 39 x 16 cells itself, in a second screen while the first one is seen.
; How it works and what the tables are: turn/gen_ram.py (picture() there is the model, spin/test_view.py compares). The first version of this file: turn/from_ram.asm.
;
; One row is one run through "row_code": 39 pieces of code (ONE bytes), for each column one, from the middle to both sides:
;       ldy #place in the row of the world, lda (pointer),y: a character, or an edge: then look for its character;  sta screen,x
; The pointers (one for each row of the world that the row of the screen can touch) are set for each row; which column uses which pointer and place depends on the angle only,
; so "turned" writes that into the code when the angle has changed.
; All of it needs $01 = $34: the map lies under the I/O too.

ONE     = 28
BESIDE  = 19            ; columns on each side of the middle one
MANY    = 2 * BESIDE + 1
MARGIN  = 192           ; from here on a place in the row is below 0
NOT_YET = 190           ; no row of the world has this number
EARLY   = 6             ; so many rows are ready: the picture may be shown from the next frame on, the others come before the beam does (spin/test_vice.py)
EARLY_60 = 8            ; and on NTSC, where a frame is shorter

; ---- the code of a row; the numbers in it come from "turned" and new_page
make_row .macro
    .for c in list(range(BESIDE, -1, -1)) .. list(range(BESIDE + 1, MANY))
    ldy #0              ; + 1
    lda (pointers),y    ; + 3
    bpl +
    sta what
    ldy #128            ; + 9: how far
    lda (pointers),y    ; + 11
    ldy what
    adc $ffff,y         ; + 15: nearer because of the column; the carry is always clear
    adc (near_row),y    ; and of the row
    sta * + 5
    lda $ff00,y         ; + 23: the turning; the page
+   sta $ff00 + c,x     ; + 27: the page of the screen
    .endfor
    jmp row_done
    .cerror * - row_code != ONE * MANY + 3
    .endm


; ---- the picture in the screen that is not seen: other_screen first
other_screen:
    lda draw_to
    eor #>(SCREEN_A ^ SCREEN_B)
    sta draw_to
    ora #3
    sta sprite_block + 2    ; the pictures of the sprites (things.asm)
    lda draw_to
    lsr                 ; $40 -> $02, $44 -> $12
    lsr
    and #1
    beq +
    lda #((SCREEN_A ^ SCREEN_B) & $3fff) >> 6
+   ora #((SCREEN_A & $3fff) >> 6) | ((CHARS & $3fff) >> 10)
    sta next_d018
    lda make_d016
    sta next_d016
    lda make_d011
    sta next_d011
    rts

draw:
    lda draw_to
    sta page_to
    lda #NOT_YET
    sta last_v
    lda #0
    sta row
    lda #EARLY
    sta pause
new_page:
    ldx page_to
    .for k = 0, k < MANY, k += 1
    stx row_code + ONE * k + 27
    .endfor
    inc page_to
new_row:
    ldx row
on_with_it:
    lda row_near_lo,x
    sta near_row
    lda row_near_hi,x
    sta near_row+1
    clc
    lda at_v
    adc row_v,x
    tay
    clc
    lda at_u
    adc row_u,x
    tax
    cpy last_v          ; the same row of the world as for the row above: only the lower halves
    beq same_row
all_of_them:
    sty last_v
fill_to = * + 1
    jmp fill
same_row:
    cpx #MARGIN
    bcs all_of_them
fill_lo_to = * + 1
    jmp fill_lo
fill:
    .for k = MANY - 1, k >= 0, k -= 1
    lda page_of + k,y
    sta pointers + 2 * k + 1
    stx pointers + 2 * k
    .endfor
    cpx #MARGIN
    bcc go_row
    ldx last_pointer    ; it begins to the left of the world
-   dec pointers + 1,x
    dex
    dex
    bpl -
    lda #NOT_YET
    sta last_v
    bne go_row          ; always
fill_lo:
    .for k = MANY - 1, k >= 0, k -= 1
    stx pointers + 2 * k
    .endfor
go_row:
    ldx row
    lda row_offset,x
    tax
    clc
    jmp row_code
row_done:
    ldx row
    inx
    stx row
    cpx pause
    bne on_with_it
    ldy pauses,x        ; the next one
    sty pause
    cpx ready_at
    bne +
    inc ready
+   cpx #7
    beq new_page
    cpx #13
    beq new_page
    cpx #MAP_ROWS
    bne on_with_it
    rts
pauses = * - EARLY      ; behind EARLY rows the picture is ready, at 7 and 13 a new page begins in the screen
    .byte 7, EARLY_60, 13, 13, 13, 13, 13, MAP_ROWS, MAP_ROWS, MAP_ROWS, MAP_ROWS
    .cerror EARLY != 6 || EARLY_60 != 8
row_offset .byte <(40 * range(MAP_ROWS))
last_pointer .byte 0

add .macro              ; next = fine + or - what belongs to the angle
    .if \2
    clc
    .else
    sec
    .endif
    lda \1
    .if \2
    adc \3
    .else
    sbc \3
    .endif
    .endm
neighbour .macro        ; is the entry beside it (\5: 1 one more, 0 one less, of \6) better?
    #add fine_x, \1, \2
    bvs +
    sta near_x
    #add fine_y, \3, \4
    bvs +
    sta near_y
    jsr good
    bcs +
    .if \5
    inc \6
    .else
    dec \6
    .endif
    jmp found
+
    .endm

; ---- the entry nearest to us whose cell can be put there with the fine scrolling
anchor:
    lda px_l            ; an entry is 8 texels, 512 of our numbers
    sta wa
    lda px_h
    lsr
    sta at_u
    lda wa
    ror
    eor #$80
    sta wd              ; -128 to 127: 1/256 entry
    lda py_h
    lsr
    sta at_v
    lda py_l
    ror
    eor #$80
    sta wd+1
    lda wd+1
    ldy cos_a
    jsr part_of
    sta fine_x
    lda wd
    ldy sin_a
    jsr part_of
    sta wb
    sec
    lda fine_x
    sbc wb
    sta fine_x
    lda wd
    ldy lcos_a
    jsr part_of
    sta fine_y
    lda wd+1
    ldy lsin_a
    jsr part_of
    clc
    adc fine_y
    eor #$ff
    clc
    adc #1
    sta fine_y
    lda fine_x
    sta near_x
    lda fine_y
    sta near_y
    jsr good
    bcc found
    #neighbour 1, sin_a, 1, lcos_a, 1, at_u
    #neighbour 0, sin_a, 0, lcos_a, 0, at_u
    #neighbour 0, cos_a, 1, lsin_a, 1, at_v
    #neighbour 1, cos_a, 0, lsin_a, 0, at_v
    lda fine_x          ; none: as near as possible
    sta near_x
    lda fine_y
    sta near_y
found:
    lda near_x
    jsr to_scroll
    ora #$10
    sta make_d016
    lda near_y
    jsr to_scroll
    bne +               ; never 0: line 176 would begin a row of characters and take the time of the CPU, so that "black" (show.asm) would come a line too late now and then. A line too low is better
    lda #1
+   ora #$10
    sta make_d011
    sec
    lda at_u
    sbc offset_u
    sta at_u
    sec
    lda at_v
    sbc offset_v
    sta at_v
    rts
good:                  ; carry clear: near_x and near_y are -56 to 71 both
    lda near_x
    clc
    adc #56
    bmi +
    lda near_y
    clc
    adc #56
    asl                 ; bit 7
    rts
+   sec
    rts
to_scroll:                ; (71 - a) / 16, 0 to 7
    sta wb
    sec
    lda #71
    sbc wb
    bvc +
    lda #127
+   bpl +
    lda #0
+   lsr
    lsr
    lsr
    lsr
    rts

part_of:                ; a * y / 256, both with sign -> a, rounded down
    sta wc
    sty wc+1
    #times
    sec
    lda (m1l),y
    sbc (m2l),y
    lda (m1h),y
    sbc (m2h),y
    ldy wc
    bpl +
    sec
    sbc wc+1
+   ldy wc+1
    bpl +
    sec
    sbc wc
+   rts

; ---- a new angle: the places of the columns and rows, and the code for them
sized   .macro          ; what belongs to the angle: table, place in it (x or y), where to, sign (bit 7)
    lda \1,\2
    bit \4
    bpl +
    eor #$ff
    clc
    adc #1
+   sta \3
    .endm
wide    .macro          ; the same with two bytes: table, x or y, by_u or by_v, sign, 0: the lower bit of of_hi, 1: the other one; \6: turned round
    lda \1,\2
    sta \3
    lda of_hi,\2
    .if \5
    lsr
    .else
    and #1
    .endif
    sta \3 + 1
    bit \4
    .if \6
    bmi +
    .else
    bpl +
    .endif
    sec
    lda #0
    sbc \3
    sta \3
    lda #0
    sbc \3 + 1
    sta \3 + 1
+
    .endm
sine_and_cosine .macro  ; x, y: the places of the sine and the cosine in the tables of half a wave, wd: their signs
    lda angle
    sta wd
    and #127
    tax
    lda angle
    clc
    adc #64
    sta wd+1
    and #127
    tay
    .endm
turned:
    #sine_and_cosine
    lda of_off,x
    sta offset_u
    lda of_off,y
    sta offset_v
    #sized of_127, x, sin_a, wd
    #sized of_127, y, cos_a, wd+1
    #sized of_76, x, lsin_a, wd
    #sized of_76, y, lcos_a, wd+1
    #wide of_256, x, by_u, wd, 0, 1
    #wide of_256, y, by_v, wd+1, 0, 0
    lda offset_v        ; so many pointers: 2 * offset_v + 1
    asl
    asl
    sta last_pointer
    lsr
    eor #$ff
    clc
    adc #MANY           ; so many less
    sta wa
    asl
    clc
    adc #<fill_lo       ; 2 bytes each
    sta fill_lo_to
    lda #>fill_lo
    adc #0
    sta fill_lo_to+1
    lda wa
    ldx #>fill
    asl
    asl
    asl
    bcc +
    inx
+   sec
    sbc wa              ; * 7
    bcs +
    dex
+   clc
    adc #<fill
    sta fill_to
    txa
    adc #0
    sta fill_to+1
    lda #128
    sta acc_u
    sta acc_v
    lda offset_u        ; the column in the middle
    sta row_code + 1
    sta acc_u+1
    ora #128
    sta row_code + 9
    asl
    sta both_u
    lda offset_v
    sta acc_v+1
    asl
    adc #pointers
    sta row_code + 3
    sta row_code + 11
    asl                 ; the left one is this less the right one
    ora #1              ; and 1 more: "columns" adds it with the carry clear
    sta both_v
    lda near_lo + 24
    sta row_code + 15
    lda near_hi + 24
    sta row_code + 16
    lda angle           ; the edges have 32 directions
    clc
    adc #4
    lsr
    lsr
    lsr
    eor #$ff
    clc
    adc #1
    and #31
    cmp turned_by
    beq +
    sta turned_by
    jsr turn_edges
+
columns .macro          ; \1: the first one (1 is beside the middle), \2: so many
RIGHT = row_code + ONE * (\1 + BESIDE)
LEFT  = row_code + ONE * \1
    ldx #0
_next:
    clc
    lda acc_u
    adc by_u
    sta acc_u
    lda acc_u+1
    adc by_u+1
    sta acc_u+1
    sta RIGHT + 1,x
    ora #128
    sta RIGHT + 9,x
    sec
    lda both_u
    sbc acc_u+1
    sta LEFT + 1,x
    ora #128
    sta LEFT + 9,x
    clc
    lda acc_v
    adc by_v
    sta acc_v
    lda acc_v+1
    adc by_v+1
    sta acc_v+1
    asl
    adc #pointers
    sta RIGHT + 3,x
    sta RIGHT + 11,x
    eor #$ff            ; the carry is clear
    adc both_v
    sta LEFT + 3,x
    sta LEFT + 11,x
    #class_here
    lda near_lo,y
    sta RIGHT + 15,x
    sta LEFT + 15,x
    lda near_hi,y
    sta RIGHT + 16,x
    lda other_hi,y
    sta LEFT + 16,x
    .if \2 > 1
    txa
    adc #ONE            ; the carry is clear: class_here
    tax
    cpx #ONE * \2
    beq +
    jmp _next
+
    .endif
    .endm
class_here .macro       ; -> y
    ldy acc_u
    lda of_seven,y
    ldy acc_v
    clc
    adc of_49,y
    tay
    .endm

    #columns 1, 8
    #columns 9, 8
    #columns 17, 3

    ; ---- the rows
    #sine_and_cosine
    #wide of_427, y, by_u, wd+1, 1, 1
    #wide of_427, x, by_v, wd, 1, 1
    lda #0
    sta acc_u+1
    sta acc_v+1
    sta row_u + 11
    sta row_v + 11
    lda #128
    sta acc_u
    sta acc_v
    lda near_lo + 24
    sta row_near_lo + 11
    lda near_hi + 24
    sta row_near_hi + 11
    ldx #1
_down:                  ; 12 to 15 and 10 to 7 ...
    #one_row
    lda acc_u+1
    sta row_u + 11,x
    lda acc_v+1
    sta row_v + 11,x
    lda near_lo,y
    sta row_near_lo + 11,x
    lda near_hi,y
    sta row_near_hi + 11,x
    jsr _above
    cpx #5
    bne _down
_up:                    ; ... 6 to 0
    #one_row
    jsr _above
    cpx #12
    bne _up
    rts
one_row .macro
    clc
    lda acc_u
    adc by_u
    sta acc_u
    lda acc_u+1
    adc by_u+1
    sta acc_u+1
    clc
    lda acc_v
    adc by_v
    sta acc_v
    lda acc_v+1
    adc by_v+1
    sta acc_v+1
    #class_here
    .endm
_above:                 ; row 11 - x, the other way; x + 1
    stx row
    txa
    eor #$ff
    clc
    adc #12
    tax
    lda near_lo,y
    sta row_near_lo,x
    lda other_hi,y
    sta row_near_hi,x
    sec
    lda #0
    sbc acc_u+1
    sta row_u,x
    sec
    lda #0
    sbc acc_v+1
    sta row_v,x
    ldx row
    inx
    rts

; ---- what is below us
below:                  ; -> tile: K_..., surface: K_ROAD, K_SNOW, K_WATER
    lda px_l
    sta wa
    lda px_h
    lsr
    sta wb              ; the entry,
    ror wa              ; the rest in 1/256
    lda py_l
    sta wa+1
    lda py_h
    lsr
    tax
    ror wa+1
    lda page_of,x
    sta ptr+1
    lda #0
    sta ptr
    ldy wb
    lda (ptr),y
    bmi _edge
    tay
    lda kinds,y
    sta tile
    cmp #K_PAD
    bcc +
    lda #K_ROAD
+   sta surface
    rts
_edge:
    sta what
    tya
    ora #128
    tay
    lda (ptr),y         ; how far
    sta cnt
    ldy wa
    lda of_seven,y
    ldy wa+1
    clc
    adc of_49,y
    tax
    lda near_lo,x
    sta ptr
    lda near_hi,x
    sta ptr+1
    ldy what
    clc
    lda (ptr),y
    adc cnt
    ldx #K_ROAD
    cpy #192
    bcs _shore
    cmp #ROAD_TO        ; the kerb is road
    bcc _is
    inx                 ; K_SNOW
    bne _is             ; always
_shore:
    cmp #SNOW_TO
    ldx #K_SNOW
    bcc _is
    inx                 ; K_WATER
_is stx surface
    lda #K_MIXED
    sta tile
    rts

of_seven .byte range(256) * 7 >> 8
of_49   .byte 7 * (range(256) * 7 >> 8)
