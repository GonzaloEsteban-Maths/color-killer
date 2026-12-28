"""Modela el campamento de los lanzapiedras. Crea campamento_lanzapiedras.blend.

    blender --background --factory-startup --python modelar_lanzapiedras.py

Es de la misma familia que los de guerreros y lanceros: tienda redonda de pieles, estandarte azul y fogata.
Se distingue por el muro de piedras que la rodea, el tirachinas gigante y el monton de municion.
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T
from taller import V, FRENTE, ARRIBA, bola, tubo, manguera, cuerno, malla, marco, accion, poner

T.empezar({'piedra': ('roca', .5, 4), 'madera': ('cuero', .6, 7), 'hueso': ('hueso', .15, 6), 'azul': ('azul', .4, 8), 'cuero': ('cuero', .35, 5), 'piel': ('sendero', .45, 4),
           'oscuro': ('pelo', .5, 6), 'fuera': ('fuego', 0, 1, .15), 'medio': ('fuego', 0, 1, .45), 'dentro': ('fuego', 0, 1, .95)})
giro = lambda a, r, z=0: V((math.sin(a) * r, -math.cos(a) * r, z))      # a = 0 es delante, hacia la camara
FUEGO, TELA = V((-1.30, -1.62, .15)), V((-1.55, -.10, 2.55))
T.esqueleto({'fijo': ((0, 0, 0), FRENTE, ARRIBA), 'fuego': (FUEGO, ARRIBA, FRENTE), 'tela': (TELA, V((1, 0, 0)), FRENTE)})
def canto(p, r): bola(p, (r * random.uniform(.95, 1.12), r, r * random.uniform(.85, 1)), 'piedra', 'fijo', (0, 0, random.uniform(0, 3)), 2, .05, False)

# ---- Tienda: mas baja y ancha, con remiendos claros ----
N = 9; EJE = V((0, .30, 0)); cumbre = V((0, .30, 2.30))
pie = lambda k, r=1.42: giro(k * math.tau / N + math.pi / N, r) + EJE
def pano(k, t, sale=.08):
    """Punto de la lona a la altura t (0 abajo, 1 arriba); k puede caer entre dos postes."""
    j = math.floor(k); p = pie(j).lerp(pie(j + 1), k - j)
    return p.lerp(cumbre, t) + (p - EJE) * (sale + .07 * math.sin(math.pi * min(1, t)))
for k in range(N - 1):                                          # el hueco de la puerta queda delante
    malla([pano(k, 0, 0), pano(k + 1, 0, 0), pano(k, .5, 0), pano(k + 1, .5, 0), pano(k, .92, 0), pano(k + 1, .92, 0)], [(0, 1, 3, 2), (2, 3, 5, 4)], 'piel' if k % 2 else 'cuero', 'fijo', False)
a, b = pie(N - 1), pie(0)
malla([a + EJE, b + EJE, cumbre + V((0, -.02, -.45))], [(0, 1, 2)], 'oscuro', 'fijo')      # interior
malla([a.lerp(cumbre, .55), b.lerp(cumbre, .55), b.lerp(cumbre, .92), a.lerp(cumbre, .92)], [(0, 1, 2, 3)], 'piel', 'fijo')
for k in range(N): q = pie(k, 1.47); tubo(q, q.lerp(cumbre, 1.14), .06, .045, 'madera', 'fijo', 7)
for i in range(2 * (N - 1)):                                    # banda azul lisa alrededor de la lona
    x = i / 2; malla([pano(x, .50), pano(x + .5, .50), pano(x + .5, .63), pano(x, .63)], [(0, 1, 2, 3)], 'azul', 'fijo', False)
manguera([(cumbre - ARRIBA * .28, .29), (cumbre - ARRIBA * .13, .19)], 'azul', 'fijo', 10)

# ---- Muro de piedras redondas, abierto por la puerta ----
for fila, (n, r, z) in enumerate(((17, .27, .20), (16, .23, .52))):
    for k in range(n):
        a = .50 + (math.tau - 1.0) * (k + .25 * fila) / (n - 1 + .5 * fila); canto(giro(a, 1.80, z) + V((0, .18, 0)), r)
for s in (-1, 1):                                               # colmillos de la puerta
    p = V((.74 * s, -1.50, 0)); d = V((-s, 0, 0))
    cuerno([p, p + V((0, 0, .70)) - d * .16, p + V((0, 0, 1.25)) + d * .10, p + V((0, 0, 1.5)) + d * .60], .14, 'hueso', 'fijo', 9)

# ---- Tirachinas gigante: horquilla de tronco, correa azul y una piedra cargada ----
p = V((1.78, -1.45, 0)); cruz = p + ARRIBA * .95
tubo(p, cruz, .13, .12, 'madera', 'fijo', 8); manguera([(cruz - ARRIBA * .16, .16), (cruz + ARRIBA * .02, .16)], 'azul', 'fijo', 9)
puntas = [cruz + V((.50 * s, 0, .88)) for s in (-1, 1)]
for q in puntas:
    manguera([(cruz, .11), (cruz.lerp(q, .5) + V(((q.x - cruz.x) * .22, 0, 0)), .095), (q, .08)], 'madera', 'fijo', 8)
    manguera([(q - ARRIBA * .20, .115), (q - ARRIBA * .06, .11)], 'hueso', 'fijo', 8)
    tubo(q - ARRIBA * .13, cruz + V((0, -.32, .42)), .04, .05, 'azul', 'fijo', 6)
canto(cruz + V((0, -.36, .42)), .19)
# Monton de municion
for x, y, z in ((0, 0, 0), (.36, .02, 0), (.18, -.28, 0), (.18, -.08, .27)): canto(V((.98 + x, -1.98 + y, .17 + z)), .19)

# ---- Fogata y estandarte, como en los demas campamentos ----
f = V((FUEGO.x, FUEGO.y - .25, 0))
for k in range(8): bola(f + giro(k * math.tau / 8, .32, .07), (.12, .11, .11), 'piedra', 'fijo', detalle=1, suave=False)
for m, r, h, d in (('fuera', .21, .66, 0), ('medio', .15, .46, .12), ('dentro', .09, .28, .22)):
    manguera([(f + V((0, -d, .10)), r * .6), (f + V((0, -d, .10 + h * .25)), r), (f + V((.02, -d, .10 + h * .6)), r * .5), (f + V((0, -d, .10 + h)), .01)], m, 'fuego', 8)
p = V((TELA.x - .03, TELA.y, 0)); tubo(p, p + ARRIBA * 2.8, .07, .05, 'madera', 'fijo', 7); bola(p + ARRIBA * 2.87, (.11, .13, .11), 'hueso', 'fijo', detalle=2)
malla([p + V((x, -.06, z)) for z in (2.60, 1.90) for x in (.04, .36, .66)] + [p + V((.20, -.06, 1.67)), p + V((.52, -.06, 1.71))], [(0, 1, 4, 3), (1, 2, 5, 4), (3, 4, 6), (4, 5, 7)], 'azul', 'tela')
T.unir('campamento')
accion('reposo')
for k in range(4):
    o = math.sin(k * math.tau / 4)
    poner(k, {'fuego': marco(FUEGO, ARRIBA + V((.12 * o, 0, 0)), FRENTE), 'tela': marco(TELA, V((1, .22 * o, -.05 * o)), FRENTE)}, escalas={'fuego': (1, 1 + .18 * math.cos(k * math.tau / 4), 1)})
T.guardar('campamento_lanzapiedras', 'reposo')
