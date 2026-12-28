"""Los heroes que van montados: su cuerpo y sus posturas. Es el mismo cuerpo robusto de los guerreros, sentado.

Bruk (modelar_triceratops.py -- bruk): casco de cabeza de triceratops, barba rubia, brazaletes dorados y lanza de cuerno.
Ruk (modelar_lobo.py -- ruk): melena y barba castanas, piel de lobo en los hombros, pintura azul y hacha de piedra.
"""
import math
import taller as T
from taller import V, Matrix, FRENTE, ARRIBA, bola, tubo, manguera, cuerno, marco, doblar

MATERIALES = {'jpiel': ('piel', .25, 9), 'rubio': ('rubio', .5, 14), 'azul': ('azul', .5, 9), 'cuero': ('cuero', .5, 10), 'casco': ('malva', .3, 8), 'oro': ('rubio', .1, 5)}
QUIEN, ASIENTO = 'bruk', V((0, .16, 2.28)); CUELLO, HOMBRO, INGLE = V((0, -.03, .66)), V((.36, .02, .56)), V((.19, -.02, .04))
B1, B2, M1, M2 = .35, .33, .47, .47; LADOS = {'d': -1, 'i': 1}
MANOS = {'d': (-.56, -.34, .24), 'i': (.20, -.50, .14)}; PIE = V((.80, -.24, -.50))
X, Z = (lambda a: Matrix.Rotation(-a, 3, 'X')), (lambda a: Matrix.Rotation(a, 3, 'Z'))
lado = lambda v, s: V((v.x * s, v.y, v.z))


def usar(quien, asiento, pie):
    """Cambia de heroe. asiento: el lomo de su montura. pie: donde apoya el pie izquierdo desde el asiento."""
    global QUIEN, ASIENTO, PIE, MATERIALES
    QUIEN, ASIENTO, PIE = quien, V(asiento), V(pie)
    if quien == 'ruk': MATERIALES = {'jpiel': ('piel', .25, 9), 'melena': ('pelo', .6, 14), 'cuero': ('cuero', .5, 10), 'pelaje': ('lobo', .7, 12), 'manto': ('carbon', .6, 12), 'piedra': ('roca', .5, 7)}


def huesos():
    H = {'jinete': (ASIENTO, ARRIBA, FRENTE), 'jcabeza': (ASIENTO + CUELLO, ARRIBA, FRENTE), 'lanza': (ASIENTO + V((-.5, -.4, .4)), ARRIBA, FRENTE)}
    for l, s in LADOS.items():
        h, i = ASIENTO + lado(HOMBRO, s), ASIENTO + lado(INGLE, s)
        for n, p in (('brazo_', h), ('antebrazo_', h - ARRIBA * B1), ('jmuslo_', i), ('jpierna_', i - ARRIBA * M1)): H[n + l] = (p, -ARRIBA, FRENTE)
    return H


def modelar():
    o = ASIENTO; j = lambda x, y, z: o + V((x, y, z)); ruk = QUIEN == 'ruk'
    bola(j(0, 0, .06), (.27, .23, .17), 'cuero', 'jinete'); bola(j(0, -.02, .24), (.26, .21, .22), 'jpiel', 'jinete'); bola(j(0, 0, .44), (.38, .25, .23), 'jpiel', 'jinete')
    (vestir_ruk if ruk else vestir_bruk)(j)
    for l, s in LADOS.items():
        h, i = o + lado(HOMBRO, s), o + lado(INGLE, s); c, r = h - ARRIBA * B1, i - ARRIBA * M1
        bola(h, (.155,) * 3, 'jpiel', 'brazo_' + l, detalle=2); tubo(h, c, .13, .105, 'jpiel', 'brazo_' + l); bola(c, (.105,) * 3, 'jpiel', 'brazo_' + l, detalle=2)
        tubo(c, c - ARRIBA * B2, .115, .08, 'jpiel', 'antebrazo_' + l); bola(c - ARRIBA * (B2 + .06), (.10,) * 3, 'jpiel', 'antebrazo_' + l, detalle=2); tubo(c - ARRIBA * .08, c - ARRIBA * .25, .13, .115, 'azul' if ruk else 'oro', 'antebrazo_' + l)
        tubo(i, r, .15, .115, 'cuero', 'jmuslo_' + l); bola(r, (.115,) * 3, 'jpiel', 'jmuslo_' + l, detalle=2)
        tubo(r, r - ARRIBA * M2, .12, .10, 'pelaje' if ruk else 'hueso', 'jpierna_' + l); bola(r - ARRIBA * M2 + V((0, -.10, -.02)), (.10, .18, .08), 'cuero', 'jpierna_' + l, detalle=2)
    p = o + V((-.5, -.4, .4)); z = lambda d: p + ARRIBA * d
    if ruk:                                                     # hacha de piedra con plumas azules
        tubo(z(-.30), z(.72), .040, .045, 'cuero', 'lanza', 7); tubo(z(.46), z(.62), .075, .075, 'azul', 'lanza', 7)
        T.malla([z(d) + V((x, -y, 0)) for x in (-1, 1) for d, y, x in ((.48, -.16, .05 * x), (.62, -.16, .05 * x), (.76, .34, .012 * x), (.54, .42, .012 * x), (.32, .32, .012 * x))],
                [(0, 1, 2, 3, 4), (5, 6, 7, 8, 9)] + [(k, (k + 1) % 5, 5 + (k + 1) % 5, 5 + k) for k in range(5)], 'piedra', 'lanza', False)
        for s in (-1, 1): cuerno([z(-.22) + V((.03 * s, 0, 0)), z(-.38) + V((.08 * s, .02, 0)), z(-.54) + V((.07 * s, .03, 0))], .05, 'azul', 'lanza', 5)
        return
    tubo(z(-.80), z(1.05), .045, .045, 'cuero', 'lanza', 7); tubo(z(.80), z(1.02), .08, .08, 'oro', 'lanza', 7); cuerno([z(1.0), z(1.35), z(1.75)], .13, 'hueso', 'lanza', 8)
    for s in (-1, 1): cuerno([z(.84) + V((.05 * s, 0, 0)), z(.62) + V((.13 * s, .03, 0)), z(.40) + V((.11 * s, .05, 0))], .06, 'azul', 'lanza', 5)


