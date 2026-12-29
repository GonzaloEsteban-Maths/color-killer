"""Modela el gallimimus y lo anima. Crea gallimimus.blend.

    blender --background --factory-startup --python modelar_gallimimus.py

Como un avestruz gigante: patas y cuello muy largos, cabeza pequena con pico y cola recta. Arena con rayas oscuras,
la cara roja y plumas naranjas en los brazos.
"""
import math, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T
from taller import V, Matrix, FRENTE, ARRIBA, bola, tubo, manguera, cuerno, marco, doblar, accion, poner

nombre = 'gallimimus'
T.empezar({'piel': ('rubio', .3, 11), 'lomo': ('lomo', .4, 9), 'cara': ('rojo', .2, 9), 'raya': ('pelo', 0, 1, .3), 'pico': ('hueso', 0, 1),
           'garra': ('hueso', 0, 1), 'boca': ('pelo', 0, 1), 'ojo': ('fuego', 0, 1, .95)})
C = V((0, .10, 1.36))                                       # cadera
CUELLO, CABEZA = V((0, -.56, 1.50)), V((0, -.92, 2.78))
COLA = [V((0, .42, 1.40)), V((0, .98, 1.42)), V((0, 1.52, 1.44))]
INGLE, L1, L2, L3 = V((.16, .04, -.05)), .56, .64, .50        # muslo, pierna y pie largo de corredor
HOMBRO = V((.17, -.42, 1.34))
LADOS = (('d', -1), ('i', 1))
H = {'cadera': (C, FRENTE, ARRIBA), 'cuello': (CUELLO, CABEZA - CUELLO, FRENTE), 'cabeza': (CABEZA, FRENTE, ARRIBA), 'boca': (CABEZA + V((0, -.03, -.05)), FRENTE, ARRIBA)}
for i, c in enumerate(COLA): H[f'cola{i}'] = (c, -FRENTE, ARRIBA)
for l, s in LADOS:
    g = C + V((INGLE.x * s, INGLE.y, INGLE.z)); H['muslo_' + l] = (g, -ARRIBA, FRENTE); H['pierna_' + l] = (g - ARRIBA * L1, -ARRIBA, FRENTE)
    H['zanca_' + l] = (g - ARRIBA * (L1 + L2), -ARRIBA, FRENTE); H['pie_' + l] = (g - ARRIBA * (L1 + L2 + L3), FRENTE, ARRIBA)
    H['brazo_' + l] = (V((HOMBRO.x * s, HOMBRO.y, HOMBRO.z)), FRENTE - ARRIBA * .6, ARRIBA)
T.esqueleto(H)

# Cuerpo de barril, con el lomo rayado
manguera([((0, .62, 1.41), .11), ((0, .38, 1.39), .20), ((0, .10, 1.37), .275), ((0, -.20, 1.38), .285), ((0, -.44, 1.43), .215), ((0, -.62, 1.51), .13)], 'piel', 'cadera', 14, .84)
def raya(y, z, ancho, alto, hueso, grueso=.035):
    manguera([(V((math.sin(a) * ancho, y + abs(a) * .05, z + math.cos(a) * alto)), grueso * (1.15 - abs(a) * .55)) for a in (-1.4, -.9, -.45, 0, .45, .9, 1.4)], 'raya', hueso, 6)
for y, z, r in ((.40, 1.39, .195), (.18, 1.375, .262), (-.05, 1.37, .288), (-.28, 1.40, .272)): raya(y, z, r * .86, r * 1.03, 'cadera')
# Cuello en S, con una melena de plumas por detras
manguera([(CUELLO + V((0, .10, -.05)), .16), (V((0, -.76, 1.70)), .11), (V((0, -.86, 2.00)), .08), (V((0, -.84, 2.36)), .07), (CABEZA + V((0, .04, -.02)), .075)], 'piel', 'cuello', 12)
for k, (y, z) in enumerate(((-.54, 1.74), (-.70, 1.98), (-.74, 2.24), (-.74, 2.50))): cuerno([V((0, y - .08, z)), V((0, y + .06, z + .05)), V((0, y + .20, z - .01))], .055, 'lomo', 'cuello', 6)
for i, (r1, r2) in enumerate(((.15, .10), (.105, .06), (.065, .012))):
    fin = COLA[i + 1] if i < 2 else V((0, 2.10, 1.47)); manguera([(COLA[i] - V((0, .06, 0)), r1), (COLA[i].lerp(fin, .5), (r1 + r2) / 2), (fin + V((0, .03, 0)), r2)], 'piel', f'cola{i}', 10, .85)
    for t in (.2, .7): q = COLA[i].lerp(fin, t); g = r1 + (r2 - r1) * t; raya(q.y, q.z, g * .88, g * 1.08, f'cola{i}', .028)
