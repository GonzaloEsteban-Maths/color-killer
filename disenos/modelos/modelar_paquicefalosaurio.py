"""Modela el paquicefalosaurio y lo anima. Crea paquicefalosaurio.blend.

    blender --background --factory-startup --python modelar_paquicefalosaurio.py

Un ariete a dos patas: cuerpo macizo y oscuro con franjas cobrizas, y una cupula de hueso enorme rodeada de bultos.
Ataca con la cabeza baja, de coronilla: el golpe llega en el fotograma 3.
"""
import math, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T
from taller import V, Matrix, FRENTE, ARRIBA, marco, doblar, accion, poner, bola, tubo, manguera, cuerno

T.empezar({'piel': ('carbon', .4, 8), 'vientre': ('cuero', .3, 7), 'franja': ('cobrizo', .2, 7), 'hueso': ('hueso', .12, 6), 'boca': ('pelo', 0, 1), 'ojo': ('fuego', 0, 1, .95)})
C = V((0, .12, 1.06))                                       # cadera
CUELLO, CABEZA = V((0, -.62, 1.28)), V((0, -.88, 1.60))
COLA = [V((0, .46, 1.08)), V((0, .92, 1.04)), V((0, 1.34, 1.02))]
INGLE, L1, L2, L3 = V((.23, .04, -.06)), .47, .45, .32
HOMBRO = V((.25, -.52, 1.08))
H = {'cadera': (C, FRENTE, ARRIBA), 'pecho': (V((0, -.12, 1.10)), FRENTE, ARRIBA), 'cuello': (CUELLO, CABEZA - CUELLO, FRENTE), 'cabeza': (CABEZA, FRENTE, ARRIBA), 'boca': (CABEZA + V((0, -.06, -.12)), FRENTE, ARRIBA)}
for i, c in enumerate(COLA): H[f'cola{i}'] = (c, -FRENTE, ARRIBA)
for l, s in (('d', -1), ('i', 1)):
    g = C + V((INGLE.x * s, INGLE.y, INGLE.z)); H['muslo_' + l] = (g, -ARRIBA, FRENTE); H['pierna_' + l] = (g - ARRIBA * L1, -ARRIBA, FRENTE)
    H['zanca_' + l] = (g - ARRIBA * (L1 + L2), -ARRIBA, FRENTE); H['pie_' + l] = (g - ARRIBA * (L1 + L2 + L3), FRENTE, ARRIBA)
    H['brazo_' + l] = (V((HOMBRO.x * s, HOMBRO.y, HOMBRO.z)), FRENTE - ARRIBA * .6, ARRIBA)
T.esqueleto(H)

# Cuerpo de barril, con la tripa clara y franjas en el lomo
manguera([((0, .66, 1.08), .20), ((0, .42, 1.08), .33), ((0, .10, 1.07), .42), ((0, -.18, 1.09), .41)], 'piel', 'cadera', 16, .92)
manguera([((0, .10, 1.08), .40), ((0, -.18, 1.09), .42), ((0, -.46, 1.14), .38), ((0, -.68, 1.24), .28), ((0, -.78, 1.32), .20)], 'piel', 'pecho', 16, .92)
manguera([((0, .40, .97), .24), ((0, .10, .93), .32), ((0, -.16, .94), .32)], 'vientre', 'cadera', 12, .85)
manguera([((0, .02, .94), .31), ((0, -.24, .97), .32), ((0, -.52, 1.06), .27), ((0, -.72, 1.17), .18)], 'vientre', 'pecho', 12, .85)
def franja(y, z, ancho, alto, hueso, grueso=.05):
    manguera([(V((math.sin(a) * ancho, y + abs(a) * .06, z + math.cos(a) * alto)), grueso * (1.2 - abs(a) * .65)) for a in (-1.3, -.8, -.4, 0, .4, .8, 1.3)], 'franja', hueso, 6)
