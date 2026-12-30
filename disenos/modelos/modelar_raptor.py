"""Modela el velocirraptor y lo anima. Crea velocirraptor.blend.

    blender --background --factory-startup --python modelar_raptor.py
    blender --background --factory-startup --python modelar_raptor.py -- sarka
    blender --background --factory-startup --python modelar_raptor.py -- jinete

Unos 3 m con la cola. Rojo con el lomo naranja, cresta de plumas, garras y dientes de hueso.
"""
import math, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T
from taller import V, Matrix, FRENTE, ARRIBA, bola, tubo, manguera, cuerno, marco, doblar, accion, poner

SARKA = 'sarka' in sys.argv
MONTADO = 'jinete' in sys.argv
nombre = 'jinete_raptor_1' if MONTADO else 'sarka' if SARKA else 'velocirraptor'
materiales = {'piel': ('rojo', .35, 11), 'lomo': ('lomo', .4, 9), 'raya': ('rojo', 0, 1, .15), 'garra': ('hueso', 0, 1), 'boca': ('pelo', 0, 1), 'ojo': ('fuego', 0, 1, .95)}
if SARKA:
    materiales.update(raya=('pino', 0, 1), marfil=('hueso', .1, 6), oro=('rubio', .1, 6))
if MONTADO:
    materiales.update(piel=('azul', .35, 11), lomo=('nieve', .4, 9), raya=('agua', 0, 1),
                      rostro=('piel', .25, 9), cuero=('cuero', .4, 9), azul=('azul', .5, 9))
T.empezar(materiales)
C = V((0, .10, 1.02))                                       # cadera
PECHO, CUELLO, CABEZA = V((0, -.42, 1.08)), V((0, -.62, 1.20)), V((0, -.80, 1.58))
COLA = [V((0, .38, 1.04)), V((0, .85, 1.02)), V((0, 1.28, 1.02))]
INGLE, L1, L2, L3 = V((.17, .06, -.04)), .46, .46, .34        # muslo, pierna y pie largo de ave
HOMBRO = V((.17, -.52, 1.00))
H = {'cadera': (C, FRENTE, ARRIBA), 'pecho': (V((0, -.12, 1.05)), FRENTE, ARRIBA), 'cuello': (CUELLO, CABEZA - CUELLO, FRENTE), 'cabeza': (CABEZA, FRENTE, ARRIBA), 'boca': (CABEZA + V((0, -.02, -.07)), FRENTE, ARRIBA)}
for i, c in enumerate(COLA): H[f'cola{i}'] = (c, -FRENTE, ARRIBA)
for l, s in (('d', -1), ('i', 1)):
    # En reposo la pata esta estirada hacia abajo; cada postura la dobla.
    g = C + V((INGLE.x * s, INGLE.y, INGLE.z)); H['muslo_' + l] = (g, -ARRIBA, FRENTE); H['pierna_' + l] = (g - ARRIBA * L1, -ARRIBA, FRENTE)
    H['zanca_' + l] = (g - ARRIBA * (L1 + L2), -ARRIBA, FRENTE); H['pie_' + l] = (g - ARRIBA * (L1 + L2 + L3), FRENTE, ARRIBA)
    H['brazo_' + l] = (V((HOMBRO.x * s, HOMBRO.y, HOMBRO.z)), FRENTE - ARRIBA * .6, ARRIBA)
if MONTADO:
    asiento = V((0, -.10, 1.38))
    H['jcabeza'] = (asiento + ARRIBA * .84, FRENTE, ARRIBA)
    H['lanza'] = (asiento + V((-.42, -.24, .38)), FRENTE, ARRIBA)
T.esqueleto(H)

