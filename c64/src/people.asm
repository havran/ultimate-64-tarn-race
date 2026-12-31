; Who plays here, and the best of everybody: the names, the list (key N in the title), a new name, and the file in the memory of an Ultimate. It is the same file as that of the
; 3D race (../../src/book.asm says what stands where), so a name that was given there is here too, and the other way round. Without an Ultimate all of it is lost when one switches off.
; Both 2D races have this. It stands beside the title and is gone in a race: tools/people.py assembles it, src/main.asm keeps it packed, spin/cart.asm loads it with the title and the table.
; What a race must not lose is at BOOK: the first 64 bytes of the file (mark, who, names), behind them the section of this race.
; game.inc has the labels of the race, SECTION and BOOK.

    .include "game.inc"
    .weak
DISK    = 0             ; 1: for the disk (../disk): without the Command Interface of an Ultimate the file is a part of it
    .endweak
    .enc "race"
    .cdef "09", 0
    .cdef "  ", 10
    .cdef "AZ", 11
    .cdef "::", 37
    .cdef "..", 38
    .cdef "//", 39
    .cdef "!!", 40
    .cdef "--", 41
    .cdef "++", 44
    .enc "ascii"
    .cdef " ~", 32
    .enc "race"

PEOPLE  = 7             ; 0 is a guest without a name
FILE    = $8c00         ; all of the file: only while it is read or written
F_WHO   = 4             ; $ff: nobody was asked yet
F_NAMES = 8
F_LAPS  = $40           ; of the 3D race; $70 bytes behind it the race from above, behind that the one that turns, then the one in 3D for a plain C64
WHO     = BOOK + F_WHO
NAMES   = BOOK + F_NAMES
LAPS    = BOOK + 64     ; 1/100, seconds, minutes ($ff: none) for each of them, that for each track
CUPS    = LAPS + 3 * PEOPLE * TRACKS    ; the most points
LEVELS  = CUPS + PEOPLE ; "level" for each of them
OWN     = LEVELS + PEOPLE - LAPS
UCI_CONTROL = $df1c     ; the Command Interface
UCI_DATA    = $df1d     ; reads $c9 when it is there
UCI_ANSWER  = $df1e
BLANK   = 10
K_DELETE = $80
K_RETURN = $81

print .macro            ; as in title.asm
    lda #<\1
    ldx #>\1
    jsr print_it
    .endm
at .macro
    .word SCREEN_A + 40 * \1 + \2
    .byte \3
    .endm

* = PEOPLE_AT
    jmp before
    jmp list
    jmp lap
    jmp cup_over
    jmp save
    jmp record_of
record  .fill 11        ; of a track: the best lap and whose it is
    .cerror record != RECORD

before:                 ; before each title: is all there, who drives?
    lda BOOK
    cmp #$54
    beq _here
    jsr read
    .if DISK
    lda #$7f            ; RESTORE again
    sta $dd0d
    lda $dd0d
    .endif
    ldx #63
-   lda FILE,x
    sta BOOK,x
    dex
    bpl -
    ldx #OWN - 1
-   lda FILE + SECTION,x
    sta LAPS,x
    dex
    bpl -
    ldx #3 * PEOPLE * TRACKS - 3        ; a file from before there was this section has 0:00.00 there
-   lda LAPS,x
    ora LAPS + 1,x
    ora LAPS + 2,x
    bne +
    lda #$ff
    sta LAPS,x
    sta LAPS + 1,x
    sta LAPS + 2,x
+   dex
    dex
    dex
    bpl -
_here:
    lda WHO
    bpl driver
    inc WHO             ; $ff -> 0
    jsr is_there
    bne driver          ; a name would be lost: it does not ask
    jsr ask
    stx WHO
    jsr write
driver:                 ; the rivals are as fast as when he played last; his name for the table
    ldx WHO
    lda LEVELS,x
    sta level
names_out:
    ldy #7
    lda WHO
    beq _you
    asl
    asl
    asl
    ora #7
    tax
-   lda NAMES,x
    sta names,y
    dex
    dey
    bpl -
    rts
_you:
-   lda you,y
    sta names,y
    dey
    bpl -
    rts
you     .text "YOU     "
changed .byte 0

; ---- after a race
lap:                    ; "best" is our best lap on "track". -> fresh, and as record_of
    ldx track
    jsr record_of
    jsr better
    lda #0
    rol
    eor #1
    sta fresh
    ldx track
    lda WHO
    jsr lap_of
    jsr better
    bcs +
    ldx #0
