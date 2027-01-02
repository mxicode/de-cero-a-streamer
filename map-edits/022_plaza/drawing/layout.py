"""layout.py <work folder>: numbers, names and the legend on the picture from above -> layout.html"""
import os, sys
S=os.path.abspath(sys.argv[1]); F=os.environ.get('FONTS', S)
W=1600; K=W/422; X0=478; Z0=-160; H=round(558*K)
def at(x,z): return (x-X0)*K,(z-Z0)*K
N=[(1,670,304,'r'),(2,670,172,'r'),(3,612.5,99,'r'),(4,720,99,'r'),(5,592,172,'r'),(6,748,172,'r'),(7,590,290,'o'),(8,755,288,'o'),(9,771,222,'o'),(10,836,262,'o'),(11,670,64,'g'),(12,505,328,'o'),('A',590,-96,'b')]
C={'r':'#b3122e','g':'#0f8f4a','b':'#1d4fb8','o':'#c25a00'}
L=[('BLVD. ROSALES',590,-22,''),('AV. G. LEYVA',496,165,'v'),('SPEEDING VIBES',748,-92,''),('← CELL CONNECT',512.5,22,''),('PLAYA',873,-40,'v'),('ROCA',840,380,''),('MALECÓN',824,-90,'v')]
o=[]
for t,x,z,k in L:
    px,py=at(x,z); o.append(f'<div class="l" style="left:{px:.0f}px;top:{py:.0f}px;transform:translate(-50%,-50%){" rotate(-90deg)" if k else ""}">{t}</div>')
for n,x,z,c in N:
    px,py=at(x,z); o.append(f'<div class="n" style="left:{px:.0f}px;top:{py:.0f}px;background:{C[c]}">{n}</div>')
def area(x0,x1,z0,z1):
    a,b=at(x0,z0); c,d=at(x1,z1); return f'<rect x="{a:.0f}" y="{b:.0f}" width="{c-a:.0f}" height="{d-b:.0f}" rx="16"/>'
svg=f'<svg width={W} height={H} style="position:absolute;left:0;top:0"><g fill="none" stroke="#000" stroke-opacity=".45" stroke-width="13">{area(543,851,46,374)}{area(541,639,-163+5,-49)}</g><g fill="none" stroke="#ffe11a" stroke-width="7.5" stroke-dasharray="30 17">{area(543,851,46,374)}{area(541,639,-163+5,-49)}</g></svg>'
def row(n,t,s,c='r'): return f'<div class="row"><div class="b" style="background:{C[c]}">{n}</div><div><b>{t}</b><span>{s}</span></div></div>'
left=[row(1,'Church','Sagrado Corazón: white, tower on the left'),row(2,'Kiosko','the banda plays in it'),row(3,'Donors','10, 50, 100, 500 Robux, boards with names'),row(4,'Top of the week','the 3 best on a podium, 3 boards'),row(5,'Food carts','elotes, raspados, churros'),row(6,'Fountain','on the way to the sea')]
right=[row(7,'Market stalls','“Mandados del mercado” starts here','o'),row(8,'Gardens and flag','the flag comes from the dunes','o'),row(9,'Horses','place to tie them','o'),row(10,'Malecón','goes on to the end of the plaza','o'),row(11,'You arrive here','church straight ahead','g'),row(12,'Parking','cars stay outside','o')]
page=f'''<html><head><meta charset=utf-8><style>
@font-face{{font-family:M;src:url(file://{F}/Montserrat-500.ttf);font-weight:500}}@font-face{{font-family:M;src:url(file://{F}/Montserrat-700.ttf);font-weight:700}}@font-face{{font-family:M;src:url(file://{F}/Montserrat-900.ttf);font-weight:900}}
body{{margin:0;width:{W}px;background:#12100e;font-family:M;font-weight:700;color:#fff}}
.h{{height:132px;display:flex;align-items:center;justify-content:space-between;padding:0 40px}}.h b{{font-weight:900;font-size:60px;letter-spacing:.3px}}.h span{{font-size:33px;color:#ffe11a;text-align:right;line-height:1.15}}
.m{{position:relative;width:{W}px;height:{H}px;background:url(file://{S}/f_top.png);background-size:{W}px {H}px}}
.l{{position:absolute;white-space:nowrap;padding:6px 15px 7px;border-radius:11px;background:#10151dd0;font-size:29px;line-height:1.05;text-align:center}}
.n{{position:absolute;width:74px;height:74px;margin:-42px 0 0 -42px;border:5px solid #fff;border-radius:50%;text-align:center;line-height:74px;font-weight:900;font-size:43px;box-shadow:0 3px 12px #000a}}
.g{{display:grid;grid-template-columns:1fr 1fr;gap:0 26px;padding:30px 36px 8px}}
.row{{display:flex;align-items:center;gap:20px;height:101px}}.b{{flex:none;width:66px;height:66px;border-radius:50%;text-align:center;line-height:66px;font-weight:900;font-size:38px;border:3px solid #fff}}
.row b{{display:block;font-size:39px;line-height:1.1}}.row span{{display:block;font-weight:500;font-size:28.5px;color:#d9d3c7;line-height:1.18}}
.w{{margin:10px 36px 36px;padding:22px 28px;border-radius:20px;background:#1c2b4f;display:flex;align-items:center;gap:24px;font-size:34px;line-height:1.25}}
.y{{flex:none;width:96px;height:58px;border:7px dashed #ffe11a;border-radius:13px}}
</style></head><body><div class=h><b>THE PLAZA · LAYOUT</b><span>a drawing on your live map<br>nothing is built yet</span></div><div class=m>{svg}{"".join(o)}</div>
<div class=g><div>{"".join(left)}</div><div>{"".join(right)}</div></div>
<div class=w><div class="b" style="background:{C['b']}">A</div><div>Gimnasio El Plebe moves here. Mercado and Museo go away.</div></div>
<div class=w style="background:#4a2606;margin-top:-16px"><div class="b" style="background:{C['o']}">?</div><div>Orange numbers are my own ideas. Say a number and it goes away.</div></div>
<div class=w style="background:#3b3410;margin-top:-16px"><div class=y></div><div>How I read your yellow lines. Inside: walking and horses only.</div></div></body></html>'''
open(S+'/layout.html','w').write(page)
