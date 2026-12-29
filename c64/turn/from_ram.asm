; The map without a REU: the C64 looks for the character of each of the 39 x 16 cells itself, in a second screen while the first one is seen.
; How it works and what the tables are: turn/gen_ram.py (picture() there is the model, turn/test_ram.py compares).
;
; One row is one run through "row_code": 39 pieces of code (ONE bytes), for each column one, from the middle to both sides:
;       ldy #place in the row of the world, lda (pointer),y: a character, or an edge: then look for its character;  sta screen,x
; The pointers (one for each row of the world that the row of the screen can touch) are set for each row; which column uses which pointer and place depends on the angle only,
; so "turned" writes that into the code when the angle has changed.
ONE     = 30
BESIDE  = 19            ; columns on each side of the middle one
MANY    = 2 * BESIDE + 1
MARGIN  = 192           ; from here on a place in the row is below 0

    .virtual zp_mine
what    .byte ?
near_row .word ?
at_u    .byte ?         ; the entry of the left upper corner, so to speak: less than all
at_v    .byte ?
row     .byte ?
draw_to .byte ?         ; the upper half of the address of the screen
acc_u   .word ?
acc_v   .word ?
by_u    .word ?
by_v    .word ?
offset_u .byte ?
offset_v .byte ?
turned_by .byte ?
class   .byte ?
both_u  .byte ?         ; the places of two columns on both sides together
both_v  .byte ?
fine_x  .byte ?
fine_y  .byte ?
next_x  .byte ?
next_y  .byte ?
pointers .fill 2 * MANY
    .endv

    .virtual $0200
row_u   .fill 16
row_v   .fill 16
row_near_lo .fill 16
row_near_hi .fill 16
    .endv

map_on:
    lda #((SCREEN & $3fff) >> 6) | ((CHARS & $3fff) >> 10)
    sta make_sc
    rts

; ---- the code of a row (it lies behind the pictures); the numbers in it come from "turned" and new_page
make_row .macro
    .for c in list(range(BESIDE, -1, -1)) .. list(range(BESIDE + 1, MANY))
    ldy #0              ; + 1
    lda (pointers),y    ; + 3
    bpl +
    sta what
    ldy #128            ; + 9: how far
    lda (pointers),y    ; + 11
    ldy what
    clc
    adc $ffff,y         ; + 16: nearer because of the column
    adc (near_row),y    ; and of the row
    lsr
    sta * + 5
    lda $ff00,y         ; + 25: the turning; the page
+   sta $ff00 + c,x     ; + 29: the page of the screen
    .endfor
    jmp row_done
    .cerror * - row_code != ONE * MANY + 3
    .endm

show_map:               ; it is there already
    rts

; ---- a = the angle -> make_x, make_y, make_sx, make_sy, make_sm, and the picture in the screen that is not seen
find_place:
    cmp angle
    beq +
    sta angle
    jsr turned
+   jsr anchor
    lda make_sc         ; the other screen
    eor #((SCREEN ^ SCREEN_2) & $3fff) >> 6
    sta make_sc
    ldx #>SCREEN
    and #((SCREEN ^ SCREEN_2) & $3fff) >> 6
    beq +
    ldx #>SCREEN_2
+   stx draw_to
    ; ---- the rows
    lda #0
    sta row
new_page:
    ldx draw_to
    .for k = 0, k < MANY, k += 1
    stx row_code + ONE * k + 29
    .endfor
    inc draw_to
new_row:
    ldx row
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
fill_to = * + 1
    jmp fill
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
go_row ldx row
    lda row_offset,x
    tax
    jmp row_code
row_done:
    ldx row
    inx
    stx row
    cpx #16
    beq +
    lda row_offset,x       ; 40 * row = the lower half; a new page?
    cmp row_offset - 1,x
    bcs new_row
    jmp new_page
+   rts
row_offset .byte <(40 * range(16))
last_pointer .byte 0

add .macro              ; next = fine + or - the table
    ldx angle
    .if \2
    clc
    .else
    sec
    .endif
    lda \1
    .if \2
    adc \3,x
    .else
    sbc \3,x
    .endif
    .endm
