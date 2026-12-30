; what test_rings.py loads into the simulator; the program gives camx, camy, k0 (here as in the race) and adds the number of its first bank to bank_0 and bank_1
camx    = $20
camy    = $22
k0      = $f0
        * = $0800
        .include "out/rings.inc"
        .include "ringcode.asm"
        .include "ringspread.asm"
        .cerror * > EVENTS
