"""a few people out of the kit, for a picture (kit.py <picture.png> +)"""
import numpy as np
from clay import V
def rgb(*c): return np.array(c,float)/255
def pair(e,w,t): e,w,t=V(*e),V(*w),V(*t); m=V(-1,1,1); return ((e,w,t),(e*m,w*m,t*m))
HANG=pair((.86,3.12,.10),(.90,2.32,-.10),(0,0,-1))
BELT=pair((1.12,3.20,.18),(.64,2.80,-.28),(0,1,0))
UP=pair((1.02,4.62,-.10),(.86,5.36,-.22),(-1,0,0))
CLAP=pair((.98,3.30,-.35),(.20,3.55,-.95),(0,1,0))
FILM=pair((1.02,3.50,-.55),(.34,4.35,-1.02),(-1,0,.2))
FOLD=((V(.98,3.28,-.16),V(.05,3.40,-.66),V(0,1,0)),(V(-.98,3.26,-.14),V(-.10,3.22,-.60),V(0,1,0)))
POINT=((V(1.12,4.05,-.62),V(1.02,4.20,-1.40),V(0,1,0)),HANG[1])
KNEES=pair((1.00,3.12,-.30),(.50,2.78,-.98),(0,1,0))
EAT=((V(.98,3.30,-.45),V(.30,4.10,-.80),V(-1,0,.3)),HANG[1])
DRUM=((V(1.12,3.28,-.30),V(1.05,3.30,-.92),V(0,1,0)),(V(-.98,3.45,-.35),V(-.34,3.98,-1.10),V(0,1,0)))
JEANS,BLUE,BLACK,KHAKI=rgb(44,62,104),rgb(74,98,146),rgb(30,30,34),rgb(150,124,84)
BOOT,SNEAK=rgb(92,56,32),rgb(232,232,228)
def specs():
    q=lambda **k: dict(dict(pants=JEANS,boots=BOOT,arms=HANG,shirt=rgb(236,236,232)),**k)
    return [q(head='H1',hat=('Paja',None),arms=BELT),q(head='H2',hat=('Gorra',rgb(190,38,44)),arms=UP,shirt=rgb(58,108,180),boots=SNEAK,look=(-8,0,0)),q(head='E1',body='M',arms=CLAP,shirt=rgb(232,110,150),pants=BLUE),
        q(head='H3',hat=('Negro',None),arms=FOLD,shirt=rgb(40,40,46),pants=BLACK,legs='Firme'),q(head='E3',body='M',hat=('Gorra',rgb(40,120,220)),arms=FILM,shirt=rgb(232,190,60),hold=dict(R='Celular'),boots=SNEAK),q(head='H5',hat=('Gorra',rgb(210,40,44),True),arms=POINT,shirt=rgb(58,128,80),boots=SNEAK),
        q(head='Abuelo',hat=('Blanco',None),arms=KNEES,legs='Sentado',shirt=rgb(204,172,140),pants=KHAKI),q(head='Abuela',body='M',arms=KNEES,legs='Sentado',shirt=rgb(140,78,150)),q(head='H4',body='G',arms=EAT,hold=dict(R='Elote'),shirt=rgb(250,90,60),boots=SNEAK),
        q(head='E4',body='M',arms=EAT,hold=dict(R='Vaso'),shirt=rgb(40,180,190),bare=True,pants=BLACK),q(head='Nina',body='M',arms=HANG,shirt=rgb(250,120,170),pants=BLUE),q(head='Dj',arms=HANG,shirt=rgb(40,16,70)),
        q(head='H1',hat=('Blanco',None),arms=DRUM,long=True,shirt=rgb(28,70,170),pants=BLACK,floor=['Tambora'],hold=dict(R='Mazo',L='Baqueta')),q(head='H3',hat=('Paja',None),arms=pair((1.02,3.55,-.45),(.45,4.15,-.85),(0,0,1)),hold=dict(R='Trompeta'),shirt=rgb(28,70,170)),q(head='H2',hat=('Cafe',None),arms=UP,hold=dict(R='Sombrero'),vest=rgb(118,72,38)),q(head='E5',body='M',hat=('Gorra',rgb(250,206,40),True),arms=UP,hold=dict(R='Cuadros',L='Cuadros'),shirt=rgb(226,62,30),pants=rgb(226,62,30))]
