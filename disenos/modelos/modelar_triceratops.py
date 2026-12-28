"""Modela el triceratops y lo anima. Crea triceratops.blend.

    blender --background --factory-startup --python modelar_triceratops.py
    blender --background --factory-startup --python modelar_triceratops.py -- bruk    (crea bruk.blend)

Unos 4,8 m; en el juego mide 8, por la "escala" de triceratops.json. Malva, con la cresta roja y naranja y tres cuernos enormes.
El de Bruk, el heroe, lleva la cresta azul con borde dorado, manta azul y a Bruk encima (jinete.py).
Es un macho joven: su montura mide 6,5 m (E), y Bruk, lo mismo que las demas personas.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T
from taller import V, Matrix, FRENTE, ARRIBA, marco, doblar, accion, poner

BRUK = 'bruk' in sys.argv; E = 1.35 if BRUK else 1.0
if BRUK:
    import jinete
    jinete.usar('bruk', V((0, .16, 2.28)) * E, V((.84, -.24, -.32)))
# Todo se escribe a tamano de triceratops normal y estas funciones lo agrandan.
e = lambda p: V(p) * E
def bola(c, r, m, h, giro=(0, 0, 0), detalle=3, rugoso=0): T.bola(e(c), [x * E for x in r], m, h, giro, detalle, rugoso)
def tubo(a, b, r1, r2, m, h, lados=10): T.tubo(e(a), e(b), r1 * E, r2 * E, m, h, lados)
def manguera(ps, m, h, lados=12, aplasta=1.0): T.manguera([(e(p), r * E) for p, r in ps], m, h, lados, aplasta)
def cuerno(ps, r, m, h, lados=8): T.cuerno([e(p) for p in ps], r * E, m, h, lados)
def malla(pts, caras, m, h): T.malla([e(p) for p in pts], caras, m, h)
MATERIALES = {'piel': ('malva', .5, 5), 'cresta': ('rojo', .3, 7), 'borde': ('lomo', .2, 7), 'hueso': ('hueso', .15, 6), 'boca': ('pelo', 0, 1), 'ojo': ('fuego', 0, 1, .95)}
if BRUK: MATERIALES.update(jinete.MATERIALES, cresta=('azul', .3, 7), borde=('rubio', .2, 7))
T.empezar(MATERIALES)
C, NUCA = V((0, 0, 1.35)), V((0, -1.18, 1.38))
COLA = [V((0, 1.10, 1.30)), V((0, 1.72, 1.05))]
PATAS = {'dd': V((-.52, -.78, 1.05)), 'di': V((.52, -.78, 1.05)), 'td': V((-.50, .72, 1.12)), 'ti': V((.50, .72, 1.12))}
L1, L2 = .56, .56
H = {'cuerpo': (C, FRENTE, ARRIBA), 'cabeza': (NUCA, FRENTE, ARRIBA), 'boca': (NUCA + V((0, -.45, -.38)), FRENTE, ARRIBA), 'cola0': (COLA[0], -FRENTE, ARRIBA), 'cola1': (COLA[1], -FRENTE, ARRIBA)}
for l, p in PATAS.items(): H['muslo_' + l] = (p, -ARRIBA, FRENTE); H['pierna_' + l] = (p - ARRIBA * L1, -ARRIBA, FRENTE); H['pie_' + l] = (p - ARRIBA * (L1 + L2), FRENTE, ARRIBA)
H = {n: (V(c) * E, d, r) for n, (c, d, r) in H.items()}
if BRUK: H.update(jinete.huesos())
T.esqueleto(H)

manguera([((0, 1.38, 1.25), .30), ((0, 1.05, 1.34), .56), ((0, .55, 1.42), .78), ((0, 0, 1.44), .84), ((0, -.55, 1.38), .76), ((0, -1.0, 1.34), .56), ((0, -1.25, 1.34), .40)], 'piel', 'cuerpo', 18, .92)
for k in range(9):      # placas del lomo
    y = 1.05 - k * .23
    if BRUK and -.60 < y < .70: continue      # aqui va la manta
    z = 1.44 + .84 * math.sqrt(max(0, 1 - (y / 1.75) ** 2)) - .06; cuerno([(0, y - .08, z - .06), (0, y + .02, z + .10), (0, y + .16, z + .16)], .11, 'hueso', 'cuerpo', 6)
for s in (-1, 1):
    for y, z, r in ((.75, 1.55, .13), (.30, 1.75, .15), (-.20, 1.70, .14), (-.62, 1.58, .11), (.10, 1.40, .12)): bola((s * (.80 - (z - 1.4) * .75), y, z), (r * .6, r, r), 'piel', 'cuerpo', detalle=2)
manguera([(COLA[0] - V((0, .15, 0)), .42), (COLA[0].lerp(COLA[1], .5), .32), (COLA[1] + V((0, .04, 0)), .20)], 'piel', 'cola0', 12)
manguera([(COLA[1] - V((0, .05, 0)), .21), (COLA[1] + V((0, .32, -.10)), .12), (COLA[1] + V((0, .66, -.14)), .02)], 'piel', 'cola1', 10)
# Cabeza: hocico con pico, cresta inclinada hacia atras y tres cuernos
n = NUCA
manguera([(n + V((0, .15, 0)), .40), (n + V((0, -.22, -.03)), .43), (n + V((0, -.58, -.14)), .33), (n + V((0, -.88, -.25)), .20)], 'piel', 'cabeza', 14, .85)
manguera([(n + V((0, -.80, -.20)), .20), (n + V((0, -.98, -.28)), .15), (n + V((0, -1.10, -.44)), .04)], 'hueso', 'cabeza', 8, .75)
manguera([(n + V((0, -.30, -.34)), .22), (n + V((0, -.88, -.44)), .11)], 'piel', 'boca', 10, .9)
def disco(rx, rz, fondo, mat, atras, lados=26):
    """La cresta: un escudo curvado y echado hacia atras."""
    pts, caras = [], []; G = Matrix.Rotation(-.62, 3, 'X')
    for cara in (0, 1):
        pts.append(n + V((0, atras, .12)) + G @ V((0, cara * fondo, .30)))
        for anillo in (.5, 1):
            for k in range(lados):
                a = k * math.tau / lados; x, z = math.cos(a) * rx * anillo, math.sin(a) * rz * anillo
                pts.append(n + V((0, atras, .12)) + G @ V((x, cara * fondo + (x / rx) ** 2 * .22, .30 + z)))
    m = 1 + 2 * lados
    for c in (0, 1):
        o = c * m
        for k in range(lados):
            q = (k + 1) % lados; caras += [(o, o + 1 + k, o + 1 + q), (o + 1 + k, o + 1 + lados + k, o + 1 + lados + q, o + 1 + q)]
    caras += [(1 + lados + k, 1 + lados + (k + 1) % lados, m + 1 + lados + (k + 1) % lados, m + 1 + lados + k) for k in range(lados)]
    malla(pts, caras, mat, 'cabeza'); return G
G = disco(.98, .80, .13, 'borde', .02); disco(.80, .63, .10, 'cresta', -.06)
for k in range(11):     # puntas de hueso alrededor
    a = math.radians(-18 + k * 21.6); x, z = math.cos(a), math.sin(a); p = n + V((0, .02, .12)) + G @ V((x * .94, .06 + x * x * .22, .30 + z * .77)); d = G @ V((x, 0, z))
    cuerno([p, p + d * .14, p + d * .25], .11, 'hueso', 'cabeza', 6)
for s in (-1, 1):
    a = n + V((.24 * s, -.34, .26)); cuerno([a, a + V((.08 * s, -.28, .26)), a + V((.13 * s, -.66, .40)), a + V((.12 * s, -1.06, .42))], .15, 'hueso', 'cabeza', 9)
    bola(n + V((.33 * s, -.42, .06)), (.05, .08, .06), 'ojo', 'cabeza', detalle=2); bola(n + V((.29 * s, -.40, .16)), (.12, .19, .08), 'piel', 'cabeza', detalle=2)
a = n + V((0, -.72, .06)); cuerno([a, a + V((0, -.14, .20)), a + V((0, -.24, .42))], .12, 'hueso', 'cabeza', 8)
for l, p in PATAS.items():
    s = -1 if l[1] == 'd' else 1; g = .30 if l[0] == 't' else .25; r, t = p - ARRIBA * L1, p - ARRIBA * (L1 + L2)
    manguera([(p + V((-.08 * s, 0, .25)), g), (p + V((0, 0, -.10)), g * 1.08), (r, g * .74)], 'piel', 'muslo_' + l, 12); bola(r, (g * .74,) * 3, 'piel', 'muslo_' + l, detalle=2)
    tubo(r, t, g * .74, g * .70, 'piel', 'pierna_' + l, 12); bola(t + V((0, -.04, .06)), (g * .92, g, .13), 'piel', 'pie_' + l, detalle=2)
    for x in (-.6, 0, .6): bola(t + V((x * g, -g * (1.02 - abs(x) * .3), .05)), (.065, .07, .07), 'hueso', 'pie_' + l, detalle=1)
if BRUK:
    LOMO = [((0, 1.05, 1.34), .56), ((0, .55, 1.42), .78), ((0, 0, 1.44), .84), ((0, -.55, 1.38), .76), ((0, -1.0, 1.34), .56)]
    def en_lomo(y, a, sale):
        for (p, r), (q, r2) in zip(LOMO, LOMO[1:]):
            if q[1] <= y <= p[1]: t = (p[1] - y) / (p[1] - q[1]); r = r + (r2 - r) * t + sale; return V((math.sin(a) * r * .92, y, p[2] + (q[2] - p[2]) * t + math.cos(a) * r))
    def manta(y0, y1, ancho, mat, sale, n=12):
        ys = [y0 + (y1 - y0) * i / 4 for i in range(5)]; pts = [en_lomo(y, -ancho + 2 * ancho * k / n, sale) for y in ys for k in range(n + 1)]
        malla(pts, [(f * (n + 1) + k, f * (n + 1) + k + 1, (f + 1) * (n + 1) + k + 1, (f + 1) * (n + 1) + k) for f in range(4) for k in range(n)], mat, 'cuerpo')
    manta(.72, -.58, 1.45, 'oro', .04); manta(.62, -.48, 1.32, 'azul', .065); manta(.40, -.24, .60, 'cuero', .10)
    for s in (-1, 1):
        for k in range(6): p = en_lomo(.62 - k * .22, s * 1.43, .05); cuerno([p, p + V((.02 * s, 0, -.12)), p + V((.02 * s, 0, -.26))], .07, 'azul', 'cuerpo', 6)
        a = n + V((.24 * s, -.34, .26)); q, w = a + V((.08 * s, -.28, .26)), a + V((.13 * s, -.66, .40))
        manguera([(q.lerp(w, .05), .145), (q.lerp(w, .45), .125)], 'oro', 'cabeza', 9)      # aros en los cuernos
    jinete.modelar()
T.unir('triceratops')

SUELO = {'dd': (-.52, -.78, 0), 'di': (.52, -.72, 0), 'td': (-.50, .72, 0), 'ti': (.50, .78, 0)}
def postura(k, c=(0, 0, 1.30), cabecea=0, balancea=0, cabeza=0, vira=0, ladea=0, boca=0, cola=(0, 0), pies=SUELO, todo=Matrix(), monta={}):
    """cabecea: cuerpo hacia arriba; balancea: cuerpo de lado; cabeza, vira, ladea: inclinacion, giro y vuelco de la cabeza."""
    P = {}; c = V(c); X = lambda a: Matrix.Rotation(-a, 3, 'X'); Z = lambda a: Matrix.Rotation(a, 3, 'Z'); Y = lambda a: Matrix.Rotation(a, 3, 'Y')
    B = X(cabecea) @ Y(balancea); lleva = lambda p: c + B @ (V(p) - C)
    P['cuerpo'] = marco(c, B @ FRENTE, B @ ARRIBA); q = lleva(NUCA); K = Z(vira) @ X(cabeza) @ Y(ladea); P['cabeza'] = marco(q, K @ FRENTE, K @ ARRIBA)
    J = K @ X(-boca); P['boca'] = marco(q + K @ V((0, -.45, -.38)), J @ FRENTE, J @ ARRIBA); p = lleva(COLA[0])
    for i in (0, 1):
        g = Z(cola[1] * (i + 1)) @ B @ X(-cola[0] * (i + 1)); P[f'cola{i}'] = marco(p, g @ -FRENTE, g @ ARRIBA); p = p + g @ (COLA[1] - COLA[0])
    for l, h in PATAS.items():
        a = lleva(h); x, y, z = pies[l]; r, t = doblar(a, V((x, y, z + .02)), L1, L2, V((0, 1 if l[0] == 'd' else -1, 0)))
        P['muslo_' + l], P['pierna_' + l] = marco(a, r - a, FRENTE), marco(r, t - r, FRENTE); P['pie_' + l] = marco(t, V((0, -1, -.5 * min(1, z * 4))), ARRIBA)
    for m in P.values(): m.translation = m.translation * E
    if BRUK: P.update(jinete.postura(lambda p: lleva(V(p) / E) * E, B, X(cabecea * .5) @ Y(balancea * .4), todo, **monta))
    poner(k, P, todo)

accion('reposo')
for k, r in enumerate((0, .5, 1, .5)): postura(k, (0, 0, 1.30 - .02 * r), 0, 0, -.05 - .06 * r, .06 * (r - .5), cola=(0, .14 * (r - .5) * (1 if k < 2 else -1)), monta=dict(inclina=.06 + .03 * r))
accion('caminar')
for k in range(8):
    f = k / 8; o = math.sin(math.tau * f); pies = {}
    for l, g in (('dd', 0), ('ti', .10), ('di', .5), ('td', .60)): y, z = T.paso_de(f + g, .28, .22, .58); x, y0, _ = SUELO[l]; pies[l] = (x * .94, y0 + y, z)
    postura(k, (0, 0, 1.30 + .03 * math.cos(2 * math.tau * f)), .015 * math.cos(2 * math.tau * f), .035 * o, -.10 + .05 * math.cos(2 * math.tau * f), .05 * o, cola=(.02, .10 * o), pies=pies, monta=dict(inclina=.12 - .04 * math.cos(2 * math.tau * f), vuelta=.05 * o, lanza=(-.10, -.35, 1)))
def carga(inclina, vuelta, mano, apunta): return dict(inclina=inclina, vuelta=vuelta, manos={'d': mano, 'i': (.20, -.50, .14)}, lanza=apunta)
CARGA = [carga(.10, -.15, (-.56, -.20, .40), (-.05, -.8, .7)), carga(.05, -.35, (-.54, .06, .50), (0, -1, .15)), carga(.35, .05, (-.48, -.45, .36), (0, -1, -.05)),
         carga(.45, .32, (-.34, -.68, .36), (.05, -1, -.10)), carga(.42, .32, (-.34, -.66, .40), (.05, -1, .05)), carga(.20, .10, (-.52, -.42, .30), (-.05, -.6, .9))]
accion('atacar')      # baja la cabeza, embiste y levanta los cuernos; el golpe llega en el fotograma 3
for k, q in enumerate((
    dict(c=(0, .16, 1.24), cabecea=-.03, cabeza=-.30, cola=(-.05, .05)), dict(c=(0, .28, 1.18), cabecea=-.07, cabeza=-.62, cola=(-.10, .08)),
    dict(c=(0, -.10, 1.22), cabecea=-.06, cabeza=-.55), dict(c=(0, -.36, 1.32), cabecea=.08, cabeza=.22, boca=.35, cola=(.06, -.05)),
    dict(c=(0, -.32, 1.36), cabecea=.12, cabeza=.40, ladea=.12, boca=.4, cola=(.08, -.08)), dict(c=(0, -.10, 1.30), cabecea=.03, cabeza=.05, boca=.1))):
    d = -.30 if k in (2, 3, 4) else 0; postura(k, **q, pies={**SUELO, 'dd': (-.52, -.78 + d, .14 if k == 2 else 0), 'di': (.52, -.72 + d * .6, 0)}, monta=CARGA[k])
accion('dano')
for k, a in enumerate((.6, 1, .4)): postura(k, (0, .14 * a, 1.29), .05 * a, .05 * a, .18 * a, .24 * a, .22 * a, .4 * a, (-.05 * a, -.15 * a), monta=dict(inclina=.08 - .30 * a, vuelta=.2 * a))
accion('morir')       # doblan las patas y se vence de lado
def vuelo(x, y, z, a, b): return Matrix.Translation(V((x, y, z))) @ Matrix.Rotation(b, 4, 'Z') @ Matrix.Rotation(a, 4, 'Y')
TUMBADO = dict(inclina=0, manos={'d': (-.75, -.15, .55), 'i': (.75, -.10, .60)}, lanza=(-.3, -1, .1))      # Bruk sale despedido
CAIDA = [dict(inclina=-.15), dict(inclina=.30)] + [dict(TUMBADO, suelto=vuelo(p[0] * E, p[1] * E, p[2] * (E if p[2] > .5 else 1), *p[3:])) for p in ((.90, -.35, 1.80, .75, -.2), (1.55, -.60, .95, 1.25, -.4), (1.90, -.75, .24, 1.50, -.5), (1.95, -.75, .20, 1.55, -.5))]
for k, (z, cae, q) in enumerate(((1.24, 0, dict(cabeza=.35, boca=.5, vira=.1)), (1.02, .06, dict(cabeza=.15, boca=.5, vira=.2, cabecea=-.10)), (.86, .22, dict(cabeza=-.10, boca=.4, vira=.15, cabecea=-.10)),
                                 (.82, .62, dict(cabeza=-.10, boca=.3, ladea=.2)), (.80, 1.02, dict(cabeza=-.05, boca=.25, ladea=.5)), (.80, 1.12, dict(cabeza=0, boca=.2, ladea=.6)))):
    e = min(1, cae); G = Matrix.Translation(V((.5 * e, 0, .0))) @ Matrix.Translation(V((0, 0, z))) @ Matrix.Rotation(cae * .95, 4, 'Y') @ Matrix.Translation(V((0, 0, -z)))
    G = Matrix.Translation(V((0, 0, .06 * e))) @ G; G.translation = G.translation * E
    postura(k, (0, 0, z), pies={l: (x * (1.1 + .15 * e), y * (1.12 + .10 * e), .10 * e) for l, (x, y, _) in SUELO.items()}, cola=(.10 * e, .1 * e), todo=G, monta=CAIDA[k], **q)
T.guardar('bruk' if BRUK else 'triceratops', 'reposo')
