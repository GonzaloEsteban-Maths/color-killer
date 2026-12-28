"""Modela a Gorak, el rompehuesos, y lo anima. Crea gorak.blend.

    blender --background --factory-startup --python modelar_gorak.py

Unos 2,2 m y el doble de ancho que un guerrero, con la cabeza de tamano normal: por eso parece tan grande. Calvo, con
barba cobriza, una cicatriz en un ojo, hombreras de calavera con cuernos y un martillo de piedra que lleva al hombro.
Mira hacia -Y, asi que su derecha es -X. La cabeza se llama jcabeza, como la de los jinetes, para el retrato.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import taller as T
from taller import V, Matrix, FRENTE, ARRIBA, bola, tubo, manguera, cuerno, malla, marco, doblar, accion, poner

T.empezar({'piel': ('piel', .25, 7), 'barba': ('cobrizo', .5, 14), 'cuero': ('cuero', .5, 10), 'azul': ('azul', .5, 9), 'hueso': ('hueso', .2, 8), 'negro': ('pelo', 0, 1, 0.0),
           'rojo': ('rojo', 0, 1), 'piedra': ('roca', .6, 5), 'madera': ('cuero', .6, 9)})
CADERA, CUELLO, HOMBRO, INGLE = V((0, 0, .92)), V((0, -.10, 1.80)), V((.50, .0, 1.66)), V((.22, 0, .90))
B1, B2, M1, M2 = .42, .42, .42, .40; LADOS = {'d': -1, 'i': 1}; lado = lambda v, s: V((v[0] * s, v[1], v[2]))
TORSO = V((0, 0, .98)); PUNO = V((-.9, -.6, 1.2))
H = {'cadera': (CADERA, ARRIBA, FRENTE), 'torso': (TORSO, ARRIBA, FRENTE), 'jcabeza': (CUELLO, ARRIBA, FRENTE), 'martillo': (PUNO, ARRIBA, FRENTE)}
for l, s in LADOS.items():
    h, i = lado(HOMBRO, s), lado(INGLE, s)
    for n, p in (('brazo_', h), ('antebrazo_', h - ARRIBA * B1), ('muslo_', i), ('pierna_', i - ARRIBA * M1)): H[n + l] = (p, -ARRIBA, FRENTE)
    H['pie_' + l] = (i - ARRIBA * (M1 + M2), FRENTE, ARRIBA)
T.esqueleto(H)

# Tronco: barriga de forzudo y una espalda enorme
bola((0, .01, .98), (.34, .29, .22), 'piel', 'cadera'); bola((0, -.06, 1.18), (.38, .33, .28), 'piel', 'torso'); bola((0, .02, 1.48), (.52, .33, .31), 'piel', 'torso')
for s in (-1, 1): bola((.20 * s, -.20, 1.50), (.24, .15, .17), 'piel', 'torso'); bola((.24 * s, .06, 1.72), (.22, .19, .14), 'piel', 'torso', (0, .45 * s, 0))
# Ropa: piel de oso a la espalda, cinturon con craneo y faldon azul de la tribu
bola((0, .14, 1.60), (.47, .24, .22), 'cuero', 'torso', rugoso=.05)
for k in range(9):
    a = math.radians(-84 + k * 21); x, y = math.sin(a) * .46, math.cos(a) * .24 + .10
    manguera([((x, y, 1.62), .12), ((x * 1.05, y * 1.2, 1.22 - (k % 2) * .08), .095), ((x * 1.0, y * 1.25, .98 - (k % 2) * .10), .01)], 'cuero', 'torso', 7)
manguera([((-.34, -.27, 1.70), .045), ((-.02, -.40, 1.44), .050), ((.30, -.33, 1.16), .045)], 'cuero', 'torso', 7)      # correa cruzada
tubo((0, .01, .97), (0, .01, 1.07), .375, .385, 'cuero', 'cadera', 16)
for k in range(12):
    a = k * math.tau / 12; x, y = math.sin(a), math.cos(a); frente = abs(k - 6) < 2
    manguera([((x * .31, y * .27, .98), .10), ((x * .37, y * .33, .72), .085), ((x * .39, y * .35, .42 if frente else .56 - (k % 2) * .06), .03)], 'azul' if frente or k in (0, 1, 11) else 'cuero', 'cadera', 7)
def calavera(c, r, hueso, gira=0, cuernos=1):
    """Craneo de fiera: cuencas negras, hocico con dientes y dos cuernos. gira: hacia que lado mira."""
    G = Matrix.Rotation(gira, 3, 'Z'); q = lambda x, y, z: V(c) + G @ V((x, y, z)) * r; g = (0, 0, gira)
    bola(q(0, 0, 0), (r, r * .95, r * .85), 'hueso', hueso, g); bola(q(0, -.85, -.38), (r * .55, r * .50, r * .40), 'hueso', hueso, g, 2)
    for s in (-1, 1):
        bola(q(.42 * s, -.78, .08), (r * .27, r * .24, r * .25), 'negro', hueso, g, 2); cuerno([q(.20 * s, -1.20, -.55), q(.22 * s, -1.25, -.95)], r * .15, 'hueso', hueso, 5)
        if cuernos: cuerno([q(.60 * s, .0, .55), q(1.05 * s, .02, 1.10), q(.95 * s, -.10, 1.85)], r * .32, 'hueso', hueso, 7)
calavera((0, -.40, 1.00), .095, 'cadera', 0, 0)
for s in (-1, 1): calavera((.56 * s, -.02, 1.80), .185, 'torso', .55 * s)
# Cabeza: calva, con cejas y barba cobrizas
c = V((0, -.20, 1.98)); d = lambda x, y, z: c + V((x, y, z))
manguera([((0, -.04, 1.72), .20), ((0, -.14, 1.90), .135)], 'piel', 'torso', 12)
bola(c, (.150, .158, .170), 'piel', 'jcabeza'); bola(d(0, -.145, -.02), (.044, .055, .046), 'piel', 'jcabeza')
for s in (-1, 1):
    bola(d(.150 * s, .0, -.01), (.03, .045, .055), 'piel', 'jcabeza', detalle=2); bola(d(.068 * s, -.128, .054), (.066, .04, .022), 'barba', 'jcabeza', (0, .30 * s, 0), 2)
    cuerno([d(.12 * s, -.05, -.03), d(.145 * s, -.05, -.12), d(.10 * s, -.10, -.22)], .055, 'barba', 'jcabeza', 7); tubo(d(.165 * s, -.0, -.06), d(.165 * s, -.0, -.10), .022, .022, 'hueso', 'jcabeza', 7)
bola(d(0, -.085, -.125), (.140, .11, .115), 'barba', 'jcabeza', rugoso=.04)
for x in (-1, 0, 1): cuerno([d(.07 * x, -.12, -.15), d(.085 * x, -.17, -.30), d(.06 * x, -.17, -.46 + .06 * abs(x))], .095, 'barba', 'jcabeza', 8)
tubo(d(0, -.175, -.33), d(0, -.175, -.38), .062, .058, 'azul', 'jcabeza', 8)
def en_cara(x, z): return d(x, -.158 * math.sqrt(max(0, 1 - (x / .150) ** 2 - (z / .170) ** 2)) - .004, z)      # un punto de la piel
manguera([(en_cara(.062, .135), .009), (en_cara(.070, .085), .010), (en_cara(.088, .0), .010), (en_cara(.092, -.045), .008)], 'rojo', 'jcabeza', 5)      # cicatriz
for z in (.11, -.02): manguera([(en_cara(.048 + (.11 - z) * .15, z), .007), (en_cara(.095 + (.11 - z) * .15, z + .012), .007)], 'rojo', 'jcabeza', 5)
# Brazos y piernas como troncos
for l, s in LADOS.items():
    h, i = lado(HOMBRO, s), lado(INGLE, s); a, r = h - ARRIBA * B1, i - ARRIBA * M1; m, t = a - ARRIBA * B2, r - ARRIBA * M2
    bola(h, (.20,) * 3, 'piel', 'brazo_' + l); manguera([(h, .185), (h - ARRIBA * .18, .190), (a, .135)], 'piel', 'brazo_' + l, 12); bola(a, (.135,) * 3, 'piel', 'brazo_' + l, detalle=2)
    manguera([(a, .135), (a - ARRIBA * .14, .165), (m, .105)], 'piel', 'antebrazo_' + l, 12); manguera([(a - ARRIBA * .15, .180), (a - ARRIBA * .35, .140)], 'azul', 'antebrazo_' + l, 12)
    for z in (.17, .33): tubo(a - ARRIBA * z, a - ARRIBA * (z + .035), .186 - (z - .15) * .2, .180 - (z - .15) * .2, 'cuero', 'antebrazo_' + l, 12)
    bola(m - ARRIBA * .04, (.135, .125, .125), 'piel', 'antebrazo_' + l)
    manguera([(i, .195), (r, .145)], 'piel', 'muslo_' + l, 12); bola(r, (.145,) * 3, 'piel', 'muslo_' + l, detalle=2)
    manguera([(r, .150), (r - ARRIBA * .14, .165), (t + ARRIBA * .02, .125)], 'cuero', 'pierna_' + l, 12); bola(r + V((0, -.12, -.02)), (.10, .06, .12), 'hueso', 'pierna_' + l, detalle=2)
    for z in (.10, .28): tubo(r - ARRIBA * z, r - ARRIBA * (z + .035), .176, .172 - z * .1, 'azul', 'pierna_' + l, 12)
    bola(t + V((0, -.10, -.03)), (.135, .235, .085), 'cuero', 'pie_' + l)
# Martillo: un bloque de piedra atado a un tronco
z = lambda k, x=0, y=0: PUNO + V((x, y, k)); LARGO = .92
tubo(z(-.42), z(LARGO + .20), .050, .060, 'madera', 'martillo', 9); tubo(z(-.44), z(-.36), .075, .075, 'hueso', 'martillo', 8)
def prisma(y0, y1, lx, lz, bisel):      # octogono estirado a lo largo de Y
    f = [(lx, lz * bisel), (lx * bisel, lz), (-lx * bisel, lz), (-lx, lz * bisel), (-lx, -lz * bisel), (-lx * bisel, -lz), (lx * bisel, -lz), (lx, -lz * bisel)]
    ys = ((y0, .82), (y0 + .06, 1), (y1 - .06, 1), (y1, .82)); pts = [z(LARGO + b * e, a * e, y) for y, e in ys for a, b in f]
    malla(pts, [(q * 8 + k, q * 8 + (k + 1) % 8, q * 8 + 8 + (k + 1) % 8, q * 8 + 8 + k) for q in range(3) for k in range(8)] + [tuple(range(8)), tuple(range(24, 32))], 'piedra', 'martillo', False)
prisma(-.40, .34, .20, .20, .55)
for y in (-.12, .10): manguera([(z(LARGO + .215 * math.cos(a), .215 * math.sin(a), y + .03 * math.sin(2 * a)), .028) for a in [k * math.tau / 10 for k in range(11)]], 'azul', 'martillo', 6)
for x in (-1, 1): cuerno([z(LARGO - .10, .05 * x, 0), z(LARGO - .34, .13 * x, .03), z(LARGO - .56, .10 * x, .04)], .06, 'azul', 'martillo', 6)
T.unir('gorak')

X, Y, Z = (lambda a: Matrix.Rotation(a, 3, 'X')), (lambda a: Matrix.Rotation(a, 3, 'Y')), (lambda a: Matrix.Rotation(a, 3, 'Z'))
TOB = .12
def postura(k, cadera=(0, 0, .86), giro=0, inclina=.12, vuelta=0, ladeo=0, cabeza=(0, 0), pies=None, manos=None, mango=(0, 0, 1), filo=(0, -1, 0), todo=Matrix()):
    """inclina: hacia delante. pies: {lado: (x, y, alto, punta)}. manos: la izquierda en None va al mango. filo: hacia donde mira la cara del martillo."""
    P = {}; c = V(cadera); R = Z(giro); P['cadera'] = marco(c, ARRIBA, R @ FRENTE)
    G = Z(vuelta) @ X(inclina) @ Y(ladeo); o = c + V((0, 0, .06)); en = lambda p: o + G @ (V(p) - TORSO); P['torso'] = marco(o, G @ ARRIBA, G @ FRENTE)
    K = Z(vuelta * .4 + cabeza[0]) @ X(inclina * .3 + cabeza[1]); P['jcabeza'] = marco(en(CUELLO), K @ ARRIBA, K @ FRENTE); u = V(mango).normalized()
    for l, s in LADOS.items():
        i = c + R @ (lado(INGLE, s) - CADERA); x, y, alto, punta = pies[l]; r, t = doblar(i, V((x, y, alto + TOB)), M1, M2, V((s * .35, -1, .1)))
        P['muslo_' + l], P['pierna_' + l], P['pie_' + l] = marco(i, r - i, FRENTE), marco(r, t - r, FRENTE), marco(t, V((s * .25, -math.cos(punta), -math.sin(punta))), ARRIBA)
        h = en(lado(HOMBRO, s)); m = V(manos[l]) if manos.get(l) else V(manos['d']) - u * .27 + V((.04, 0, 0)); a, m = doblar(h, m, B1, B2, V((s, .6, -.5)))
        P['brazo_' + l], P['antebrazo_' + l] = marco(h, a - h, FRENTE), marco(a, m - a, FRENTE)
        if l == 'd': P['martillo'] = marco(m + (m - a).normalized() * .05, u, V(filo))
    poner(k, P, todo)

QUIETOS = {'d': (-.36, .10, 0, 0), 'i': (.36, -.12, 0, 0)}
HOMBRO_D = dict(mango=(-.10, .78, .62), filo=(0, -.62, .78))      # el martillo, apoyado en el hombro
accion('reposo')
for k, r in enumerate((0, .5, 1, .5)):
    postura(k, (0, 0, .86 - .016 * r), 0, .10 + .025 * r, .10, cabeza=(-.05, .03 * r), pies=QUIETOS, manos={'d': (-.42, -.50, 1.66 - .02 * r), 'i': (.74, -.22, .98 - .03 * r)}, **HOMBRO_D)
accion('caminar')      # pasos pesados, balanceando los hombros
for k in range(8):
    f = k / 8; o = math.sin(math.tau * f + math.pi / 2); pies = {}
    for l, s, g in (('d', -1, .5), ('i', 1, 0)): y, alto = T.paso_de(f + g, .35, .20, .54); pies[l] = (.30 * s, y, alto, 1.6 * alto if y > 0 else -.9 * alto)
    postura(k, (.03 * math.sin(math.tau * f), 0, .835 + .028 * math.cos(2 * math.tau * f + math.pi)), .14 * o, .22, -.14 * o, .07 * math.sin(math.tau * f), cabeza=(0, -.05), pies=pies,
            manos={'d': (-.44, -.54, 1.60 + .03 * math.cos(2 * math.tau * f + math.pi)), 'i': (.70, .02 + .36 * o, 1.04 + .06 * abs(o))}, **HOMBRO_D)
accion('atacar')       # levanta el martillo con las dos manos y lo estrella contra el suelo en el fotograma 3
ANCHO = {'d': (-.38, .26, 0, 0), 'i': (.36, -.36, 0, 0)}
for k, q in enumerate((
    dict(cadera=(0, .06, .82), inclina=.0, vuelta=-.25, manos={'d': (-.50, -.30, 1.86), 'i': (.46, -.56, 1.40)}, mango=(-.25, .55, .8), filo=(0, -.8, .6)),
    dict(cadera=(0, .14, .85), inclina=-.20, vuelta=-.22, cabeza=(0, -.10), manos={'d': (-.18, -.06, 2.34), 'i': None}, mango=(-.12, .90, .42), filo=(0, -.42, .9)),
    dict(cadera=(0, -.02, .87), inclina=.10, vuelta=-.05, manos={'d': (-.10, -.46, 2.32), 'i': None}, mango=(-.05, -.15, 1), filo=(0, -1, -.15)),
    dict(cadera=(0, -.20, .70), inclina=.66, vuelta=.10, cabeza=(0, -.20), manos={'d': (-.04, -1.06, .82), 'i': None}, mango=(.02, -.80, -.60), filo=(0, -.60, -.80)),
    dict(cadera=(0, -.20, .67), inclina=.72, vuelta=.12, cabeza=(0, -.10), manos={'d': (-.04, -1.04, .76), 'i': None}, mango=(.02, -.82, -.54), filo=(0, -.54, -.82)),
    dict(cadera=(0, -.05, .80), inclina=.34, vuelta=.0, manos={'d': (-.42, -.74, 1.20), 'i': (.52, -.50, 1.02)}, mango=(-.25, -.35, .9), filo=(0, -.9, -.35)))): postura(k, pies=ANCHO, **q)
accion('dano')
for k, a in enumerate((.6, 1, .4)):
    postura(k, (0, .09 * a, .86 - .03 * a), 0, .10 - .28 * a, .10 + .25 * a, cabeza=(.20 * a, -.22 * a), pies=QUIETOS, manos={'d': (-.44, -.46 + .08 * a, 1.66), 'i': (.70, -.45 * a, 1.05 + .45 * a)}, **HOMBRO_D)
accion('morir')        # clava las rodillas, suelta el martillo y cae de espaldas
RODILLAS = {'d': (-.36, .26, 0, .5), 'i': (.36, .12, 0, .2)}
for k, (cae, alto, sube, q) in enumerate((
    (0, .82, 0, dict(inclina=-.14, vuelta=.3, cabeza=(.2, -.30), manos={'d': (-.60, -.35, 1.52), 'i': (.52, -.55, 1.45)}, mango=(-.5, .6, .6))),
    (0, .62, 0, dict(inclina=.24, vuelta=.2, cabeza=(.1, .15), manos={'d': (-.70, -.35, 1.00), 'i': (.62, -.42, .95)}, mango=(-.7, -.5, .3))),
    (-.50, .54, .02, dict(inclina=-.08, vuelta=.1, cabeza=(0, -.2), manos={'d': (-.86, -.10, 1.02), 'i': (.80, -.20, 1.08)}, mango=(-1, -.2, .15))),
    (-1.10, .58, -.10, dict(inclina=-.05, cabeza=(0, -.2), manos={'d': (-.94, .02, 1.12), 'i': (.94, .02, 1.18)}, mango=(-1, -.1, .30))),
    (-1.44, .60, -.24, dict(inclina=0, cabeza=(.2, 0), manos={'d': (-.98, .06, 1.18), 'i': (.98, .06, 1.28)}, mango=(-1, .0, .35))),
    (-1.50, .60, -.28, dict(inclina=0, cabeza=(.35, 0), manos={'d': (-.98, .08, 1.18), 'i': (.98, .08, 1.28)}, mango=(-1, .0, .35))))):
    postura(k, (0, .05, alto), pies=RODILLAS, todo=Matrix.Translation((0, 0, sube)) @ Matrix.Translation((0, .05, alto)) @ Matrix.Rotation(cae, 4, 'X') @ Matrix.Translation((0, -.05, -alto)), **q)
T.guardar('gorak', 'reposo')