for y, z, r, b in ((.50, 1.08, .29, 'cadera'), (.26, 1.07, .375, 'cadera'), (.02, 1.07, .42, 'cadera'), (-.22, 1.10, .415, 'pecho'), (-.46, 1.14, .38, 'pecho')): franja(y, z, r * .92, r, b)
manguera([(CUELLO + V((0, .12, -.08)), .29), (CUELLO.lerp(CABEZA, .5), .235), (CABEZA + V((0, .04, 0)), .21)], 'piel', 'cuello', 14, .95)
for i, (r1, r2) in enumerate(((.26, .17), (.175, .10), (.105, .02))):
    fin = COLA[i + 1] if i < 2 else V((0, 1.86, 1.06)); manguera([(COLA[i] - V((0, .08, 0)), r1), (COLA[i].lerp(fin, .5), (r1 + r2) / 2), (fin + V((0, .03, 0)), r2)], 'piel', f'cola{i}', 12, .9)
    for t in (.2, .7): g = r1 + (r2 - r1) * t; q = COLA[i].lerp(fin, t); franja(q.y, q.z, g * .9, g, f'cola{i}', .036)
# Cabeza: hocico corto y, encima, la cupula. Un anillo de bultos y pinchos la rodea por detras
n = CABEZA
manguera([(n + V((0, .14, 0)), .20), (n + V((0, -.06, .02)), .245), (n + V((0, -.28, -.03)), .19), (n + V((0, -.46, -.09)), .115), (n + V((0, -.54, -.12)), .06)], 'piel', 'cabeza', 14, .95)
manguera([(n + V((0, -.02, -.13)), .15), (n + V((0, -.26, -.17)), .11), (n + V((0, -.46, -.18)), .055)], 'vientre', 'boca', 10)
manguera([(n + V((0, -.04, -.10)), .12), (n + V((0, -.42, -.14)), .05)], 'boca', 'boca', 8)
bola(n + V((0, .0, .24)), (.28, .32, .28), 'hueso', 'cabeza', detalle=4)
for k in range(11):
    a = math.radians(-125 + k * 25); p = n + V((math.sin(a) * .285, .0 + math.cos(a) * .30, .10)); bola(p, (.062,) * 3, 'hueso', 'cabeza', detalle=1)
    if abs(k - 5) <= 3: q = V((math.sin(a), math.cos(a), .25)).normalized(); cuerno([p, p + q * .11, p + q * .19], .055, 'hueso', 'cabeza', 6)
for s in (-1, 1):
    bola(n + V((.185 * s, -.27, .015)), (.055, .07, .055), 'ojo', 'cabeza', detalle=2)
    for k in range(3): bola(n + V((.10 * s * (1 - k * .2), -.34 - k * .06, .06 - k * .035)), (.035,) * 3, 'hueso', 'cabeza', detalle=1)
for l, s in (('d', -1), ('i', 1)):
    g = C + V((INGLE.x * s, INGLE.y, INGLE.z)); r, t, p = g - ARRIBA * L1, g - ARRIBA * (L1 + L2), g - ARRIBA * (L1 + L2 + L3)
    manguera([(g + V((0, .02, .16)), .19), (g + V((0, .02, -.06)), .27), (g.lerp(r, .6), .20), (r, .135)], 'piel', 'muslo_' + l, 14, .78)
    manguera([(r + ARRIBA * .03, .135), (r.lerp(t, .3) + V((0, .02, 0)), .145), (t, .085)], 'piel', 'pierna_' + l, 12)
    tubo(t + ARRIBA * .02, p, .09, .085, 'piel', 'zanca_' + l, 10)
    bola(p + V((0, -.05, .03)), (.13, .17, .075), 'piel', 'pie_' + l, detalle=2)
    for x in (-.09, 0, .09): manguera([(p + V((x * .6, -.08, .03)), .058), (p + V((x * 1.2, -.24, .01)), .05)], 'piel', 'pie_' + l, 7); cuerno([p + V((x * 1.2, -.23, .02)), p + V((x * 1.3, -.35, -.02))], .046, 'hueso', 'pie_' + l, 6)
    h = V((HOMBRO.x * s, HOMBRO.y, HOMBRO.z)); codo, mano = h + V((.06 * s, .06, -.20)), h + V((.03 * s, -.13, -.28))
    tubo(h + V((0, 0, .03)), codo, .085, .06, 'piel', 'brazo_' + l, 8); tubo(codo, mano, .06, .05, 'piel', 'brazo_' + l, 8)
    for x in (-.03, .035): cuerno([mano + V((x, 0, 0)), mano + V((x * 1.4, -.08, -.04)), mano + V((x * 1.5, -.11, -.09))], .03, 'hueso', 'brazo_' + l, 5)
