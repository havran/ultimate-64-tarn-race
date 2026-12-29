; For cup_words.asm, in the REU

cup_rows
    .text " CUP - AFTER 1 OF 4 TRACKS              "
    .text " NEXT -                                 "
    .text " FIRE - NEXT TRACK           DOWN - MENU"
cup_last
    .text " THE CUP GOES TO                        "
    .text " YOUR PLACE -   OF 8                    "
    .text " FIRE - MENU                            "
cup_beats
    .text " PLAYER 1 IS AHEAD OF PLAYER 2          "
cup_won
    .text " YOU WIN THE CUP!                       "
    .text " NOBODY ON TARN IS FASTER               "
    .cerror * - cup_data != 360
cup_sprite
    .binary "../build/cup.bin"