manguera([((0, .55, 1.05), .13), ((0, .35, 1.05), .22), ((0, .08, 1.04), .29), ((0, -.16, 1.05), .27)], 'piel', 'cadera', 14, .82)
manguera([((0, .10, 1.05), .27), ((0, -.16, 1.05), .28), ((0, -.42, 1.08), .27), ((0, -.62, 1.16), .19), ((0, -.70, 1.24), .12)], 'piel', 'pecho', 14, .82)
manguera([((0, .56, 1.15), .04), ((0, .32, 1.21), .09), ((0, .06, 1.255), .11), ((0, -.18, 1.25), .10)], 'lomo', 'cadera', 10, .95)
manguera([((0, -.02, 1.25), .10), ((0, -.24, 1.26), .10), ((0, -.46, 1.29), .08), ((0, -.60, 1.33), .05)], 'lomo', 'pecho', 10, .95)
def raya(y, z, ancho, alto, hueso, grueso=.035):     # banda oscura que cruza el lomo
    manguera([(V((math.sin(a) * ancho, y + abs(a) * .05, z + math.cos(a) * alto)), grueso * (1.15 - abs(a) * .55)) for a in (-1.5, -1, -.5, 0, .5, 1, 1.5)], 'raya', hueso, 6)
for y, z, w, h, b in ((.44, 1.05, .16, .20, 'cadera'), (.24, 1.05, .22, .285, 'cadera'), (.04, 1.05, .245, .32, 'cadera'), (-.20, 1.06, .24, .31, 'pecho'), (-.42, 1.09, .23, .29, 'pecho')): raya(y, z, w, h, b)
manguera([(CUELLO + V((0, .06, -.06)), .17), (CUELLO.lerp(CABEZA, .5) + V((0, -.02, 0)), .13), (CABEZA + V((0, .02, .02)), .12)], 'piel', 'cuello', 12, .85)
manguera([(CUELLO + V((0, .17, .08)), .06), (CUELLO.lerp(CABEZA, .5) + V((0, .11, .05)), .05), (CABEZA + V((0, .13, .07)), .05)], 'lomo', 'cuello', 10)
for i, (r1, r2) in enumerate(((.17, .115), (.12, .07), (.075, .012))):
    fin = COLA[i + 1] if i < 2 else V((0, 1.85, 1.04)); manguera([(COLA[i] - V((0, .06, 0)), r1), (COLA[i].lerp(fin, .5), (r1 + r2) / 2), (fin + V((0, .03, 0)), r2)], 'piel', f'cola{i}', 10, .85)
    manguera([(COLA[i] + V((0, -.05, r1 * .72)), r1 * .40), (fin + V((0, .02, r2 * .72)), r2 * .40)], 'lomo', f'cola{i}', 8)
    for t in (.2, .7): g = r1 + (r2 - r1) * t; q = COLA[i].lerp(fin, t); raya(q.y, q.z, g * .87, g * 1.08, f'cola{i}', .028)
# Cabeza larga, con cejas marcadas y cresta de plumas
manguera([(CABEZA + V((0, .10, .02)), .10), (CABEZA + V((0, -.04, .04)), .155), (CABEZA + V((0, -.20, .02)), .13), (CABEZA + V((0, -.40, -.01)), .085), (CABEZA + V((0, -.52, -.02)), .05)], 'piel', 'cabeza', 12, .88)
manguera([(CABEZA + V((0, .10, .12)), .05), (CABEZA + V((0, -.10, .165)), .05), (CABEZA + V((0, -.40, .065)), .03)], 'lomo', 'cabeza', 8)
manguera([(CABEZA + V((0, .02, -.08)), .09), (CABEZA + V((0, -.22, -.10)), .075), (CABEZA + V((0, -.46, -.09)), .04)], 'piel', 'boca', 10)
manguera([(CABEZA + V((0, -.02, -.05)), .07), (CABEZA + V((0, -.42, -.06)), .035)], 'boca', 'boca', 8)
for s in (-1, 1):
    bola(CABEZA + V((.115 * s, -.13, .075)), (.035, .05, .035), 'ojo', 'cabeza', detalle=2)
    for k in range(4): cuerno([CABEZA + V((.07 * s, -.24 - k * .07, -.03)), CABEZA + V((.07 * s, -.25 - k * .07, -.11))], .022, 'garra', 'cabeza', 5)