-   lda best,x
    sta LAPS,y
    iny
    inx
    cpx #3
    bne -
    inc changed
+   jsr names_out
    ldx track
record_of:              ; x = track -> record; y: where it stands in LAPS. x = TRACKS: the most points in the cup and whose they are
    cpx #TRACKS
    beq _cup
    lda first_of,x
    sta wa
    tay                 ; y: the best one so far, x: the others
    tax
    lda #PEOPLE - 1
    sta cnt
_next:
    inx
    inx
    inx
    lda LAPS,x
    cmp LAPS,y
    lda LAPS + 1,x
    sbc LAPS + 1,y
    lda LAPS + 2,x
    sbc LAPS + 2,y
    bcs +
    txa
    tay
+   dec cnt
    bne _next
    lda LAPS,y
    sta record
    lda LAPS + 1,y
    sta record + 1
    lda LAPS + 2,y
    sta record + 2
    sty wb
    tya
    sec
    sbc wa
    ldx #$ff            ; it stands 3 behind for each
-   inx
    sbc #3
    bcs -
_name:
    txa
    asl
    asl
    asl
    tax
    ldy #0
-   lda NAMES,x
    sta record + 3,y
    inx
    iny
    cpy #8
    bne -
    ldy wb
    rts
_cup:
    ldx #0              ; the best one
    ldy #PEOPLE - 1
-   lda CUPS,x
    cmp CUPS,y
    bcs +
    tya
    tax
+   dey
    bne -
    lda CUPS,x
    sta record
    jmp _name
better:                 ; -> carry clear: "best" is better than the one at y
    lda best
    cmp LAPS,y
    lda best + 1
    sbc LAPS + 1,y
    lda best + 2
    sbc LAPS + 2,y
    rts
lap_of:                 ; x = track, a = who -> y: where in LAPS
    sta wa
    asl
    adc wa              ; the carry is clear
    adc first_of,x
    tay
    rts
first_of .byte 3 * PEOPLE * range(TRACKS)

cup_over:               ; the most points that he ever had?
    ldx WHO
    lda points
    cmp CUPS,x
    bcc +
    beq +
    sta CUPS,x
    inc changed
+
; ---- the file
save:                   ; what is new, if anything is
    ldx WHO
    lda level
    cmp LEVELS,x
    beq +
    sta LEVELS,x
    inc changed
+   lda changed
    bne write
    rts
write:
    jsr is_there
    bne _r
    sta changed         ; a = 0
    .if DISK
    ldx $dbc0+14        ; it takes 3 s: no word about fire in the last line until then
    stx hint
    jsr show_hint       ; black
    jsr no_nmi
    .else
    sta $dd05           ; no RESTORE now: an NMI that nobody takes back keeps all others away
    lda #2
    sta $dd04
    lda #$81
    sta $dd0d
    lda #$19
    sta $dd0e
    .endif
    jsr read            ; what the other races have there stays
    ldx #63
-   lda BOOK,x
    sta FILE,x
    dex
    bpl -
    ldx #OWN - 1
-   lda LAPS,x
    sta FILE + SECTION,x
    dex
    bpl -
    ldx #PEOPLE - 1     ; and nothing of those who were removed
_one:
    stx who
    txa
    asl
    asl
    asl
    tay
    lda FILE + F_NAMES,y
    cmp #BLANK
    bne _stays
    ldx #3
-   lda _sections_l,x
    ldy _sections_h,x
    jsr wipe
    dex
    bpl -
_stays:
    ldx who
    dex
    bne _one
    .if DISK
    jsr uci
    beq +
    jsr write_disk
    jmp _free
+
    .endif
    ldy #to_write - commands
    jsr send
    ldy #put - commands
    jsr words
    ldy #0
-   lda FILE,y
    sta UCI_DATA
    iny
    bne -
-   lda FILE + 256,y
    sta UCI_DATA
    iny
    bne -
    jsr push
    ldy #close - commands
    jsr send
_free:
    .if DISK
    lda hint
    jsr show_hint
    .endif
    lda #$7f
    sta $dd0d
    lda $dd0d
_r  rts
_sections_l .byte <(FILE + F_LAPS), <(FILE + F_LAPS + $70), <(FILE + F_LAPS + $e0), <(FILE + F_LAPS + $150)
_sections_h .byte >(FILE + F_LAPS), >(FILE + F_LAPS + $70), >(FILE + F_LAPS + $e0), >(FILE + F_LAPS + $150)

