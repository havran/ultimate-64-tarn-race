; Sine, logarithms, arcus tangents

sine    .for i = 0, i < 320, i += 1       ; without its sign, 255 = 1
    .byte <int(255.4 * abs(sin(i * 3.14159265358979 / 128)) + 0.3)
    .endfor
cosine = sine + 64
logs    .byte 0
    .for i = 1, i < 256, i += 1
    .byte <int(32 * log(i) / log(2) + 0.5)
    .endfor
atans   .for i = 0, i < 256, i += 1      ; of 2 ** (-i / 32), 256 = a full turn
    .byte <int(atan(2.0 ** (-i / 32.0)) * 128 / 3.14159265358979 + 0.5)
    .endfor