for k in range(5):
    a = V((0, .06 + k * .055, .13 - k * .035)); cuerno([CABEZA + a, CABEZA + a + V((0, .17, .13 - k * .02)), CABEZA + a + V((0, .33, .13 - k * .05))], .055, 'lomo', 'cabeza', 6)
for l, s in (('d', -1), ('i', 1)):
    g = C + V((INGLE.x * s, INGLE.y, INGLE.z)); r, t, p = g - ARRIBA * L1, g - ARRIBA * (L1 + L2), g - ARRIBA * (L1 + L2 + L3)
    manguera([(g + V((0, .02, .12)), .12), (g + V((0, .02, -.06)), .185), (g.lerp(r, .6), .135), (r, .09)], 'piel', 'muslo_' + l, 12, .75)
    manguera([(r + ARRIBA * .03, .09), (r.lerp(t, .3) + V((0, .02, 0)), .10), (t, .052)], 'piel', 'pierna_' + l, 10)
    tubo(t + ARRIBA * .02, p, .055, .05, 'piel', 'zanca_' + l, 8)
    bola(p + V((0, -.04, .02)), (.085, .12, .05), 'piel', 'pie_' + l, detalle=2)
    for x in (-.06, .06): manguera([(p + V((x * .5, -.06, .02)), .042), (p + V((x * 1.2, -.22, 0)), .035)], 'piel', 'pie_' + l, 7); cuerno([p + V((x * 1.2, -.21, .01)), p + V((x * 1.3, -.32, -.03))], .032, 'garra', 'pie_' + l, 6)
    cuerno([p + V((-.075 * s, -.05, .04)), p + V((-.085 * s, -.15, .17)), p + V((-.085 * s, -.25, .10))], .045, 'garra', 'pie_' + l, 6)     # la garra curva
    h = V((HOMBRO.x * s, HOMBRO.y, HOMBRO.z)); codo, mano = h + V((.05 * s, .06, -.20)), h + V((.03 * s, -.17, -.27))
    tubo(h + V((0, 0, .03)), codo, .065, .045, 'piel', 'brazo_' + l, 8); tubo(codo, mano, .045, .035, 'piel', 'brazo_' + l, 8)
    for x in (-.03, .035): cuerno([mano + V((x, 0, 0)), mano + V((x * 1.4, -.10, -.02)), mano + V((x * 1.5, -.15, -.09))], .028, 'garra', 'brazo_' + l, 5)
if SARKA:
    import sarka
    sarka.modelar(CABEZA, COLA[-1])
if MONTADO:
    def j(x, y, z):
        return asiento + V((x, y, z))
    bola(asiento, (.36,.38,.13), 'cuero','pecho')
    bola(j(0,0,.32), (.30,.20,.37), 'rostro','pecho')
    bola(j(0,0,.54), (.36,.24,.15), 'azul','pecho')
    bola(j(0,.19,.32), (.32,.12,.34), 'azul','pecho', (.38,0,0))
    bola(j(0,-.04,.84), (.225,.225,.255), 'rostro','jcabeza')
    bola(j(0,0,.97), (.25,.24,.20), 'boca','jcabeza')
    bola(j(0,.12,1.14), (.13,.13,.14), 'boca','jcabeza')
    bola(j(0,-.02,.92), (.26,.27,.065), 'azul','jcabeza')
    for s in (-1,1):
        manguera([(j(.15*s,0,.06),.15),(j(.35*s,-.30,-.20),.12),(j(.36*s,.02,-.58),.08)],'rostro','pecho')
        bola(j(.36*s,-.03,-.57),(.11,.18,.11),'cuero','pecho')
        mano = j(-.42,-.24,.38) if s < 0 else j(.19,-.48,.20)
        manguera([(j(.26*s,0,.48),.12),(j(.39*s,.03,.24),.10),(mano,.08)],'rostro','pecho')
        bola(mano,(.10,.10,.10),'cuero','pecho')
        tubo(j(.19*s,-.47,.2),j(.12*s,-.56,-.11),.025,.025,'cuero','pecho')
    punta = j(-.42,-1.47,.38)
    tubo(j(-.42,.61,.38),punta,.038,.045,'cuero','lanza')
    tubo(punta,punta+FRENTE*.35,.105,.004,'garra','lanza')
    tubo(punta,punta-FRENTE*.14,.06,.06,'azul','lanza')
