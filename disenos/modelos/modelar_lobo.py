"""Modela los lobos y los anima. Crea lobo.blend.

    blender --background --factory-startup --python modelar_lobo.py
    blender --background --factory-startup --python modelar_lobo.py -- ruk    (crea ruk.blend)

Gris, de ojos amarillos y con collar azul y colmillos, para que se vea que es de la tribu. Mide 1,9 m con la cola.
El de Ruk, el heroe, es el mismo lobo vez y media mas grande, con manta y con Ruk encima (jinete.py).
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import taller as T
from taller import V, Matrix, FRENTE, ARRIBA, marco, doblar, accion, poner

RUK = 'ruk' in sys.argv; E = 1.5 if RUK else 1.0
MATERIALES = {'piel': ('lobo', .6, 11 / E), 'lomo': ('carbon', .6, 11 / E), 'claro': ('nieve', .4, 11 / E), 'azul': ('azul', .3, 9), 'hueso': ('hueso', .1, 6), 'negro': ('pelo', 0, 1, 0.0), 'ojo': ('fuego', 0, 1, .95)}
if RUK:
    import jinete
    jinete.usar('ruk', (0, .06, 1.42), (.42, -.12, -.72)); MATERIALES.update(jinete.MATERIALES)
T.empezar(MATERIALES)
# Todo se escribe a tamano de lobo normal y estas funciones lo agrandan.
e = lambda p: V(p) * E
def bola(c, r, m, h, giro=(0, 0, 0), detalle=3, rugoso=0): T.bola(e(c), [x * E for x in r], m, h, giro, detalle, rugoso)
def manguera(ps, m, h, lados=12, aplasta=1.0): T.manguera([(e(p), r * E) for p, r in ps], m, h, lados, aplasta)
def cuerno(ps, r, m, h, lados=6): T.cuerno([e(p) for p in ps], r * E, m, h, lados)

C, G0, CUELLO, NUCA = V((0, -.10, .74)), V((0, .10, .75)), V((0, -.38, .82)), V((0, -.62, 1.02)); BOCA = NUCA + V((0, -.10, -.045))
COLA = [V((0, .47, .80)), V((0, .70, .68))]
PATAS = {'dd': V((-.13, -.34, .66)), 'di': V((.13, -.34, .66)), 'td': V((-.13, .34, .72)), 'ti': V((.13, .34, .72))}
LARGOS = {'d': (.29, .33), 't': (.32, .31)}; CORVA = V((0, .11, .23)); TOBILLO = .05
def codos(l, a, pie, corva=None):
    """Articulaciones de una pata: la de delante dobla el codo hacia atras; la de detras, la rodilla hacia delante y la corva hacia atras."""
    fin = pie + corva if l[0] == 't' else pie
    r, t = doblar(a, fin, *LARGOS[l[0]], V((0, 1 if l[0] == 'd' else -1, 0))); return r, t
SUELO = {'dd': (-.13, -.38, 0), 'di': (.13, -.32, 0), 'td': (-.14, .38, 0), 'ti': (.14, .32, 0)}
QUIETO = {}
H = {'cuerpo': (C, FRENTE, ARRIBA), 'grupa': (G0, -FRENTE, ARRIBA), 'cuello': (CUELLO, NUCA - CUELLO, ARRIBA), 'cabeza': (NUCA, FRENTE, ARRIBA), 'boca': (BOCA, FRENTE, ARRIBA), 'cola0': (COLA[0], -FRENTE, ARRIBA), 'cola1': (COLA[1], -FRENTE, ARRIBA)}
for l, a in PATAS.items():
    x, y, z = SUELO[l]; p = V((x, y, TOBILLO)); r, t = codos(l, a, p, CORVA); QUIETO[l] = (r, t, p)
    H['muslo_' + l] = (a, r - a, FRENTE); H['pierna_' + l] = (r, t - r, FRENTE); H['pie_' + l] = (p, FRENTE, ARRIBA)
    if l[0] == 't': H['cana_' + l] = (t, p - t, FRENTE)
H = {n: (V(c) * E, d, r) for n, (c, d, r) in H.items()}
if RUK: H.update(jinete.huesos())
T.esqueleto(H)

# Cuerpo: pecho hondo y vientre recogido
manguera([((0, -.50, .80), .10), ((0, -.40, .76), .195), ((0, -.22, .73), .215), ((0, .0, .75), .185), ((0, .16, .77), .155)], 'piel', 'cuerpo', 14, .84)
manguera([((0, -.04, .75), .175), ((0, .14, .77), .155), ((0, .32, .76), .170), ((0, .46, .75), .125), ((0, .52, .76), .05)], 'piel', 'grupa', 14, .86)
bola((0, -.36, .66), (.13, .16, .14), 'claro', 'cuerpo', rugoso=.05)
manguera([((0, -.44, .93), .05), ((0, -.22, .89), .085), ((0, .06, .88), .07)], 'lomo', 'cuerpo', 9); manguera([((0, .0, .88), .07), ((0, .28, .88), .07), ((0, .48, .83), .05)], 'lomo', 'grupa', 9)
# Cuello con melena
manguera([(CUELLO + V((0, .10, -.06)), .20), (CUELLO.lerp(NUCA, .45), .175), (NUCA + V((0, .0, -.02)), .125)], 'piel', 'cuello', 13, .92)
for k in range(9):
    a = math.radians(-160 + k * 40); q = CUELLO.lerp(NUCA, .35) + V((math.sin(a) * .13, .02, math.cos(a) * .14)); m = 'lomo' if abs(a) < 1 else 'claro' if abs(a) > 2.2 else 'piel'
    cuerno([q, q + V((math.sin(a) * .06, .06, math.cos(a) * .05 - .01)), q + V((math.sin(a) * .08, .17, math.cos(a) * .06 - .06))], .085, m, 'cuello')
for k in range(12):      # collar azul con colmillos
    a, b = k * math.tau / 12, (k + 1) * math.tau / 12; o = CUELLO.lerp(NUCA, .72); g = lambda t: o + V((math.sin(t) * .150, -.05 * math.cos(t), math.cos(t) * .150)); manguera([(g(a), .034), (g(b), .034)], 'azul', 'cuello', 6)
for x in (-.06, 0, .06): q = CUELLO.lerp(NUCA, .72) + V((x, .055, -.15)); cuerno([q, q + V((0, -.02, -.10))], .03, 'hueso', 'cuello', 5)
# Cabeza
n = NUCA; d = lambda x, y, z: n + V((x, y, z))
bola(d(0, -.04, .02), (.118, .135, .108), 'piel', 'cabeza'); bola(d(0, .0, .085), (.075, .12, .05), 'lomo', 'cabeza')
for s in (-1, 1):
    bola(d(.085 * s, -.01, -.03), (.055, .08, .075), 'claro', 'cabeza'); cuerno([d(.10 * s, .01, -.02), d(.145 * s, .05, -.05), d(.165 * s, .11, -.09)], .065, 'piel', 'cabeza')
    cuerno([d(.070 * s, .015, .09), d(.085 * s, .02, .17), d(.095 * s, .03, .25)], .058, 'piel', 'cabeza', 7); cuerno([d(.072 * s, -.018, .11), d(.086 * s, -.005, .16), d(.093 * s, .008, .21)], .032, 'negro', 'cabeza')
    bola(d(.066 * s, -.135, .035), (.027, .022, .018), 'ojo', 'cabeza', (0, -.35 * s, 0), 2); bola(d(.062 * s, -.128, .066), (.042, .035, .016), 'lomo', 'cabeza', (0, -.40 * s, 0), 2)
    cuerno([d(.030 * s, -.285, -.035), d(.030 * s, -.29, -.085)], .014, 'hueso', 'cabeza', 5)
manguera([(d(0, -.10, .0), .080), (d(0, -.20, -.012), .058), (d(0, -.30, -.020), .043), (d(0, -.33, -.020), .02)], 'claro', 'cabeza', 10); manguera([(d(0, -.09, .055), .045), (d(0, -.20, .030), .030), (d(0, -.29, .012), .022)], 'piel', 'cabeza', 8)
bola(d(0, -.335, .002), (.030, .024, .022), 'negro', 'cabeza', detalle=2)
manguera([(d(0, -.10, -.065), .050), (d(0, -.21, -.068), .036), (d(0, -.29, -.066), .018)], 'claro', 'boca', 8, 1.1)
manguera([(COLA[0] + V((0, -.06, .01)), .06), (COLA[0].lerp(COLA[1], .55), .095), (COLA[1], .09)], 'piel', 'cola0', 10)
manguera([(COLA[1] + V((0, -.05, .03)), .09), (COLA[1] + V((0, .12, -.07)), .085)], 'piel', 'cola1', 10); manguera([(COLA[1] + V((0, .10, -.06)), .083), (COLA[1] + V((0, .22, -.12)), .055), (COLA[1] + V((0, .30, -.15)), .01)], 'lomo', 'cola1', 10)
for l, a in PATAS.items():
    r, t, p = QUIETO[l]; s = -1 if l[1] == 'd' else 1; tr = l[0] == 't'
    manguera([(a + V((-.03 * s, 0, .07)), .10 if tr else .085), (a.lerp(r, .4), .125 if tr else .095), (r, .070 if tr else .058)], 'piel', 'muslo_' + l, 10)
    manguera([(r, .068 if tr else .056), (t, .042)], 'piel', 'pierna_' + l, 9)
    if tr: manguera([(t, .044), (p, .040)], 'claro', 'cana_' + l, 8)
    bola(p + V((0, -.035, -.012)), (.055, .080, .040), 'claro', 'pie_' + l, detalle=2)
if RUK:
    def en_lomo(y, a, r): return V((math.sin(a) * r * .92, y, .75 + math.cos(a) * r))
    def manta(y0, y1, ancho, mat, r, k=12):
        ys = [y0 + (y1 - y0) * i / 4 for i in range(5)]; T.malla([e(en_lomo(y, -ancho + 2 * ancho * i / k, r)) for y in ys for i in range(k + 1)], [(f * (k + 1) + i, f * (k + 1) + i + 1, (f + 1) * (k + 1) + i + 1, (f + 1) * (k + 1) + i) for f in range(4) for i in range(k)], mat, 'cuerpo')
    manta(.23, -.22, 1.75, 'cuero', .222); manta(.19, -.18, 1.60, 'azul', .232)
    for s in (-1, 1):
        for y in (.16, .05, -.06, -.17): q = en_lomo(y, 1.72 * s, .225); cuerno([q, q + V((.01 * s, 0, -.10))], .035, 'azul', 'cuerpo')
    jinete.modelar()
T.unir('lobo')

X, Y, Z = (lambda a: Matrix.Rotation(-a, 3, 'X')), (lambda a: Matrix.Rotation(a, 3, 'Y')), (lambda a: Matrix.Rotation(a, 3, 'Z'))
def postura(k, c=(0, -.10, .74), cabecea=0, balancea=0, arquea=0, cuello=0, cabeza=0, vira=0, ladea=0, boca=0, cola=(0, 0), pies=SUELO, todo=Matrix(), monta={}):
    """arquea: mete la grupa debajo del cuerpo. cuello y cabeza: hacia arriba. cola: hacia arriba y de lado."""
    P = {}; c = V(c); B = X(cabecea) @ Y(balancea); lleva = lambda p: c + B @ (V(p) - C)
    P['cuerpo'] = marco(c, B @ FRENTE, B @ ARRIBA); g0 = lleva(G0); Q = B @ X(arquea); detras = lambda p: g0 + Q @ (V(p) - G0); P['grupa'] = marco(g0, Q @ -FRENTE, Q @ ARRIBA)
    N = Z(vira * .5) @ B @ X(cuello); q = lleva(CUELLO); w = q + N @ (NUCA - CUELLO); P['cuello'] = marco(q, w - q, N @ ARRIBA)
    K = Z(vira) @ X(cabecea * .3 + cabeza) @ Y(ladea); P['cabeza'] = marco(w, K @ FRENTE, K @ ARRIBA); J = K @ X(-boca); P['boca'] = marco(w + K @ (BOCA - NUCA), J @ FRENTE, J @ ARRIBA)
    p = detras(COLA[0])
    for i in (0, 1): g = Z(cola[1] * (i + 1)) @ Q @ X(-cola[0] * (i + 1)); P[f'cola{i}'] = marco(p, g @ -FRENTE, g @ ARRIBA); p = p + g @ (COLA[1] - COLA[0])
    for l, h in PATAS.items():
        a = (lleva if l[0] == 'd' else detras)(h); x, y, z = pies[l]; f = V((x, y, z + TOBILLO)); alza = min(1, z * 3.5); r, t = codos(l, a, f, X(alza * .9) @ CORVA)
        P['muslo_' + l], P['pierna_' + l] = marco(a, r - a, FRENTE), marco(r, t - r, FRENTE)
        if l[0] == 't': f = t - X(alza * .9) @ CORVA; P['cana_' + l] = marco(t, f - t, FRENTE)
        else: f = t
        P['pie_' + l] = marco(f, V((0, -1, -1.1 * alza)), ARRIBA + FRENTE * .01)
    for m in P.values(): m.translation = m.translation * E
    if RUK: P.update(jinete.postura(lambda p: lleva(V(p) / E) * E, B, X(cabecea * .5) @ Y(balancea * .4), todo, **monta))
    poner(k, P, todo)

accion('reposo')      # jadea y menea la cola
for k, r in enumerate((0, .5, 1, .5)): postura(k, (0, -.10, .74 - .012 * r), cuello=.03 * r, cabeza=-.04 * r, vira=.10 * (r - .5), boca=.10 + .16 * r, cola=(-.05, .22 * (1 if k == 1 else -1 if k == 3 else 0)), monta=dict(inclina=.04 + .03 * r))
accion('caminar')     # galope: las patas de atras empujan, vuela estirado y cae con las de delante
for k in range(8):
    f = k / 8; pies = {}; o = math.sin(math.tau * (f + .10)); u = math.cos(math.tau * (f + .10))
    for l, g in (('td', 0), ('ti', .10), ('dd', .45), ('di', .57)): y, z = T.paso_de(f + g, .33, .20, .34); x, y0, _ = SUELO[l]; pies[l] = (x * .9, (-.36 if l[0] == 'd' else .34) + y, z)
    postura(k, (0, -.10, .76 + .035 * math.sin(math.tau * f * 1 - .6)), .13 * o, 0, -.24 * u, -.30 - .10 * o, .10 - .12 * o, boca=.22, cola=(.30 + .12 * u, .06 * o), pies=pies, monta=dict(inclina=.34 - .10 * o, manos={'d': (-.50, -.20, .22), 'i': (.16, -.48, .16)}, lanza=(-.25, .35, 1)))
def golpe(inclina, vuelta, mano, mango, filo=(0, -1, .01)): return dict(inclina=inclina, vuelta=vuelta, manos={'d': mano, 'i': (.16, -.46, .16)}, lanza=mango, filo=filo)
GOLPES = [golpe(.02, -.20, (-.50, -.05, .70), (-.1, .3, 1)), golpe(-.06, -.40, (-.44, .12, .96), (0, .8, .7)), golpe(.20, 0, (-.46, -.36, .86), (0, -.3, 1)),
          golpe(.48, .32, (-.34, -.66, .30), (0, -1, -.25), (0, -.25, -1)), golpe(.46, .36, (-.28, -.62, .16), (.1, -1, -.5), (0, -.4, -1)), golpe(.20, .10, (-.48, -.40, .28), (-.1, -.5, 1))]
accion('atacar')      # se agazapa, salta y muerde; el bocado llega en el fotograma 3
for k, q in enumerate((
    dict(c=(0, .0, .68), cabecea=-.10, cuello=-.35, cabeza=.10, boca=.15, cola=(.10, 0)), dict(c=(0, .08, .60), cabecea=-.16, cuello=-.45, cabeza=.20, boca=.35, cola=(.20, 0)),
    dict(c=(0, -.16, .84), cabecea=.34, arquea=-.10, cuello=-.15, cabeza=.05, boca=.75, cola=(.30, .1), pies={'dd': (-.13, -.70, .42), 'di': (.13, -.66, .34), 'td': (-.14, .36, 0), 'ti': (.14, .30, 0)}),
    dict(c=(0, -.36, .74), cabecea=.04, cuello=-.45, cabeza=-.22, boca=.10, ladea=.15, cola=(.30, -.1), pies={'dd': (-.14, -.74, .02), 'di': (.14, -.66, 0), 'td': (-.14, .24, .04), 'ti': (.14, .18, 0)}),
    dict(c=(0, -.32, .72), cabecea=-.02, cuello=-.40, cabeza=-.15, boca=.05, vira=.35, ladea=-.35, cola=(.20, .1), pies={'dd': (-.14, -.70, 0), 'di': (.14, -.62, 0), 'td': (-.14, .22, 0), 'ti': (.14, .16, 0)}),
    dict(c=(0, -.14, .73), cabecea=0, cuello=-.15, cabeza=0, boca=.2, cola=(.10, 0)))): postura(k, **q, monta=GOLPES[k])
accion('dano')
for k, a in enumerate((.6, 1, .4)): postura(k, (0, -.10 + .10 * a, .74 - .07 * a), .06 * a, .08 * a, .10 * a, -.25 * a, .30 * a, .45 * a, .2 * a, .6 * a, (-.35 * a, .3 * a), monta=dict(inclina=.06 - .32 * a, vuelta=.25 * a))
accion('morir')       # se le doblan las patas y cae de lado
def vuelo(x, y, z, a, b): return Matrix.Translation(V((x, y, z))) @ Matrix.Rotation(b, 4, 'Z') @ Matrix.Rotation(a, 4, 'Y')
TUMBADO = dict(inclina=0, manos={'d': (-.70, -.15, .55), 'i': (.70, -.10, .60)}, lanza=(-.3, -1, .1))      # Ruk sale despedido
CAIDA = [dict(inclina=-.20), dict(inclina=.35)] + [dict(TUMBADO, suelto=vuelo(*p)) for p in ((.55, -.30, 1.15, .75, -.2), (.95, -.50, .60, 1.25, -.4), (1.20, -.60, .22, 1.50, -.5), (1.25, -.60, .19, 1.55, -.5))]
for k, (z, cae, q) in enumerate(((.70, 0, dict(cabeza=.35, cuello=.1, boca=.6, vira=.2)), (.52, .10, dict(cabeza=.10, cuello=-.2, boca=.5, cabecea=-.18)), (.42, .40, dict(cabeza=-.05, cuello=-.35, boca=.4)),
                                 (.36, .85, dict(cuello=-.4, boca=.3)), (.33, 1.30, dict(cuello=-.45, boca=.25)), (.33, 1.42, dict(cuello=-.5, boca=.2)))):
    h = min(1, cae); M = Matrix.Translation(V((.10 * h, 0, -.17 * h)) * E) @ Matrix.Translation(V((0, 0, z)) * E) @ Matrix.Rotation(cae, 4, 'Y') @ Matrix.Translation(V((0, 0, -z)) * E)
    postura(k, (0, -.10, z), pies={l: (x, y * (1.15 + .35 * h), max(0, -.12 * h)) for l, (x, y, _) in SUELO.items()}, cola=(-.1 * h, .15 * h), todo=M, monta=CAIDA[k], **q)
T.guardar('ruk' if RUK else 'lobo', 'reposo')
