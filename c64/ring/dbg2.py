import play
with play.Ring() as v:
    v.start(1)
    n=v.n
    for k in range(30):
        v.run_to(n["main"]); v.steer(v.zp())
    v.run_to(n["at_text"]); v.run_to(n["at_frame"])
    v.send(0x84,b"\1\0"); b=v.answer(0x84)[1]
    import struct
    w,h,x,y=struct.unpack("<HHHH",b[4:12]); d=b[-w*h:]
    print(w,h,x,y)
    for q in range(200,240): print(q, "".join("%x"%(c&15) for c in d[q*w+x:q*w+x+100]))
