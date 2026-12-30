import sys, threading, os
sys.argv=[sys.argv[0]]+sys.argv[1:]
import play, emu, vice
def go(v,a,s=20):
    v.socket.settimeout(s)
    try: v.run_to(a); return True
    except Exception as e: print("no", hex(a), type(e)); return False
with play.Ring() as v:
    n=v.n
    for a in ("title","again","load","race_on","begin_show","main","stepped","camera","objects","make_sprites","own","seen","mountains","shown","made","drawing","drawn","main"):
        if a=="again":
            v.write(n["track"],[0]); v.pc(n["again"]); continue
        ok=go(v,n[a]); print(a,ok,flush=True)
        if not ok:
            v.socket.settimeout(None); v.send(0x31,b"\0"); print(vice.registers(v), v.ids); break