wipe:                   ; who, ay = the laps of a section: there is nothing of him any more. x stays
    sta ptr
    sty ptr+1
    lda who
    asl
    adc who             ; the carry is clear
    tay
    lda #TRACKS
    sta cnt
-   lda #$ff
    sta (ptr),y
    iny
    sta (ptr),y
    iny
    sta (ptr),y
    tya
    clc
    adc #3 * PEOPLE - 2
    tay
    dec cnt
    bne -
    lda who
    adc #CUPS - LAPS    ; the carry is clear
    tay
    lda #0
    sta (ptr),y
    tya
    adc #PEOPLE
    tay
    lda #0
    sta (ptr),y
    rts

is_there:               ; is there a place for the file? -> z, then a = 0
    .if DISK
    lda #0
    rts
    .endif
uci:                    ; the Command Interface? -> z, then a = 0
    lda UCI_DATA
    cmp #$c9
    bne +
    lda UCI_DATA
    eor #$c9
+   rts

read:                   ; -> FILE; a new one, if there is none
    .if DISK
    jsr uci
    beq +
    jsr read_disk
    jmp _all
+
    .else
    jsr is_there
    bne new
    .endif
    ldy #to_read - commands
    jsr send
    ldy #get - commands
    jsr send
    ldy #close - commands
    jsr send
_all:
    ldx #3
-   lda FILE,x
    cmp mark,x
    bne new
    lda FILE + 508,x
    cmp mark,x
    bne new
    dex
    bpl -
    rts
new:
    ldx #0
    txa
-   sta FILE,x
    sta FILE + 256,x
    inx
    bne -
    ldx #8 * PEOPLE - 1
    lda #BLANK
-   sta FILE + F_NAMES,x
    dex
    bpl -
    stx FILE + F_WHO
    ldx #3 * PEOPLE * TRACKS - 1
    lda #$ff
-   sta FILE + F_LAPS,x
    sta FILE + F_LAPS + $70,x
    sta FILE + F_LAPS + $e0,x
    sta FILE + F_LAPS + $150,x
    dex
    bpl -
    ldx #3
-   lda mark,x
    sta FILE,x
    sta FILE + 508,x
    dex
    bpl -
    rts

    .if DISK
; ---- the file on the disk: two sectors with 254 bytes each. The last 4 bytes of it are not there: they are the first 4 again
wake:                   ; a = what the drive should do (../disk/drive.asm)
    pha
    jsr no_nmi
    lda #0
    sta $d031           ; 1 MHz
    sta ptr
    lda #>FILE
    sta ptr+1
    jsr drive_wake
    ldy #0
    ldx #2
-   jsr from_drive      ; the loader: not now
    iny
    bne -
    dex
    bne -
    jsr drive_quiet
    pla
    jsr to_drive
    ldx #2              ; sectors
    ldy #0
    rts
read_disk:
    lda #PART_NAMES
    jsr wake
_sector:
    jsr drive_ready
    jsr from_drive      ; so many come: 254
-   jsr from_drive
    sta (ptr),y
    iny
    cpy #254
    bne -
    jsr sector_done
    bne _sector
    jsr drive_quiet
    ldx #3
-   lda FILE,x
    sta FILE + 508,x
    dex
    bpl -
    rts
write_disk:
    lda #PART_NAMES + $80
    jsr wake
_sector:
    jsr drive_quiet
-   lda (ptr),y
    jsr to_drive
    iny
    cpy #254
    bne -
    jsr sector_done
    bne _sector
    jmp drive_quiet     ; until it is written
show_hint:              ; a = the colour of the last line
    ldx #39
-   sta $dbc0,x
    dex
    bpl -
    rts
hint .byte 0
no_nmi:                 ; no RESTORE now: an NMI that nobody takes back keeps all others away
    lda #0
    sta $dd05
    lda #2
    sta $dd04
    lda #$81
    sta $dd0d
    lda #$19
    sta $dd0e
    rts
sector_done:            ; -> z: that was the last one
    tya
    clc
    adc ptr
    sta ptr
    bcc +
    inc ptr+1
+   ldy #0
    dex
    rts
    .if TURNING         ; there the race itself has no room for it
    .include "../disk/put.asm"
    .endif
    .endif