T.unir(nombre)

def postura(k, cad=(0, .10, .98), cuerpo=0, cuello=0, cabeza=0, vira=0, boca=.05, cola=(0, 0), brazos=0, pies=None, todo=Matrix()):
    """cuerpo, cuello, cabeza: inclinacion hacia arriba; vira: cuello hacia un lado; cola: (sube, lado); pies: {lado: (x, y, z, talon)}."""
    P = {}; c = V(cad); Rx = lambda a: Matrix.Rotation(-a, 3, 'X'); Rz = lambda a: Matrix.Rotation(a, 3, 'Z'); B = Rx(cuerpo)
    lleva = lambda p: c + B @ (V(p) - C)
    P['cadera'] = marco(c, B @ FRENTE, B @ ARRIBA); P['pecho'] = marco(lleva((0, -.12, 1.05)), B @ FRENTE, B @ ARRIBA)
    N = Rz(vira) @ B @ Rx(cuello); u = N @ (CABEZA - CUELLO); q = lleva(CUELLO); P['cuello'] = marco(q, u, N @ FRENTE)
    K = Rz(vira * 1.6) @ Rx(cabeza); ca = q + u; P['cabeza'] = marco(ca, K @ FRENTE, K @ ARRIBA)
    J = K @ Rx(-boca); P['boca'] = marco(ca + K @ V((0, -.02, -.07)), J @ FRENTE, J @ ARRIBA)
    p = lleva(COLA[0])
    for i in range(3):
        G = Rz(cola[1] * (i + 1)) @ B @ Rx(-cola[0] * (i + 1)); P[f'cola{i}'] = marco(p, G @ -FRENTE, G @ ARRIBA)
        if i < 2: p = p + G @ (COLA[i + 1] - COLA[i])
    for l, s in (('d', -1), ('i', 1)):
        x, y, z, talon = pies[l]; dedo = V((x * s, y, z + .05)); t = dedo + V((0, math.cos(talon) * .16 + math.sin(talon) * .30, math.cos(talon) * .30 + math.sin(talon) * .10)).normalized() * L3
        g = c + B @ V((INGLE.x * s, INGLE.y, INGLE.z)); r, t = doblar(g, t, L1, L2, V((s * .15, -1, .1)))
        P['muslo_' + l], P['pierna_' + l], P['zanca_' + l] = marco(g, r - g, FRENTE), marco(r, t - r, FRENTE), marco(t, dedo - t, FRENTE)
        P['pie_' + l] = marco(t + (dedo - t).normalized() * L3, V((0, -math.cos(talon), -math.sin(talon) * .8)), ARRIBA)
        A = B @ Rx(brazos); P['brazo_' + l] = marco(lleva((HOMBRO.x * s, HOMBRO.y, HOMBRO.z)), A @ (FRENTE - ARRIBA * .6), A @ ARRIBA)
    if MONTADO:
        P['jcabeza'] = marco(lleva(H['jcabeza'][0]), B @ FRENTE, B @ ARRIBA)
        inclinacion = .47 - .68 * min(1, max(0, (.10 - c.y) / .4))
        P['lanza'] = marco(lleva(H['lanza'][0]), B @ Rx(inclinacion) @ FRENTE, B @ Rx(inclinacion) @ ARRIBA)
    poner(k, P, todo)

