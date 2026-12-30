"""Los mapas grandes, pensados para dibujos en 8 direcciones: senderos, rio y mesetas solo van en horizontal,
en vertical o en diagonal de 45 grados, igual que miran las tropas.

    blender --background --factory-startup --python modelar_mapa.py -- selva piezas    (arboles, plantas y rocas: menos de un minuto)
    blender --background --factory-startup --python modelar_mapa.py -- selva mapa      (suelo, sombras, alturas y trazado)

En vez de selva puede ser nieve, o selva2 (solo mapa: usa las piezas de la selva). Al final se puede poner otra carpeta de salida, para probar.
El trazado se cambia aqui, con puntos en unidades del juego (una casilla son 12). El suelo se pinta punto a punto con los tonos de
"suelo" o "suelo_nieve" de paleta.json, mas apagados que los de las tropas. Las sombras van aparte: el juego las une con las de las tropas.
Si la base esta en alto, solo se sube por las rampas, y paso.png dice por donde se puede andar.
En la selva, la tribu sube a las mesetas despejadas por las rampas de SUBIDAS. alturas.png lleva su cuesta.
"""
import json, math, os, sys, time
import numpy as np
import bpy
from mathutils import Vector as V
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
args = sys.argv[sys.argv.index('--') + 1:]
sys.argv = ['x', '--', '.', 'nada']                 # para que modelar_vado solo preste sus funciones
import modelar_vado as T
import renderizar as R
MAPA, orden = args[0], args[1]; NIEVE = MAPA == 'nieve'; SELVA2 = MAPA == 'selva2'
fuera = os.path.abspath(args[2] if len(args) > 2 else os.path.join(AQUI, '../mapas', MAPA + '_oblicua'))
piezas_de = os.path.abspath(os.path.join(AQUI, '../mapas/selva_oblicua')) if SELVA2 else fuera      # la selva 2 no repite los arboles: usa los de la selva
inicio = time.time()

AMPLIA = 1 if NIEVE else 1.25                           # la selva es un 25 % mas ancha y mas alta que el valle: se estira el trazado, no el dibujo
ANCHO, ALTO, E, M = round(1920 * AMPLIA), 2400 if SELVA2 else round(1080 * AMPLIA), 2, R.PIXELES_POR_METRO
NIVEL = round(3.0 * T.COSENO * M)                       # lo que sube en pantalla cada meseta de 3 metros, en pixeles
SOMBRA = (45, 16)                                       # lo que se aleja la sombra de algo de 3 metros, con el sol de renderizar.py
SENDA, RIO, CENTRO, RADIO_CLARO = 46 if NIEVE else 66, 44, (1590, 580) if NIEVE else (740, 1200) if SELVA2 else (388, 988), 202 if NIEVE else 228
# Donde van la hoguera (en el centro) y los campamentos: los mismos SITIOS que nivel_oblicuo.gd.
SITIOS = [(-94, -72), (38, -102), (130, -20), (84, 86), (-104, 64)]
SITIO_MADERA = (-132, -4)                               # solo en la selva: el sexto

# ---- Trazado: cada tramo va en una de las 8 direcciones ----
PUNTOS = [
    [(1700, -60), (1700, 30), (1560, 170), (860, 170), (800, 230), (540, 230), (310, 460), CENTRO],
    [(1980, 40), (1700, 320), (1500, 320), (1300, 520), (700, 520), (430, 790), CENTRO],
    [(1980, 440), (1880, 440), (1480, 840), (760, 840), (710, 790), CENTRO]]
CAUCE = [(1100, -90), (1100, 260), (1000, 360), (1000, 640), (1120, 760), (1120, 1190)]
MESETAS = [      # (nivel, contorno)
    (1, [(-90, -90), (430, -90), (430, 20), (330, 120), (-90, 120)]),
    (1, [(580, -90), (980, -90), (980, 40), (940, 80), (630, 80), (580, 30)]),
    (1, [(1220, -90), (1570, -90), (1570, 30), (1520, 80), (1270, 80), (1220, 30)]),
    (1, [(464, 446), (576, 334), (866, 334), (890, 358), (890, 406), (860, 436), (650, 436), (550, 536), (494, 536), (464, 506)]),
    (1, [(1194, 300), (1220, 274), (1410, 274), (1422, 286), (1290, 418), (1218, 418), (1194, 394)]),
    (1, [(740, 624), (876, 624), (896, 644), (896, 728), (874, 750), (790, 750), (724, 684), (724, 640)]),
    (1, [(1274, 715), (1565, 424), (1735, 424), (1757, 446), (1447, 756), (1290, 756), (1274, 740)]),
    (1, [(620, 1190), (620, 992), (668, 944), (990, 944), (1018, 972), (1018, 1190)]),
    (1, [(1222, 1190), (1222, 970), (1248, 944), (1544, 944), (1944, 544), (2030, 544), (2030, 1190)]),
    (1, [(-90, 274), (170, 274), (201, 305), (201, 460), (135, 526), (-90, 526)]),
    (1, [(-90, 1040), (200, 1040), (260, 1100), (260, 1190), (-90, 1190)]),
    (2, [(1500, 1190), (1500, 1080), (1560, 1020), (1650, 1020), (1900, 770), (2030, 770), (2030, 1190)])]

if not NIEVE and not SELVA2:      # los puntos de arriba estan en el tamano antiguo, de 1920 x 1080
    estirar = lambda p: tuple(round(v * AMPLIA) for v in p)
    PUNTOS, CAUCE, MESETAS = [[q if q == CENTRO else estirar(q) for q in r] for r in PUNTOS], [estirar(q) for q in CAUCE], [(n, [estirar(q) for q in p]) for n, p in MESETAS]
BASE, RAMPAS = [], []             # poblado en alto, y sus rampas: (pie, cabeza, medio ancho)
# Las de las cuatro mesetas despejadas de la selva: (pie, cabeza, medio ancho, rellano hasta tocar la meseta). Miran al poblado.
# Una por meseta: con dos se podria cruzar por arriba. Se ponen al final, para que el resto del mapa no cambie.
SUBIDAS = [] if NIEVE else [((505, 737), (400, 737), 33, 12), ((1345, 1003), (1450, 1003), 33, 12), ((1345, 1350), (1450, 1350), 33, 12), ((485, 1664), (380, 1664), 33, 12)] if SELVA2 else [((490, 595), (580, 595), 33, 12), ((1398, 445), (1492, 445), 35, 12), ((830, 829), (905, 829), 31, 22), ((1490, 875), (1592, 875), 35, 70)]
if NIEVE:
    PUNTOS = [
        [(-60, 150), (300, 150), (420, 270), (760, 270), (1070, 580), CENTRO],
        [(-60, 460), (140, 460), (340, 660), (680, 660), (760, 580), CENTRO],
        [(-60, 880), (240, 880), (370, 1010), (700, 1010), (760, 950), (1080, 950), (1140, 1010), (1530, 1010), (1590, 950), CENTRO]]
    CAUCE = [(580, -90), (580, 360), (500, 440), (500, 760), (560, 820), (560, 1190)]
    BASE = [(1358, 484), (1494, 348), (1686, 348), (1822, 484), (1822, 676), (1686, 812), (1494, 812), (1358, 676)]
    RAMPAS = [((1230, 580), (1358, 580), 74), ((1590, 935), (1590, 812), 74)]
    MESETAS = [(1, BASE),
        (1, [(-90, -90), (240, -90), (240, 60), (210, 90), (-90, 90)]), (1, [(330, -90), (500, -90), (500, 190), (428, 190), (330, 92)]),
        (1, [(660, -90), (1250, -90), (1250, 120), (1162, 208), (660, 208)]), (1, [(870, 292), (1190, 292), (1230, 332), (1230, 450), (1190, 490), (1068, 490)]),
        (1, [(-90, 232), (266, 232), (386, 352), (425, 352), (425, 560), (395, 590), (358, 590), (168, 400), (-90, 400)]),
        (1, [(650, 352), (726, 352), (892, 518), (734, 518), (650, 602)]), (1, [(-90, 542), (106, 542), (306, 742), (430, 742), (430, 914), (396, 948), (268, 820), (-90, 820)]),
        (1, [(650, 806), (794, 662), (1170, 662), (1210, 702), (1210, 850), (1172, 888), (734, 888), (674, 948), (650, 948)]),
        (1, [(1760, 920), (1800, 880), (2030, 880), (2030, 1190), (1720, 1190), (1720, 960)]), (1, [(-90, 962), (206, 962), (434, 1190), (-90, 1190)]),
        (1, [(1330, -90), (2030, -90), (2030, 230), (1440, 230), (1330, 120)]),
        (2, [(1500, -90), (2030, -90), (2030, 120), (1560, 120), (1500, 60)]), (2, [(880, 740), (1100, 740), (1130, 770), (1130, 810), (1100, 840), (880, 840), (850, 810), (850, 770)])]