words:                  ; y = a command: to the Ultimate
-   lda commands,y
    bmi +
    sta UCI_DATA
    iny
    bne -               ; always
+   rts
send:
    jsr words
push:                   ; go. Waits for the answer; what comes is written to FILE
    lda #1
    sta UCI_CONTROL
    ldx #200            ; frames, at most
_wait:
    lda UCI_CONTROL
    and #$30
    cmp #$20
    beq _there
    bit $d011
    bpl _wait
-   bit $d011
    bmi -
    dex
    bne _wait
    lda #4              ; no answer
    sta UCI_CONTROL
    rts
_there:
    lda #>FILE
    sta ptr+1
    ldy #0
    sty ptr
-   bit UCI_CONTROL
    bpl _all
    lda UCI_ANSWER
    sta (ptr),y
    iny
    bne -
    inc ptr+1
    bne -               ; always
_all:
    lda #2
    sta UCI_CONTROL
    ldy #0
-   lda UCI_CONTROL
    and #$32
    beq +
    iny
    bne -
+   rts
    .enc "ascii"
mark    .text "TRN1"
commands
to_read .byte 1, 2, 1
    .text "/Flash/tarnrace.sav"
    .byte $ff
to_write .byte 1, 2, $0a
    .text "/Flash/tarnrace.sav"
    .byte $ff
get     .byte 1, 4, 0, 2, $ff
put     .byte 1, 5, 0, 0, $ff
close   .byte 1, 3, $ff
    .enc "race"

; ---- the stick and the keyboard
input:                  ; a frame later -> press; key: what is pressed just now; a, moved: the stick: up 1, down 2, left 4, right 8, just now or held for some time, then every fifth frame
    jsr next_frame
    inc beat
    jsr read_joy
    lda #$ff
    sta key
    sta $dc00
    lda $dc01
    cmp #$ff            ; the other joystick is on these lines too
    bne _back
    ldx #7
    lda #$7f
-   sta wa
    sta $dc00
    lda $dc01
    ora _shifts,x
    cmp #$ff
    bne _found
    lda wa
    sec
    ror
    dex
    bpl -
    stx old_key         ; nothing
    bmi _back           ; always
_found:
    ldy #8
-   dey
    asl
    bcs -
    sty wa
    txa
    asl
    asl
    asl
    ora wa
    cmp old_key
    beq _back
    sta old_key
    tax
    lda signs,x
    sta key
_back:
    lda #$ff
    sta $dc00
    lda joy
    and #15
    cmp stick
    sta stick
    bne _new
    ldx held_so
    inx
    cpx #20
    bne _wait
    ldx #15
    bne _r              ; always
_new:
    ldx #0
    beq _r
_wait:
    lda #0
_r  stx held_so
    sta moved
    rts
_shifts .byte 0, $80, 0, 0, 0, 0, $10, $24      ; SHIFT, C=, CTRL
key     .byte $ff
old_key .byte $ff
stick   .byte 0
held_so .byte 0
moved   .byte 0
beat    .byte 0
signs   .byte K_DELETE, K_RETURN, $ff, $ff, $ff, $ff, $ff, $ff
    .text "3WA4ZSE", $ff, "5RD6CFTX", "7YG8BHUV", "9IJ0MKON", "+PL-.:", $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, "/", "1", $ff, $ff, "2 ", $ff, "Q", $ff
    .cerror * - signs != 64

pulse:                  ; the colour of what is chosen: it blinks
    lda beat
    and #16
    beq +
    lda #1
+   eor #8              ; orange
    cmp #9
    bne +
    lda #7
+   rts

; ---- a new name
ask:                    ; for a place that is free -> x = which one, 0: he does not want one
    jsr text_screen
    #print ask_words
    .if DISK
    jsr uci
    .else
    jsr is_there
    .endif
    bne +
    #print kept_words
    jmp _begin
+   #print lost_words
_begin:
    ldx #7
    lda #BLANK
-   sta _name,x
    dex
    bpl -
    inx
    stx _at
_loop:
    ldx #7              ; the name
-   txa
    asl
    tay
    lda _name,x
    cmp #BLANK
    bne +
    lda #41
+   sta SCREEN_A + 40 * 7 + 12,y
    lda #1
    cpx _at
    bne +
    jsr pulse
+   sta $d800 + 40 * 7 + 12,y
    dex
    bpl -
    jsr input
    lda press
    bne _done
    ldx _at
    lda key
    cmp #K_RETURN
    beq _done
    cmp #K_DELETE
    beq _delete
    bcs _stick
    sta _name,x
