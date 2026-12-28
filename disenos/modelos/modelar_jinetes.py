"""Modela el campamento de los jinetes de mamut. Crea campamento_jinetes.blend.

    blender --background --factory-startup --python modelar_jinetes.py

Es de la misma familia que los otros: tienda de pieles, estandarte azul y fogata.
Se distingue por la piel lanuda, el craneo de mamut sobre la puerta, la cerca de troncos, el heno y el abrevadero.
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T
from taller import V, FRENTE, ARRIBA, bola, tubo, manguera, cuerno, malla, marco, accion, poner

T.empezar({'piedra': ('roca', .5, 4), 'madera': ('sendero', .6, 7), 'hueso': ('hueso', .15, 6), 'azul': ('azul', .4, 8), 'lana': ('cuero', .5, 5), 'heno': ('sendero', .9, 12), 'paja': ('hueso', .3, 9), 'agua': ('agua', .1, 3),
           'oscuro': ('pelo', .5, 6), 'fuera': ('fuego', 0, 1, .15), 'medio': ('fuego', 0, 1, .45), 'dentro': ('fuego', 0, 1, .95)})
giro = lambda a, r, z=0: V((math.sin(a) * r, -math.cos(a) * r, z))      # a = 0 es delante, hacia la camara
FUEGO, TELA = V((-1.36, -1.62, .15)), V((-1.62, -.20, 2.65))
T.esqueleto({'fijo': ((0, 0, 0), FRENTE, ARRIBA), 'fuego': (FUEGO, ARRIBA, FRENTE), 'tela': (TELA, V((1, 0, 0)), FRENTE)})

# ---- Tienda redonda como el lomo de un mamut, con el pelo colgando en tres pisos ----
EJE = V((0, .30, 0))
RADIO = ((0, 1.38), (.6, 1.40), (1.2, 1.22), (1.7, .92), (2.1, .52), (2.3, .12))
def radio(z):
    for (a, r), (b, s) in zip(RADIO, RADIO[1:]):
        if z <= b: return r + (s - r) * (z - a) / (b - a)
    return .1
manguera([(EJE + ARRIBA * z, r) for z, r in RADIO], 'lana', 'fijo', 18)
for piso, (z, largo, n) in enumerate(((.85, .72, 22), (1.45, .66, 18), (1.95, .55, 13))):
    for k in range(n):
        a = (k + .5 * (piso % 2)) * math.tau / n
        if piso == 0 and math.cos(a) > .86: continue            # la puerta
        p = lambda alto, sale: giro(a, radio(max(0, alto)) + sale, max(.03, alto)) + EJE
        manguera([(p(z, -.02), .13), (p(z - largo * .5, .06), .15), (p(z - largo, .10), .02)], 'oscuro' if (k + piso) % 3 == 0 else 'lana', 'fijo', 6)
manguera([(EJE + ARRIBA * 2.12, .54), (EJE + ARRIBA * 2.24, .40)], 'azul', 'fijo', 12)
bola(EJE + ARRIBA * 2.34, (.36, .36, .20), 'oscuro', 'fijo', detalle=2, rugoso=.08)
malla([V((-.50, -1.12, 0)), V((.50, -1.12, 0)), V((.40, -1.13, .75)), V((0, -1.10, 1.10)), V((-.40, -1.13, .75))], [(0, 1, 2, 3, 4)], 'oscuro', 'fijo')

# ---- Craneo de mamut sobre la puerta, con los colmillos hasta el suelo ----
c = V((0, -1.10, 1.50))
bola(c + V((0, .02, .14)), (.40, .32, .38), 'hueso', 'fijo', rugoso=.02); bola(c + V((0, -.16, -.16)), (.27, .22, .26), 'hueso', 'fijo', detalle=2)
bola(c + V((0, -.33, .10)), (.09, .09, .10), 'oscuro', 'fijo', detalle=2)
for s in (-1, 1):
    bola(c + V((.20 * s, -.20, .30)), (.10, .10, .10), 'oscuro', 'fijo', detalle=2)
    q = [c + V((.20 * s, -.24, -.22)), c + V((.52 * s, -.36, -.52)), c + V((.80 * s, -.52, -.98)), c + V((.72 * s, -.86, -1.30)), c + V((.40 * s, -1.14, -1.18)), c + V((.22 * s, -1.22, -.86))]
    cuerno(q, .17, 'hueso', 'fijo', 9); manguera([(q[1].lerp(q[2], t), .165) for t in (.10, .42)], 'azul', 'fijo', 9)

# ---- Cerca de troncos, abierta por delante ----
postes = [giro(.98 + (math.tau - 1.96) * k / 9, 1.90) + V((0, .12, 0)) for k in range(10)]
for k, p in enumerate(postes):
    tubo(p, p + ARRIBA * (.92 + .08 * (k % 2)), .11, .10, 'madera', 'fijo', 7); manguera([(p + ARRIBA * .56, .125), (p + ARRIBA * .68, .125)], 'hueso', 'fijo', 7)
    if k:
        for z in (.38, .74): tubo(postes[k - 1] + ARRIBA * z, p + ARRIBA * (z + .04), .07, .07, 'madera', 'fijo', 6)
# Manta de montar puesta a secar en el lado derecho de la cerca
a, b = postes[0].lerp(postes[1], .12), postes[0].lerp(postes[1], .88); f = V((b.y - a.y, a.x - b.x, 0)).normalized() * .13
if f.x < 0: f = -f
malla([a + f + ARRIBA * .22, b + f + ARRIBA * .22, a + f * .8 + ARRIBA * .84, b + f * .8 + ARRIBA * .84, a - f + ARRIBA * .84, b - f + ARRIBA * .84], [(0, 1, 3, 2), (2, 3, 5, 4)], 'azul', 'fijo')

# ---- Heno y abrevadero de tronco vaciado ----
h = V((1.38, -1.62, 0)); bola(h + ARRIBA * .16, (.50, .40, .34), 'heno', 'fijo', detalle=2, rugoso=.12, suave=False)
for k in range(26):                                             # pajas sueltas que caen por los lados
    a, r = random.uniform(0, math.tau), random.uniform(.02, .34); p = h + giro(a, r, .52 - r * .6); cuerno([p, p + giro(a, .12, .02), p + giro(a, .26, -.14)], .05, 'paja' if k % 3 else 'heno', 'fijo', 4)
p, q = V((.42, -2.42, .17)), V((1.16, -2.42, .17))
tubo(p, q, .19, .19, 'madera', 'fijo', 9)
malla([p + V((.07, -.12, .175)), q + V((-.07, -.12, .175)), q + V((-.07, .12, .175)), p + V((.07, .12, .175))], [(0, 1, 2, 3)], 'agua', 'fijo')

# ---- Fogata y estandarte, como en los demas campamentos ----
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
T.guardar('campamento_jinetes', 'reposo')