neighbour .macro        ; is the entry beside it (\5: 1 one more, 0 one less, of \6) better?
    #add fine_x, \1, \2
    bvs +
    sta next_x
    #add fine_y, \3, \4
    bvs +
    sta next_y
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
    lda px+1            ; -128 to 127: 1/256 entry
    eor #$80
    sta wd
    lda py+1
    eor #$80
    sta wd+1
    clc
    lda px+2
    adc #64
    sta at_u
    clc
    lda py+2
    adc #64
    sta at_v
    ldx angle
    lda wd+1
    ldy t_cos,x
    jsr times
    sta fine_x
    ldx angle
    lda wd
    ldy t_sin,x
    jsr times
    sta wb
    sec
    lda fine_x
    sbc wb
    sta fine_x
    ldx angle
    lda wd
    ldy t_lcos,x
    jsr times
    sta fine_y
    ldx angle
    lda wd+1
    ldy t_lsin,x
    jsr times
    clc
    adc fine_y
    eor #$ff
    clc
    adc #1
    sta fine_y
    lda fine_x
    sta next_x
    lda fine_y
    sta next_y
    jsr good
    bcc found
    #neighbour 1, t_sin, 1, t_lcos, 1, at_u
    #neighbour 0, t_sin, 0, t_lcos, 0, at_u
    #neighbour 0, t_cos, 1, t_lsin, 1, at_v
    #neighbour 1, t_cos, 0, t_lsin, 0, at_v
    lda fine_x          ; none: as near as possible
    sta next_x
    lda fine_y
    sta next_y
found:
    lda next_x
    jsr to_scroll
    ora #$10
    sta make_x
    lda next_y
    jsr to_scroll
    sta make_y
    lda #24 + 8 * BESIDE + 8 - 12
    sta make_sx
    lda #48 + 8 * 11 + 8 - 11
    sta make_sy
    lda #0
    sta make_sm
    sec
    lda at_u
    sbc offset_u
    sta at_u
    sec
    lda at_v
    sbc offset_v
    sta at_v
    rts
good:                  ; carry clear: next_x and next_y are -56 to 71 both
    lda next_x
    clc
    adc #56
    bmi +
    lda next_y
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

times:                  ; a * y / 256, both with sign -> a, rounded down
    sta wc
    sty wc+1
    #mul
    lda wa+1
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
turned:
    ldx angle
    lda off_u,x
    sta offset_u
    lda off_v,x
    sta offset_v
    lda t_rot,x
    sta turned_by
    lda su_lo,x
    sta by_u
    lda su_hi,x
    sta by_u+1
    lda sv_lo,x
    sta by_v
    lda sv_hi,x
    sta by_v+1
    lda offset_v        ; so many pointers: 2 * offset_v + 1
    asl
    asl
    sta last_pointer
    lsr
    eor #$ff
    clc
    adc #MANY           ; so many less
    sta wa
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
    sta both_v
    lda near_lo + 24
    sta row_code + 16
    lda near_hi + 24
    sta row_code + 17
    lda turned_by
    sta row_code + 25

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
    eor #$ff
    sec
    adc both_v
    sta LEFT + 3,x
    sta LEFT + 11,x
    #class_here
    lda near_lo,y
    sta RIGHT + 16,x
    lda near_hi,y
    sta RIGHT + 17,x
    lda other_lo,y
    sta LEFT + 16,x
    lda other_hi,y
    sta LEFT + 17,x
    lda turned_by
    sta RIGHT + 25,x
    sta LEFT + 25,x
    .if \2 > 1
    txa
    clc
    adc #ONE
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
    ldx angle
    lda tu_lo,x
    sta by_u
    lda tu_hi,x
    sta by_u+1
    lda tv_lo,x
    sta by_v
    lda tv_hi,x
    sta by_v+1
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
    lda other_lo,y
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
ground_at:              ; the places at x and y (zero page) -> a and "tile": 0 road, 1 snow, 2 a pad, 3 a ramp, 6 the sea
    lda 1,x             ; the rest first: the class
    stx wa
    tax
    lda of_seven,x
    ldx $0001,y
    clc
    adc of_49,x
    sta class
    ldx wa
    lda $0002,y
    clc
    adc #64
    tay
    lda page_of,y
    sta wb+1
    lda #0
    sta wb
    lda 2,x
    clc
    adc #64
    tay
    lda (wb),y
    bmi _edge
    tax
    lda ground_of,x
    sta tile
    rts
_edge:
    sta what
    tya
    ora #128
    tay
    lda (wb),y
    sta cnt
    ldx class
    lda near_lo,x
    sta wb
    lda near_hi,x
    sta wb+1
    ldy what
    clc
    lda (wb),y
    adc cnt
    ldx #0
    cpy #192
    bcs +
    cmp #ROAD_TO        ; the kerb is road
    bcc _is
    inx
    bne _is
+   cmp #SNOW_TO
    ldx #1
    bcc _is
    ldx #6
_is stx tile
    txa
    rts

progress_at:
    lda py+2            ; 32 x 32 places
    clc
    adc #64
    lsr
    lsr
    sta wa
    lda #0
    lsr wa
    ror
    lsr wa
    ror
    lsr wa
    ror
    sta wb
    lda px+2
    clc
    adc #64
    lsr
    lsr
    ora wb
    tay
    lda wa
    clc
    adc #>WAY_AT
    sta wa+1
    lda #0
    sta wa
    lda (wa),y
    rts

of_seven .byte range(256) * 7 >> 8
of_49   .byte 7 * (range(256) * 7 >> 8)