_right:
    inx
    cpx #8
    beq _loop
_there:
    stx _at
    jmp _loop
_delete:                ; this one, or the one before it
    lda _name,x
    cmp #BLANK
    bne +
    dex
    bmi _loop
+   lda #BLANK
    sta _name,x
    bne _there          ; always
_stick:
    lda moved
    lsr
    bcs _up
    lsr
    bcs _down
    lsr
    bcs _left
    bne _right
_same:
    jmp _loop
_left:
    dex
    bmi _same
    bpl _there          ; always
_up:                    ; blank, A to Z, 0 to 9
    ldy _name,x
    iny
    cpy #37
    bcc _put
    ldy #0
    beq _put            ; always
_down:
    ldy _name,x
    dey
    bpl _put
    ldy #36
_put:
    tya
    sta _name,x
    jmp _loop
_done:
    ldy #8              ; blanks before it: away
-   lda _name
    cmp #BLANK
    bne _word
    ldx #0
-   lda _name + 1,x
    sta _name,x
    inx
    cpx #7
    bne -
    lda #BLANK
    sta _name,x
    dey
    bne --
    ldx #0              ; nothing else
    rts
_word:
    ldx #0              ; a free place
    ldy #0
-   inx
    tya
    clc
    adc #8
    tay
    lda NAMES,y
    cmp #BLANK
    bne -
    stx who
    ldx #0
-   lda _name,x
    sta NAMES,y
    iny
    inx
    cpx #8
    bne -
    ldx who
    rts
_at     .byte 0
_name   .fill 8

; ---- the list: who is it?
list:
    ldx #0              ; the rows: all with a name, a new one if there is a place, a guest
    ldy #1
-   sty who
    tya
    asl
    asl
    asl
    tay
    lda NAMES,y
    ldy who
    cmp #BLANK
    beq +
    tya
    sta _rows,x
    inx
+   iny
    cpy #PEOPLE
    bne -
    cpx #PEOPLE - 1
    bcs +
    lda #$80
    sta _rows,x
    inx
+   lda #0
    sta _rows,x
    stx _last
    sta _sure
    lda WHO             ; it begins with who it was
-   cmp _rows,x
    beq +
    dex
    bne -
+   stx _at
    jsr text_screen
    #print list_words
    ldx _last
-   jsr _row
    dex
    bpl -
_loop:
    jsr pulse
    ldx _at
    jsr _colour
    jsr input
    lda press
    bne _fire
    lda key
    cmp #K_DELETE
    beq _delete
    lda moved
    and #3
    beq _loop
    pha
    lda #1
    ldx _at
    jsr _colour
    pla
    lsr
    bcc _down
    dex
    bpl _moved
    ldx _last
    bpl _moved          ; always
_down:
    inx
    cpx _last
    bcc _moved
    beq _moved
    ldx #0
_moved:
    stx _at
    lda _sure
    beq _loop
    lda #0
    sta _sure
    #print help_words
    jmp _loop
_delete:
    ldx _at
    lda _rows,x
    beq _loop
    bmi _loop
    sta who
    lda _sure
    bne _away
    inc _sure
    #print sure_words
    jmp _loop
_away:                  ; the name and all of his records
    lda who
    cmp WHO
    bne +
    lda #0
    sta WHO
+   lda who
    asl
    asl
    asl
    tax
    ldy #8
    lda #BLANK
-   sta NAMES,x
    inx
    dey
    bne -
    lda #<LAPS
    ldy #>LAPS
    jsr wipe
    jsr write
    jmp list
_fire:
    ldx _at
    lda _rows,x
    bpl _old
    jsr ask
    txa
    bne _old
    jmp list
_old:                   ; a = who
    sta WHO
    jsr write
    jmp driver

_colour:                ; a: of the name in row x. x stays
    pha
    jsr _where
    ldy #8
    lda _rows,x
    bpl +
    iny                 ; NEW PLAYER is longer
+   pla
-   sta (wb),y
    dey
    bpl -
    rts
_where:                 ; x = row -> wa, wb: its first letter and its colour. x stays
    lda _at_l,x
    sta wa
    sta wb
    lda _at_h,x
    sta wa+1
    eor #>(SCREEN_A ^ $d800)
    sta wb+1
    rts
