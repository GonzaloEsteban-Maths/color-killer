"""Modela el jinete de mamut y lo anima. Crea jinete_mamut_1.blend.

    blender --background --factory-startup --python modelar_mamut.py
    blender --background --factory-startup --python modelar_mamut.py -- rango2      (o rango3: jinete_mamut_2 y _3.blend)

Mamut lanudo de unos 4,5 m, con manta azul, colmillos enormes y un jinete del tamano de los demas guerreros, con lanza.
Al atacar se alza sobre las patas de atras y da un pisoton. Al morir, el jinete sale despedido.
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T
from taller import V, Matrix, FRENTE, ARRIBA, bola, tubo, manguera, cuerno, malla, marco, doblar, accion, poner

RANGO = 3 if 'rango3' in sys.argv else 2 if 'rango2' in sys.argv else 1
T.empezar({'lana': ('cuero', .6, 5), 'fleco': ('pelo', .5, 7), 'hueso': ('hueso', .15, 6), 'azul': ('azul', .3, 8), 'piel': ('piel', .25, 9), 'pelo': ('pelo', .6, 14),
           'cuero': ('sendero', .4, 9), 'ojo': ('pelo', 0, 1, 0)})
C, NUCA = V((0, 0, 1.65)), V((0, -1.10, 1.98))
PATAS = {'dd': V((-.50, -.74, 1.24)), 'di': V((.50, -.74, 1.24)), 'td': V((-.48, .78, 1.22)), 'ti': V((.48, .78, 1.22))}
L1, L2 = .62, .60
TROMPA, TRAMO = V((0, -.66, -.12)), (.50, .46, .42)
COLA = V((0, 1.42, 1.62))
ASIENTO = V((0, -.22, 2.80))                   # la cadera del jinete
LADOS = {'d': -1, 'i': 1}
HOMBRO, INGLE, CUELLO = V((.34, 0, .56)), V((.15, -.02, 0)), V((0, -.04, .64))
B1, B2, M1, M2 = .35, .33, .47, .47
H = {'cuerpo': (C, FRENTE, ARRIBA), 'cabeza': (NUCA, FRENTE, ARRIBA), 'cola': (COLA, -ARRIBA, FRENTE)}
q = NUCA + TROMPA
for i, l in enumerate(TRAMO): H[f'trompa{i}'] = (q, -ARRIBA, FRENTE); q = q - ARRIBA * l
for l, p in PATAS.items(): H['muslo_' + l] = (p, -ARRIBA, FRENTE); H['pierna_' + l] = (p - ARRIBA * L1, -ARRIBA, FRENTE); H['pie_' + l] = (p - ARRIBA * (L1 + L2), FRENTE, ARRIBA)
H['jinete'] = (ASIENTO, ARRIBA, FRENTE); H['jcabeza'] = (ASIENTO + CUELLO, ARRIBA, FRENTE); H['lanza'] = (ASIENTO + V((-.5, -.4, .4)), ARRIBA, FRENTE)
lado = lambda v, s: V((v.x * s, v.y, v.z))
for l, s in LADOS.items():
    h, i = ASIENTO + lado(HOMBRO, s), ASIENTO + lado(INGLE, s)
    for n, p in (('brazo_', h), ('antebrazo_', h - ARRIBA * B1), ('jmuslo_', i), ('jpierna_', i - ARRIBA * M1)): H[n + l] = (p, -ARRIBA, FRENTE)
T.esqueleto(H)

# ---- Mamut: cruz alta, lomo que cae hacia atras y faldon de pelo oscuro ----
LOMO = [((0, 1.45, 1.42), .34), ((0, 1.15, 1.52), .62), ((0, .60, 1.66), .80), ((0, 0, 1.78), .87), ((0, -.55, 1.90), .90), ((0, -.95, 1.92), .70), ((0, -1.25, 1.95), .48)]
manguera(LOMO, 'lana', 'cuerpo', 18, .92)
def en_lomo(y, a, sale=0):
    """Punto de la piel del cuerpo: y a lo largo; a es el angulo desde arriba."""
    for (p, r), (p2, r2) in zip(LOMO, LOMO[1:]):
        if p2[1] <= y <= p[1]:
            t = (p[1] - y) / (p[1] - p2[1]); z, r = p[2] + (p2[2] - p[2]) * t, r + (r2 - r) * t + sale
            return V((math.sin(a) * r * .92, y, z + math.cos(a) * r))
for s in (-1, 1):                                              # faldon
    for k in range(13):
        y = 1.18 - k * .185; a = en_lomo(y, s * 1.75, .02); b = V((a.x * .96, y + .05, .62 + (k % 3) * .10))
        manguera([(a + V((0, 0, .16)), .10), (a.lerp(b, .5), .13), (b, .015)], 'fleco' if k % 2 else 'lana', 'cuerpo', 6)
    for k in range(6):                                         # mechones del lomo
        y = 1.05 - k * .12; a = en_lomo(y, s * (.55 + (k % 3) * .28), -.03); cuerno([a, a + V((.06 * s, .10, -.05)), a + V((.12 * s, .20, -.20))], .11, 'lana', 'cuerpo', 6)
# Manta azul con ribete de hueso y flecos, debajo del jinete
def manta(y0, y1, ancho, mat, sale, trozos=12):
    pts = [en_lomo(y, -ancho + 2 * ancho * k / trozos, sale) for y in (y0, (y0 + y1) / 2, y1) for k in range(trozos + 1)]; n = trozos + 1
    malla(pts, [(f * n + k, f * n + k + 1, (f + 1) * n + k + 1, (f + 1) * n + k) for f in (0, 1) for k in range(trozos)], mat, 'cuerpo')
manta(.52, -.62, 1.50, 'hueso', .035); manta(.43, -.55, 1.38, 'azul', .06)
for s in (-1, 1):
    for k in range(5): p = en_lomo(.42 - k * .22, s * 1.48, .05); cuerno([p, p + V((.02 * s, 0, -.12)), p + V((.02 * s, 0, -.26))], .07, 'azul', 'cuerpo', 6)
manguera([(COLA, .10), (COLA + V((0, .05, -.45)), .06), (COLA + V((0, .05, -.60)), .11), (COLA + V((0, .05, -.90)), .01)], 'fleco', 'cola', 7)
# Cabeza: cupula alta, frente ancha, orejas pequenas
n = NUCA
bola(n + V((0, -.30, .10)), (.47, .50, .55), 'lana', 'cabeza', rugoso=.02); bola(n + V((0, -.22, .52)), (.33, .34, .30), 'fleco', 'cabeza', rugoso=.05)
for k in range(7):                                             # flequillo
    a = math.radians(-66 + k * 22); p = n + V((math.sin(a) * .26, -.22 - math.cos(a) * .26, .54)); cuerno([p, p + V((math.sin(a) * .13, -.12 * math.cos(a), -.14)), p + V((math.sin(a) * .18, -.16 * math.cos(a), -.36))], .10, 'fleco', 'cabeza', 6)
bola(n + V((0, -.64, -.05)), (.25, .20, .30), 'lana', 'cabeza')
for s in (-1, 1):
    bola(n + V((.52 * s, -.12, .06)), (.09, .20, .27), 'fleco', 'cabeza', (.2, .25 * -s, .35 * s), 2)
    bola(n + V((.36 * s, -.66, .10)), (.05, .05, .06), 'ojo', 'cabeza', detalle=1)
    a = n + V((.27 * s, -.55, -.30)); COL = [a, a + V((.17 * s, -.26, -.36)), a + V((.34 * s, -.68, -.50)), a + V((.36 * s, -1.08, -.26)), a + V((.20 * s, -1.28, .14)), a + V((.02 * s, -1.26, .44))]
    cuerno(COL, .155, 'hueso', 'cabeza', 9); manguera([(COL[1].lerp(COL[2], t), .152) for t in (.05, .45)], 'azul', 'cabeza', 9)
    cuerno([a + V((-.04 * s, .10, 0)), a + V((0, .06, -.30)), a + V((0, .10, -.55))], .15, 'fleco', 'cabeza', 6)
q, r = n + TROMPA, (.21, .165, .125, .085)
for i, l in enumerate(TRAMO): manguera([(q + ARRIBA * (.10 if i == 0 else .04), r[i]), (q - ARRIBA * l, r[i + 1])], 'lana', f'trompa{i}', 10); bola(q - ARRIBA * l, (r[i + 1],) * 3, 'lana', f'trompa{i}', detalle=2); q = q - ARRIBA * l
for l, p in PATAS.items():
    s = -1 if l[1] == 'd' else 1; g = .29 if l[0] == 't' else .27; r, t = p - ARRIBA * L1, p - ARRIBA * (L1 + L2)
    manguera([(p + V((-.08 * s, 0, .28)), g), (p, g * 1.12), (r, g * .84)], 'lana', 'muslo_' + l, 12); bola(r, (g * .84,) * 3, 'lana', 'muslo_' + l, detalle=2)
    tubo(r, t, g * .84, g * .82, 'lana', 'pierna_' + l, 12); bola(t + V((0, -.02, .07)), (g, g * 1.05, .14), 'fleco', 'pie_' + l, detalle=2)
    for k in range(7): a = k * math.tau / 7; u = V((math.sin(a), math.cos(a), 0)); cuerno([r + u * g * .72, r + u * g * .92 - ARRIBA * .16, r + u * g - ARRIBA * .40], .09, 'fleco', 'pierna_' + l, 5)
    for x in (-.6, 0, .6): bola(t + V((x * g, -g * (1.02 - abs(x) * .3), .05)), (.07, .06, .07), 'hueso', 'pie_' + l, detalle=1)

# ---- Jinete: el mismo cuerpo robusto de los guerreros, sentado ----
o = ASIENTO; j = lambda x, y, z: o + V((x, y, z))
bola(j(0, 0, .06), (.27, .23, .17), 'cuero', 'jinete'); bola(j(0, -.02, .24), (.25, .20, .22), 'piel', 'jinete'); bola(j(0, 0, .44), (.36, .24, .23), 'piel', 'jinete')
bola(j(0, .06, .60), (.41, .23, .13), 'azul', 'jinete', rugoso=.05)
for s in (-1, 1): bola(j(.30 * s, .03, .62), (.18, .19, .13), 'azul', 'jinete', (0, .35 * s, 0), rugoso=.06)
for k in range(11):
    a = math.radians(-115 + k * 23); x, y = math.sin(a) * .36, math.cos(a) * .19 + .06
    manguera([(j(x, y, .60), .085), (j(x * 1.12, y * 1.25 + .02, .60 - (.34 if abs(k - 5) < 3 else .22) - (k % 2) * .06), .03)], 'azul', 'jinete', 6)
for k in range(7): a = math.radians(-60 + k * 20); x, y = math.sin(a) * .22, -math.cos(a) * .20 - .06; cuerno([j(x, y, .60), j(x * 1.1, y - .04, .46)], .035, 'hueso', 'jinete', 5)
bola(j(0, -.12, .82), (.145, .155, .165), 'piel', 'jcabeza'); bola(j(0, -.26, .80), (.04, .05, .045), 'piel', 'jcabeza'); bola(j(0, -.235, .865), (.12, .05, .03), 'pelo', 'jcabeza')
bola(j(0, -.20, .71), (.125, .10, .12), 'pelo', 'jcabeza'); cuerno([j(0, -.24, .68), j(0, -.25, .50)], .09, 'pelo', 'jcabeza', 7)
bola(j(0, -.04, .91), (.18, .175, .13), 'hueso', 'jcabeza')                     # casco de hueso con dos colmillos
for s in (-1, 1): cuerno([j(.14 * s, -.05, .94), j(.29 * s, -.06, 1.00), j(.34 * s, -.10, 1.20)], .06, 'hueso', 'jcabeza', 6); bola(j(.085 * s, -.235, .80), (.045, .035, .022), 'azul', 'jcabeza', detalle=1)
for k in range(5): a = math.radians(-80 + k * 40); cuerno([j(math.sin(a) * .12, math.cos(a) * .08, .86), j(math.sin(a) * .23, math.cos(a) * .22 + .02, .66)], .085, 'pelo', 'jcabeza', 6)
for l, s in LADOS.items():
    h, i = o + lado(HOMBRO, s), o + lado(INGLE, s); c, r = h - ARRIBA * B1, i - ARRIBA * M1
    bola(h, (.15,) * 3, 'piel', 'brazo_' + l, detalle=2); tubo(h, c, .125, .10, 'piel', 'brazo_' + l); bola(c, (.10,) * 3, 'piel', 'brazo_' + l, detalle=2)
    tubo(c, c - ARRIBA * B2, .11, .075, 'piel', 'antebrazo_' + l); bola(c - ARRIBA * (B2 + .06), (.10,) * 3, 'piel', 'antebrazo_' + l, detalle=2); tubo(c - ARRIBA * .10, c - ARRIBA * .18, .122, .115, 'azul', 'antebrazo_' + l)
    tubo(i, r, .145, .11, 'piel', 'jmuslo_' + l); bola(r, (.11,) * 3, 'piel', 'jmuslo_' + l, detalle=2)
    tubo(r, r - ARRIBA * M2, .115, .10, 'hueso', 'jpierna_' + l); bola(r - ARRIBA * M2 + V((0, -.10, -.02)), (.10, .18, .08), 'cuero', 'jpierna_' + l, detalle=2)
p = H['lanza'][0]; z = lambda d: p + ARRIBA * d
tubo(z(-.75), z(1.05), .04, .04, 'cuero', 'lanza', 7); tubo(z(.84), z(1.0), .07, .07, 'azul', 'lanza', 7); manguera([(z(1.04), .05), (z(1.16), .115), (z(1.55), .01)], 'hueso', 'lanza', 6)
# ---- Lo que ganan al subir de rango: armadura de hueso y, al final, craneo en la frente, faldon azul y banderas ----
if RANGO > 1:
    m = 1.35 if RANGO == 3 else 1.0
    for s in (-1, 1):
        bola(j(.36 * s, .02, .66), (.20 * m, .20, .12), 'hueso', 'jinete', (0, .4 * s, 0), 2)
        for k in range(2): cuerno([j(.42 * s, .08 - k * .16, .70), j((.52 + .06 * m) * s, .10 - k * .20, .84)], .065, 'hueso', 'jinete', 6)
        for k in range(3):                                  # placas con pua en los hombros del mamut
            c = en_lomo(-.70 - k * .13, s * (.55 + k * .42), .03); u = V((c.x, 0, c.z - 1.9)).normalized()
            bola(c, (.15 * m, .13, .15 * m), 'hueso', 'cuerpo', detalle=2); cuerno([c, c + u * .16 * m, c + u * .30 * m + V((0, -.06, 0))], .08, 'hueso', 'cuerpo', 6)
        a = n + V((.27 * s, -.55, -.30)); q = a + V((.34 * s, -.68, -.50)); w = a + V((.36 * s, -1.08, -.26))
        manguera([(q.lerp(w, t), .135) for t in (.15, .55)], 'azul', 'cabeza', 9)
    bola(n + V((0, -.52, .42)), (.25 * m, .18, .24 * m), 'hueso', 'cabeza', detalle=2)      # placa en la frente
    for x in (-.14, 0, .14): cuerno([n + V((x, -.60, .52)), n + V((x * 1.3, -.72, .70)), n + V((x * 1.6, -.70, .78 + .10 * m))], .06, 'hueso', 'cabeza', 6)
if RANGO == 3:
    for s in (-1, 1):
        for x in (-1, 1): bola(n + V((.11 * x, -.70, .40)), (.05, .05, .06), 'ojo', 'cabeza', detalle=1)
        pts = [en_lomo(y, s * a, .15) for y in (.95, .52, .10, -.32, -.62) for a in (1.05, 1.50)] ; pts = [q for k in range(0, 10, 2) for q in (pts[k], pts[k + 1], V((pts[k + 1].x * 1.10, pts[k + 1].y, .72 + (k % 4) * .06)))]
        malla(pts, [(c * 3 + f, c * 3 + f + 1, c * 3 + f + 4, c * 3 + f + 3) for c in range(4) for f in range(2)], 'azul', 'cuerpo')
        p = V((.42 * s, .62, 2.30)); t = p + V((.16 * s, .22, 1.75)); tubo(p, t, .045, .035, 'cuero', 'cuerpo', 6); bola(t, (.07, .07, .09), 'hueso', 'cuerpo', detalle=1)
        malla([t + V((0, 0, -.06)), t + V((.04 * s, .62, -.16)), t + V((0, .50, -.40)), t + V((.02 * s, .60, -.66)), t + V((-.03 * s, -.02, -.72))], [(0, 1, 2, 3, 4)], 'azul', 'cuerpo')
T.unir('jinete_mamut')

X, Y, Z = (lambda a: Matrix.Rotation(-a, 3, 'X')), (lambda a: Matrix.Rotation(a, 3, 'Y')), (lambda a: Matrix.Rotation(a, 3, 'Z'))
SUELO = {'dd': (-.50, -.74, 0), 'di': (.50, -.68, 0), 'td': (-.48, .76, 0), 'ti': (.48, .82, 0)}
MANOS = {'d': (-.58, -.34, .26), 'i': (.20, -.52, .16)}; PIE = V((.86, -.28, -.50))
def postura(k, c=(0, 0, 1.60), cabecea=0, balancea=0, cabeza=0, vira=0, ladea=0, trompa=(.10, .05, .35), cola=0, pies=SUELO, inclina=.08, vuelta=0, mirada=0,
            manos=MANOS, lanza=(-.10, -.25, 1), suelto=None, todo=Matrix()):
    """trompa: angulo de cada tramo, 0 cuelga y positivo sale hacia delante. inclina, vuelta, mirada, manos y lanza son del jinete.
    suelto: matriz del jinete en el mundo cuando ya no va montado."""
    P = {}; c = V(c); B = X(cabecea) @ Y(balancea); lleva = lambda p: c + B @ (V(p) - C)
    P['cuerpo'] = marco(c, B @ FRENTE, B @ ARRIBA); q = lleva(NUCA); K = Z(vira) @ X(cabeza) @ Y(ladea); P['cabeza'] = marco(q, K @ FRENTE, K @ ARRIBA)
    p = q + K @ TROMPA
    for i, a in enumerate(trompa): d = K @ V((0, -math.sin(a), -math.cos(a))); P[f'trompa{i}'] = marco(p, d, K @ V((0, -math.cos(a), math.sin(a)))); p = p + d * TRAMO[i]
    P['cola'] = marco(lleva(COLA), V((cola, .15, -1)), FRENTE)
    for l, h in PATAS.items():
        a = lleva(h); x, y, z = pies[l]; r, t = doblar(a, V((x, y, z + .02)), L1, L2, V((0, -1 if l[0] == 'd' else 1, 0)))
        P['muslo_' + l], P['pierna_' + l] = marco(a, r - a, FRENTE), marco(r, t - r, FRENTE); P['pie_' + l] = marco(t, V((0, -1, -.5 * min(1, z * 2))), ARRIBA)
    if suelto: M = todo.inverted() @ suelto; s0, S = M.to_translation(), M.to_3x3()
    else: s0, S = lleva(ASIENTO), X(cabecea * .5) @ Y(balancea * .4)
    G = S @ Z(vuelta) @ X(-inclina); g = lambda v: s0 + G @ V(v)
    P['jinete'] = marco(s0, G @ ARRIBA, G @ FRENTE); W = G @ X(inclina) @ Z(mirada); P['jcabeza'] = marco(g(CUELLO), W @ ARRIBA, W @ FRENTE)
    for l, s in LADOS.items():
        a = g(lado(HOMBRO, s)); m = s0 + S @ V(manos[l]); r, t = doblar(a, m, B1, B2, S @ V((.8 * s, .6, -.5)))
        P['brazo_' + l], P['antebrazo_' + l] = marco(a, r - a, S @ FRENTE), marco(r, t - r, S @ FRENTE)
        if l == 'd': P['lanza'] = marco(t + (t - r).normalized() * .07, S @ V(lanza), S @ V((0, -1, .01)))
        a, m = s0 + S @ lado(INGLE, s), s0 + (S if suelto else B) @ lado(PIE, s); r, t = doblar(a, m, M1, M2, S @ V((.5 * s, -.8, .5)))
        P['jmuslo_' + l], P['jpierna_' + l] = marco(a, r - a, S @ FRENTE), marco(r, t - r, S @ FRENTE)
    poner(k, P, todo)

accion('reposo')
for k, r in enumerate((0, .5, 1, .5)):
    o = (r - .5) * (1 if k < 2 else -1); postura(k, (0, 0, 1.60 - .02 * r), cabeza=-.03 * r, vira=.05 * o, trompa=(.10 + .05 * r, .05 + .08 * r, .35 + .15 * r), cola=.3 * o, inclina=.06 + .03 * r)
accion('caminar')
for k in range(8):
    f = k / 8; o, w = math.sin(math.tau * f), math.cos(2 * math.tau * f); pies = {}
    for l, g in (('dd', 0), ('ti', .10), ('di', .5), ('td', .60)): y, z = T.paso_de(f + g, .30, .24, .58); x, y0, _ = SUELO[l]; pies[l] = (x * .94, y0 + y, z)
    postura(k, (0, 0, 1.59 + .03 * w), .015 * w, .04 * o, -.03 + .04 * w, .05 * o, trompa=(.12 + .08 * w, .10 + .12 * o, .40 + .15 * o), cola=.3 * o, pies=pies, inclina=.10 - .04 * w, vuelta=.05 * o,
            manos={'d': (-.58, -.34, .26 + .02 * w), 'i': MANOS['i']}, lanza=(-.10, -.30 + .05 * w, 1))
accion('atacar')      # se alza, barrita y cae con todo su peso: el pisoton llega en el fotograma 3
def alza(y, z): return {**SUELO, 'dd': (-.48, -.74 + y, z), 'di': (.48, -.68 + y, z * .85)}
for k, q in enumerate((
    dict(c=(0, .10, 1.52), cabecea=.03, cabeza=-.12, trompa=(.20, .10, .30), inclina=.15),
    dict(c=(0, .20, 1.74), cabecea=.24, cabeza=.22, trompa=(.70, 1.2, 1.7), pies=alza(-.12, .45), inclina=.22, manos={'d': (-.52, -.10, .62), 'i': MANOS['i']}, lanza=(-.10, -.8, .6)),
    dict(c=(0, .24, 1.88), cabecea=.42, cabeza=.32, trompa=(1.2, 1.9, 2.5), pies=alza(-.22, .85), inclina=.30, vuelta=-.25, manos={'d': (-.46, .10, .82), 'i': MANOS['i']}, lanza=(-.05, -1, .25)),
    dict(c=(0, -.22, 1.50), cabecea=-.08, cabeza=-.20, trompa=(.55, .80, .50), pies=alza(-.24, 0), inclina=.45, vuelta=.30, manos={'d': (-.36, -.72, .42), 'i': MANOS['i']}, lanza=(0, -1, -.45)),
    dict(c=(0, -.20, 1.47), cabecea=-.09, cabeza=-.26, trompa=(.35, .40, .60), pies=alza(-.24, 0), inclina=.48, vuelta=.32, manos={'d': (-.36, -.70, .36), 'i': MANOS['i']}, lanza=(0, -1, -.50)),
    dict(c=(0, -.07, 1.56), cabecea=-.02, cabeza=-.08, trompa=(.18, .12, .40), pies=alza(-.10, 0), inclina=.20, vuelta=.10, manos={'d': (-.54, -.44, .30), 'i': MANOS['i']}, lanza=(-.05, -.6, .9)))): postura(k, **q)
accion('dano')
for k, a in enumerate((.6, 1, .4)): postura(k, (0, .14 * a, 1.59), .06 * a, .05 * a, .22 * a, .22 * a, .15 * a, (.4 * a, .8 * a, 1.2 * a), -.4 * a, inclina=.08 - .30 * a, vuelta=.2 * a, manos={'d': (-.62, -.24, .36), 'i': (.45, -.40, .40)})
accion('morir')       # dobla las patas y se vence de lado; el jinete sale despedido y queda boca arriba
def vuelo(x, y, z, a, b): return Matrix.Translation(V((x, y, z))) @ Matrix.Rotation(b, 4, 'Z') @ Matrix.Rotation(a, 4, 'Y')
for k, (z, cae, s, q) in enumerate((
    (1.50, 0, None, dict(cabeza=.25, vira=.1, trompa=(.6, 1.0, 1.5), inclina=-.15)),
    (1.22, .06, None, dict(cabeza=.10, vira=.15, cabecea=-.10, trompa=(.4, .5, .8), inclina=.30)),
    (1.02, .24, vuelo(.95, -.45, 2.15, .75, -.2), dict(cabeza=-.10, vira=.12, cabecea=-.08, trompa=(.5, .6, .8))),
    (.95, .66, vuelo(1.65, -.75, 1.05, 1.25, -.4), dict(cabeza=-.08, ladea=.15, trompa=(.6, .7, .8))),
    (.92, 1.08, vuelo(1.95, -.95, .24, 1.50, -.5), dict(ladea=.35, trompa=(.7, .9, 1.0))),
    (.92, 1.18, vuelo(2.00, -.95, .20, 1.55, -.5), dict(ladea=.42, trompa=(.6, .8, 1.0))))):
    e = min(1, cae); G = Matrix.Translation(V((.15 * e, 0, z + .06 * e))) @ Matrix.Rotation(cae * .95, 4, 'Y') @ Matrix.Translation(V((0, 0, -z)))
    if s: q.update(suelto=s, manos={'d': (-.75, -.15, .55), 'i': (.75, -.10, .60)}, lanza=(-.3, -1, .1), inclina=0)
    postura(k, (0, 0, z), pies={l: (x * (1.1 + .15 * e), y * (1.12 + .10 * e), .10 * e) for l, (x, y, _) in SUELO.items()}, cola=.2 * e, todo=G, **q)
T.guardar(f'jinete_mamut_{RANGO}', 'reposo')
