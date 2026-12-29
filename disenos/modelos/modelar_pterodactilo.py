"""Modela el pterodactilo y lo anima. Crea pterodactilo.blend.

    blender --background --factory-startup --python modelar_pterodactilo.py

Cinco metros de ala a ala. Rojo con las alas naranjas, pico de hueso y una cresta larga hacia atras.
Su altura sobre el suelo la pone el juego (figura.gd): aqui aletea a un metro, que es desde donde ataca.
"""
import math, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T
from taller import V, Matrix, FRENTE, ARRIBA, bola, tubo, manguera, malla, cuerno, marco, accion, poner

nombre = 'pterodactilo'
T.empezar({'piel': ('rojo', .35, 11), 'lomo': ('lomo', .4, 9), 'raya': ('rojo', 0, 1, .15), 'ala': ('lomo', .25, 5),
           'pico': ('hueso', .1, 6), 'garra': ('hueso', 0, 1), 'boca': ('pelo', 0, 1), 'ojo': ('fuego', 0, 1, .95)})
C = V((0, 0, 1))                                              # centro del cuerpo
CUELLO, CABEZA = V((0, -.42, 1.06)), V((0, -.80, 1.32))
HOMBRO, MUNECA = .12, 1.05                                    # de lado a lado: donde se doblan las alas
INGLE = V((.10, .36, .93))
LADOS = (('d', -1), ('i', 1))
H = {'cuerpo': (C, FRENTE, ARRIBA), 'cuello': (CUELLO, CABEZA - CUELLO, FRENTE), 'cabeza': (CABEZA, FRENTE, ARRIBA), 'boca': (CABEZA + V((0, -.08, -.05)), FRENTE, ARRIBA)}
for l, s in LADOS:
    H['brazo_' + l] = (V((HOMBRO * s, 0, 1.08)), V((s, 0, 0)), ARRIBA)
    H['dedo_' + l] = (V((MUNECA * s, 0, 1.08)), V((s, 0, 0)), ARRIBA)
    H['pata_' + l] = (V((INGLE.x * s, INGLE.y, INGLE.z)), -FRENTE, ARRIBA)
T.esqueleto(H)

# Cuerpo corto y fuerte, con el lomo claro y rayado
manguera([((0, .66, 1.02), .03), ((0, .46, 1.01), .14), ((0, .18, 1.0), .24), ((0, -.14, 1.01), .28), ((0, -.36, 1.05), .22), ((0, -.46, 1.09), .14)], 'piel', 'cuerpo', 14, .95)
manguera([((0, .50, 1.10), .04), ((0, .18, 1.18), .09), ((0, -.14, 1.225), .10), ((0, -.40, 1.21), .07)], 'lomo', 'cuerpo', 10)
for y, r in ((.34, .20), (.12, .265), (-.10, .295)):
    manguera([(V((math.sin(a) * r, y + abs(a) * .04, 1.0 + math.cos(a) * r * 1.05)), .03 * (1.1 - abs(a) * .5)) for a in (-1.3, -.8, -.4, 0, .4, .8, 1.3)], 'raya', 'cuerpo', 6)
manguera([(CUELLO + V((0, .08, -.02)), .13), (CUELLO.lerp(CABEZA, .5) + V((0, -.03, -.02)), .095), (CABEZA, .10)], 'piel', 'cuello', 12)
# Cabeza: pico largo, cresta hacia atras y ojos de fuego
manguera([(CABEZA + V((0, .12, .02)), .08), (CABEZA + V((0, -.03, .03)), .14), (CABEZA + V((0, -.20, .02)), .105)], 'piel', 'cabeza', 12, .85)
manguera([(CABEZA + V((0, -.16, .02)), .10), (CABEZA + V((0, -.42, .0)), .066), (CABEZA + V((0, -.70, -.03)), .035), (CABEZA + V((0, -.90, -.07)), .008)], 'pico', 'cabeza', 10, .75)
manguera([(CABEZA + V((0, -.10, -.075)), .07), (CABEZA + V((0, -.40, -.075)), .045), (CABEZA + V((0, -.78, -.075)), .008)], 'pico', 'boca', 8, .8)
manguera([(CABEZA + V((0, -.10, -.04)), .06), (CABEZA + V((0, -.55, -.045)), .02)], 'boca', 'boca', 8)
manguera([(CABEZA + V((0, -.14, .10)), .05), (CABEZA + V((0, .08, .22)), .125), (CABEZA + V((0, .38, .37)), .095), (CABEZA + V((0, .72, .52)), .03)], 'piel', 'cabeza', 8, .7)
manguera([(CABEZA + V((0, .44, .40)), .10), (CABEZA + V((0, .62, .48)), .075), (CABEZA + V((0, .80, .56)), .012)], 'raya', 'cabeza', 8, .75)
for s in (-1, 1): bola(CABEZA + V((.105 * s, -.09, .06)), (.032, .045, .035), 'ojo', 'cabeza', detalle=2)