for x in (-.10, 0, .10): cuerno([V((0, 1.92, 1.47)), V((x, 2.14, 1.50)), V((x * 1.8, 2.36, 1.48))], .05, 'lomo', 'cola2', 6)
# Cabeza pequena: cara roja, pico de pato y ojos grandes a los lados
manguera([(CABEZA + V((0, .12, .0)), .07), (CABEZA + V((0, .0, .02)), .125), (CABEZA + V((0, -.14, .01)), .10), (CABEZA + V((0, -.22, .0)), .07)], 'cara', 'cabeza', 12, .85)
manguera([(CABEZA + V((0, -.19, .01)), .075), (CABEZA + V((0, -.34, -.01)), .055), (CABEZA + V((0, -.48, -.04)), .025)], 'pico', 'cabeza', 10, 1.05)
manguera([(CABEZA + V((0, -.02, -.06)), .065), (CABEZA + V((0, -.24, -.065)), .048), (CABEZA + V((0, -.44, -.07)), .02)], 'pico', 'boca', 8, 1.05)
manguera([(CABEZA + V((0, -.05, -.04)), .055), (CABEZA + V((0, -.36, -.045)), .025)], 'boca', 'boca', 8)
for s in (-1, 1): bola(CABEZA + V((.095 * s, -.06, .05)), (.035, .05, .042), 'ojo', 'cabeza', detalle=2)
for k in range(3): a = V((0, .02 + k * .05, .11 - k * .02)); cuerno([CABEZA + a, CABEZA + a + V((0, .12, .11 - k * .03)), CABEZA + a + V((0, .24, .10 - k * .05))], .045, 'lomo', 'cabeza', 6)
for l, s in LADOS:
    g = C + V((INGLE.x * s, INGLE.y, INGLE.z)); r, t, p = g - ARRIBA * L1, g - ARRIBA * (L1 + L2), g - ARRIBA * (L1 + L2 + L3)
    manguera([(g + V((0, .02, .13)), .11), (g + V((0, .02, -.07)), .185), (g.lerp(r, .6), .125), (r, .08)], 'piel', 'muslo_' + l, 12, .75)
    manguera([(r + ARRIBA * .03, .08), (r.lerp(t, .28) + V((0, .02, 0)), .09), (t, .045)], 'piel', 'pierna_' + l, 10)
    tubo(t + ARRIBA * .02, p, .048, .042, 'raya', 'zanca_' + l, 8)
    bola(p + V((0, -.03, .02)), (.07, .10, .045), 'raya', 'pie_' + l, detalle=2)
    for x in (-.07, 0, .07): cuerno([p + V((x * .5, -.06, .02)), p + V((x, -.20, .02)), p + V((x * 1.3, -.32, -.02))], .042, 'garra', 'pie_' + l, 6)
    h = V((HOMBRO.x * s, HOMBRO.y, HOMBRO.z)); codo, mano = h + V((.06 * s, .10, -.20)), h + V((.05 * s, -.14, -.30))
    tubo(h + V((0, 0, .03)), codo, .06, .045, 'piel', 'brazo_' + l, 8); tubo(codo, mano, .045, .03, 'piel', 'brazo_' + l, 8)
    for k in range(4): a = codo.lerp(mano, k / 3.2); cuerno([a, a + V((.07 * s, .16 - k * .02, -.03)), a + V((.12 * s, .36 - k * .04, -.09 - k * .03))], .055, 'lomo', 'brazo_' + l, 6)
    cuerno([mano, mano + V((0, -.10, -.03)), mano + V((0, -.15, -.09))], .028, 'garra', 'brazo_' + l, 5)
T.unir(nombre)


def postura(k, cad=(0, .10, 1.28), cuerpo=0., cuello=0., cabeza=0., vira=0., boca=.04, cola=(0, 0), brazos=0., pies=None, todo=Matrix()):
    """Lo mismo que en modelar_raptor.py. cuerpo, cuello, cabeza: inclinacion hacia arriba; pies: {lado: (x, y, z, talon)}."""
    P = {}; c = V(cad); Rx = lambda a: Matrix.Rotation(-a, 3, 'X'); Rz = lambda a: Matrix.Rotation(a, 3, 'Z'); B = Rx(cuerpo)
    lleva = lambda p: c + B @ (V(p) - C)
    P['cadera'] = marco(c, B @ FRENTE, B @ ARRIBA)
    N = Rz(vira) @ B @ Rx(cuello); u = N @ (CABEZA - CUELLO); q = lleva(CUELLO); P['cuello'] = marco(q, u, N @ FRENTE)
    K = Rz(vira * 1.6) @ Rx(cabeza); ca = q + u; P['cabeza'] = marco(ca, K @ FRENTE, K @ ARRIBA)
    J = K @ Rx(-boca); P['boca'] = marco(ca + K @ V((0, -.03, -.05)), J @ FRENTE, J @ ARRIBA)
    p = lleva(COLA[0])
    for i in range(3):
        G = Rz(cola[1] * (i + 1)) @ B @ Rx(-cola[0] * (i + 1)); P[f'cola{i}'] = marco(p, G @ -FRENTE, G @ ARRIBA)
        if i < 2: p = p + G @ (COLA[i + 1] - COLA[i])
    for l, s in LADOS:
        x, y, z, talon = pies[l]; dedo = V((x * s, y, z + .05)); t = dedo + V((0, math.cos(talon) * .12 + math.sin(talon) * .30, math.cos(talon) * .30 + math.sin(talon) * .08)).normalized() * L3
        g = c + B @ V((INGLE.x * s, INGLE.y, INGLE.z)); r, t = doblar(g, t, L1, L2, V((s * .12, -1, .1)))
        P['muslo_' + l], P['pierna_' + l], P['zanca_' + l] = marco(g, r - g, FRENTE), marco(r, t - r, FRENTE), marco(t, dedo - t, FRENTE)
        P['pie_' + l] = marco(t + (dedo - t).normalized() * L3, V((0, -math.cos(talon), -math.sin(talon) * .8)), ARRIBA)
        A = B @ Rx(brazos); P['brazo_' + l] = marco(lleva((HOMBRO.x * s, HOMBRO.y, HOMBRO.z)), A @ (FRENTE - ARRIBA * .6), A @ ARRIBA)
    poner(k, P, todo)