PLANTA = {'d': (.19, -.16, 0, 0), 'i': (.19, .12, 0, 0)}
accion('reposo')
for k, r in enumerate((0, .5, 1, .5)): postura(k, (0, .10, .96 - .02 * r), .06, .04 * r, -.05 * r, .10 * (k in (1, 2)), .06 + .08 * r, (.03 + .03 * r, .10 * (r - .5)), .1 * r, PLANTA)
accion('caminar')     # carrera agachada, con la cola de contrapeso
for k in range(8):
    f = k / 8; o = math.sin(math.tau * f); pies = {}
    for l, g in (('d', f), ('i', f + .5)): y, z = T.paso_de(g, .46, .30, .45); pies[l] = (.13, y - .02, z, .9 * (z / .30) + .25 * max(0, y))
    postura(k, (0, .10, .95 + .045 * math.cos(2 * math.tau * f)), -.06, -.28 + .06 * math.cos(2 * math.tau * f), -.04, 0, .12, (.05, .11 * o), .2 * o, pies)
accion('atacar')      # salta y muerde; el golpe llega en el fotograma 3
for k, q in enumerate((
    dict(cad=(0, .22, .86), cuerpo=.10, cuello=.35, cabeza=.05, boca=.25, cola=(-.05, .05)),
    dict(cad=(0, .26, .82), cuerpo=.22, cuello=.45, cabeza=.15, boca=.75, cola=(-.10, .08), brazos=.5),
    dict(cad=(0, -.10, 1.08), cuerpo=.18, cuello=-.05, cabeza=.10, boca=.95, cola=(-.05, 0), brazos=.9, pies={'d': (.17, -.62, .34, -.2), 'i': (.19, .24, .06, .7)}),
    dict(cad=(0, -.30, .92), cuerpo=-.12, cuello=-.75, cabeza=-.25, boca=.10, cola=(.02, -.05), brazos=.3, pies={'d': (.19, -.66, 0, 0), 'i': (.19, .06, .02, .6)}),
    dict(cad=(0, -.28, .90), cuerpo=-.14, cuello=-.80, cabeza=-.30, vira=.28, boca=.02, cola=(.04, -.12), pies={'d': (.19, -.60, 0, 0), 'i': (.19, .06, 0, .4)}),
    dict(cad=(0, -.05, .95), cuerpo=0, cuello=-.15, cabeza=0, boca=.15, cola=(.03, .04)))):
    postura(k, **{'pies': PLANTA, **q})
accion('dano')
for k, (a, b) in enumerate(((.6, .7), (1, .9), (.4, .3))):
    postura(k, (0, .10 + .16 * a, .97 - .05 * a), .16 * a, .35 * a, .30 * a, .35 * a, b, (-.06 * a, -.16 * a), .5 * a, PLANTA)
accion('morir')       # se tambalea y cae de lado
for k, (cae, baja, q) in enumerate((
    (0, 0, dict(cuerpo=.18, cuello=.4, cabeza=.35, boca=.9)), (.35, .10, dict(cuerpo=.12, cuello=.3, cabeza=.3, vira=.3, boca=.9)), (.85, .34, dict(cuerpo=0, cuello=.1, cabeza=.1, vira=.3, boca=.7)),
    (1.30, .72, dict(cuello=-.1, vira=.2, boca=.5)), (1.48, .80, dict(cuello=-.35, cabeza=-.1, vira=.1, boca=.35)), (1.52, .82, dict(cuello=-.45, cabeza=-.15, boca=.25)))):
    G = Matrix.Translation(V((.55 * math.sin(cae) * -.6, 0, -baja))) @ Matrix.Translation(V((0, 0, 1))) @ Matrix.Rotation(cae, 4, 'Y') @ Matrix.Translation(V((0, 0, -1)))
    e = min(1, cae); postura(k, (0, .10, .98), cola=(-.04 * e, .12 * e), brazos=.3 * e, todo=G, **q, pies={'d': (.17, -.20 - .22 * e, .10 * e, .2), 'i': (.19, .14 + .16 * e, .16 * e, .5 * e)})
T.guardar(nombre, 'reposo')