def membrana(filas, hueso):
    """Piel del ala: filas (x, y de delante, y de detras) de dentro a fuera, con un dedo de grueso."""
    pts, caras, n = [], [], len(filas)
    for alto in (.016, -.016): pts += [V((x, y, 1.08 + alto)) for x, a, b in filas for y in (a, b)]
    for i in range(n - 1):
        a = i * 2; caras += [(a, a + 1, a + 3, a + 2), (n * 2 + a, n * 2 + a + 2, n * 2 + a + 3, n * 2 + a + 1), (a, a + 2, n * 2 + a + 2, n * 2 + a), (a + 1, n * 2 + a + 1, n * 2 + a + 3, a + 3)]
    f = (n - 1) * 2; caras += [(0, n * 2, n * 2 + 1, 1), (f, f + 1, n * 2 + f + 1, n * 2 + f)]
    malla(pts, caras, 'ala', hueso, False)


DENTRO = [(.08, -.30, .50), (.30, -.36, .44), (.55, -.44, .38), (.80, -.52, .38), (1.05, -.58, .44)]
FUERA = [(1.05, -.58, .44), (1.35, -.50, .30), (1.65, -.34, .27), (1.95, -.13, .32), (2.25, .12, .43), (2.52, .40, .46)]
for l, s in LADOS:
    b, d, p = 'brazo_' + l, 'dedo_' + l, 'pata_' + l
    membrana([(x * s, a, c) for x, a, c in DENTRO], b); membrana([(x * s, a, c) for x, a, c in FUERA], d)
    manguera([(V((x * s, a, 1.09)), r) for (x, a, _), r in zip(DENTRO, (.085, .07, .062, .055, .055))], 'piel', b, 8)
    manguera([(V((x * s, a, 1.09)), r) for (x, a, _), r in zip(FUERA, (.055, .046, .04, .032, .024, .008))], 'piel', d, 8)
    tubo(V((1.02 * s, -.50, 1.10)), V((.98 * s, .36, 1.10)), .026, .012, 'raya', b, 6)       # varillas que tensan la piel
    tubo(V((.55 * s, -.40, 1.10)), V((.62 * s, .33, 1.10)), .022, .010, 'raya', b, 6)
    tubo(V((1.50 * s, -.38, 1.10)), V((1.62 * s, .24, 1.10)), .022, .010, 'raya', d, 6)
    for k in range(3): cuerno([V(((1.0 + k * .05) * s, -.58, 1.10)), V(((1.0 + k * .06) * s, -.70, 1.09)), V(((1.0 + k * .07) * s, -.76, 1.02))], .026, 'garra', b, 5)
    g = V((INGLE.x * s, INGLE.y, INGLE.z))
    manguera([(g, .075), (g + V((.02 * s, .20, .01)), .05), (g + V((.03 * s, .42, 0)), .034)], 'piel', p, 8)
    for x in (-.05, 0, .05): cuerno([g + V((.03 * s + x * .4, .40, 0)), g + V((.03 * s + x, .52, -.01)), g + V((.03 * s + x * 1.3, .58, -.06))], .024, 'garra', p, 5)
T.unir(nombre)


def postura(k, sitio=(0, 0, 1), cuerpo=0., brazo=0., dedo=0., cuello=0., cabeza=0., boca=.04, pata=.1, vira=0., todo=Matrix()):
    """Angulos en radianes. cuerpo, cuello y cabeza: hacia arriba; brazo y dedo: lo que suben las alas (dedo se suma); pata: lo que cuelga."""
    P = {}; c = V(sitio); Rx = lambda a: Matrix.Rotation(-a, 3, 'X'); Ry = lambda a: Matrix.Rotation(a, 3, 'Y'); Rz = lambda a: Matrix.Rotation(a, 3, 'Z')
    B = Rx(cuerpo); lleva = lambda p: c + B @ (V(p) - C)
    P['cuerpo'] = marco(c, B @ FRENTE, B @ ARRIBA)
    N = Rz(vira) @ Rx(cuerpo * .4 + cuello); u = N @ (CABEZA - CUELLO); q = lleva(CUELLO); P['cuello'] = marco(q, u, N @ FRENTE)
    K = Rz(vira * 1.4) @ Rx(cabeza); ca = q + u; P['cabeza'] = marco(ca, K @ FRENTE, K @ ARRIBA)
    J = K @ Rx(-boca); P['boca'] = marco(ca + K @ V((0, -.08, -.05)), J @ FRENTE, J @ ARRIBA)
    for l, s in LADOS:
        W = B @ Ry(-s * brazo); h = lleva((HOMBRO * s, 0, 1.08)); P['brazo_' + l] = marco(h, W @ V((s, 0, 0)), W @ ARRIBA)
        D = B @ Ry(-s * (brazo + dedo)); P['dedo_' + l] = marco(h + W @ V(((MUNECA - HOMBRO) * s, 0, 0)), D @ V((s, 0, 0)), D @ ARRIBA)
        G = B @ Rx(pata); P['pata_' + l] = marco(lleva((INGLE.x * s, INGLE.y, INGLE.z)), G @ -FRENTE, G @ ARRIBA)
    poner(k, P, todo)


