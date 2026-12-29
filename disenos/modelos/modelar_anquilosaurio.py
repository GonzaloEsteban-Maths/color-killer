"""Modela el anquilosaurio y lo anima. Crea anquilosaurio.blend.

    blender --background --factory-startup --python modelar_anquilosaurio.py

Bajo y ancho como un tanque: coraza roja con franjas de cuero, placas y puas de hueso, y una maza en la cola.
Ataca dando una vuelta entera: la maza pasa por delante en el fotograma 3, que es cuando llega el golpe.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T
from taller import V, Matrix, FRENTE, ARRIBA, marco, doblar, accion, poner, bola, tubo, manguera, cuerno

T.empezar({'piel': ('cuero', .5, 5), 'coraza': ('rojo', .35, 6), 'hueso': ('hueso', .15, 6), 'franja': ('cuero', .35, 6), 'boca': ('pelo', 0, 1), 'ojo': ('fuego', 0, 1, .95)})
C, NUCA = V((0, 0, 1.02)), V((0, -1.22, 1.02))
COLA = [V((0, 1.12, 1.02)), V((0, 1.80, .92))]
PATAS = {'dd': V((-.62, -.74, .84)), 'di': V((.62, -.74, .84)), 'td': V((-.60, .70, .88)), 'ti': V((.60, .70, .88))}
L1, L2 = .44, .44
H = {'cuerpo': (C, FRENTE, ARRIBA), 'cabeza': (NUCA, FRENTE, ARRIBA), 'boca': (NUCA + V((0, -.30, -.20)), FRENTE, ARRIBA), 'cola0': (COLA[0], -FRENTE, ARRIBA), 'cola1': (COLA[1], -FRENTE, ARRIBA)}
for l, p in PATAS.items(): H['muslo_' + l] = (p, -ARRIBA, FRENTE); H['pierna_' + l] = (p - ARRIBA * L1, -ARRIBA, FRENTE); H['pie_' + l] = (p - ARRIBA * (L1 + L2), FRENTE, ARRIBA)
T.esqueleto(H)

# Cuerpo: por debajo, piel; por encima, una coraza ancha y aplanada
manguera([((0, 1.32, 1.00), .24), ((0, 1.02, 1.00), .42), ((0, .50, 1.00), .56), ((0, -.10, 1.00), .60), ((0, -.70, 1.00), .52), ((0, -1.12, 1.02), .36), ((0, -1.32, 1.02), .26)], 'piel', 'cuerpo', 18, 1.55)
o = bola((0, -.02, 1.12), (1.02, 1.34, .48), 'coraza', 'cuerpo', detalle=5); o.data.materials.append(T.MATS['franja'])
for f in o.data.polygons:       # franjas de cuero entre las filas de placas
    if ((f.center.y + 1.10) / .36) % 1 > .62: f.material_index = 1
def lomo(x, y): return V((x, y, 1.12 + .48 * math.sqrt(max(0, 1 - (x / 1.02) ** 2 - ((y + .02) / 1.34) ** 2))))
for y in (-.92, -.56, -.20, .16, .52, .88):       # filas de placas con pico
    for x, r in ((0, .12), (.36, .15), (.70, .13)):
        if (x / 1.02) ** 2 + (y / 1.34) ** 2 > .86: continue
        for s in ((-1, 1) if x else (1,)):
            p = lomo(x * s, y); q = V((x * s * .35, .08, .13)); cuerno([p - q * .25, p + q * .45, p + q], r, 'hueso', 'cuerpo', 6)
for s in (-1, 1):       # puas grandes de los costados
    for y, l in ((-1.00, .34), (-.62, .50), (-.22, .54), (.18, .50), (.56, .42), (.92, .30)):
        x = 1.0 * math.sqrt(1 - (y / 1.40) ** 2); a = V((x * s * .92, y, 1.06)); cuerno([a, a + V((l * .55 * s, .04, .03)), a + V((l * s, .14, .10))], .14, 'hueso', 'cuerpo', 7)
# Cola: gruesa, con anillos de placas y la maza
manguera([(COLA[0] - V((0, .15, 0)), .36), (COLA[0].lerp(COLA[1], .5), .25), (COLA[1] + V((0, .04, 0)), .18)], 'piel', 'cola0', 12, 1.2)
for t in (.25, .75):
    for s in (-1, 1): a = COLA[0].lerp(COLA[1], t) + V((.24 * s, 0, .06)); cuerno([a, a + V((.14 * s, .04, .04)), a + V((.26 * s, .12, .06))], .09, 'hueso', 'cola0', 6)
manguera([(COLA[1] - V((0, .05, 0)), .18), (COLA[1] + V((0, .40, -.04)), .14), (COLA[1] + V((0, .80, -.02)), .14)], 'piel', 'cola1', 10)
MAZA = COLA[1] + V((0, 1.00, .02))
for s in (-1, 1): bola(MAZA + V((.21 * s, 0, 0)), (.27, .33, .23), 'hueso', 'cola1', detalle=3)
bola(MAZA + V((0, .20, .02)), (.20, .18, .18), 'hueso', 'cola1', detalle=2); bola(MAZA + V((0, -.08, .10)), (.16, .22, .16), 'coraza', 'cola1', detalle=2)
# Cabeza: ancha y triangular, con casco y cuatro cuernos cortos
n = NUCA; antes = len(T.piezas)
manguera([(n + V((0, .15, 0)), .29), (n + V((0, -.22, .02)), .32), (n + V((0, -.52, -.04)), .25), (n + V((0, -.76, -.10)), .15)], 'piel', 'cabeza', 14, 1.25)
manguera([(n + V((0, -.68, -.07)), .16), (n + V((0, -.84, -.14)), .10), (n + V((0, -.90, -.22)), .03)], 'hueso', 'cabeza', 8, 1.2)
manguera([(n + V((0, -.18, -.20)), .19), (n + V((0, -.72, -.24)), .10)], 'piel', 'boca', 10, 1.3)
bola(n + V((0, -.20, .17)), (.37, .40, .17), 'coraza', 'cabeza', detalle=3)
for s in (-1, 1):
    a = n + V((.30 * s, -.02, .20)); cuerno([a, a + V((.16 * s, .10, .10)), a + V((.30 * s, .24, .16))], .11, 'hueso', 'cabeza', 7)
    a = n + V((.34 * s, -.10, -.06)); cuerno([a, a + V((.14 * s, .06, -.04)), a + V((.26 * s, .14, -.06))], .10, 'hueso', 'cabeza', 7)
    bola(n + V((.315 * s, -.42, .06)), (.05, .075, .055), 'ojo', 'cabeza', detalle=2)
for o in T.piezas[antes:]:      # la cabeza, un cuarto mas grande
    for v in o.data.vertices: v.co = n + (v.co - n) * 1.25
for l, p in PATAS.items():
    s = -1 if l[1] == 'd' else 1; g = .26 if l[0] == 't' else .23; r, t = p - ARRIBA * L1, p - ARRIBA * (L1 + L2)
    manguera([(p + V((-.08 * s, 0, .20)), g), (p + V((0, 0, -.08)), g * 1.08), (r, g * .80)], 'piel', 'muslo_' + l, 12); bola(r, (g * .80,) * 3, 'piel', 'muslo_' + l, detalle=2)
    tubo(r, t, g * .80, g * .74, 'piel', 'pierna_' + l, 12); bola(t + V((0, -.04, .06)), (g * .96, g * 1.04, .13), 'piel', 'pie_' + l, detalle=2)
    for x in (-.6, 0, .6): bola(t + V((x * g, -g * (1.06 - abs(x) * .3), .05)), (.065, .07, .07), 'hueso', 'pie_' + l, detalle=1)
T.unir('anquilosaurio')

SUELO = {'dd': (-.66, -.76, 0), 'di': (.66, -.70, 0), 'td': (-.64, .70, 0), 'ti': (.64, .76, 0)}
def postura(k, c=(0, 0, 1.0), cabecea=0, balancea=0, cabeza=0, vira=0, ladea=0, boca=0, cola=(0, 0), pies=SUELO, todo=Matrix()):
    """cabecea: cuerpo hacia arriba; balancea: cuerpo de lado; cola: caida y giro; cabeza, vira, ladea: inclinacion, giro y vuelco de la cabeza."""
    P = {}; c = V(c); X = lambda a: Matrix.Rotation(-a, 3, 'X'); Z = lambda a: Matrix.Rotation(a, 3, 'Z'); Y = lambda a: Matrix.Rotation(a, 3, 'Y')
    B = X(cabecea) @ Y(balancea); lleva = lambda p: c + B @ (V(p) - C)
    P['cuerpo'] = marco(c, B @ FRENTE, B @ ARRIBA); q = lleva(NUCA); K = Z(vira) @ X(cabeza) @ Y(ladea); P['cabeza'] = marco(q, K @ FRENTE, K @ ARRIBA)
    J = K @ X(-boca); P['boca'] = marco(q + K @ V((0, -.30, -.20)), J @ FRENTE, J @ ARRIBA); p = lleva(COLA[0])
    for i in (0, 1):
        g = Z(cola[1] * (i + 1)) @ B @ X(-cola[0] * (i + 1)); P[f'cola{i}'] = marco(p, g @ -FRENTE, g @ ARRIBA); p = p + g @ (COLA[1] - COLA[0])
    for l, h in PATAS.items():
        a = lleva(h); x, y, z = pies[l]; r, t = doblar(a, V((x, y, z + .02)), L1, L2, V((0, 1 if l[0] == 'd' else -1, 0)))
        P['muslo_' + l], P['pierna_' + l] = marco(a, r - a, FRENTE), marco(r, t - r, FRENTE); P['pie_' + l] = marco(t, V((0, -1, -.5 * min(1, z * 4))), ARRIBA)
    poner(k, P, todo)

accion('reposo')
for k, r in enumerate((0, .5, 1, .5)): postura(k, (0, 0, 1.0 - .02 * r), 0, 0, -.04 - .06 * r, .06 * (r - .5), cola=(.02, .16 * (r - .5) * (1 if k < 2 else -1)))
accion('caminar')
for k in range(8):
    f = k / 8; o = math.sin(math.tau * f); pies = {}
    for l, g in (('dd', 0), ('ti', .10), ('di', .5), ('td', .60)): y, z = T.paso_de(f + g, .24, .17, .60); x, y0, _ = SUELO[l]; pies[l] = (x, y0 + y, z)
    postura(k, (0, 0, 1.0 + .02 * math.cos(2 * math.tau * f)), .01 * math.cos(2 * math.tau * f), .05 * o, -.06 + .05 * math.cos(2 * math.tau * f), .07 * o, cola=(.03, .16 * o), pies=pies)
accion('atacar')      # se agacha, da una vuelta entera y la cola barre por delante; el golpe llega en el fotograma 3
for k, (g, z, giro, q) in enumerate(((-25, .92, .22, dict(cabeza=-.10)), (55, .96, -.18, dict(cabeza=.05, boca=.2)), (125, 1.0, -.30, dict(boca=.35)),
                                     (185, 1.02, -.12, dict(boca=.45, cabeza=.12)), (265, 1.0, .16, dict(boca=.3)), (335, .98, .10, dict()))):
    alza = .12 if 0 < k < 5 else 0
    pies = {**SUELO, 'dd': (-.66, -.76, alza * (k % 2)), 'di': (.66, -.70, alza * (1 - k % 2)), 'td': (-.64, .70, alza * (1 - k % 2)), 'ti': (.64, .76, alza * (k % 2))}
    postura(k, (0, 0, z), balancea=.06 * (1 if k in (1, 2, 3) else 0), cola=(-.05, giro), pies=pies, todo=Matrix.Rotation(math.radians(g), 4, 'Z'), **q)
accion('dano')
for k, a in enumerate((.6, 1, .4)): postura(k, (0, .10 * a, 1.0 - .06 * a), .04 * a, .05 * a, .16 * a, .20 * a, .16 * a, .4 * a, (-.04 * a, -.18 * a))
accion('morir')       # vuelca de lado y queda panza arriba, con las patas al aire
for k, (cae, alto, q) in enumerate(((0, .98, dict(cabeza=.35, boca=.5, vira=.1, cola=(-.08, .10))), (.45, 1.05, dict(cabeza=.10, boca=.5, vira=.2, cola=(-.04, .16))), (1.35, 1.10, dict(cabeza=0, boca=.4, vira=.2, cola=(0, .18))),
                                     (2.30, .88, dict(cabeza=.10, boca=.35, vira=.15, cola=(.04, .12))), (2.80, .68, dict(cabeza=.16, boca=.3, vira=.12, cola=(.07, .10))), (2.72, .68, dict(cabeza=.16, boca=.3, vira=.12, cola=(.07, .10))))):
    e = min(1, cae / 2); G = Matrix.Translation(V((.9 * e, 0, alto))) @ Matrix.Rotation(cae, 4, 'Y') @ Matrix.Translation(V((0, 0, -1.0)))
    postura(k, (0, 0, 1.0), pies={l: (x * (1 + .12 * e), y * (1 - .10 * e), .20 * e) for l, (x, y, _) in SUELO.items()}, todo=G, **q)
T.guardar('anquilosaurio', 'reposo')