# La selva 2: cuadrada, con el rio cerrando el oeste y un anillo de paredones con tres pasos. No hay senderos pintados:
# PUNTOS solo dice por donde van las manadas. ORILLA es la ribera del este; todo lo que queda a su izquierda es agua.
if SELVA2:
    PUNTOS = [
        [(1350, -60), (1350, 90), (1110, 330), (805, 330), (695, 440), (695, 1155), CENTRO],
        [(2460, 900), (2240, 900), (1970, 1170), (770, 1170), CENTRO],
        [(1500, 2460), (1500, 2310), (1240, 2050), (1040, 2050), (930, 1940), (930, 1390), CENTRO]]
    ORILLA = [(150, -200), (150, 360), (240, 450), (240, 690), (130, 800), (130, 1420), (210, 1500), (210, 1800), (150, 1860), (150, 2600), (-400, 2600), (-400, -200)]
    ocho = lambda x, y, a, b, c: [(x - a + c, y - b), (x + a - c, y - b), (x + a, y - b + c), (x + a, y + b - c), (x + a - c, y + b), (x - a + c, y + b), (x - a, y + b - c), (x - a, y - b + c)]
    MESETAS = [
        (1, [(222, 800), (222, 553), (290, 485), (590, 485), (590, 665), (425, 665), (400, 690), (400, 800)]),
        (1, [(800, 485), (1240, 485), (1620, 865), (1620, 1060), (1450, 1060), (1450, 950), (1165, 665), (800, 665)]),
        (1, [(1450, 1280), (1620, 1280), (1620, 1535), (1240, 1915), (1040, 1915), (1040, 1735), (1165, 1735), (1450, 1450)]),
        (1, [(190, 1600), (380, 1600), (380, 1710), (405, 1735), (820, 1735), (820, 1915), (258, 1915), (190, 1847)]),
        (1, ocho(420, 170, 170, 95, 45)), (1, ocho(860, 110, 160, 85, 40)), (1, ocho(1810, 330, 220, 160, 70)), (1, ocho(2130, 620, 130, 110, 50)),
        (1, ocho(1960, 1500, 150, 165, 60)), (1, ocho(2230, 1880, 130, 150, 55)), (1, ocho(1850, 2150, 170, 120, 50)), (1, ocho(560, 2190, 220, 110, 50)),
        (2, ocho(1840, 285, 130, 75, 35))]
    INTERIOR = [[(90, 610), (1180, 610), (1500, 930), (1500, 1470), (1190, 1790), (90, 1790)],      # el centro, despejado y gris, y sus tres pasos
        [(600, 380), (790, 380), (790, 700), (600, 700)], [(1400, 1070), (1740, 1070), (1740, 1270), (1400, 1270)], [(830, 1700), (1030, 1700), (1030, 2020), (830, 2020)]]
    DESPEJADA = [190, 470, 1640, 1930]                  # las mesetas de este recuadro van sin arboles, y la tribu sube a ellas

def camino(p, radio=64):
    """Redondea un poco cada esquina y devuelve un punto cada 26 unidades."""
    p = [np.array(q, float) for q in p]; s = [p[0]]
    for a, b, c in zip(p, p[1:], p[2:]):
        r = min(radio, np.hypot(*(a - b)) / 2, np.hypot(*(c - b)) / 2); u, v = b + (a - b) / np.hypot(*(a - b)) * r, b + (c - b) / np.hypot(*(c - b)) * r
        s += [(1 - t) ** 2 * u + 2 * t * (1 - t) * b + t * t * v for t in np.linspace(0, 1, 7)]
    s = np.array(s + [p[-1]]); l = np.r_[0, np.cumsum(np.hypot(*np.diff(s, axis=0).T))]; k = np.linspace(0, l[-1], round(l[-1] / 26) + 1)
    return np.stack([np.interp(k, l, s[:, 0]), np.interp(k, l, s[:, 1])], -1)

# ---- Plantas y restos, ademas de los arboles y las rocas de modelar_vado.py ----
GRANDE = ([176, 176], [88, 144]); CELDAS = {'arbol': GRANDE, 'palmera': GRANDE, 'pino': GRANDE, 'seco': GRANDE, 'roca': ([80, 72], [40, 48]), 'tendedero': ([112, 96], [56, 68]), 'craneo': ([112, 96], [56, 64])}      # las demas, de 80 x 80
celda_de = lambda n: CELDAS.get(n.rsplit('_', 1)[0], ([80, 80], [40, 56]))
UTILES = ['tendedero_1', 'tendedero_2', 'lena_1', 'craneo_1']      # lo que hay por el poblado: pieles a secar, lena y un trofeo
PIEZAS = list(T.PIEZAS) + ['palmera_1', 'palmera_2', 'helecho_1', 'helecho_2', 'arbusto_1', 'arbusto_2', 'junco_1', 'junco_2', 'tronco_1', 'tocon_1', 'huesos_1']
if NIEVE: PIEZAS = ['pino_1', 'pino_2', 'pino_3', 'pino_4', 'seco_1', 'seco_2', 'pena_1', 'pena_2', 'pena_3', 'mata_1', 'mata_2', 'hielo_1', 'hielo_2', 'junco_1', 'junco_2', 'tronco_1', 'tocon_1', 'huesos_1', 'colmillos_1']
PIEZAS += UTILES
def fronda(pts, caras, p, ang, largo, sube, cae, ancho, n=9):
    """Una hoja larga y arqueada con hojuelas a los lados."""
    d, lado = V((math.cos(ang), math.sin(ang), 0)), V((-math.sin(ang), math.cos(ang), 0))
    eje = [p + d * largo * t + V((0, 0, sube * t - cae * t * t)) for t in np.linspace(0, 1, n + 1)]
    for k in range(n):
        a, b = eje[k], eje[k + 1]; w = ancho * math.sin(math.pi * min(1, (k + 1.3) / (n + 1))) ** .7
        for s in (-1, 1):
            q = len(pts); pts += [a, b, b + lado * s * w + d * w * .5 - V((0, 0, w * .35)), a + lado * s * w * .9 + d * w * .3 - V((0, 0, w * .35))]
            caras.append((q, q + 1, q + 2, q + 3) if k % 2 or w < .1 else (q, q + 1, q + 2))
