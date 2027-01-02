"""looks.py <work folder>: the views from the ground on two pages with words -> looks1.html, looks2.html"""
import os, sys
S=os.path.abspath(sys.argv[1]); F=os.environ.get('FONTS', S)
C={'r':'#b3122e','g':'#0f8f4a','b':'#1d4fb8','o':'#c25a00'}
P=[('looks1',[('n',11,'g','You arrive here','the church straight ahead, papel picado over the walk'),('iglesia',1,'r','The church','after your photo it gets its real face'),('air','','r','From the air','the malecón and the sea on the left, the market on the right')]),
   ('looks2',[('kio',2,'r','The kiosko','the banda plays, people stop and listen'),('don',3,'r','Donors','four piggy banks: walk up to one and give. Names on the two boards'),('top5',4,'r','Top of the week','the three best stand on the podium. Same boards in the MENÚ')])]
for name,l in P:
    o=''.join(f'<div class=p style="background-image:url(file://{S}/f_{f}.png)"></div><div class=c>{f"""<div class=b style="background:{C[k]}">{n}</div>""" if n else ""}<div><b>{t}</b><span>{s}</span></div></div>' for f,n,k,t,s in l)
    open(f'{S}/{name}.html','w').write(f'''<html><head><meta charset=utf-8><style>
@font-face{{font-family:M;src:url(file://{F}/Montserrat-500.ttf);font-weight:500}}@font-face{{font-family:M;src:url(file://{F}/Montserrat-700.ttf);font-weight:700}}@font-face{{font-family:M;src:url(file://{F}/Montserrat-900.ttf);font-weight:900}}
body{{margin:0;width:1600px;background:#12100e;font-family:M;font-weight:700;color:#fff}}
.h{{height:118px;display:flex;align-items:center;justify-content:space-between;padding:0 40px}}.h b{{font-weight:900;font-size:54px}}.h span{{font-size:30px;color:#ffe11a;text-align:right;line-height:1.15}}
.p{{width:1600px;height:889px;background-size:1600px 889px}}
.c{{display:flex;align-items:center;gap:22px;height:124px;padding:0 36px}}.b{{flex:none;width:72px;height:72px;border-radius:50%;text-align:center;line-height:72px;font-weight:900;font-size:41px;border:3px solid #fff}}
.c b{{display:block;font-weight:900;font-size:42px;line-height:1.12}}.c span{{display:block;font-weight:500;font-size:32px;color:#d9d3c7;line-height:1.2}}
</style></head><body><div class=h><b>HOW IT COULD LOOK</b><span>a drawing, nothing is built yet<br>light and details will change in the game</span></div>{o}</body></html>''')