T.unir('paquicefalosaurio')

def postura(k, cad=(0, .12, 1.0), cuerpo=0, cuello=0, cabeza=0, vira=0, boca=.04, cola=(0, 0), brazos=0, pies=None, todo=Matrix()):
    """Como en modelar_raptor.py. Con la cabeza en negativo se agacha y ensena la cupula."""
    P = {}; c = V(cad); Rx = lambda a: Matrix.Rotation(-a, 3, 'X'); Rz = lambda a: Matrix.Rotation(a, 3, 'Z'); B = Rx(cuerpo)
    lleva = lambda p: c + B @ (V(p) - C)
    P['cadera'] = marco(c, B @ FRENTE, B @ ARRIBA); P['pecho'] = marco(lleva((0, -.12, 1.10)), B @ FRENTE, B @ ARRIBA)
    N = Rz(vira) @ B @ Rx(cuello); u = N @ (CABEZA - CUELLO); q = lleva(CUELLO); P['cuello'] = marco(q, u, N @ FRENTE)
    K = Rz(vira * 1.6) @ Rx(cabeza); ca = q + u; P['cabeza'] = marco(ca, K @ FRENTE, K @ ARRIBA)
    J = K @ Rx(-boca); P['boca'] = marco(ca + K @ V((0, -.06, -.12)), J @ FRENTE, J @ ARRIBA)
    p = lleva(COLA[0])
    for i in range(3):
        G = Rz(cola[1] * (i + 1)) @ B @ Rx(-cola[0] * (i + 1)); P[f'cola{i}'] = marco(p, G @ -FRENTE, G @ ARRIBA)
        if i < 2: p = p + G @ (COLA[i + 1] - COLA[i])
    for l, s in (('d', -1), ('i', 1)):
        x, y, z, talon = pies[l]; dedo = V((x * s, y, z + .06)); t = dedo + V((0, math.cos(talon) * .14 + math.sin(talon) * .28, math.cos(talon) * .28 + math.sin(talon) * .10)).normalized() * L3
        g = c + B @ V((INGLE.x * s, INGLE.y, INGLE.z)); r, t = doblar(g, t, L1, L2, V((s * .15, -1, .1)))
        P['muslo_' + l], P['pierna_' + l], P['zanca_' + l] = marco(g, r - g, FRENTE), marco(r, t - r, FRENTE), marco(t, dedo - t, FRENTE)
        P['pie_' + l] = marco(t + (dedo - t).normalized() * L3, V((0, -math.cos(talon), -math.sin(talon) * .8)), ARRIBA)
        A = B @ Rx(brazos); P['brazo_' + l] = marco(lleva((HOMBRO.x * s, HOMBRO.y, HOMBRO.z)), A @ (FRENTE - ARRIBA * .6), A @ ARRIBA)
    poner(k, P, todo)

