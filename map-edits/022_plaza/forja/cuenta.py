"""cuenta.py: how many triangles every thing has, how often it stands on the plaza, and whether all its shapes are closed"""
import sys; sys.dont_write_bytecode = True
from pack import things
from taller import closed
from fundir import fuse
USE = dict(Laurel1=5, Laurel2=6, Laurel3=5, Laurel4=6, Tabachin1=5, Tabachin2=5, Palma1=10, Palma2=10, Palma3=8, Banca=44, Farol=50, Mastil15=12, Mastil13=12, PapelPaseo1=3, PapelPaseo2=3, PapelKiosko1=6, PapelKiosko2=6, PapelMercado1=7, PapelMercado2=7, PuestoFrutas=12, PuestoSombreros=5, PuestoBarro=5, PuestoDulces=5, PuestoFlores=5, Peana=4, Agave1=10, Agave2=10, Bugambilia1=8, Bugambilia2=8, Nopal1=6, Bote=8)
t = 0
for n, f in things().items():
    k = 0
    for s in f():
        b = fuse(s)[0]; k += len(b['F']); o = closed(b['P'], b['F'])
        if o: print('OPEN', n, s.name, o)
    t += k*USE.get(n, 1); print('%-16s %5d x %2d = %6d' % (n, k, USE.get(n, 1), k*USE.get(n, 1)))
print('total', t)