def hacer(nombre):
    if nombre in T.PIEZAS: return T.hacer_pieza(nombre)
    clase, num = nombre.rsplit('_', 1); num = int(num); rng = np.random.default_rng(sum(map(ord, nombre)))
    hoja, corteza, hueso, musgo = (T.material(*m) for m in (('hoja', 'follaje', 0, 1), ('corteza', 'cuero', .7, 7), ('hueso', 'hueso', .3, 9), ('verdin', 'musgo', .3, 6)))
    pts, caras, leno, vetas = [], [], [], []; blanco, copos = [], []          # blanco: la nieve posada encima
    if NIEVE: nieve, hoja = T.material('nieve', 'nieve', 0, 1), T.material('aguja', 'pino', 0, 1)
    if clase == 'palmera':
        alto = 3.0 + num * .5; curva = [V((.35 * math.sin(t * 2.2) * (1 if num == 1 else -1), 0, alto * t)) for t in np.linspace(0, 1, 9)]
        for k, (a, b) in enumerate(zip(curva, curva[1:])): T.rama(leno, vetas, a, b, .23 - k * .012, .17 - k * .012)
        for k in range(15): fronda(pts, caras, curva[-1], k * 2.4 + rng.uniform(-.2, .2), rng.uniform(1.4, 1.9), rng.uniform(.3, 1.4), rng.uniform(1.2, 1.9), .27)
    elif clase == 'pino':
        alto = (4.3, 5.0, 3.6, 4.7)[num - 1]; T.rama(leno, vetas, V((0, 0, -.1)), V((0, 0, alto * .8)), .2, .07); pisos = 6
        for p in range(pisos):
            t = p / (pisos - 1); z, r = alto * (.2 + .74 * t), (1.45 - 1.15 * t) * alto / 4.6; giro = rng.uniform(0, 6.28)
            for k in range(12 - p):
                a = giro + k * 6.283 / (12 - p) + rng.uniform(-.12, .12); q = r * rng.uniform(.85, 1.1); fronda(pts, caras, V((0, 0, z)), a, q, .12, .75 * r, .21, 6)
                if rng.random() < .62: fronda(blanco, copos, V((0, 0, z + .09)), a + rng.uniform(-.1, .1), q * rng.uniform(.6, .9), .12, .7 * r, .15, 5)
        T.rama(blanco, copos, V((0, 0, alto * .93)), V((0, 0, alto * 1.04)), .09, .01, 5)
    elif clase == 'seco':
        for o in T.arbol(rng, corteza, hoja, .8 + num * .12)[1:]: bpy.data.objects.remove(o)
    elif clase == 'pena':
        T.roca(rng, T.material('piedra', 'roca', .5, 4), nieve, ((.8, .62, .8), (.55, .5, .45), (1.0, .72, 1.1))[num - 1])
        o = bpy.context.object
        for c in o.data.polygons: c.material_index = int(c.normal.z > .55)
    elif clase == 'mata':
        for k in range(17): fronda(pts, caras, V((0, 0, .1)), k * 2.4, rng.uniform(.4, .75) * (.8 + .2 * num), rng.uniform(.7, 1.3), rng.uniform(.5, 1.0), .12, 5)
        for k in range(11): fronda(blanco, copos, V((0, 0, .2)), k * 2.4 + .3, rng.uniform(.35, .6), rng.uniform(.8, 1.3), rng.uniform(.5, .9), .13, 5)
    elif clase == 'hielo':
        cristal = T.material('cristal', 'agua', 0, 1)
        for k in range(6 + num):
            a = k * 2.4; d = rng.uniform(.05, .45); p = V((math.cos(a) * d, math.sin(a) * d * .7, -.05)); h = rng.uniform(.5, 1.25) * (1.15 - d); c = p + V((math.cos(a) * .3 * h, math.sin(a) * .2 * h, h))
            T.rama(pts, caras, p, p.lerp(c, .75), .15, .12, 5); T.rama(pts, caras, p.lerp(c, .75), c, .12, .005, 5)
        hoja = cristal
    elif clase == 'colmillos':
        for s in (-1, 1):
            q = [V((s * .2, .1, 0)), V((s * .5, -.05, .35)), V((s * .62, -.1, .8)), V((s * .5, -.1, 1.2)), V((s * .22, -.1, 1.42))]
            for i in range(4): T.rama(leno, vetas, q[i], q[i + 1], .13 - i * .028, .105 - i * .028, 7)
        T.rama(leno, vetas, V((-.35, .15, .1)), V((.35, .15, .12)), .26, .24, 8); corteza = hueso
    elif clase == 'tendedero':                          # pieles tensadas a secar en un marco de palos
        cuero, otro = T.material('piel', 'cuero', .25, 5), T.material('piel2', 'hueso', .25, 5); corteza = T.material('palo', 'cuero', .4, 8)
        if num == 1: cuero = T.material('piel', 'sendero', .25, 5)
        for m in range(num):
            x0 = (m - (num - 1) / 2) * 1.75; q = lambda x, z: V((x0 + x, z * .72 - .5, z * .80))      # echado hacia atras: el sol viene de detras y arriba
            for s in (-1, 1): T.rama(leno, vetas, q(s * .74, -.05), q(s * .70, 1.95), .06, .045, 6)
            for z in (.28, 1.72): T.rama(leno, vetas, q(-.86, z), q(.86, z), .05, .05, 6)
            borde_piel = [(-.52, 1.55), (-.18, 1.42), (.20, 1.45), (.54, 1.56), (.42, 1.20), (.50, .85), (.58, .46), (.22, .58), (0, .42), (-.24, .58), (-.56, .44), (-.47, .85), (-.40, 1.20)]
            T.malla('piel', [q(x, z) + V((0, -.05, .05)) for x, z in borde_piel] + [q(0, 1.0) + V((0, -.02, .02))], [(k, (k + 1) % 13, 13) for k in range(13)], otro if m else cuero, False)
            for x, z in ((-.52, 1.55), (.54, 1.56), (.58, .46), (-.56, .44)): T.rama(leno, vetas, q(x, z), q(math.copysign(.72, x), 1.72 if z > 1 else .28), .02, .02, 4)
    elif clase == 'lena':                               # monton de troncos para la hoguera
        for fila, n in enumerate((4, 3, 2)):
            for k in range(n): x = (k - (n - 1) / 2) * .34; T.rama(leno, vetas, V((x, -.62 + rng.uniform(-.08, .08), .17 + fila * .29)), V((x + rng.uniform(-.05, .05), .62, .17 + fila * .29)), .17, .15, 8)
        corteza = T.material('tronco', 'cuero', .6, 9)
    elif clase == 'craneo':                             # craneo de triceratops, con el hocico hacia abajo a la izquierda
        g = lambda x, y, z: V((x * .8 - y * .6, x * .6 + y * .8, z)) * 1.35; T.rama(leno, vetas, g(0, .30, .42), g(0, -.50, .30), .48, .34, 9); T.rama(leno, vetas, g(0, -.50, .30), g(0, -1.05, .12), .33, .09, 8)
        T.malla('gola', [g(math.cos(a) * r * 1.0, .42 + abs(math.cos(a)) * .10 + (1 - r) * .1, .55 + math.sin(a) * r * .78) for r in (.45, 1) for a in np.linspace(-.35, math.pi + .35, 13)], [(k, k + 1, k + 14, k + 13) for k in range(12)], hueso, False)
        for s in (-1, 1): T.rama(leno, vetas, g(.24 * s, -.05, .62), g(.36 * s, -.45, 1.0), .15, .10, 6); T.rama(leno, vetas, g(.36 * s, -.45, 1.0), g(.38 * s, -.95, 1.12), .10, .01, 6)
        T.rama(leno, vetas, g(0, -.72, .34), g(0, -.86, .62), .08, .01, 6); corteza = hueso
    elif clase == 'helecho':
        for k in range(11): fronda(pts, caras, V((0, 0, .05)), k * 2.4 + rng.uniform(-.2, .2), rng.uniform(.7, 1.0) * (1.2 - .25 * num + .1), rng.uniform(.8, 1.5), rng.uniform(.9, 1.4), .15, 7)
    elif clase == 'arbusto':
        for _ in range(230):
            n = V(rng.normal(size=3)); n.z = abs(n.z); n.normalize(); p = V((n.x * .75, n.y * .6, n.z * .75 + .05)) * rng.uniform(.75, 1.05) * (.8 + .2 * num)
            t = n.cross(V(rng.normal(size=3))).normalized(); s = n.cross(t); g = rng.uniform(.1, .18); q = len(pts); pts += [p - t * g, p + s * g * .6, p + t * g, p - s * g * .6]; caras.append((q, q + 1, q + 2, q + 3))
    elif clase == 'junco':
        for _ in range(26):
            a = V((rng.normal() * .32, rng.normal() * .2, 0)); b = a + V((rng.normal() * .14, 0, rng.uniform(.7, 1.5))); q = len(pts)
            pts += [a - V((.05, 0, 0)), a + V((.05, 0, 0)), b]; caras.append((q, q + 1, q + 2))
            if rng.random() < .28: T.rama(leno, vetas, b - V((0, 0, .1)), b + V((0, 0, .2)), .055, .05, 5)
    elif clase == 'tronco':
        a, b = V((-1.15, .25, .26)), V((1.1, -.3, .24)); T.rama(leno, vetas, b, a, .24, .29, 9); T.rama(leno, vetas, V((.1, 0, .3)), V((.35, .3, .85)), .09, .04)
        for _ in range(40):
            t = rng.uniform(.15, .85); p = a.lerp(b, t) + V((rng.uniform(-.1, .1), rng.uniform(-.12, .12), .26)); q = len(pts); g = .13; pts += [p + V((-g, -g, -.03)), p + V((g, -g, -.03)), p + V((g, g, .02)), p + V((-g, g, .02))]; caras.append((q, q + 1, q + 2, q + 3))
        hoja = nieve if NIEVE else musgo
    elif clase == 'tocon':
        T.rama(leno, vetas, V((0, 0, -.05)), V((0, 0, .55)), .42, .33, 9)
        if NIEVE: T.rama(blanco, copos, V((0, 0, .52)), V((0, 0, .66)), .37, .25, 9)
        for k in range(5): T.rama(leno, vetas, V((0, 0, .15)), V((math.cos(k * 1.26) * .75, math.sin(k * 1.26) * .75, -.04)), .15, .04)
    elif clase == 'huesos':
        for k in range(5):
            x = -.55 + k * .27
            for s in (-1, 1):
                q = [V((x, s * .05, .06)), V((x, s * .38, .28)), V((x + .04, s * .36, .55)), V((x + .08, s * .16, .72 - abs(k - 2) * .07))]
                for i in range(3): T.rama(leno, vetas, q[i], q[i + 1], .05 - i * .01, .04 - i * .01, 5)
        T.rama(leno, vetas, V((-.8, 0, .07)), V((.75, 0, .07)), .07, .06, 6); corteza = hueso
    if leno: T.malla('leno', leno, vetas, corteza)
    if pts: T.malla('hojas', pts, caras, hoja, False)
    if blanco: T.malla('blanco', blanco, copos, nieve, False)

