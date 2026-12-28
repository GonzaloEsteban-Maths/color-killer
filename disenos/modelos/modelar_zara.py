"""Modela a Zara, la hija del fuego, y la anima. Crea zara.blend.

    blender --background --factory-startup --python modelar_zara.py

Mide 2 m, para que destaque entre las tropas, y es mas delgada que los guerreros. Melena roja revuelta, capa azul de la tribu, vestido de pieles y un baston
con dos cuernos que sujetan una llama. La llama tiene su hueso: siempre arde hacia arriba, crece al atacar y se apaga al morir.
Mira hacia -Y, asi que su derecha es -X. La cabeza se llama jcabeza, como la de los jinetes, para el retrato.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import taller as T
from taller import V, Matrix, FRENTE, ARRIBA, bola, tubo, manguera, cuerno, marco, doblar, accion, poner

T.empezar({'piel': ('piel', .15, 7), 'pelo': ('rojo', .5, 12), 'cuero': ('cuero', .5, 11), 'azul': ('azul', .5, 10), 'hueso': ('hueso', .2, 9),
           'pintura': ('azul', 0, 1), 'madera': ('cuero', .6, 9), 'brasa': ('fuego', 0, 1, .1), 'fuego': ('fuego', 0, 1, .5), 'luz': ('fuego', 0, 1, 1.0)})
CADERA, CUELLO, HOMBRO, INGLE = V((0, 0, .86)), V((0, -.03, 1.43)), V((.25, .0, 1.36)), V((.13, 0, .84))
B1, B2, M1, M2 = .30, .28, .37, .37; LADOS = {'d': -1, 'i': 1}; lado = lambda v, s: V((v[0] * s, v[1], v[2]))
TORSO, NUCA = V((0, 0, .92)), V((0, .05, 1.66)); PUNO = V((-.7, -.4, 1.0)); LARGO = .92
H = {'cadera': (CADERA, ARRIBA, FRENTE), 'torso': (TORSO, ARRIBA, FRENTE), 'jcabeza': (CUELLO, ARRIBA, FRENTE), 'melena': (NUCA, -ARRIBA, FRENTE),
     'baston': (PUNO, ARRIBA, FRENTE), 'llama': (PUNO + ARRIBA * LARGO, ARRIBA, FRENTE)}
for l, s in LADOS.items():
    h, i = lado(HOMBRO, s), lado(INGLE, s)
    for n, p in (('brazo_', h), ('antebrazo_', h - ARRIBA * B1), ('muslo_', i), ('pierna_', i - ARRIBA * M1)): H[n + l] = (p, -ARRIBA, FRENTE)
    H['pie_' + l] = (i - ARRIBA * (M1 + M2), FRENTE, ARRIBA)
T.esqueleto(H)

# Tronco y vestido de pieles, con falda de tiras hasta la rodilla y un pano azul delante y detras
bola((0, .01, .90), (.205, .165, .15), 'cuero', 'cadera'); manguera([((0, .0, .90), .175), ((0, -.01, 1.06), .160), ((0, -.02, 1.24), .205), ((0, .0, 1.36), .175)], 'cuero', 'torso', 14)
bola((0, -.075, 1.25), (.185, .125, .10), 'cuero', 'torso'); manguera([((0, 0, 1.36), .17), ((0, -.02, 1.43), .085), ((0, -.05, 1.52), .070)], 'piel', 'torso', 12)
tubo((0, .0, .95), (0, .0, 1.02), .190, .182, 'azul', 'torso', 14); bola((0, -.185, .985), (.055, .03, .055), 'hueso', 'torso', detalle=2)
for k in range(14):
    a = k * math.tau / 14; x, y = math.sin(a), math.cos(a); pano = k in (0, 7)
    manguera([((x * .15, y * .12, .90), .085), ((x * .24, y * .21, .72), .080), ((x * .29, y * .26, .42 if pano else .52 - (k % 2) * .06), .035)], 'azul' if pano else 'cuero', 'cadera', 6)
# Capa corta de piel azul, cruzada: tapa el hombro izquierdo y la espalda
bola((.20, .02, 1.38), (.165, .165, .105), 'azul', 'torso', (0, .40, 0), rugoso=.05); bola((-.11, .13, 1.34), (.18, .10, .09), 'azul', 'torso', (0, -.30, 0), rugoso=.05)
for k in range(8):
    a = math.radians(-62 + k * 24); x, y = math.sin(a) * .25, math.cos(a) * .15 + .04; q = abs(k - 3) < 3
    manguera([((x, y, 1.38), .080), ((x * 1.20, y * 1.45 + .02, 1.14), .080), ((x * 1.28, y * 1.75 + .03, (.80 if q else .98) - (k % 2) * .07), .02)], 'azul', 'torso', 6)
for k in range(7):      # collar de colmillos
    a = math.radians(-66 + k * 22); x, y = math.sin(a) * .135, -math.cos(a) * .135 - .02; cuerno([(x, y, 1.40), (x * 1.25, y * 1.25, 1.30 - .02 * (k % 2))], .026, 'hueso', 'torso', 6)
# Cabeza
c = V((0, -.09, 1.62)); d = lambda x, y, z: c + V((x, y, z))
bola(c, (.138, .150, .162), 'piel', 'jcabeza'); bola(d(0, -.145, -.015), (.026, .036, .032), 'piel', 'jcabeza', detalle=2)
for s in (-1, 1):
    bola(d(.062 * s, -.140, .060), (.046, .018, .011), 'pelo', 'jcabeza', (0, -.18 * s, 0), 2)
    for z, l in ((-.030, .034), (-.054, .026)): bola(d(.094 * s, -.108, z), (l, .012, .0075), 'pintura', 'jcabeza', (0, .15 * s, .65 * s), 2)      # pintura en las mejillas
    cuerno([d(.142 * s, -.01, -.07), d(.150 * s, -.02, -.18)], .024, 'hueso', 'jcabeza', 6)      # pendientes
# Melena: mechones de fuego hacia atras y otros dos por delante de los hombros
bola(d(0, .035, .050), (.168, .158, .145), 'pelo', 'jcabeza', rugoso=.04)
for k in range(7):      # flequillo de lado
    x = -.115 + k * .038; cuerno([d(x * .7, -.06, .165), d(x, -.135, .150), d(x * 1.25 + .012, -.140, .105 - abs(k - 2) * .008)], .038, 'pelo', 'jcabeza', 6)
for k in range(7):      # puntas levantadas, como llamas
    a = math.radians(-96 + k * 32); x, y = math.sin(a), math.cos(a); cuerno([d(x * .10, y * .06 + .01, .12), d(x * .15, y * .10 + .06, .215 - .10 * abs(x)), d(x * .235, y * .12 + .17, .29 - .20 * abs(x) - .04 * (k % 2))], .085, 'pelo', 'jcabeza', 7)
for s in (-1, 1): cuerno([d(.140 * s, .02, .06), d(.185 * s, .0, -.10), d(.180 * s, -.05, -.27), d(.200 * s, -.07, -.37)], .055, 'pelo', 'jcabeza', 7)
for k in range(7):
    x = (k - 3) / 3; cuerno([NUCA + V((x * .10, .02, .04)), NUCA + V((x * .19, .13 - abs(x) * .05, -.18)), NUCA + V((x * .23, .17 - abs(x) * .06, -.42)), NUCA + V((x * .30, .24 - abs(x) * .05, -.66 + abs(x) * .14 + (k % 2) * .05))], .105, 'pelo', 'melena', 7)
manguera([(d(.150 * math.sin(a), -.004 + .158 * -math.cos(a), .098 + .012 * math.cos(a)), .017) for a in [math.radians(-100 + q * 20) for q in range(11)]], 'cuero', 'jcabeza', 6)      # cinta
# Brazos y piernas
for l, s in LADOS.items():
    h, i = lado(HOMBRO, s), lado(INGLE, s); a, r = h - ARRIBA * B1, i - ARRIBA * M1; m, t = a - ARRIBA * B2, r - ARRIBA * M2
    bola(h, (.085,) * 3, 'piel', 'brazo_' + l, detalle=2); tubo(h, a, .076, .060, 'piel', 'brazo_' + l); bola(a, (.060,) * 3, 'piel', 'brazo_' + l, detalle=2)
    tubo(h - ARRIBA * .13, h - ARRIBA * .18, .084, .082, 'hueso', 'brazo_' + l); tubo(a, m, .064, .048, 'piel', 'antebrazo_' + l)
    tubo(a - ARRIBA * .09, a - ARRIBA * .24, .078, .064, 'azul' if l == 'd' else 'cuero', 'antebrazo_' + l); bola(m - ARRIBA * .035, (.066, .062, .070), 'piel', 'antebrazo_' + l, detalle=2)
    tubo(i, r, .105, .078, 'piel', 'muslo_' + l); bola(r, (.078,) * 3, 'piel', 'muslo_' + l, detalle=2); manguera([(r, .078), (r - ARRIBA * .12, .088), (t, .060)], 'piel', 'pierna_' + l, 10)
    manguera([(r - ARRIBA * .13, .112), (r - ARRIBA * .20, .108), (t, .090)], 'cuero', 'pierna_' + l, 10); tubo(r - ARRIBA * .10, r - ARRIBA * .15, .122, .122, 'hueso', 'pierna_' + l)
    bola(t + V((0, -.06, -.035)), (.080, .150, .062), 'cuero', 'pie_' + l)
# Baston: palo, atadura azul y dos cuernos que abrazan la llama
z = lambda k, x=0, y=0: PUNO + V((x, y, k))
tubo(z(-.90), z(LARGO - .10), .032, .040, 'madera', 'baston', 8); tubo(z(LARGO - .36), z(LARGO - .20), .056, .060, 'pintura', 'baston', 8); bola(z(LARGO - .08), (.10, .10, .065), 'hueso', 'baston', detalle=2)
for k in range(3):
    a = k * math.tau / 3 + math.pi / 2; x, y = math.cos(a), math.sin(a); cuerno([z(LARGO - .10, x * .06, y * .06), z(LARGO + .02, x * .19, y * .19), z(LARGO + .22, x * .18, y * .18)], .046, 'hueso', 'baston', 7)
for x in (-1, 1): cuerno([z(LARGO - .22, .05 * x), z(LARGO - .40, .10 * x), z(LARGO - .56, .08 * x)], .040, 'pintura', 'baston', 6)
# La llama: corazon claro abajo, lenguas naranjas y puntas rojas
f = lambda x, y, k: z(LARGO + k, x, y)
bola(f(0, 0, .08), (.125, .125, .13), 'luz', 'llama', detalle=2)
for k in range(5):
    a = k * math.tau / 5 + .4; x, y = math.cos(a), math.sin(a); cuerno([f(x * .08, y * .08, .06), f(x * .125, y * .125, .19), f(x * .06, y * .06, .34 + .05 * (k % 2))], .078, 'fuego', 'llama', 7)
cuerno([f(0, 0, .12), f(.03, .0, .32), f(-.02, .01, .54)], .105, 'fuego', 'llama', 8)
for x, y, k in ((-.02, .01, .50), (.10, -.03, .40), (-.09, .06, .42)): cuerno([f(x, y, k - .06), f(x * 1.2, y * 1.2, k + .10)], .040, 'brasa', 'llama', 6)
T.unir('zara')

X, Y, Z = (lambda a: Matrix.Rotation(a, 3, 'X')), (lambda a: Matrix.Rotation(a, 3, 'Y')), (lambda a: Matrix.Rotation(a, 3, 'Z'))
TOB = .10
def postura(k, cadera=(0, 0, .83), giro=0, inclina=.05, vuelta=0, ladeo=0, cabeza=(0, 0), pies=None, manos=None, palo=(0, 0, 1), pelo=(0, .10, -1), llama=(0, 0, 1), arde=(1, 1), todo=Matrix()):
    """inclina: hacia delante. pies: {lado: (x, y, alto, punta)}. palo: hacia donde apunta el baston. pelo y llama: hacia donde van. arde: (ancho, largo)."""
    P = {}; c = V(cadera); R = Z(giro); P['cadera'] = marco(c, ARRIBA, R @ FRENTE)
    G = Z(vuelta) @ X(inclina) @ Y(ladeo); o = c + V((0, 0, .06)); en = lambda p: o + G @ (V(p) - TORSO); P['torso'] = marco(o, G @ ARRIBA, G @ FRENTE)
    K = Z(vuelta * .4 + cabeza[0]) @ X(inclina * .3 + cabeza[1]); q = en(CUELLO); P['jcabeza'] = marco(q, K @ ARRIBA, K @ FRENTE); P['melena'] = marco(q + K @ (NUCA - CUELLO), Z(vuelta * .6) @ V(pelo), K @ FRENTE)
    for l, s in LADOS.items():
        i = c + R @ (lado(INGLE, s) - CADERA); x, y, alto, punta = pies[l]; r, t = doblar(i, V((x, y, alto + TOB)), M1, M2, V((s * .15, -1, .1)))
        P['muslo_' + l], P['pierna_' + l], P['pie_' + l] = marco(i, r - i, FRENTE), marco(r, t - r, FRENTE), marco(t, V((s * .15, -math.cos(punta), -math.sin(punta))), ARRIBA)
        h = en(lado(HOMBRO, s)); a, m = doblar(h, V(manos[l]), B1, B2, V((s * .9, .7, -.6)))
        P['brazo_' + l], P['antebrazo_' + l] = marco(h, a - h, FRENTE), marco(a, m - a, FRENTE)
        if l == 'd': u = V(palo).normalized(); g = m + (m - a).normalized() * .04; P['baston'] = marco(g, u, FRENTE); P['llama'] = marco(g + u * LARGO, V(llama), FRENTE)
    poner(k, P, todo, {'llama': (arde[0], arde[1], arde[0])})

QUIETOS = {'d': (-.15, .07, 0, 0), 'i': (.16, -.07, 0, 0)}
accion('reposo')
for k, r in enumerate((0, .5, 1, .5)):      # la llama se mece aunque ella este quieta
    postura(k, (0.02, 0, .83 - .012 * r), .06, .03 + .02 * r, .08, cabeza=(0, .02 * r), pies=QUIETOS, manos={'d': (-.44, -.20, 1.06 - .012 * r), 'i': (.31, -.06, .92 - .015 * r)}, palo=(-.08, -.06, 1),
            llama=((-.14, .10, .16, -.08)[k], 0, 1), arde=((1, 1), (.94, 1.16), (1.04, .96), (.96, 1.10))[k])
accion('caminar')
for k in range(8):
    f_, o = k / 8, math.sin(math.tau * k / 8 + math.pi / 2); pies = {}
    for l, s, g in (('d', -1, .5), ('i', 1, 0)): y, alto = T.paso_de(f_ + g, .27, .15); pies[l] = (.11 * s, y, alto, 1.8 * alto if y > 0 else -.9 * alto)
    bote = math.cos(2 * math.tau * f_ + math.pi)
    postura(k, (0, 0, .805 + .018 * bote), .16 * o, .12, -.14 * o, cabeza=(0, -.02), pies=pies, manos={'d': (-.42, -.24 - .04 * o, 1.07 + .015 * bote), 'i': (.31, -.02 + .24 * o, .96 + .05 * abs(o))}, palo=(-.08, -.16 + .05 * o, 1),
            pelo=(.10 * math.sin(math.tau * f_), .30 + .08 * bote, -1), llama=(.08 * math.sin(2 * math.tau * f_), .45, 1), arde=(1, 1.08 + .10 * (-1) ** k))
accion('atacar')       # alza el baston mientras la llama crece y lo adelanta de golpe: en el fotograma 3 sale el fuego
ANCHO = {'d': (-.17, .18, 0, 0), 'i': (.17, -.24, 0, 0)}
for k, q in enumerate((
    dict(cadera=(0, .02, .82), inclina=.0, vuelta=-.15, manos={'d': (-.42, -.16, 1.24), 'i': (.34, -.32, 1.18)}, palo=(-.10, .10, 1), arde=(1.15, 1.2)),
    dict(cadera=(0, .07, .82), inclina=-.12, vuelta=-.30, manos={'d': (-.34, .02, 1.58), 'i': (.30, -.42, 1.36)}, palo=(-.12, .45, 1), pelo=(0, .25, -1), arde=(1.4, 1.4)),
    dict(cadera=(0, .03, .84), inclina=-.06, vuelta=-.10, manos={'d': (-.24, -.12, 1.72), 'i': (.34, -.36, 1.40)}, palo=(-.05, .10, 1), pelo=(0, .10, -1), llama=(0, .2, 1), arde=(1.6, 1.6)),
    dict(cadera=(0, -.12, .76), inclina=.36, vuelta=.22, cabeza=(0, -.20), manos={'d': (-.10, -.60, 1.24), 'i': (.42, .12, 1.12)}, palo=(.04, -1, .12), pelo=(0, .75, -.6), llama=(0, -1, .25), arde=(1.35, 1.7)),
    dict(cadera=(0, -.13, .75), inclina=.38, vuelta=.26, cabeza=(0, -.20), manos={'d': (-.10, -.60, 1.18), 'i': (.42, .14, 1.08)}, palo=(.04, -1, .08), pelo=(0, .45, -1), llama=(0, -.6, 1), arde=(.75, .8)),
    dict(cadera=(0, -.04, .80), inclina=.16, vuelta=.10, manos={'d': (-.38, -.36, 1.10), 'i': (.34, -.08, .98)}, palo=(-.08, -.45, 1), llama=(0, -.1, 1), arde=(.9, .95)))): postura(k, pies=ANCHO, **q)
accion('dano')
for k, a in enumerate((.6, 1, .4)):
    postura(k, (0, .08 * a, .83 - .03 * a), 0, .04 - .28 * a, .08 + .25 * a, cabeza=(.20 * a, -.22 * a), pies=QUIETOS, manos={'d': (-.44, -.20 + .08 * a, 1.08), 'i': (.36, -.30 * a, .92 + .28 * a)}, palo=(-.25 * a, .10, 1),
            pelo=(0, -.10 * a + .1, -1), llama=(.3 * a, -.4 * a, 1), arde=(1 - .15 * a, 1 - .2 * a))
accion('morir')        # se le doblan las rodillas y cae de espaldas; el fuego se apaga con ella
RODILLAS = {'d': (-.16, .20, 0, .5), 'i': (.17, .09, 0, .2)}
for k, (cae, alto, sube, q) in enumerate((
    (0, .79, 0, dict(inclina=-.14, vuelta=.3, cabeza=(.2, -.30), manos={'d': (-.42, -.22, 1.16), 'i': (.32, -.36, 1.18)}, palo=(-.4, .3, .9), arde=(.9, .9))),
    (-.12, .58, 0, dict(inclina=.12, vuelta=.2, cabeza=(.1, .12), manos={'d': (-.46, -.18, .80), 'i': (.38, -.26, .80)}, palo=(-.8, -.2, .5), arde=(.75, .7))),
    (-.60, .50, 0, dict(inclina=-.08, vuelta=.1, cabeza=(0, -.2), manos={'d': (-.54, -.08, .84), 'i': (.50, -.14, .88)}, palo=(-1, -.2, .15), pelo=(0, .1, -1), arde=(.55, .5))),
    (-1.15, .50, -.16, dict(inclina=-.05, cabeza=(0, -.1), manos={'d': (-.56, .02, .92), 'i': (.56, .02, .98)}, palo=(-1, -.05, .28), pelo=(.1, .02, -1), arde=(.35, .3))),
    (-1.45, .50, -.32, dict(inclina=0, cabeza=(.2, 0), manos={'d': (-.56, .05, .95), 'i': (.56, .05, 1.05)}, palo=(-1, .0, .28), pelo=(.35, 0, -1), arde=(.15, .15))),
    (-1.50, .50, -.36, dict(inclina=0, cabeza=(.35, 0), manos={'d': (-.56, .06, .95), 'i': (.56, .06, 1.05)}, palo=(-1, .0, .28), pelo=(.40, 0, -1), arde=(.001, .001))))):
    postura(k, (0, .05, alto), pies=RODILLAS, todo=Matrix.Translation((0, 0, sube)) @ Matrix.Translation((0, .05, alto)) @ Matrix.Rotation(cae, 4, 'X') @ Matrix.Translation((0, -.05, -alto)), **q)
T.arm.scale = (1.15,) * 3      # algo mas grande que una tropa: es un heroe
T.guardar('zara', 'reposo')
