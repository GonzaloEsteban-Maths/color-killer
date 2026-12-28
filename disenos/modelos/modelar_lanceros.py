"""Modela el campamento de los lanceros. Crea campamento_lanceros.blend.

    blender --background --factory-startup --python modelar_lanceros.py

Es de la misma familia que el de los guerreros (modelar_edificios.py): tienda redonda de pieles, estandarte azul y fogata.
Se distingue por las jabalinas que asoman por la cumbre, el dibujo en zigzag, el lancero y el escudo de la puerta.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T
from taller import V, FRENTE, ARRIBA, bola, tubo, manguera, cuerno, malla, marco, accion, poner

T.empezar({'piedra': ('roca', .5, 4), 'madera': ('cuero', .6, 7), 'hueso': ('hueso', .15, 6), 'azul': ('azul', .4, 8), 'cuero': ('cuero', .35, 5), 'piel': ('sendero', .45, 4),
           'oscuro': ('pelo', .5, 6), 'fuera': ('fuego', 0, 1, .15), 'medio': ('fuego', 0, 1, .45), 'dentro': ('fuego', 0, 1, .95)})
giro = lambda a, r, z=0: V((math.sin(a) * r, -math.cos(a) * r, z))      # a = 0 es delante, hacia la camara
FUEGO, TELA = V((1.25, -1.35, .15)), V((-1.55, -.35, 2.65))
T.esqueleto({'fijo': ((0, 0, 0), FRENTE, ARRIBA), 'fuego': (FUEGO, ARRIBA, FRENTE), 'tela': (TELA, V((1, 0, 0)), FRENTE)})

def jabalina(a, b, r=.045):
    """Palo con atadura azul y punta ancha de hueso en el extremo b."""
    a, b = V(a), V(b); d = (b - a).normalized()
    tubo(a, b, r, r, 'madera', 'fijo', 7); tubo(b - d * .16, b, r + .025, r + .025, 'azul', 'fijo', 7)
    manguera([(b, r), (b + d * .12, .095), (b + d * .42, .008)], 'hueso', 'fijo', 6)

# ---- Tienda: un poco mas alta y esbelta que la de los guerreros ----
N = 9; EJE = V((0, .25, 0)); cumbre = V((0, .25, 2.75))
pie = lambda k, r=1.5: giro(k * math.tau / N + math.pi / N, r) + EJE
def pano(k, t, sale=.09):
    """Punto de la lona a la altura t (0 abajo, 1 arriba); k puede caer entre dos postes."""
    j = math.floor(k); f = k - j; p = pie(j).lerp(pie(j + 1), f)
    return p.lerp(cumbre, t) + (p - EJE) * (sale + .07 * math.sin(math.pi * min(1, t)))
for k in range(N - 1):                                          # el hueco de la puerta queda delante
    m = 'cuero' if k % 2 else 'piel'
    malla([pano(k, 0, 0), pano(k + 1, 0, 0), pano(k, .5, 0), pano(k + 1, .5, 0), pano(k, .92, 0), pano(k + 1, .92, 0)], [(0, 1, 3, 2), (2, 3, 5, 4)], m, 'fijo', False)
a, b = pie(N - 1), pie(0)
malla([a + EJE, b + EJE, cumbre + V((0, -.02, -.5))], [(0, 1, 2)], 'oscuro', 'fijo')      # interior
malla([a.lerp(cumbre, .52), b.lerp(cumbre, .52), b.lerp(cumbre, .92), a.lerp(cumbre, .92)], [(0, 1, 2, 3)], 'cuero', 'fijo')
for k in range(N): q = pie(k, 1.55); tubo(q, q.lerp(cumbre, 1.04), .06, .045, 'madera', 'fijo', 7)
M = 32; ZIG = lambda i: .40 + (.11 if i % 2 else 0)            # zigzag azul alrededor de la lona
for i in range(M):
    x, y = i * (N - 1) / M, (i + 1) * (N - 1) / M
    malla([pano(x, ZIG(i) - .055), pano(y, ZIG(i + 1) - .055), pano(y, ZIG(i + 1) + .055), pano(x, ZIG(i) + .055)], [(0, 1, 2, 3)], 'azul', 'fijo', False)
manguera([(cumbre - ARRIBA * .32, .29), (cumbre - ARRIBA * .16, .19)], 'azul', 'fijo', 10)
for x, y in ((-.62, -.10), (-.22, .10), (.24, -.08), (.62, .12)):      # jabalinas cruzadas en la cumbre
    jabalina(cumbre + V((-x * .5, -y, -.45)), cumbre + V((x, y, .62 - .25 * abs(x))), .05)
for s in (-1, 1):                                               # colmillos de la puerta
    p = V((.72 * s, -1.42, 0)); d = V((-s, 0, 0))
    cuerno([p, p + V((0, 0, .72)) - d * .16, p + V((0, 0, 1.31)) + d * .10, p + V((0, 0, 1.6)) + d * .62], .14, 'hueso', 'fijo', 9)
for k in range(8): q = pie(k + .5, 1.67); bola(q + V((0, 0, .07)), (.17, .15, .12), 'piedra', 'fijo', detalle=1, suave=False)

# ---- Lancero: jabalinas de pie, apoyadas en un travesano ----
for x in (-1.98, -1.02): tubo((x, -1.25, 0), (x, -1.25, 1.12), .055, .05, 'madera', 'fijo', 7)
tubo((-2.08, -1.25, 1.02), (-.92, -1.25, 1.02), .05, .05, 'madera', 'fijo', 7)
for i, x in enumerate((-1.80, -1.50, -1.20)): jabalina((x, -1.62, 0), (x + .02, -1.18, 1.66 + .10 * (i % 2)))
# Escudo de piel con el color de la tribu, junto a la puerta
c = V((1.18, -.98, .62)); n = V((.25, -1, .45)).normalized()
for r, sale, m in ((.46, 0, 'madera'), (.38, .05, 'azul'), (.17, .10, 'hueso')): manguera([(c + n * (sale - .04), r), (c + n * (sale + .02), r * .94)], m, 'fijo', 14)
# Fogata y estandarte, como en los demas campamentos
f = V((FUEGO.x, FUEGO.y - .25, 0))
for k in range(8): bola(f + giro(k * math.tau / 8, .32, .07), (.12, .11, .11), 'piedra', 'fijo', detalle=1, suave=False)
for m, r, h, d in (('fuera', .21, .66, 0), ('medio', .15, .46, .12), ('dentro', .09, .28, .22)):
    manguera([(f + V((0, -d, .10)), r * .6), (f + V((0, -d, .10 + h * .25)), r), (f + V((.02, -d, .10 + h * .6)), r * .5), (f + V((0, -d, .10 + h)), .01)], m, 'fuego', 8)
p = V((TELA.x - .03, TELA.y, 0)); tubo(p, p + ARRIBA * 2.9, .07, .05, 'madera', 'fijo', 7); bola(p + ARRIBA * 2.97, (.11, .13, .11), 'hueso', 'fijo', detalle=2)
malla([p + V((x, -.06, z)) for z in (2.70, 2.0) for x in (.04, .36, .66)] + [p + V((.20, -.06, 1.77)), p + V((.52, -.06, 1.81))], [(0, 1, 4, 3), (1, 2, 5, 4), (3, 4, 6), (4, 5, 7)], 'azul', 'tela')
T.unir('campamento')
accion('reposo')
for k in range(4):
    o = math.sin(k * math.tau / 4)
    poner(k, {'fuego': marco(FUEGO, ARRIBA + V((.12 * o, 0, 0)), FRENTE), 'tela': marco(TELA, V((1, .22 * o, -.05 * o)), FRENTE)}, escalas={'fuego': (1, 1 + .18 * math.cos(k * math.tau / 4), 1)})
T.guardar('campamento_lanceros', 'reposo')