PLANTA = {'d': (.16, -.16, 0, 0), 'i': (.16, .14, 0, 0)}
accion('reposo')      # erguido y nervioso: mira a un lado y a otro
for k, (r, v) in enumerate(((0, 0), (.5, .30), (1, .30), (.5, -.20))): postura(k, (0, .10, 1.28 - .02 * r), .04, .06 * r, -.04 * r, v, .04, (.02 + .02 * r, .06 * v), .1 * r, PLANTA)
accion('caminar')     # carrera: zancada enorme, cuello adelantado y cola recta
for k in range(8):
    f = k / 8; o = math.sin(math.tau * f); w = math.cos(2 * math.tau * f); pies = {}
    for l, g in (('d', f), ('i', f + .5)): y, z = T.paso_de(g, .72, .46, .38); pies[l] = (.10, y - .04, z, .9 * (z / .46) + .25 * max(0, y))
    postura(k, (0, .10, 1.22 + .07 * w), -.05, -.12 + .08 * w, .02, 0, .05, (.02 + .02 * w, .06 * o), .35 + .25 * o, pies)
accion('atacar')      # echa el cuello atras y da un picotazo; el golpe llega en el fotograma 3
for k, q in enumerate((
    dict(cad=(0, .16, 1.26), cuerpo=.08, cuello=.25, cabeza=.10, boca=.10, brazos=.3),
    dict(cad=(0, .24, 1.22), cuerpo=.20, cuello=.50, cabeza=.20, boca=.45, cola=(-.05, .05), brazos=.8),
    dict(cad=(0, -.02, 1.22), cuerpo=-.06, cuello=-.35, cabeza=-.10, boca=.55, brazos=1.0),
    dict(cad=(0, -.20, 1.12), cuerpo=-.22, cuello=-1.15, cabeza=-.60, boca=.05, cola=(-.04, -.04), brazos=.5),
    dict(cad=(0, -.18, 1.13), cuerpo=-.20, cuello=-1.00, cabeza=-.50, vira=.20, boca=.15, cola=(-.03, -.08), brazos=.3),
    dict(cad=(0, .04, 1.24), cuerpo=-.04, cuello=-.15, cabeza=0, boca=.06, brazos=.1))): postura(k, **{'pies': PLANTA, **q})
accion('dano')
for k, (a, b) in enumerate(((.6, .4), (1, .6), (.4, .2))):
    postura(k, (0, .10 + .16 * a, 1.27 - .06 * a), .18 * a, .30 * a, .25 * a, .40 * a, b, (-.04 * a, -.14 * a), .9 * a, PLANTA)
accion('morir')       # tropieza y cae de lado
for k, (cae, baja, q) in enumerate((
    (0, 0, dict(cuerpo=.15, cuello=.35, cabeza=.30, boca=.6)), (.35, .14, dict(cuerpo=.05, cuello=.10, cabeza=.2, vira=.3, boca=.6)), (.85, .46, dict(cuerpo=0, cuello=-.2, cabeza=.1, vira=.3, boca=.5)),
    (1.30, .98, dict(cuello=-.45, vira=.2, boca=.4)), (1.48, 1.10, dict(cuello=-.70, cabeza=-.1, vira=.1, boca=.3)), (1.52, 1.13, dict(cuello=-.80, cabeza=-.15, boca=.25)))):
    G = Matrix.Translation(V((.75 * math.sin(cae) * -.6, 0, -baja))) @ Matrix.Translation(V((0, 0, 1.3))) @ Matrix.Rotation(cae, 4, 'Y') @ Matrix.Translation(V((0, 0, -1.3)))
    e = min(1, cae); postura(k, (0, .10, 1.28), cola=(-.03 * e, .10 * e), brazos=.4 * e, todo=G, **q, pies={'d': (.15, -.22 - .30 * e, .16 * e, .2), 'i': (.16, .14 + .24 * e, .22 * e, .5 * e)})
T.guardar(nombre, 'reposo')