if orden == 'piezas':
    pedidas = args[3].split(',') if len(args) > 3 else PIEZAS      # se pueden pedir solo algunas
    for nombre in pedidas:
        T.escena(*celda_de(nombre)); hacer(nombre); mats = R.preparar_materiales([o for o in bpy.data.objects if o.type == 'MESH'])
        a = R.acabados(*T.dos_capas(mats), solo_a=True)[0]
        if a[[0, -1], :, 3].any() or a[:, [0, -1], 3].any(): print('AVISO', nombre, 'toca el borde')
        a[..., :3] = np.rint(a[..., :3] * ((.92, .94, .96) if NIEVE else (.80, .84, .86))); R.guardar_png(f'{fuera}/{nombre}.png', a)      # la vegetacion se queda detras de las tropas
    print(f'HECHO piezas, {time.time() - inicio:.0f} s'); sys.exit()

# ---- El lienzo: el mapa y un margen, para lo que entra desde fuera. Cada valor es familia * 8 + tono ----
MG = 112; H, W = ALTO * E + 2 * MG, ANCHO * E + 2 * MG
azar = np.random.default_rng(8)
def ampliar(m, paso):
    """Una reja con un valor cada `paso` pixeles, estirada a todo el lienzo."""
    def eje(n, tope): t = np.arange(n) / paso; i = np.minimum(t.astype(int), tope - 2); return i, (t - i).astype(np.float32)
    i, u = eje(H, m.shape[0]); j, v = eje(W, m.shape[1]); m = m.astype(np.float32); m = m[i] * (1 - u[:, None]) + m[i + 1] * u[:, None]
    return m[:, j] * (1 - v) + m[:, j + 1] * v