accion('reposo')      # aletea en el sitio, casi de pie y con las patas colgando
for k in range(6):
    f = math.tau * k / 6; postura(k, (0, .10, 1.05 - .07 * math.cos(f)), .55, .12 + .55 * math.cos(f), .05 + .40 * math.cos(f - 1.0), -.10, -.10, .06, .65)
accion('caminar')     # vuelo: el ala sube doblada y baja estirada
for k in range(8):
    f = math.tau * k / 8; postura(k, (0, 0, 1.05 - .08 * math.cos(f)), .05, .10 + .55 * math.cos(f), -.05 + .45 * math.cos(f - 1.0), .02 * math.sin(f), -.02, .03, .05 + .06 * math.sin(f))
accion('atacar')      # se encoge arriba y clava el pico; el golpe llega en el fotograma 3
for k, q in enumerate((
    dict(sitio=(0, .10, 1.15), cuerpo=.50, brazo=.45, dedo=.20, cuello=.25, cabeza=.10, boca=.15, pata=.7),
    dict(sitio=(0, .20, 1.30), cuerpo=.70, brazo=.85, dedo=.35, cuello=.55, cabeza=.20, boca=.50, pata=1.0),
    dict(sitio=(0, -.05, 1.12), cuerpo=.15, brazo=.45, dedo=-.10, cuello=.10, cabeza=-.15, boca=.55, pata=1.2),
    dict(sitio=(0, -.25, .88), cuerpo=-.30, brazo=-.10, dedo=-.40, cuello=-.55, cabeza=-.60, boca=.05, pata=1.0),
    dict(sitio=(0, -.22, .90), cuerpo=-.20, brazo=-.25, dedo=-.30, cuello=-.45, cabeza=-.45, boca=.12, vira=.20, pata=.8),
    dict(sitio=(0, 0, 1.02), cuerpo=.25, brazo=.20, dedo=-.20, cuello=-.05, cabeza=-.10, boca=.08, pata=.6))): postura(k, **q)
accion('dano')
for k, (a, abre) in enumerate(((.6, .5), (1, .7), (.4, .2))):
    postura(k, (0, .14 * a, 1.05 + .04 * a), .35 + .35 * a, .30 + .35 * a, -.35 * a, .40 * a, .30 * a, abre, .8, .30 * a)
accion('morir')       # pliega las alas, cae girando y queda tendido
for k, (z, gira, q) in enumerate((
    (1.05, 0, dict(cuerpo=.60, brazo=.80, dedo=-.30, cuello=.50, cabeza=.45, boca=.7, pata=.9)),
    (.95, .45, dict(cuerpo=.35, brazo=.95, dedo=-.60, cuello=.30, cabeza=.30, boca=.6, pata=.8, vira=.2)),
    (.68, .75, dict(cuerpo=.0, brazo=.70, dedo=-.40, cuello=.10, cabeza=.05, boca=.5, pata=.5, vira=.3)),
    (.36, .40, dict(cuerpo=-.10, brazo=.35, dedo=-.10, cuello=-.20, cabeza=-.10, boca=.4, pata=.3, vira=.3)),
    (.24, .08, dict(cuerpo=0, brazo=.08, dedo=-.05, cuello=-.50, cabeza=-.05, boca=.3, pata=.1, vira=.35)),
    (.22, 0, dict(cuerpo=0, brazo=-.06, dedo=.02, cuello=-.58, cabeza=-.05, boca=.25, pata=.05, vira=.35)))):
    G = Matrix.Translation(V((0, 0, z))) @ Matrix.Rotation(gira, 4, 'Y') @ Matrix.Translation(V((0, 0, -z)))
    postura(k, (0, 0, z), todo=G, **q)
T.guardar(nombre, 'reposo')
