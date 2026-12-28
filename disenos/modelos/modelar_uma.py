"""Modela a Uma, la madre de la tribu, y la anima. Crea uma.blend.

    blender --background --factory-startup --python modelar_uma.py

Mujer mayor y fuerte, de unos 2 m para que destaque entre las tropas. Trenzas blancas, manto de plumas azules, vestido claro
de pieles, collar de cuentas y un baston curvo con hojas y una luz verde. El vestido claro y las plumas la separan del hechicero.
La luz tiene su hueso: late en reposo, crece al atacar y se apaga al morir.
Mira hacia -Y, asi que su derecha es -X. La cabeza se llama jcabeza, como la de los jinetes, para el retrato.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import taller as T
from taller import V, Matrix, FRENTE, ARRIBA, bola, tubo, manguera, cuerno, marco, doblar, accion, poner

T.empezar({'piel': ('piel', .2, 7), 'pelo': ('nieve', .5, 14), 'cuero': ('cuero', .5, 11), 'vestido': ('hueso', .45, 10), 'azul': ('azul', .5, 10), 'hueso': ('hueso', .2, 9),
           'pintura': ('azul', 0, 1), 'cuenta': ('rojo', 0, 1), 'madera': ('cuero', .6, 9), 'hoja': ('follaje', .2, 8), 'halo': ('magia', 0, 1, .5), 'luz': ('magia', 0, 1, 1.0)})
CADERA, CUELLO, HOMBRO, INGLE = V((0, 0, .86)), V((0, -.03, 1.43)), V((.27, .0, 1.35)), V((.14, 0, .84))
B1, B2, M1, M2 = .30, .28, .37, .37; LADOS = {'d': -1, 'i': 1}; lado = lambda v, s: V((v[0] * s, v[1], v[2]))
TORSO, NUCA = V((0, 0, .92)), V((0, .08, 1.62)); PUNO = V((-.7, -.4, 1.0)); LARGO = .86
H = {'cadera': (CADERA, ARRIBA, FRENTE), 'torso': (TORSO, ARRIBA, FRENTE), 'jcabeza': (CUELLO, ARRIBA, FRENTE), 'trenza': (NUCA, -ARRIBA, FRENTE),
     'baston': (PUNO, ARRIBA, FRENTE), 'luz': (PUNO + ARRIBA * LARGO, ARRIBA, FRENTE)}
for l, s in LADOS.items():
    h, i = lado(HOMBRO, s), lado(INGLE, s)
    for n, p in (('brazo_', h), ('antebrazo_', h - ARRIBA * B1), ('muslo_', i), ('pierna_', i - ARRIBA * M1)): H[n + l] = (p, -ARRIBA, FRENTE)
    H['pie_' + l] = (i - ARRIBA * (M1 + M2), FRENTE, ARRIBA)
T.esqueleto(H)

# Tronco ancho y vestido largo de piel clara, con faja y un pano azul delante
manguera([((0, .0, .88), .235), ((0, -.01, 1.06), .225), ((0, -.02, 1.24), .245), ((0, .0, 1.36), .190)], 'vestido', 'torso', 14); bola((0, -.075, 1.22), (.215, .150, .115), 'vestido', 'torso')
manguera([((0, .0, .98), .215), ((0, .01, .80), .270), ((0, .02, .52), .300), ((0, .02, .34), .330)], 'vestido', 'cadera', 16)
for k in range(16):      # flecos del bajo
    a = k * math.tau / 16; x, y = math.sin(a), math.cos(a); cuerno([(x * .29, y * .28 + .02, .42), (x * .33, y * .32 + .02, .30), (x * .35, y * .34 + .02, .17 + (k % 2) * .05)], .075, 'cuero' if k % 2 else 'vestido', 'cadera', 6)
tubo((0, .0, .93), (0, .0, 1.02), .248, .240, 'cuero', 'torso', 16); bola((0, -.240, .975), (.060, .03, .055), 'hueso', 'torso', detalle=2)
manguera([((0, -.215, .92), .075), ((0, -.265, .70), .085), ((0, -.305, .40), .075)], 'azul', 'cadera', 6, 1.2)
# Manto: tres filas de plumas azules con la punta clara, abierto por delante
bola((0, .06, 1.38), (.315, .190, .105), 'azul', 'torso', rugoso=.04)
for fila, (z0, largo, r, n, abre) in enumerate(((1.24, .72, .26, 9, 100), (1.32, .46, .27, 9, 112), (1.40, .26, .25, 11, 108))):
    for k in range(n):
        a = math.radians(-abre + 2 * abre * k / (n - 1)); x, y = math.sin(a), math.cos(a); p = lambda e, z: (x * r * e, y * r * .78 * e + .04, z)
        cuerno([p(.92, z0), p(1.18, z0 - largo * .45), p(1.36, z0 - largo * .86)], .088, 'azul', 'torso', 6)
        if fila != 1 or k % 2: cuerno([p(1.30, z0 - largo * .74), p(1.42, z0 - largo - .03 * (k % 2))], .046, 'hueso', 'torso', 5)
for k in range(9):       # collar de cuentas, de dos vueltas
    a = math.radians(-76 + k * 19); x, y = math.sin(a), -math.cos(a); bola((x * .170, y * .195 - .02, 1.415 - .05 * -y), (.032,) * 3, 'cuenta' if k % 2 else 'hueso', 'torso', detalle=1)
    if 0 < k < 8: bola((x * .200, y * .245 - .02, 1.365 - .10 * -y), (.034,) * 3, 'hueso' if k % 2 else 'cuenta', 'torso', detalle=1)
manguera([((0, 0, 1.36), .16), ((0, -.02, 1.43), .092), ((0, -.05, 1.52), .078)], 'piel', 'torso', 12)
# Cabeza: cara ancha, cejas blancas, raya en medio y dos trenzas por delante
c = V((0, -.09, 1.62)); d = lambda x, y, z: c + V((x, y, z))
bola(c, (.143, .150, .160), 'piel', 'jcabeza'); bola(d(0, -.145, -.018), (.032, .038, .034), 'piel', 'jcabeza', detalle=2)
for s in (-1, 1):
    bola(d(.062 * s, -.140, .062), (.044, .018, .011), 'pelo', 'jcabeza', (0, .22 * s, 0), 2); bola(d(.088 * s, -.108, -.045), (.040, .040, .032), 'piel', 'jcabeza', detalle=2)
    bola(d(.078 * s, .035, .082), (.108, .142, .112), 'pelo', 'jcabeza', (0, .25 * s, 0))
    for k in range(6):   # trenza: nudos que se afinan
        t = k / 5; bola(d((.160 + .020 * math.sin(3 * t)) * s, -.035 - .15 * min(1, t * 1.6), -.02 - .40 * t), (.052 - .014 * t, .050 - .012 * t, .055), 'pelo', 'jcabeza', (0, .5 * (-1) ** k, 0), 2)
    tubo(d(.162 * s, -.185, -.435), d(.162 * s, -.187, -.475), .043, .043, 'pintura', 'jcabeza', 8); cuerno([d(.162 * s, -.187, -.46), d(.165 * s, -.19, -.58)], .046, 'pelo', 'jcabeza', 7)
bola(d(0, -.152, .095), (.017, .010, .017), 'pintura', 'jcabeza', detalle=2)      # pintura en la frente
for k in range(6): t = k / 5; bola(NUCA + V((0, .07 + .10 * t, -.02 - .46 * t)), (.082 - .022 * t, .066 - .016 * t, .066), 'pelo', 'trenza', (0, .5 * (-1) ** k, 0), 2)
tubo(NUCA + V((0, .17, -.50)), NUCA + V((0, .175, -.55)), .055, .055, 'pintura', 'trenza', 8); cuerno([NUCA + V((0, .17, -.53)), NUCA + V((0, .19, -.68))], .058, 'pelo', 'trenza', 7)
manguera([(d(.166 * math.sin(a), .010 - .166 * math.cos(a), .118 + .010 * math.cos(a)), .017) for a in [k * math.tau / 16 for k in range(17)]], 'cuero', 'jcabeza', 6)
for x, y, k in ((.17, .16, .40), (.27, .12, .31), (.09, .22, .30)):      # tres plumas largas a un lado, sujetas por la cinta
    a = d(.10, .09, .09); b = d(x, y, k); m = a.lerp(b, .5) + V((-.015, .02, .02)); manguera([(a, .016), (a.lerp(m, .6), .040), (m, .048), (a.lerp(b, .80), .036)], 'azul', 'jcabeza', 7); cuerno([a.lerp(b, .76), b], .037, 'hueso', 'jcabeza', 6)
# Brazos y piernas
for l, s in LADOS.items():
    h, i = lado(HOMBRO, s), lado(INGLE, s); a, r = h - ARRIBA * B1, i - ARRIBA * M1; m, t = a - ARRIBA * B2, r - ARRIBA * M2
    bola(h, (.100,) * 3, 'vestido', 'brazo_' + l, detalle=2); tubo(h, h - ARRIBA * .20, .098, .100, 'vestido', 'brazo_' + l); tubo(h, a, .084, .070, 'piel', 'brazo_' + l); bola(a, (.070,) * 3, 'piel', 'brazo_' + l, detalle=2)
    tubo(a, m, .072, .054, 'piel', 'antebrazo_' + l); tubo(a - ARRIBA * .12, a - ARRIBA * .23, .078, .068, 'cuero', 'antebrazo_' + l)
    for z in (.11, .235): tubo(a - ARRIBA * z, a - ARRIBA * (z + .02), .084 - .06 * z, .084 - .06 * z, 'pintura', 'antebrazo_' + l)
    bola(m - ARRIBA * .035, (.070, .066, .072), 'piel', 'antebrazo_' + l, detalle=2)
    tubo(i, r, .115, .090, 'piel', 'muslo_' + l); manguera([(r, .092), (r - ARRIBA * .15, .105), (t, .090)], 'cuero', 'pierna_' + l, 10); bola(t + V((0, -.06, -.035)), (.085, .150, .062), 'cuero', 'pie_' + l)
# Baston de rama curva: la punta da la vuelta alrededor de la luz
z = lambda k, x=0, y=0: PUNO + V((x, y, k)); aro = lambda g, r=.175: z(LARGO - r * math.cos(g), -r * math.sin(g))
manguera([(z(-.90), .034), (z(-.2), .038), (z(LARGO - .30), .044)] + [(aro(math.radians(g)), .046 - g * .00009) for g in range(0, 301, 30)], 'madera', 'baston', 8)
tubo(z(LARGO - .44), z(LARGO - .32), .060, .062, 'pintura', 'baston', 8)
for g, e in ((40, .15), (85, .19), (130, .17), (175, .20), (220, .17), (262, .15), (295, .16)):      # hojas que brotan hacia fuera
    a, b = aro(math.radians(g)), aro(math.radians(g + 14), .175 + e); m = a.lerp(b, .5)
    for q in (-1, 1): manguera([(a, .014), (m + V((0, .035 * q, 0)), .062), (b + V((0, .05 * q, 0)), .006)], 'hoja', 'baston', 6)
for x in (-1, 1): cuerno([z(LARGO - .34, .05 * x), z(LARGO - .50, .10 * x), z(LARGO - .66, .08 * x)], .042, 'azul', 'baston', 6)
# La luz: un corazon claro con destellos verdes alrededor
f = lambda x, y, k: z(LARGO + k, x, y)
bola(f(0, 0, 0), (.100, .135, .100), 'luz', 'luz', detalle=2)
for k in range(6):
    a = k * math.tau / 6 + .3; x, k_ = math.cos(a), math.sin(a); cuerno([f(x * .055, .02 * (-1) ** k, k_ * .055), f(x * .135, .03 * (-1) ** k, k_ * .135)], .050, 'halo', 'luz', 6)
T.unir('uma')

X, Y, Z = (lambda a: Matrix.Rotation(a, 3, 'X')), (lambda a: Matrix.Rotation(a, 3, 'Y')), (lambda a: Matrix.Rotation(a, 3, 'Z'))
TOB = .10
def postura(k, cadera=(0, 0, .83), giro=0, inclina=.06, vuelta=0, ladeo=0, cabeza=(0, 0), pies=None, manos=None, palo=(0, 0, 1), pelo=(0, .08, -1), brilla=1, todo=Matrix()):
    """inclina: hacia delante. pies: {lado: (x, y, alto, punta)}. palo: hacia donde apunta el baston. pelo: hacia donde cae la trenza de atras. brilla: tamano de la luz."""
    P = {}; c = V(cadera); R = Z(giro); P['cadera'] = marco(c, ARRIBA, R @ FRENTE)
    G = Z(vuelta) @ X(inclina) @ Y(ladeo); o = c + V((0, 0, .06)); en = lambda p: o + G @ (V(p) - TORSO); P['torso'] = marco(o, G @ ARRIBA, G @ FRENTE)
    K = Z(vuelta * .4 + cabeza[0]) @ X(inclina * .3 + cabeza[1]); q = en(CUELLO); P['jcabeza'] = marco(q, K @ ARRIBA, K @ FRENTE); P['trenza'] = marco(q + K @ (NUCA - CUELLO), Z(vuelta * .6) @ V(pelo), K @ FRENTE)
    for l, s in LADOS.items():
        i = c + R @ (lado(INGLE, s) - CADERA); x, y, alto, punta = pies[l]; r, t = doblar(i, V((x, y, alto + TOB)), M1, M2, V((s * .15, -1, .1)))
        P['muslo_' + l], P['pierna_' + l], P['pie_' + l] = marco(i, r - i, FRENTE), marco(r, t - r, FRENTE), marco(t, V((s * .15, -math.cos(punta), -math.sin(punta))), ARRIBA)
        h = en(lado(HOMBRO, s)); a, m = doblar(h, V(manos[l]), B1, B2, V((s * .9, .7, -.6)))
        P['brazo_' + l], P['antebrazo_' + l] = marco(h, a - h, FRENTE), marco(a, m - a, FRENTE)
        if l == 'd': u = V(palo).normalized(); g = m + (m - a).normalized() * .04; P['baston'] = marco(g, u, FRENTE); P['luz'] = marco(g + u * LARGO, u, FRENTE)
    poner(k, P, todo, {'luz': (brilla,) * 3})

QUIETOS = {'d': (-.16, .05, 0, 0), 'i': (.17, -.06, 0, 0)}
accion('reposo')
for k, r in enumerate((0, .5, 1, .5)):
    postura(k, (0, 0, .83 - .012 * r), 0, .05 + .02 * r, .06, cabeza=(0, .02 * r), pies=QUIETOS, manos={'d': (-.47, -.22, 1.06 - .012 * r), 'i': (.36, -.20, .98 - .015 * r)}, palo=(-.06, -.06, 1), brilla=1 + .22 * r)
accion('caminar')        # paso tranquilo, apoyandose en el baston
for k in range(8):
    f_, o = k / 8, math.sin(math.tau * k / 8 + math.pi / 2); pies = {}; bote = math.cos(2 * math.tau * f_ + math.pi)
    for l, s, g in (('d', -1, .5), ('i', 1, 0)): y, alto = T.paso_de(f_ + g, .23, .12); pies[l] = (.13 * s, y, alto, 1.8 * alto if y > 0 else -.9 * alto)
    postura(k, (0, 0, .810 + .014 * bote), .12 * o, .11, -.10 * o, .03 * math.sin(math.tau * f_), cabeza=(0, -.02), pies=pies, manos={'d': (-.46, -.26 - .06 * o, 1.07 + .015 * bote), 'i': (.36, -.06 + .18 * o, .97 + .04 * abs(o))},
            palo=(-.06, -.14 + .10 * o, 1), pelo=(.08 * math.sin(math.tau * f_), .22 + .06 * bote, -1), brilla=1 + .12 * (-1) ** k)
accion('atacar')         # alza los brazos mientras la luz crece y adelanta el baston: el golpe llega en el fotograma 3
ANCHO = {'d': (-.18, .15, 0, 0), 'i': (.18, -.20, 0, 0)}
for k, q in enumerate((
    dict(cadera=(0, .02, .82), inclina=.02, vuelta=-.10, manos={'d': (-.45, -.20, 1.24), 'i': (.42, -.30, 1.20)}, palo=(-.08, .05, 1), brilla=1.3),
    dict(cadera=(0, .05, .83), inclina=-.10, vuelta=-.15, cabeza=(0, -.08), manos={'d': (-.38, -.06, 1.56), 'i': (.44, -.20, 1.56)}, palo=(-.08, .20, 1), brilla=1.55),
    dict(cadera=(0, .04, .84), inclina=-.10, vuelta=-.08, cabeza=(0, -.10), manos={'d': (-.32, -.12, 1.68), 'i': (.40, -.12, 1.68)}, palo=(-.04, .08, 1), brilla=1.8),
    dict(cadera=(0, -.10, .78), inclina=.30, vuelta=.18, cabeza=(0, -.18), manos={'d': (-.16, -.60, 1.26), 'i': (.38, -.44, 1.24)}, palo=(.04, -1, .45), pelo=(0, .45, -1), brilla=1.9),
    dict(cadera=(0, -.10, .77), inclina=.32, vuelta=.20, cabeza=(0, -.18), manos={'d': (-.16, -.60, 1.20), 'i': (.40, -.36, 1.14)}, palo=(.04, -1, .40), pelo=(0, .30, -1), brilla=.8),
    dict(cadera=(0, -.03, .81), inclina=.16, vuelta=.08, manos={'d': (-.42, -.36, 1.12), 'i': (.38, -.24, 1.02)}, palo=(-.06, -.40, 1), brilla=.9))): postura(k, pies=ANCHO, **q)
accion('dano')
for k, a in enumerate((.6, 1, .4)):
    postura(k, (0, .08 * a, .83 - .03 * a), 0, .06 - .26 * a, .06 + .22 * a, cabeza=(.18 * a, -.20 * a), pies=QUIETOS, manos={'d': (-.47, -.22 + .08 * a, 1.08), 'i': (.40, -.32 * a - .1, .98 + .22 * a)}, palo=(-.22 * a, .10, 1), pelo=(0, .1 - .1 * a, -1), brilla=1 - .25 * a)
accion('morir')          # se le doblan las rodillas y cae de espaldas; la luz se apaga con ella
RODILLAS = {'d': (-.17, .20, 0, .5), 'i': (.18, .09, 0, .2)}
for k, (cae, alto, sube, q) in enumerate((
    (0, .79, 0, dict(inclina=-.12, vuelta=.25, cabeza=(.2, -.28), manos={'d': (-.44, -.24, 1.16), 'i': (.36, -.36, 1.18)}, palo=(-.4, .3, .9), brilla=.9)),
    (-.12, .58, 0, dict(inclina=.12, vuelta=.2, cabeza=(.1, .12), manos={'d': (-.48, -.18, .80), 'i': (.40, -.26, .80)}, palo=(-.8, -.2, .5), brilla=.7)),
    (-.60, .50, 0, dict(inclina=-.08, vuelta=.1, cabeza=(0, -.2), manos={'d': (-.56, -.08, .84), 'i': (.52, -.14, .88)}, palo=(-1, -.2, .15), brilla=.5)),
    (-1.15, .50, -.13, dict(inclina=-.05, cabeza=(0, -.1), manos={'d': (-.58, .02, .92), 'i': (.58, .02, .98)}, palo=(-1, -.05, .28), pelo=(.1, .02, -1), brilla=.3)),
    (-1.45, .50, -.28, dict(inclina=0, cabeza=(.2, 0), manos={'d': (-.58, .05, .95), 'i': (.58, .05, 1.05)}, palo=(-1, .0, .28), pelo=(.35, 0, -1), brilla=.15)),
    (-1.50, .50, -.32, dict(inclina=0, cabeza=(.35, 0), manos={'d': (-.58, .06, .95), 'i': (.58, .06, 1.05)}, palo=(-1, .0, .28), pelo=(.40, 0, -1), brilla=.001)))):
    postura(k, (0, .05, alto), pies=RODILLAS, todo=Matrix.Translation((0, 0, sube)) @ Matrix.Translation((0, .05, alto)) @ Matrix.Rotation(cae, 4, 'X') @ Matrix.Translation((0, -.05, -alto)), **q)
T.arm.scale = (1.15,) * 3      # algo mas grande que una tropa: es una heroina
T.guardar('uma', 'reposo')