def vestir_ruk(j):
    bola(j(0, .05, .59), (.43, .25, .13), 'pelaje', 'jinete', rugoso=.06)
    for k in range(11):                                         # manto de piel de lobo, con el borde a mechones
        a = math.radians(-100 + k * 20); x, y = math.sin(a) * .36, math.cos(a) * .20 + .05
        manguera([(j(x, y, .62), .10), (j(x * 1.18, y * 1.35 + .03, .26 - (k % 2) * .08), .075), (j(x * 1.20, y * 1.45 + .04, .08 - (k % 2) * .08), .01)], 'pelaje' if k % 2 else 'manto', 'jinete', 6)
    for s in (-1, 1):
        for y in (.12, 0, -.12): cuerno([j(.36 * s, y, .68), j(.50 * s, y * 1.4, .64), j(.56 * s, y * 1.6, .50)], .10, 'pelaje', 'jinete', 6)
    for k in range(7):                                          # collar de colmillos
        x = (k - 3) * .065; p = j(x, -.235 + abs(x) * .25, .52 + abs(x) * .35); cuerno([p, p + V((0, -.03, -.10))], .032, 'hueso', 'jinete', 5)
    bola(j(0, -.12, .82), (.145, .155, .165), 'jpiel', 'jcabeza'); bola(j(0, -.27, .80), (.036, .05, .042), 'jpiel', 'jcabeza')
    for s in (-1, 1): bola(j(.065 * s, -.255, .868), (.058, .035, .020), 'melena', 'jcabeza', (0, .25 * s, 0), 2)
    bola(j(0, -.20, .695), (.135, .11, .12), 'melena', 'jcabeza')      # barba
    for s in (-1, 0, 1): cuerno([j(.06 * s, -.25, .67), j(.07 * s, -.28, .56), j(.05 * s, -.27, .44 + .05 * abs(s))], .08, 'melena', 'jcabeza', 7)
    bola(j(0, -.06, .92), (.175, .185, .13), 'melena', 'jcabeza')      # melena larga
    for k in range(9):
        a = math.radians(-112 + k * 28); x, y = math.sin(a), math.cos(a); cuerno([j(x * .14, y * .13 - .05, .92), j(x * .20, y * .18 - .03, .74), j(x * .21, y * .21, .52 - .05 * (k % 2))], .085, 'melena', 'jcabeza', 6)
    for y in (0, 1): manguera([(j(.085, -.262 + y * .008, .800 - y * .035), .009), (j(.135, -.205 + y * .008, .815 - y * .035), .009)], 'azul', 'jcabeza', 5)      # pintura
    manguera([(j(.17 * math.sin(math.radians(t)), -.06 - .185 * math.cos(math.radians(t)), .925), .022) for t in range(-180, 181, 30)], 'cuero', 'jcabeza', 6)      # cinta con dos plumas
    for d, x in ((0, .0), (1, .06)): cuerno([j(.15, .04 + d * .05, .93), j(.23 + x, .12 + d * .06, 1.08), j(.27 + x, .20 + d * .08, 1.26 - d * .08)], .045, 'azul', 'jcabeza', 5)


def vestir_bruk(j):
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


def postura(lleva, B, S, todo=Matrix(), inclina=.08, vuelta=0, mirada=0, manos=MANOS, lanza=(-.10, -.25, 1), filo=(0, -1, .01), suelto=None):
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
        if l == 'd': P['lanza'] = marco(t + (t - r).normalized() * .07, S @ V(lanza), S @ V(filo))
        a, m = s0 + S @ lado(INGLE, s), s0 + (S if suelto else B) @ lado(PIE, s); r, t = doblar(a, m, M1, M2, S @ V((.5 * s, -.8, .5)))
        P['jmuslo_' + l], P['jpierna_' + l] = marco(a, r - a, S @ FRENTE), marco(r, t - r, S @ FRENTE)
    return P
