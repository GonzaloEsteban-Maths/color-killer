"""Bruk, el jinete de dinosaurios: su cuerpo y sus posturas, para montarlo sobre el triceratops.

Lo usa modelar_triceratops.py cuando se le pide "bruk". Es el mismo cuerpo robusto de los guerreros, sentado, con casco de
cabeza de triceratops, barba rubia, brazaletes dorados y una lanza con punta de cuerno.
"""
import math
import taller as T
from taller import V, Matrix, FRENTE, ARRIBA, bola, tubo, manguera, cuerno, marco, doblar

MATERIALES = {'jpiel': ('piel', .25, 9), 'rubio': ('rubio', .5, 14), 'azul': ('azul', .5, 9), 'cuero': ('cuero', .5, 10), 'casco': ('malva', .3, 8), 'oro': ('rubio', .1, 5)}
ASIENTO = V((0, .16, 2.28)); CUELLO, HOMBRO, INGLE = V((0, -.03, .66)), V((.36, .02, .56)), V((.19, -.02, .04))
B1, B2, M1, M2 = .35, .33, .47, .47; LADOS = {'d': -1, 'i': 1}
MANOS = {'d': (-.56, -.34, .24), 'i': (.20, -.50, .14)}; PIE = V((.80, -.24, -.50))
X, Z = (lambda a: Matrix.Rotation(-a, 3, 'X')), (lambda a: Matrix.Rotation(a, 3, 'Z'))
lado = lambda v, s: V((v.x * s, v.y, v.z))


def huesos():
    H = {'jinete': (ASIENTO, ARRIBA, FRENTE), 'jcabeza': (ASIENTO + CUELLO, ARRIBA, FRENTE), 'lanza': (ASIENTO + V((-.5, -.4, .4)), ARRIBA, FRENTE)}
    for l, s in LADOS.items():
        h, i = ASIENTO + lado(HOMBRO, s), ASIENTO + lado(INGLE, s)
        for n, p in (('brazo_', h), ('antebrazo_', h - ARRIBA * B1), ('jmuslo_', i), ('jpierna_', i - ARRIBA * M1)): H[n + l] = (p, -ARRIBA, FRENTE)
    return H


