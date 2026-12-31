"""python3 ring/behind.py TRACK LEVEL [--ntsc]: each frame behind the finish in VICE: the rows of who came when must stand still. LEVEL: so much faster are the rivals (-10: we are the first, 20: one of the last)"""
import struct
import sys

import play

track, level = int(sys.argv[1]), int(sys.argv[2])
with play.Ring("--ntsc" in sys.argv, 10**10) as v:
    v.start(track,False); n=v.n; v.write(n["level"],[level&255])
    def shot():
        v.send(0x84,b"\1\0"); b=v.answer(0x84)[1]; w,h,x,y=struct.unpack("<HHHH",b[4:12]); return b[-w*h:],w,h,x,y
    k=0
    while True:
        v.run_to(n["main"]); low=v.zp(); k+=1
        if low[n["state"]]==3: break
        if low[n["state"]]<3: v.steer(low, more=v.read(n["item"])[0]!=0 and k//25&1)
        if k>4500: print("never"); sys.exit()
    v.hold(0); last=None; bad=new=0; f=0; kept=[]
    while True:
        v.run_to(n["at_frame"]); low=v.zp()
        if low[n["state"]]!=3 or low[n["rows_seen"]]>118 or f>1500: break
        d,w,h,x,y=shot(); f+=1
        top=[d[q*w+x:q*w+x+320] for q in range(y,y+64)]          # lines of the rows
        sig=(low[n["rows_n"]],low[n["rows_on"]])
        if last and last[0]==sig:
            diff=[q for q in range(48) if top[q]!=last[1][q]]         # things on the ground can stand before the last two rows
            if diff and f>new+2:            # a row that was written behind the beam comes in the next frame
                bad+=1; kept.append((f,sig,diff[0],diff[-1],len(diff)))
        if not last or last[0]!=sig: new=f
        last=sig,top
    print("track",track,"level",level,"place",low[n["place"]],"frames",f,"bad",bad,kept[:12],flush=True)
sys.exit(bad > 0)
