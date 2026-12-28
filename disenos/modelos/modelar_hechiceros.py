"""Modela el campamento de los hechiceros. Crea campamento_hechiceros.blend.

    blender --background --factory-startup --python modelar_hechiceros.py

Es de la misma familia que los otros: tienda de pieles con cuello y estandarte azules y colmillos en la puerta.
Se distingue por la punta alta y torcida, la espiral clara, los cristales y el fuego magico.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T
from taller import V, FRENTE, ARRIBA, bola, tubo, manguera, cuerno, malla, marco, accion, poner

T.empezar({'piedra': ('roca', .5, 4), 'madera': ('cuero', .6, 7), 'hueso': ('hueso', .15, 6), 'azul': ('azul', .4, 8), 'cuero': ('cuero', .35, 5), 'piel': ('sendero', .45, 4),
           'oscuro': ('pelo', .5, 6), 'cristal': ('magia', 0, 1), 'fuera': ('magia', 0, 1, .15), 'medio': ('magia', 0, 1, .45), 'dentro': ('magia', 0, 1, .95)})
giro = lambda a, r, z=0: V((math.sin(a) * r, -math.cos(a) * r, z))      # a = 0 es delante, hacia la camara
FUEGO, TELA = V((-1.28, -1.55, .30)), V((-1.55, -.35, 2.65))
T.esqueleto({'fijo': ((0, 0, 0), FRENTE, ARRIBA), 'fuego': (FUEGO, ARRIBA, FRENTE), 'tela': (TELA, V((1, 0, 0)), FRENTE)})

# ---- Tienda alta, con la punta torcida como un cuerno ----
N = 9; EJE = V((0, .25, 0)); cumbre = V((0, .25, 3.05))
pie = lambda k, r=1.45: giro(k * math.tau / N + math.pi / N, r) + EJE
def pano(k, t, sale=.05):
    """Punto de la lona a la altura t (0 abajo, 1 arriba); k puede caer entre dos postes. La lona se mete hacia dentro."""
    j = math.floor(k); p = pie(j).lerp(pie(j + 1), k - j)
    return p.lerp(cumbre, t) + (p - EJE) * (sale - .10 * math.sin(math.pi * min(1, t)))
ALTOS = (0, .25, .5, .75, .93)
for k in range(N - 1):                                          # el hueco de la puerta queda delante
    malla([pano(k + d, t, 0) for t in ALTOS for d in (0, 1)], [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(4)], 'cuero', 'fijo', False)
malla([pano(8 + d, t, 0) for t in ALTOS[2:] for d in (0, 1)], [(0, 1, 3, 2), (2, 3, 5, 4)], 'cuero', 'fijo', False)      # sobre la puerta
a, b = pie(N - 1), pie(0)
malla([a + EJE, b + EJE, cumbre + V((0, -.02, -.9))], [(0, 1, 2)], 'oscuro', 'fijo')      # interior
P = 60                                                          # espiral clara que sube dando dos vueltas y media
for i in range(P):
    x, y = i * 2.5 * N / P, (i + 1) * 2.5 * N / P; t, u = .12 + .72 * i / P, .12 + .72 * (i + 1) / P
    if t < .55 and x % N > N - 1.4: continue                    # no tapa la puerta
    malla([pano(x, t - .028), pano(y, u - .028), pano(y, u + .028), pano(x, t + .028)], [(0, 1, 2, 3)], 'hueso', 'fijo', False)
manguera([(cumbre - ARRIBA * .42, .27), (cumbre - ARRIBA * .22, .20)], 'azul', 'fijo', 10)
manguera([(cumbre - ARRIBA * .24, .17), (cumbre + V((.03, 0, .10)), .13), (cumbre + V((.20, 0, .36)), .085), (cumbre + V((.46, 0, .44)), .03)], 'cuero', 'fijo', 9)
bola(cumbre + V((.52, 0, .36)), (.10, .10, .12), 'cristal', 'fijo', detalle=2)      # cristal que cuelga de la punta
for s in (-1, 1):                                               # colmillos de la puerta
    p = V((.72 * s, -1.42, 0)); d = V((-s, 0, 0))
    cuerno([p, p + V((0, 0, .72)) - d * .16, p + V((0, 0, 1.31)) + d * .10, p + V((0, 0, 1.6)) + d * .62], .14, 'hueso', 'fijo', 9)
for k in range(8): q = pie(k + .5, 1.62); bola(q + V((0, 0, .07)), (.17, .15, .12), 'piedra', 'fijo', detalle=1, suave=False)

# ---- Cristales que brotan entre las piedras ----
c = V((1.42, -1.35, 0))
for k in range(10): bola(c + giro(k * math.tau / 10, .48, .09), (.15, .13, .13), 'piedra', 'fijo', detalle=1, suave=False)
for x, y, alto, r, tx, ty in ((0, .05, 1.15, .19, .04, .05), (-.24, -.06, .72, .14, -.20, -.05), (.25, -.04, .82, .15, .22, 0), (.04, -.25, .52, .13, .05, -.18), (.02, .28, .70, .13, -.08, .15)):
    q = c + V((x, y, 0)); d = V((tx, ty, 1)).normalized()
    o = manguera([(q, r * .85), (q + d * alto * .72, r), (q + d * alto, .01)], 'cristal', 'fijo', 6)
    for cara in o.data.polygons: cara.use_smooth = False
# Craneo con cuernos en un poste, junto a la puerta
p = V((-1.68, -1.10, 0)); tubo(p, p + ARRIBA * 1.35, .06, .05, 'madera', 'fijo', 7); h = p + V((0, -.06, 1.46))
bola(h, (.16, .18, .17), 'hueso', 'fijo', detalle=2); bola(h + V((0, -.13, -.13)), (.09, .10, .10), 'hueso', 'fijo', detalle=2)
for s in (-1, 1): cuerno([h + V((.10 * s, 0, .08)), h + V((.30 * s, 0, .14)), h + V((.38 * s, -.02, .38))], .07, 'hueso', 'fijo', 6); bola(h + V((.07 * s, -.15, .02)), (.045, .04, .045), 'cristal', 'fijo', detalle=1)

# ---- Fuego magico en un cuenco de piedra, y estandarte ----
f = V((FUEGO.x, FUEGO.y - .20, 0))
manguera([(f, .22), (f + ARRIBA * .16, .20), (f + ARRIBA * .30, .36), (f + ARRIBA * .38, .34)], 'piedra', 'fijo', 9)
for m, r, h, d in (('fuera', .24, .80, 0), ('medio', .17, .56, .14), ('dentro', .10, .34, .25)):
    z = f + V((0, -d, .30)); manguera([(z, r * .6), (z + V((0, 0, h * .25)), r), (z + V((.03, 0, h * .6)), r * .5), (z + V((0, 0, h)), .01)], m, 'fuego', 8)
p = V((TELA.x - .03, TELA.y, 0)); tubo(p, p + ARRIBA * 2.9, .07, .05, 'madera', 'fijo', 7); bola(p + ARRIBA * 2.97, (.11, .13, .11), 'hueso', 'fijo', detalle=2)
malla([p + V((x, -.06, z)) for z in (2.70, 2.0) for x in (.04, .36, .66)] + [p + V((.20, -.06, 1.77)), p + V((.52, -.06, 1.81))], [(0, 1, 4, 3), (1, 2, 5, 4), (3, 4, 6), (4, 5, 7)], 'azul', 'tela')
T.unir('campamento')
accion('reposo')
for k in range(4):
    o = math.sin(k * math.tau / 4)
    poner(k, {'fuego': marco(FUEGO, ARRIBA + V((.12 * o, 0, 0)), FRENTE), 'tela': marco(TELA, V((1, .22 * o, -.05 * o)), FRENTE)}, escalas={'fuego': (1, 1 + .18 * math.cos(k * math.tau / 4), 1)})
T.guardar('campamento_hechiceros', 'reposo')