PLANTA = {'d': (.26, -.18, 0, 0), 'i': (.26, .12, 0, 0)}
accion('reposo')
for k, r in enumerate((0, .5, 1, .5)): postura(k, (0, .12, 1.0 - .02 * r), .04, .04 * r, -.12 - .08 * r, .08 * (k in (1, 2)), .04, (.02 + .03 * r, .09 * (r - .5)), .1 * r, PLANTA)
accion('caminar')     # trote pesado
for k in range(8):
    f = k / 8; o = math.sin(math.tau * f); pies = {}
    for l, g in (('d', f), ('i', f + .5)): y, z = T.paso_de(g, .40, .24, .5); pies[l] = (.21, y - .02, z, .8 * (z / .24) + .25 * max(0, y))
    postura(k, (0, .12, .97 + .04 * math.cos(2 * math.tau * f)), -.05, -.25 + .07 * math.cos(2 * math.tau * f), -.08, 0, .04, (.03, .11 * o), .2 * o, pies)
accion('atacar')      # recula, agacha la cabeza y embiste de coronilla
for k, q in enumerate((
    dict(cad=(0, .30, .94), cuerpo=.10, cuello=.15, cabeza=-.25, cola=(-.03, .05)),
    dict(cad=(0, .42, .86), cuerpo=.02, cuello=-.25, cabeza=-.75, cola=(-.08, .08), brazos=.4, pies={'d': (.26, -.10, 0, 0), 'i': (.26, .40, 0, .3)}),
    dict(cad=(0, .02, .96), cuerpo=-.08, cuello=-.60, cabeza=-1.05, cola=(-.04, 0), brazos=.6, pies={'d': (.24, -.55, .20, -.1), 'i': (.26, .36, 0, .7)}),
    dict(cad=(0, -.34, .92), cuerpo=-.10, cuello=-.85, cabeza=-1.15, cola=(-.10, -.04), brazos=.3, pies={'d': (.26, -.68, 0, 0), 'i': (.26, .14, .02, .7)}),
    dict(cad=(0, -.24, .92), cuerpo=-.02, cuello=-.55, cabeza=-.80, vira=.12, cola=(.02, -.08), pies={'d': (.26, -.62, 0, 0), 'i': (.26, .12, 0, .4)}),
    dict(cad=(0, .02, .98), cuerpo=.03, cuello=-.10, cabeza=-.25, cola=(.03, .04)))):
    postura(k, **{'pies': PLANTA, **q})
accion('dano')
for k, (a, b) in enumerate(((.6, .3), (1, .5), (.4, .2))):
    postura(k, (0, .12 + .14 * a, 1.0 - .05 * a), .14 * a, .30 * a, .25 * a, .30 * a, b, (-.05 * a, -.14 * a), .5 * a, PLANTA)
accion('morir')       # se tambalea y cae de lado
for k, (cae, baja, q) in enumerate((
    (0, 0, dict(cuerpo=.15, cuello=.3, cabeza=.3, boca=.5)), (.35, .08, dict(cuerpo=.10, cuello=.25, cabeza=.2, vira=.25, boca=.5)), (.85, .28, dict(cuello=.1, cabeza=.1, vira=.25, boca=.4)),
    (1.30, .60, dict(cuello=-.1, vira=.15, boca=.35)), (1.48, .70, dict(cuello=-.25, cabeza=-.1, vira=.1, boca=.3)), (1.52, .72, dict(cuello=-.35, cabeza=-.15, boca=.25)))):
    G = Matrix.Translation(V((.55 * math.sin(cae) * -.6, 0, -baja))) @ Matrix.Translation(V((0, 0, 1))) @ Matrix.Rotation(cae, 4, 'Y') @ Matrix.Translation(V((0, 0, -1)))
    e = min(1, cae); postura(k, (0, .12, 1.02), cola=(-.04 * e, .12 * e), brazos=.3 * e, todo=G, **q, pies={'d': (.24, -.22 - .22 * e, .10 * e, .2), 'i': (.26, .14 + .16 * e, .16 * e, .5 * e)})
T.guardar('paquicefalosaurio', 'reposo')