_list_at = SCREEN_A + 40 * range(5, 5 + 2 * PEOPLE, 2)
_at_l   .byte <_list_at
_at_h   .byte >_list_at
_row:                   ; x = which one, with all of his records. x stays
    stx _now
    jsr _where
    ldy #79
    lda #14
-   sta (wb),y
    dey
    bpl -
    lda #1
    jsr _colour
    lda _rows,x
    sta who
    beq _guest
    bmi _new
    asl
    asl
    asl
    tax
    ldy #0
-   lda NAMES,x
    sta (wa),y
    inx
    iny
    cpy #8
    bne -
_laps:
    ldx #TRACKS - 1
_lap:
    stx _track
    lda wa
    pha
    lda who
    jsr lap_of
    pla
    sta wa
    tya
    ldy _columns,x
    tax
    lda LAPS + 2,x
    bmi +
    sta (wa),y
    lda #37
    jsr _put
    lda LAPS + 1,x
    jsr _two
    lda #38
    jsr _put
    lda LAPS,x
    jsr _two
+   ldx _track
    dex
    bpl _lap
    ldx who             ; the cup
    lda CUPS,x
    beq _drawn
    ldy #49
    jsr _two
    ldx #0
-   iny
    lda _points,x
    sta (wa),y
    inx
    cpx #18
    bne -
_drawn:
    ldx _now
    rts
_guest:
    ldx #_a_guest - _a_new
_new:
    bpl +
    ldx #0
+   ldy #0
-   lda _a_new,x
    sta (wa),y
    inx
    iny
    cpy #10
    bne -
    lda who
    beq _laps
    bne _drawn          ; always
_two:                   ; two digits at the next columns
    stx wc
    jsr digits
    pha
    txa
    jsr _put
    pla
    ldx wc
_put:
    iny
    sta (wa),y
    rts
_last   .byte 0
_at     .byte 0
_now    .byte 0
_track  .byte 0
_sure   .byte 0
_rows   .fill PEOPLE + 1
_columns .byte 9, 17, 25, 33
_a_new  .text "NEW PLAYER"
_a_guest .text "GUEST     "
_points .text " POINTS IN THE CUP"

list_words:
    #at 1, 13, 7
    .text "WHO IS DRIVING"
    .byte $ff
    #at 3, 9, 14
    .text "TRACK 1 TRACK 2 TRACK 3 TRACK 4"
    .byte $ff
    #at 21, 1, 7
    .text "UP DOWN - CHOOSE        FIRE - READY"
    .byte $ff
help_words:
    #at 23, 1, 15
    .text "INST/DEL - REMOVE                      "
    .byte $ff, 0, 0
sure_words:
    #at 23, 1, 15
    .text "INST/DEL AGAIN - AND ALL ITS RECORDS GO"
    .byte $ff, 0, 0
ask_words:
    #at 4, 15, 7
    .text "YOUR NAME"
    .byte $ff
    #at 19, 1, 15
    .text "UP DOWN - LETTER    LEFT RIGHT - PLACE"
    .byte $ff
    #at 21, 1, 15
    .text "OR TYPE IT AND PRESS RETURN"
    .byte $ff
    #at 23, 1, 15
    .text "FIRE - READY - ALSO WITHOUT A NAME"
    .byte $ff, 0, 0
kept_words:
    #at 11, 1, 14
    .text "NAMES AND RECORDS ARE KEPT IN THE FLASH"
    .byte $ff
    #at 13, 1, 14
    .text "MEMORY OF THE ULTIMATE. WHEN YOU UPDATE"
    .byte $ff
    #at 15, 1, 14
    .text "ITS FIRMWARE DO NOT LET IT REFORMAT IT!"
    .byte $ff, 0, 0
lost_words:
    .if DISK
    #at 11, 1, 14
    .text "NAMES AND RECORDS ARE KEPT ON THIS DISK"
    .byte $ff
    #at 13, 1, 14
    .text "IF IT IS NOT WRITE PROTECTED"
    .byte $ff, 0, 0
    .else
    #at 11, 1, 14
    .text "NAMES AND RECORDS ARE LOST WHEN YOU"
    .byte $ff
    #at 13, 1, 14
    .text "SWITCH OFF. AN ULTIMATE KEEPS THEM IF"
    .byte $ff
    #at 15, 1, 14
    .text "ITS COMMAND INTERFACE IS ENABLED"
    .byte $ff, 0, 0
    .endif
people_end
    .cerror * > $a000
