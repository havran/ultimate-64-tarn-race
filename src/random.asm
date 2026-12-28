
random:                 ; -> a. x, y stay
    lda seed
    asl
    rol seed+1
    bcc +
    eor #$2d
+   sta seed
    eor seed+1
    rts