def modelar():
    o = ASIENTO; j = lambda x, y, z: o + V((x, y, z))
    bola(j(0, 0, .06), (.27, .23, .17), 'cuero', 'jinete'); bola(j(0, -.02, .24), (.26, .21, .22), 'jpiel', 'jinete'); bola(j(0, 0, .44), (.38, .25, .23), 'jpiel', 'jinete')
    bola(j(0, .07, .59), (.40, .22, .12), 'azul', 'jinete', rugoso=.05)
    for k in range(9):                                          # capa azul corta
        a = math.radians(-92 + k * 23); x, y = math.sin(a) * .35, math.cos(a) * .19 + .06
        manguera([(j(x, y, .60), .085), (j(x * 1.15, y * 1.35 + .03, .18 - (k % 2) * .07), .035)], 'azul', 'jinete', 6)
    for s in (-1, 1):                                           # hombreras: placas con puas de su montura
        bola(j(.36 * s, .02, .65), (.20, .20, .12), 'casco', 'jinete', (0, .4 * s, 0), 2)
        for y in (.10, -.08): cuerno([j(.42 * s, y, .70), j(.56 * s, y * 1.3, .86)], .06, 'hueso', 'jinete', 6)
    bola(j(0, -.12, .82), (.145, .155, .165), 'jpiel', 'jcabeza'); bola(j(0, -.26, .80), (.04, .05, .045), 'jpiel', 'jcabeza'); bola(j(0, -.235, .865), (.12, .05, .03), 'rubio', 'jcabeza')
    bola(j(0, -.20, .70), (.14, .11, .13), 'rubio', 'jcabeza')
    for s in (-1, 0, 1): cuerno([j(.06 * s, -.25, .68), j(.08 * s, -.29, .54), j(.07 * s, -.28, .36 + .06 * abs(s))], .085, 'rubio', 'jcabeza', 7)
    for s in (-1, 1): tubo(j(.065 * s, -.29, .50), j(.065 * s, -.29, .46), .05, .05, 'azul', 'jcabeza', 7)
    # Casco: la cabeza de un triceratops, con gola y tres cuernos
    bola(j(0, -.05, .93), (.19, .19, .13), 'casco', 'jcabeza'); bola(j(0, -.25, .95), (.09, .13, .06), 'casco', 'jcabeza', (.25, 0, 0), 2)
    bola(j(0, .10, .98), (.31, .055, .27), 'casco', 'jcabeza', (-.45, 0, 0)); bola(j(0, .065, .98), (.23, .05, .19), 'azul', 'jcabeza', (-.45, 0, 0))
    for k in range(7):
        a = math.radians(-6 + k * 32); x, z = math.cos(a), math.sin(a); p = j(x * .29, .11 + z * .11, .98 + z * .23); cuerno([p, p + V((x * .11, .04, z * .11))], .055, 'hueso', 'jcabeza', 5)
    for s in (-1, 1): cuerno([j(.11 * s, -.12, 1.01), j(.17 * s, -.26, 1.14), j(.19 * s, -.44, 1.20)], .06, 'hueso', 'jcabeza', 7)
    cuerno([j(0, -.32, .98), j(0, -.38, 1.10)], .045, 'hueso', 'jcabeza', 6)
    for l, s in LADOS.items():
        h, i = o + lado(HOMBRO, s), o + lado(INGLE, s); c, r = h - ARRIBA * B1, i - ARRIBA * M1
        bola(h, (.155,) * 3, 'jpiel', 'brazo_' + l, detalle=2); tubo(h, c, .13, .105, 'jpiel', 'brazo_' + l); bola(c, (.105,) * 3, 'jpiel', 'brazo_' + l, detalle=2)
        tubo(c, c - ARRIBA * B2, .115, .08, 'jpiel', 'antebrazo_' + l); bola(c - ARRIBA * (B2 + .06), (.10,) * 3, 'jpiel', 'antebrazo_' + l, detalle=2); tubo(c - ARRIBA * .08, c - ARRIBA * .25, .13, .115, 'oro', 'antebrazo_' + l)
        tubo(i, r, .15, .115, 'cuero', 'jmuslo_' + l); bola(r, (.115,) * 3, 'jpiel', 'jmuslo_' + l, detalle=2)
        tubo(r, r - ARRIBA * M2, .12, .10, 'hueso', 'jpierna_' + l); bola(r - ARRIBA * M2 + V((0, -.10, -.02)), (.10, .18, .08), 'cuero', 'jpierna_' + l, detalle=2)
    p = o + V((-.5, -.4, .4)); z = lambda d: p + ARRIBA * d
    tubo(z(-.80), z(1.05), .045, .045, 'cuero', 'lanza', 7); tubo(z(.80), z(1.02), .08, .08, 'oro', 'lanza', 7); cuerno([z(1.0), z(1.35), z(1.75)], .13, 'hueso', 'lanza', 8)
    for s in (-1, 1): cuerno([z(.84) + V((.05 * s, 0, 0)), z(.62) + V((.13 * s, .03, 0)), z(.40) + V((.11 * s, .05, 0))], .06, 'azul', 'lanza', 5)


def postura(lleva, B, S, todo=Matrix(), inclina=.08, vuelta=0, mirada=0, manos=MANOS, lanza=(-.10, -.25, 1), suelto=None):
    """lleva: pasa un punto del cuerpo de la montura a donde esta ahora. B y S: giro de la montura y del asiento.
    suelto: matriz del jinete en el mundo cuando ya no va montado."""
    P = {}
    if suelto: M = todo.inverted() @ suelto; s0, S = M.to_translation(), M.to_3x3()
    else: s0 = lleva(ASIENTO)
    G = S @ Z(vuelta) @ X(-inclina); g = lambda v: s0 + G @ V(v)
    P['jinete'] = marco(s0, G @ ARRIBA, G @ FRENTE); W = G @ X(inclina) @ Z(mirada); P['jcabeza'] = marco(g(CUELLO), W @ ARRIBA, W @ FRENTE)
    for l, s in LADOS.items():
        a = g(lado(HOMBRO, s)); m = s0 + S @ V(manos[l]); r, t = doblar(a, m, B1, B2, S @ V((.8 * s, .6, -.5)))
        P['brazo_' + l], P['antebrazo_' + l] = marco(a, r - a, S @ FRENTE), marco(r, t - r, S @ FRENTE)
        if l == 'd': P['lanza'] = marco(t + (t - r).normalized() * .07, S @ V(lanza), S @ V((0, -1, .01)))
        a, m = s0 + S @ lado(INGLE, s), s0 + (S if suelto else B) @ lado(PIE, s); r, t = doblar(a, m, M1, M2, S @ V((.5 * s, -.8, .5)))
        P['jmuslo_' + l], P['jpierna_' + l] = marco(a, r - a, S @ FRENTE), marco(r, t - r, S @ FRENTE)
    return P