def ruido(esc): return ampliar(azar.random((H // esc + 3, W // esc + 3)), esc)
def nube(esc): return ruido(esc) * .55 + ruido(max(2, esc // 2)) * .28 + ruido(max(2, esc // 4)) * .17
def aparte(f, semilla):
    """Un ruido con su propio azar, para que anadir cosas no cambie de sitio los arboles."""
    global azar
    antes, azar = azar, np.random.default_rng(semilla); m = f(); azar = antes; return m
def reja(f, paso=8):
    x, y = np.meshgrid((np.arange(W // paso + 3) * paso - MG) / E, (np.arange(H // paso + 3) * paso - MG) / E); return ampliar(f(x, y), paso)
def a_tramos(x, y, pts):
    d = np.full(x.shape, 1e9)
    for (ax, ay), (bx, by) in zip(pts[:-1], pts[1:]):
        ux, uy = bx - ax, by - ay; t = np.clip(((x - ax) * ux + (y - ay) * uy) / (ux * ux + uy * uy + 1e-9), 0, 1)
        d = np.minimum(d, np.hypot(x - ax - t * ux, y - ay - t * uy))
    return d
def dentro(x, y, pol):
    s = np.zeros(x.shape, bool)
    for (ax, ay), (bx, by) in zip(pol, pol[1:] + pol[:1]):
        if ay != by: s ^= ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay) + ax)
    return np.where(s, 1, -1) * a_tramos(x, y, pol + pol[:1])
def octogono(x, y): x, y = np.abs(x - CENTRO[0]), np.abs(y - CENTRO[1]); return np.max([x, y, (x + y) / math.sqrt(2)], 0)
def mover(m, dx, dy):
    """Copia desplazada; lo que entra por el borde repite el borde."""
    y, x = np.clip(np.arange(H) - dy, 0, H - 1), np.clip(np.arange(W) - dx, 0, W - 1); return m[y][:, x]

RUTAS = [camino(p) for p in PUNTOS]
senda = reja(lambda x, y: np.min([a_tramos(x, y, r) for r in RUTAS], 0))
# El claro no es una figura exacta: entre circulo y octogono, con entrantes y salientes.
claro = reja(lambda x, y: (octogono(x, y) + np.hypot(x - CENTRO[0], y - CENTRO[1])) / 2 - RADIO_CLARO) + (aparte(lambda: nube(200), 31) - .5) * (60 if NIEVE else 110) + (aparte(lambda: nube(64), 32) - .5) * 34
if SELVA2: claro = reja(lambda x, y: np.min([-dentro(x, y, p) for p in INTERIOR], 0)) + (aparte(lambda: nube(200), 31) - .5) * 70 + (aparte(lambda: nube(64), 32) - .5) * 34
rio = reja(lambda x, y: RIO - dentro(x, y, ORILLA)) if SELVA2 else reja(lambda x, y: a_tramos(x, y, camino(CAUCE, 40)))
borde = [reja(lambda x, y, k=k: np.max([dentro(x, y, p) for n, p in MESETAS if n == k], 0), 4) for k in (1, 2)]
base = np.zeros((H, W), bool); rampa, vedado, subida = base.copy(), claro, None
for (px, py), (qx, qy), semi in RAMPAS:
    largo = math.hypot(qx - px, qy - py); dx, dy = (qx - px) / largo, (qy - py) / largo
    a, b = reja(lambda x, y: (x - px) * dx + (y - py) * dy, 4), reja(lambda x, y: np.abs((y - py) * dx - (x - px) * dy) - semi, 4)      # a lo largo y a lo ancho
    zona_rampa = np.max([b, -a, a - largo - 14], 0); rampa |= zona_rampa < 0; claro = np.minimum(claro, np.max([b, -a - 14, a - largo - 60], 0) + 1)
    subida = np.where(zona_rampa < 0, a / largo, 0 if subida is None else subida)
bulto = (ruido(26) - .5) * 5 + (ruido(9) - .5) * 1.6
nivel = sum((b + bulto > 0).astype(np.uint8) for b in borde)
if BASE: base = (reja(lambda x, y: dentro(x, y, BASE), 4) > -9) & (nivel > 0); vedado = np.minimum(claro, -reja(lambda x, y: dentro(x, y, BASE)) + 4)
else: vedado = claro
rampa &= ~base; plano = (nivel == 0) | base
altura = (nivel * NIVEL).astype(np.uint8)                # lo que sube cada punto en pantalla, en pixeles
if RAMPAS: altura[rampa] = np.rint(np.clip(subida[rampa], 0, 1) * NIVEL)
mancha, media, menuda, grano = nube(260), nube(76), nube(22), azar.random((H, W), dtype=np.float32)
serpea = (aparte(lambda: nube(170), 33) - .5) * 62        # los senderos se ensanchan y se estrechan
pisado = (claro if SELVA2 else np.minimum(senda - SENDA + serpea, claro)) + (media - .5) * 22 + (menuda - .5) * 13   # negativo: sendero
if RAMPAS: pisado[rampa] = np.minimum(pisado[rampa], -12)
orilla = rio - RIO + (media - .5) * 9 + (menuda - .5) * 4                                    # negativo: agua

F = {n: i for i, n in enumerate(('hierba', 'alta', 'tierra', 'sendero', 'agua', 'vado', 'roca', 'ceniza'))}
SUELO = json.load(open(os.path.join(AQUI, 'paleta.json'), encoding='utf8'))['suelo_nieve' if NIEVE else 'suelo_selva2' if SELVA2 else 'suelo']; COLOR = np.zeros((64, 3), np.uint8)
for n, i in F.items(): COLOR[i * 8:i * 8 + 6] = [R.rgb(t) for t in SUELO[n]]
print(f'trazado, {time.time() - inicio:.0f} s', flush=True)

# ---- Zonas y manchas de cada suelo. Tono 2 es el normal; 0 y 1, mas oscuros; 3 a 5, mas claros ----
def zona(f, donde, valor, *cortes):
    """cortes: a partir de que valor sube cada tono, empezando por el 1."""
    lienzo[donde] = (F[f] * 8 + 1 + sum((valor > c).astype(np.uint8) for c in cortes))[donde]
lienzo = np.zeros((H, W), np.uint8); trama = (np.indices((H, W)).sum(0) % 2) * .035; todo = np.ones((H, W), bool)
v = media * .6 + menuda * .4 + trama
zona('hierba', todo, v, .40, .63)
zona('alta', (nivel > 0) & ~base, v, .40, .62)
calva = (mancha * .7 + media * .3 + (menuda - .5) * .16 < .37) & (nivel == 0) | (pisado < 8 + (menuda - .5) * 10) | (orilla < 15 + (media - .5) * 16)
zona('tierra', calva & plano, v, .41, .62)
es_senda = (pisado < 0) & plano
fogon = reja(lambda x, y: np.hypot(x - CENTRO[0], (y - CENTRO[1] - 6) * 1.2), 4); poblado = es_senda & (claro < 6)
remanso = aparte(lambda: nube(110), 34) * .6 + aparte(lambda: nube(30), 35) * .4      # corros mas y menos pisados dentro del claro
zona('sendero', es_senda, v + np.clip(-pisado, 0, 20) * .004 + np.where(poblado, (remanso - .5) * .75, 0), .45, .60)
isla = poblado & (remanso < (.30 if SELVA2 else .40)) & (fogon > 105); zona('tierra', isla, v, .41, .62)
surco = es_senda & ~poblado & (np.abs(np.abs(senda + (media - .5) * 26) - 15) < 2.6) & (menuda > .47); lienzo[surco] = F['sendero'] * 8 + 1          # rodadas del paso de las manadas
agua = (orilla < 0) & (nivel == 0); vado = agua & (np.minimum(senda - SENDA, claro) + (media - .5) * 34 + (menuda - .5) * 26 < 3) & (not SELVA2)              # en la selva 2 el rio no se cruza
onda = nube(40) * .5 + ruido(14) * .3 + np.repeat(ruido(6)[::3], 3, 0)[:H] * .2
zona('agua', agua, onda * .5 + np.clip((orilla + 30) / 30, 0, 1) * .5, .40, .72)
zona('vado', vado, onda * .5 + menuda * .5, .42, .62)

if NIEVE:                                               # rio helado: placas, grietas claras y nieve amontonada en la orilla
    placa = nube(90); grieta = np.min([np.abs(nube(k) - .5) for k in (110, 64)], 0)
    lienzo[agua & ~vado & (grieta < .010)] = F['agua'] * 8 + 5; lienzo[agua & ~vado & (np.abs(grieta - .016) < .006)] = F['agua'] * 8
    lienzo[vado & (grieta < .008)] = F['vado'] * 8; b = agua & ~vado & ((orilla > -9 - media * 26) | (placa > .60)); zona('vado', b, media * .5 + menuda * .5, .40, .55)

# Ceniza de la gran hoguera: negra junto al fuego y a manchas alrededor.
hollin = fogon + (aparte(lambda: nube(46), 36) - .5) * 70 + (aparte(lambda: nube(12), 37) - .5) * 22
zona('ceniza', poblado & (hollin < 86), hollin / 86 + (menuda - .5) * .5, .62, .86); b = poblado & (hollin >= 86) & (hollin < 128) & (aparte(lambda: nube(14) * .75 + grano * .25, 38) > .44 + (hollin - 86) / 190); zona('ceniza', b, menuda + trama, .30, .62)

# ---- Bordes: la hierba tiene grosor y la orilla, espuma ----
hierba = lienzo // 8 <= F['alta']; seco = ~agua
for k, t in ((1, 0), (2, 0), (3, 1)):                   # sombra que la hierba deja en la tierra de debajo
    b = ~hierba & mover(hierba, 0, k) & seco & plano; lienzo[b] = lienzo[b] // 8 * 8 + t
b = hierba & ~mover(hierba, 0, -2) & plano; lienzo[b] = lienzo[b] // 8 * 8 + 3
b = es_senda & ~mover(es_senda, 1, 3) & seco; lienzo[b] = F['tierra'] * 8            # el sendero esta hundido: canto oscuro arriba
for k in range(1, 1 if NIEVE else 7): b = agua & mover(seco, 1, k); lienzo[b & ~vado] = F['agua'] * 8 + (k > 4)
b = agua & ~mover(agua, 0, -2) | agua & ~mover(agua, 2, 0) | agua & ~mover(agua, -2, 0); lienzo[b & (menuda > .42)] = F['agua'] * 8 + 5
b = agua & ~vado & mover(vado, 0, 3); lienzo[b & (menuda > .46)] = F['agua'] * 8 + 4

# ---- Dibujitos: numeros = tono, '.' = nada ----
def hoja(*filas): return [(y - len(filas) + 1, x - len(filas[0]) // 2, int(c)) for y, f in enumerate(filas) for x, c in enumerate(f) if c != '.']
MATAS = [hoja('4...4', '.4.3.', '.333.', '..1..'), hoja('.4..', '43.4', '.33.', '.11.'), hoja('..4..4', '4.3.4.', '.3333.', '.1111.'), hoja('3.3', '.3.', '.1.'), hoja('.4.', '4.4', '.3.')]
ALTAS = [hoja('.4..4..4.', '..4.3.4..', '4.33333.4', '.3323233.', '..11111..'), hoja('4..5..4.', '.4.4.4..', '..333.4.', '.323233.', '.111111.')]
TREBOL = [hoja('.33.33.', '3333333', '.33133.', '..1.1..'), hoja('33.', '333', '.13'), hoja('.3..3.', '333333', '.3113.')]
FLORES = [hoja('.5.', '535', '.5.', '.1.'), hoja('5..5', '.3.3', '.1..')]
CHINAS = [hoja('44', '30'), hoja('.44.', '4433', '3330', '.00.'), hoja('4', '0'), hoja('.4.', '433', '000'), hoja('4..', '0.4', '..0')]
GRIETAS = [hoja('1.....', '.11...', '...11.', '.....1'), hoja('..1', '.1.', '1..', '1..', '.1.'), hoja('11....1', '..1111.', '....1..')]
RAMAS = [hoja('1.....1', '.1..11.', '..11...', '.1.....'), hoja('....1', '.111.', '1....')]
SECAS = [hoja('.4.', '43.', '.1.'), hoja('44', '1.')]
RAYAS = [hoja('..44444..', '44.....44'), hoja('3333333', '...333.'), hoja('.3333333333.'), hoja('4444')]
CANTOS = [hoja('.4444..', '444333.', '4333331', '.331110', '..0000.'), hoja('.444.', '44331', '33110', '.000.'), hoja('.44.', '4331', '.00.')]
TERRENO = ANCHO * ALTO / (1920 * 1080)                  # con mas terreno, mas plantas y piedras
def sembrar(cuantos, dibujos, sirve, familia=None, llano=True):
    cuantos = round(cuantos * TERRENO)
    """sirve: donde puede caer. Con familia, el dibujo usa sus colores; si no, los del suelo donde cae."""
    m = sirve.copy(); m[:12] = m[-12:] = False; m[:, :12] = m[:, -12:] = False; sitio = np.flatnonzero(m)
    for y, x in zip(*np.divmod(azar.choice(sitio, min(cuantos, len(sitio))), W)):
        f = lienzo[y, x] // 8
        for dy, dx, t in dibujos[azar.integers(len(dibujos))]:
            if not llano or lienzo[y + dy, x + dx] // 8 == f: lienzo[y + dy, x + dx] = (f if familia is None else F[familia]) * 8 + t
hierba = lienzo // 8 <= F['alta']; tierra = lienzo // 8 == F['tierra']; centro = pisado < -9
corro = nube(120)
if not NIEVE:
    sembrar(15000, MATAS, hierba & (corro > .47)); sembrar(5000, MATAS, hierba); sembrar(5200, ALTAS, hierba & (corro > .57))
    sembrar(4200, TREBOL, hierba & (corro < .46)); sembrar(420, FLORES, hierba & (mancha > .52) & (corro < .52)); sembrar(900, SECAS, hierba, 'tierra', False)
    sembrar(3400, CHINAS, tierra); sembrar(1300, GRIETAS, tierra); sembrar(900, RAMAS, tierra); sembrar(1500, SECAS, tierra); sembrar(1500, MATAS, tierra & (corro > .5), 'hierba', False)
    camino_seco = es_senda & ~agua; sembrar(2600, CHINAS, camino_seco & ~centro); sembrar(1500, CHINAS, camino_seco & centro); sembrar(1700, GRIETAS, camino_seco); sembrar(700, SECAS, camino_seco)
    sembrar(1500, MATAS, camino_seco & ~centro & (corro > .5), 'hierba', False); sembrar(230, CANTOS, camino_seco & ~centro, 'roca', False)
    sembrar(1700, RAYAS, agua & ~vado); sembrar(900, RAYAS, vado); sembrar(170, CANTOS, vado, 'roca', False); sembrar(420, CANTOS, (np.abs(orilla) < 9) & (nivel == 0) & ~es_senda, 'roca', False)
    sembrar(620, CANTOS, tierra & (corro > .52), 'roca', False)
else:
    camino_seco = es_senda & ~agua; VENTISCA = [hoja('..444444..', '4443333444', '..111111..'), hoja('.44444.', '1111.11'), hoja('444444444...', '..111111111.')]; BRILLO = [hoja('5'), hoja('5.', '.5'), hoja('.5.', '555', '.5.')]
    sembrar(5200, VENTISCA, hierba & (corro > .44)); sembrar(6500, BRILLO, hierba); sembrar(5200, SECAS, hierba & (corro < .50), 'tierra', False); sembrar(1500, MATAS, hierba & (corro < .47), 'tierra', False)
    sembrar(2600, CHINAS, hierba, 'tierra', False); sembrar(420, CANTOS, hierba, 'roca', False); sembrar(3400, CHINAS, tierra); sembrar(1300, GRIETAS, tierra); sembrar(900, RAMAS, tierra); sembrar(1500, SECAS, tierra)
    sembrar(2600, CHINAS, camino_seco & ~centro); sembrar(1500, CHINAS, camino_seco & centro); sembrar(1700, GRIETAS, camino_seco); sembrar(700, SECAS, camino_seco); sembrar(230, CANTOS, camino_seco & ~centro & ~rampa, 'roca', False)
    sembrar(1500, VENTISCA, camino_seco & ~centro & (corro > .48), 'hierba', False); sembrar(800, GRIETAS, agua); sembrar(700, BRILLO, agua); sembrar(420, CANTOS, (np.abs(orilla) < 9) & (nivel == 0) & ~es_senda, 'roca', False)
# Briznas que asoman sobre el borde del sendero.
sembrar(5200, MATAS, hierba & ~mover(hierba, 0, 6) & plano, 'hierba', False)
# Huellas de tres dedos a lo largo de los senderos, giradas segun el tramo.
for r in RUTAS:
    for a, b in zip(r[4:-9], r[5:]):
        for _ in range(2):
            d = (b - a) / np.hypot(*(b - a)); n = np.array([-d[1], d[0]]); p = ((a + d * azar.uniform(0, 26) + n * azar.normal() * 17) * E + MG).round().astype(int)
            for giro in (-.6, 0, .6):
                q = d * math.cos(giro) + n * math.sin(giro)
                for k in (0, 1, 2, 3, 4, 5) if giro == 0 else (1, 2, 3, 4):
                    x, y = (p + q * k).round().astype(int)
                    if 0 < x < W and 0 < y < H and es_senda[y, x] and not agua[y, x]: lienzo[y, x] = F['sendero'] * 8 + (0 if k > 3 else 1)
# Vida en el poblado, con su propio azar: pasos de gente entre la hoguera y los campamentos, brasas, huesos roidos y lascas.
arboles_azar, azar = azar, np.random.default_rng(57); TERRENO = 1      # el poblado mide lo mismo
HUESOS = [hoja('5....5', '.5555.', '5....4'), hoja('55...', '.45..', '..455', '...5.'), hoja('.5.5.5', '4555554', '.4.4.4'), hoja('55', '54')]
BRASAS = [hoja('1.', '01'), hoja('.0.', '001', '.0.'), hoja('0')]; LASCAS = [hoja('4.', '30'), hoja('.4', '43', '00'), hoja('4')]
suelo_poblado = poblado & plano & ~agua
sembrar(260, BRASAS, suelo_poblado & (hollin < 175), 'ceniza', False); sembrar(130, HUESOS, suelo_poblado & (hollin > 100), 'ceniza', False)
sembrar(420, LASCAS, suelo_poblado & (hollin > 100), 'roca', False); sembrar(420, MATAS if not NIEVE else SECAS, suelo_poblado & (claro > -60) & (corro > .40), 'hierba' if not NIEVE else 'tierra', False)
def pasos(a, b, cuantos, ancho):
    """Un rastro de pies descalzos de a hasta b: izquierdo, derecho, izquierdo..."""
    a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.hypot(*(b - a)); n = np.array([-d[1], d[0]])
    for _ in range(cuantos):
        aparta, curva = azar.normal() * ancho, azar.normal() * ancho; largo = np.hypot(*(b - a))
        for k in range(int(largo / 7.5)):
            t = k * 7.5 / largo; p = ((a + d * k * 7.5 + n * (aparta + curva * math.sin(t * math.pi) + (2.1 if k % 2 else -2.1))) * E + MG)
            if azar.random() < .16: continue
            for g in (-2, -1, 0, 1, 2, 3):
                for h in (0, 1) if g not in (-1, 0) else (0,):
                    x, y = (p + d * g + n * h).round().astype(int)
                    if 0 < x < W and 0 < y < H and suelo_poblado[y, x]: lienzo[y, x] = lienzo[y, x] // 8 * 8 + (0 if g > 1 else 1)
cx, cy = CENTRO
for i, (x, y) in enumerate(SITIOS):
    pasos((cx + x * .35, cy + y * .35), (cx + x * .92, cy + y * .92), 9, 7); q = SITIOS[(i + 1) % 5]; pasos((cx + x, cy + y + 12), (cx + q[0], cy + q[1] + 12), 5, 8)
if not NIEVE: pasos((cx + SITIO_MADERA[0] * .35, cy), (cx + SITIO_MADERA[0] * .92, cy + SITIO_MADERA[1]), 9, 7)
azar = arboles_azar; TERRENO = ANCHO * ALTO / (1920 * 1080)
# Rampas: escalones de tierra pisada de lado a lado, para que se vea que suben.
if RAMPAS:
    tramo = subida * 128 * E + (media - .5) * 16 + (menuda - .5) * 5; r = tramo % 23
    for desde, hasta, t in ((0, 2.4, 0), (2.4, 5, 1), (20, 23, 5), (17, 20, 3)): b = rampa & (r >= desde) & (r < hasta) & (ruido(18) > .24); lienzo[b] = F['sendero'] * 8 + t
print(f'texturas, {time.time() - inicio:.0f} s', flush=True)

# ---- Pie de las paredes y canto de piedra de las mesetas ----
cerca = np.zeros((H, W), bool)
for k in range(1, 8): cerca |= (mover(altura, 0, k).astype(int) > altura + 8.) & (menuda + k * .035 < .72)
lienzo[cerca] = F['tierra'] * 8 + (grano[cerca] > .8); sembrar(2600, CANTOS, cerca, 'roca', False)
sobre = altura > 6
for dx, dy, t in ((3, 0, 4), (0, 3, 4), (-3, 0, 3), (0, -3, 5)): b = sobre & (mover(altura, dx, dy) < altura - 6.) & (menuda + (media - .5) * .5 > .37); lienzo[b] = F['roca'] * 8 + t

# ---- Arboles y plantas ----
bn = np.max([borde[0], borde[1]], 0); cercania = np.min(np.abs(borde), 0); bosque = nube(250); sitios = []
def plantar(cuantos, clases, radio, alto, prueba, intentos=9000):
    """alto: lo que tapa por arriba, en unidades. Ninguna pieza puede tapar un sendero ni el claro."""
    puestos = 0; cuantos, intentos = round(cuantos * TERRENO), round(intentos * TERRENO)
    for _ in range(intentos):
        x, y = int(azar.integers(20, ANCHO - 20)), int(azar.integers(30, ALTO - 2)); i, j = y * E + MG, x * E + MG
        if not prueba(i, j) or any((x - s[1]) ** 2 + ((y - s[2]) * 1.2) ** 2 < (radio + s[4]) ** 2 for s in sitios): continue
        n = int(nivel[i, j]); ii = slice(max(0, i - (alto * E + n * NIVEL)), i + 6, 6); jj = slice(j - int(radio * 2.2), j + int(radio * 2.2) + 1, 6)
        if np.minimum(senda[ii, jj] - SENDA, vedado[ii, jj]).min() < 7: continue
        sitios.append((str(azar.choice(clases)), x, y, n, radio)); puestos += 1
        if puestos >= cuantos: break
    return puestos
arboles = ['arbol_1', 'arbol_2', 'arbol_3', 'arbol_4']; libre = lambda i, j: cercania[i, j] > 13 and orilla[i, j] > 13
fondo = lambda i, j: libre(i, j) and nivel[max(0, i - 70), j] <= nivel[i, j]             # sin pegarse por delante a una pared
if NIEVE:
    oculto = np.zeros((H, W), bool)                     # detras de una pared o de una rampa: ahi un arbol se veria encima
    for d in range(12, 2 * NIVEL + 4, 4): oculto |= mover(altura.astype(int), 0, -d) - altura > d - 6
    libre = lambda i, j: cercania[i, j] > 13 and orilla[i, j] > 13 and not oculto[i, j]
    cuenta = [plantar(270, ['pino_1', 'pino_2', 'pino_3', 'pino_4'], 13, 62, lambda i, j: fondo(i, j) and bosque[i, j] > (.42 if nivel[i, j] else .52), 16000),
        plantar(30, ['seco_1', 'seco_2'], 14, 56, fondo), plantar(75, ['pena_1', 'pena_2', 'pena_3'], 10, 16, libre), plantar(130, ['mata_1', 'mata_2'], 8, 12, libre),
        plantar(34, ['hielo_1', 'hielo_2'], 9, 16, lambda i, j: -9 < orilla[i, j] < 12 and nivel[i, j] == 0), plantar(40, ['junco_1', 'junco_2'], 7, 16, lambda i, j: -5 < orilla[i, j] < 9 and nivel[i, j] == 0),
        plantar(18, ['tronco_1'], 14, 12, libre), plantar(16, ['tocon_1'], 9, 12, libre), plantar(6, ['huesos_1'], 11, 12, lambda i, j: libre(i, j) and nivel[i, j] == 0), plantar(5, ['colmillos_1'], 12, 18, lambda i, j: libre(i, j) and nivel[i, j] == 0)]
else:
    cuenta = [plantar(230, arboles, 14, 56, lambda i, j: fondo(i, j) and bosque[i, j] > (.44 if nivel[i, j] else .55), 14000),
        plantar(60, ['palmera_1', 'palmera_2'], 12, 56, lambda i, j: fondo(i, j) and (orilla[i, j] < 60 or bosque[i, j] < .47)),
        plantar(60, ['roca_1', 'roca_2', 'roca_3'], 10, 16, libre), plantar(75, ['junco_1', 'junco_2'], 7, 16, lambda i, j: -5 < orilla[i, j] < 9 and nivel[i, j] == 0),
        plantar(170, ['helecho_1', 'helecho_2'], 7, 12, libre), plantar(120, ['arbusto_1', 'arbusto_2'], 8, 14, libre),
        plantar(18, ['tronco_1'], 14, 12, libre), plantar(16, ['tocon_1'], 9, 12, libre), plantar(7, ['huesos_1'], 11, 12, lambda i, j: libre(i, j) and nivel[i, j] == 0)]
    # Despejar las cuatro mesetas interiores despues del sorteo conserva el resto de la selva.
    # El limite diagonal sigue el camino inferior, antes de la meseta del sureste.
    if SELVA2: sitios = [p for p in sitios if not (p[3] == 1 and DESPEJADA[0] < p[1] < DESPEJADA[2] and DESPEJADA[1] < p[2] < DESPEJADA[3])]
    else: sitios = [p for p in sitios if not (p[3] == 1 and p[1] > 375 and 250 < p[2] < 1062 and p[1] + p[2] < 2937)]
# Los utiles del poblado, siempre en el mismo sitio, junto al borde del claro y fuera de los senderos.
for n, x, y in (('tendedero_2', -186, 118), ('tendedero_1', -28, 160), ('lena_1', -44, 74), ('craneo_1', 176, 78), ('huesos_1', -52, 176)) if not NIEVE else (('tendedero_2', 26, -168), ('tendedero_1', 178, 44), ('lena_1', -44, 74), ('craneo_1', -132, 142), ('colmillos_1', 158, -112)):
    sitios.append((n, CENTRO[0] + x, CENTRO[1] + y, int(nivel[(CENTRO[1] + y) * E + MG, (CENTRO[0] + x) * E + MG]), 14))
print('piezas', cuenta, f'{time.time() - inicio:.0f} s', flush=True)

# ---- Rampas de la selva, con su propio azar ----
if SUBIDAS:
    arboles_azar, azar = azar, np.random.default_rng(91); ladera = np.zeros((H, W), bool); basta, rota, pinta = ruido(18), nube(30), ruido(7)
    for (px, py), (qx, qy), semi, rellano in SUBIDAS:
        largo = math.hypot(qx - px, qy - py); dx, dy = (qx - px) / largo, (qy - py) / largo
        a, b = reja(lambda x, y: (x - px) * dx + (y - py) * dy, 4), reja(lambda x, y: np.abs((y - py) * dx - (x - px) * dy) - semi, 4) + bulto * .5
        zona_rampa = (b < 0) & (a > 0) & (a < largo + rellano) & (nivel == 0); ladera |= zona_rampa
        altura[zona_rampa] = np.rint(np.clip(a[zona_rampa] / largo, 0, 1) * NIVEL)
        # Tierra pisada al pie y a la entrada de la meseta, que se pierde en la hierba.
        fuera_de = np.hypot(np.maximum(b + 5, 0), np.maximum(np.maximum(-a, a - largo - rellano), 0)); roce = (fuera_de < rota * 22 - 2 + (menuda - .5) * 9) & ~zona_rampa & ~agua & ~es_senda & ((a < 10) & (nivel == 0) | (nivel > 0) & (a > largo - 14))
        zona('tierra', roce, v, .41, .62); zona('sendero', zona_rampa, v + .04, .45, .60)
        r = (a * E + (media - .5) * 16 + (menuda - .5) * 5) % 23
        for desde, hasta, t in ((0, 2.4, 0), (2.4, 5, 1), (20, 23, 5), (17, 20, 3)): c = zona_rampa & (a < largo) & (r >= desde) & (r < hasta) & (basta > .24); lienzo[c] = F['sendero'] * 8 + t
        c = zona_rampa & (b > -5) & (pinta > .45); lienzo[c] = F['tierra'] * 8 + 1 + (menuda[c] > .5)
        for lx, ly, t in ((3, 0, 4), (0, 3, 4), (-3, 0, 3), (0, -3, 5)): c = zona_rampa & (mover(altura, lx, ly) < altura - 6.) & (menuda + (media - .5) * .5 > .37); lienzo[c] = F['roca'] * 8 + t
    rampa |= ladera; azar = arboles_azar
    def estorba(n, x, y, z, _):
        # Encima de la rampa, a su lado o delante, tapandola.
        tapa = 60 if n.startswith(('arbol_', 'palmera_')) else 18
        return ladera[(y - tapa) * E + MG:(y + 8) * E + MG, (x - 18) * E + MG:(x + 18) * E + MG].any()
    antes = len(sitios); sitios = [p for p in sitios if not estorba(*p)]; print('rampas: se quitan', antes - len(sitios), 'plantas', flush=True)

# ---- Sombras: las mesetas barren el suelo en la direccion del sol y cada pieza tumba su propia silueta ----
# Lo que ya no hace falta se suelta: con un mapa grande, no cabria todo en la memoria.
senda = claro = vedado = rio = borde = bulto = mancha = media = grano = serpea = pisado = orilla = v = trama = remanso = hollin = fogon = onda = corro = bosque = bn = cercania = subida = tramo = None
hierba = tierra = centro = camino_seco = calva = isla = surco = es_senda = poblado = suelo_poblado = cerca = sobre = seco = todo = zona_rampa = fuera_de = roce = basta = rota = pinta = r = a = b = c = None
umbra = np.zeros((H, W), bool); altura16 = altura.astype(np.int16)
for k in range(1, 91): umbra |= mover(altura, round(SOMBRA[0] * k / 45), round(SOMBRA[1] * k / 45)) - altura16 > k * NIVEL / 45 - 1e-3
altura16 = None; print(f'sombras, {time.time() - inicio:.0f} s', flush=True)
def silueta(nombre):
    """Donde cae la sombra de cada punto del dibujo, sin agujeros sueltos."""
    im = bpy.data.images.load(f'{piezas_de}/{nombre}.png'); w, h = im.size; a = np.array(im.pixels[:]).reshape(h, w, 4)[::-1, :, 3] > .5; ax, ay = celda_de(nombre)[1]
    s = np.zeros((200, 320), bool); ys, xs = np.nonzero(a); sube = np.maximum(0, ay - ys); base = np.minimum(0, ay - ys)
    for g in (0, .5): s[np.rint(100 + (sube + g) * SOMBRA[1] / NIVEL - base * .6).astype(int), np.rint(110 + xs - ax + (sube + g) * SOMBRA[0] / NIVEL).astype(int)] = True
    c = np.pad(s.astype(np.int32), ((4, 3), (4, 3))).cumsum(0).cumsum(1); c = c[7:, 7:] - c[:-7, 7:] - c[7:, :-7] + c[:-7, :-7]; return c >= 25     # ventana de 7 x 7
siluetas = {n: silueta(n) for n in PIEZAS}
for n, x, y, z, _ in sitios:
    s = siluetas[n]; i, j = y * E + MG - 100, x * E + MG - 110; a, b = max(0, -i), max(0, -j); t = umbra[max(0, i):i + 200, max(0, j):j + 320]
    t |= s[a:a + t.shape[0], b:b + t.shape[1]] & (nivel[max(0, i):i + 200, max(0, j):j + 320] == z)

# ---- De la planta a la pantalla: lo alto se ve mas arriba y ensena su pared ----
salto = np.zeros((H, W), np.uint8); alto = np.zeros((H, W), np.uint8)
for s in range(2 * NIVEL + 1):
    n = altura[s:]; b = n >= s; salto[:H - s][b] = s; alto[:H - s][b] = n[b]
filas, cols = np.arange(H, dtype=np.int32)[:, None], np.arange(W, dtype=np.int32)[None]; planta = np.minimum(filas + salto, H - 1)
suelo, sombra, pared = lienzo[planta, cols], umbra[planta, cols], salto < alto
pared &= ~(rampa[planta, cols] & (alto - salto < 4)); cima = np.where(salto >= NIVEL, alto, np.minimum(alto, NIVEL)).astype(int) - salto      # cima: lo que falta hasta arriba
# Pared: hiladas de bloques desiguales, con mas o menos luz segun hacia donde mira.
h = np.where(salto >= NIVEL, salto - NIVEL, salto).astype(int); pie = (filas + salto).astype(np.float32)
cuesta = np.roll(pie, -7, 1) - np.roll(pie, 7, 1); cuesta[np.abs(cuesta) > 40] = 0
cara = np.where(cuesta > 6, 3, np.where(cuesta < -6, 1, 2))
xx = cols + (ruido(30) - .5) * 30 + h * (ruido(90) - .5) * .9; tope = np.array([13, 27, 40, NIVEL + 1]); hh = h + (ruido(46) - .5) * 26; hilada = np.clip(np.searchsorted(tope, hh), 0, 3).astype(np.int32); hh = hh.astype(np.float32)
suma = np.array([5, 31, 14, 40])[hilada]; largo = np.array([71, 53, 62, 44])[hilada]; junta = ruido(13); pieza = np.floor((xx + suma) / largo).astype(int); resto = (xx + suma) - pieza * largo
baja = np.r_[0, tope[:3]][hilada]; suerte = ((pieza * 7919 + hilada * 104729) % 97) / 97
tono = cara + (suerte > .72) - (suerte < .2) + (menuda > .66) - (menuda < .33)
tono = np.where((tope[hilada] - hh < 2.2) & (junta > .42), tono + 1, tono); tono = np.where((resto < 1.8) | (hh - baja < 1.4) & (junta > .48), 0, tono); tono = np.where((resto > 1.8) & (resto < 3.4), tono + 1, tono)
tono = np.where(h < 5 + menuda * 5, np.minimum(tono, 1), tono); tono = np.where(cima < 4, 5 - (cara == 1), tono)
suelo = np.where(pared, F['roca'] * 8 + np.clip(tono, 0, 5), suelo).astype(np.uint8)
cuelga = pared & (cima < 3 + np.maximum(0, ruido(40) - .45) * 46 + ruido(5) * 9) & (ruido(60) > .36)            # hierba que cae por el borde
suelo[cuelga] = (F['alta'] * 8 + np.where(cara == 1, 1, 2) + 2 * NIEVE + (menuda > .58) - (ruido(4) < .3))[cuelga]
b = pared & ~cuelga & mover(cuelga, 0, 2); suelo[b] = F['roca'] * 8
sombra &= ~pared

# ---- Archivos ----
corte = (slice(MG, H - MG), slice(MG, W - MG)); a = np.full((ALTO * E, ANCHO * E, 4), 255, np.uint8); a[..., :3] = COLOR[suelo[corte]]
a[..., 3] -= ((suelo[corte] // 8 == F['agua']) * 5 + (suelo[corte] // 8 == F['vado']) * 10).astype(np.uint8)      # el agua lleva una marca que no se ve (opacidad 250, y 245 en los vados): con ella la mueve agua.gdshader
R.guardar_png(f'{fuera}/suelo.png', a)
a = np.zeros_like(a); a[..., :3] = 255; a[..., 3] = sombra[corte] * 255; R.guardar_png(f'{fuera}/sombras.png', a)
g = np.full((ALTO // 4, ANCHO // 4, 4), 255, np.uint8); g[..., :3] = altura[corte][4::8, 4::8][..., None]; R.guardar_png(f'{fuera}/alturas.png', g)
if RAMPAS:                                              # blanco: se puede andar. Ni paredes, ni otras mesetas, ni lo que queda escondido detras de una
    pisable = plano.copy(); al = altura.astype(int)
    for d in range(4, NIVEL + 4, 4): pisable &= mover(al, 0, -d) - al <= d + 4
    for dx in (-12, 0, 12):                             # la franja es gruesa para que nadie se cuele en diagonal
        for dy in (-12, 0, 12): pisable &= np.abs(mover(al, dx, dy) - al) < 12
    g[..., :3] = (pisable[corte][4::8, 4::8] * 255)[..., None]; R.guardar_png(f'{fuera}/paso.png', g)
propio = {}
if SELVA2:                                              # agua.png, blanco donde hay rio: por ahi no pasa nadie
    g[..., :3] = (agua[corte][4::8, 4::8] * 255)[..., None]; R.guardar_png(f'{fuera}/agua.png', g)
    propio = {'dibujos': 'res://disenos/mapas/selva_oblicua/', 'despejada': DESPEJADA}
json.dump({**propio, 'tamano': [ANCHO, ALTO], 'centro': CENTRO, 'rutas': [[[round(v) for v in p] for p in r] for r in RUTAS], 'apoyos': {n: celda_de(n)[1] for n in PIEZAS},
           'piezas': [{'n': n, 'x': x * E, 'y': y * E, 'sube': z * NIVEL} for n, x, y, z, _ in sitios]}, open(f'{fuera}/mapa.json', 'w'))
print(f'HECHO mapa: {len(sitios)} piezas, {len(np.unique(suelo))} colores, {time.time() - inicio:.0f} s')
