"""Modela lo que se hace con la madera: la choza de los lenadores, la muralla, su puerta y la torreta.

    blender --background --factory-startup --python modelar_madera.py

Crea choza_madera.blend, muralla.blend, torreta.blend, torreta_2.blend, torreta_3.blend y puerta.blend. Solo se ven desde un lado. La muralla es un trozo de 2 x 2 m con un poste en
el centro y cuatro brazos. Sus 16 primeros fotogramas son las 16 formas de juntarse con las de al lado: este 1, oeste 2, sur 4 y norte 8.
Los otros 16, lo mismo sin poste: los sitios de en medio de un trozo, que ocupa cuatro.
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T
from taller import V, FRENTE, ARRIBA, bola, tubo, manguera, cuerno, malla, marco, accion, poner

MATERIALES = {'madera': ('cuero', .6, 7), 'corte': ('sendero', .3, 6), 'piedra': ('roca', .5, 4), 'hueso': ('hueso', .15, 6), 'azul': ('azul', .4, 8),
              'cuero': ('cuero', .35, 5), 'piel': ('sendero', .45, 4), 'oscuro': ('pelo', .5, 6)}
def limpio(semilla):
    T.piezas.clear(); T.REPOSO.clear(); T.MATS.clear(); T.empezar(MATERIALES, semilla)
def estaca(p, alto, r, hueso='fijo', mat='madera'):
    p = V(p); manguera([(p, r), (p + ARRIBA * (alto - .42), r * .94), (p + ARRIBA * alto, .02)], mat, hueso, 7)
def tronco(a, b, r, hueso='fijo'):
    """Con los dos cortes claros, para que se vea que esta talado."""
    a, b = V(a), V(b); d = (b - a).normalized(); tubo(a, b, r, r, 'madera', hueso, 9)
    for p, s in ((a, -1), (b, 1)): tubo(p, p + d * .03 * s, r * .78, r * .72, 'corte', hueso, 9)
def atadura(a, b, r, hueso='fijo'): tubo(a, b, r, r, 'cuero', hueso, 8)

# ---- La choza de los lenadores ----
limpio(5)
T.esqueleto({'fijo': ((0, 0, 0), FRENTE, ARRIBA), 'tela': ((1.42, .35, 2.45), V((1, 0, 0)), FRENTE)})
for k in range(5):                                           # paredes de troncos tumbados
    z = .16 + k * .27
    for s in (-1, 1): tronco((s * 1.12, -.72 + .05 * (k % 2), z), (s * 1.12, 1.12, z), .15)
    tronco((-1.28, .98, z), (1.28, .98, z), .15)
    if k < 5:
        for s in (-1, 1): tronco((s * 1.30, -.62, z + .02), (s * .46, -.62, z + .02), .14)
malla([V((-.5, -.55, 0)), V((.5, -.55, 0)), V((.5, -.55, 1.5)), V((-.5, -.55, 1.5))], [(0, 1, 2, 3)], 'oscuro', 'fijo', False)
malla([V((-1.2, -.60, 1.4)), V((1.2, -.60, 1.4)), V((0, -.60, 2.45))], [(0, 1, 2)], 'oscuro', 'fijo', False)
cumbre = 2.62
for s in (-1, 1):                                            # tejado a dos aguas, de cortezas y pieles
    for k in range(5):
        y0, y1 = -.98 + k * .47, -.98 + (k + 1) * .47 + .05; m = ('madera', 'piel', 'cuero', 'piel', 'madera')[k]; sube = .05 * (k % 2)
        malla([V((0, y0, cumbre + sube)), V((0, y1, cumbre + sube)), V((s * 1.58, y1, 1.16 + sube)), V((s * 1.58, y0, 1.16 + sube))], [(0, 1, 2, 3)], m, 'fijo', False)
    tubo((s * 1.66, -1.00, 1.10), (-s * .22, -1.00, cumbre + .24), .085, .07, 'madera', 'fijo', 7)
tubo((0, -1.12, cumbre + .02), (0, 1.42, cumbre + .02), .09, .08, 'madera', 'fijo', 7)
atadura((0, -1.06, cumbre - .10), (0, -1.06, cumbre + .14), .15)
for s in (-1, 1): cuerno([V((s * .10, -1.08, 2.70)), V((s * .42, -1.10, 2.86)), V((s * .56, -1.12, 3.16))], .085, 'hueso', 'fijo', 7)
# Lena apilada a la izquierda, tocon con el hacha a la derecha y el estandarte
for fila, n in ((0, 4), (1, 3), (2, 2)):
    for k in range(n): x = -1.92 + (k + fila * .5) * .31; tronco((x, -1.86, .16 + fila * .27), (x, -1.02, .16 + fila * .27), .155)
t = V((1.12, -1.55, 0)); tubo(t, t + ARRIBA * .42, .34, .30, 'madera', 'fijo', 10); tubo(t + ARRIBA * .42, t + ARRIBA * .45, .27, .26, 'corte', 'fijo', 10)
tubo(t + V((-.02, 0, .50)), t + V((.52, -.10, 1.18)), .05, .055, 'madera', 'fijo', 7); bola(t + V((.02, -.02, .56)), (.20, .10, .13), 'piedra', 'fijo', (0, .7, 0), 2, .05, False); atadura(t + V((.04, 0, .56)), t + V((.12, -.02, .68)), .09)
for x, y in ((.42, -1.72), (.66, -1.34), (1.62, -1.62)): malla([t * 0 + V((x, y, .03)), V((x + .20, y + .05, .03)), V((x + .16, y + .15, .06)), V((x - .02, y + .09, .05))], [(0, 1, 2, 3)], 'corte', 'fijo', False)
p = V((1.40, .35, 0)); tubo(p, p + ARRIBA * 2.75, .07, .05, 'madera', 'fijo', 7); bola(p + ARRIBA * 2.82, (.11, .13, .11), 'hueso', 'fijo', detalle=2)
malla([p + V((x, -.06, z)) for z in (2.60, 1.92) for x in (.04, .34, .62)] + [p + V((.20, -.06, 1.70)), p + V((.50, -.06, 1.74))], [(0, 1, 4, 3), (1, 2, 5, 4), (3, 4, 6), (4, 5, 7)], 'azul', 'tela')
T.unir('choza'); accion('reposo')
for k in range(4):
    o = math.sin(k * math.tau / 4); poner(k, {'tela': marco((1.42, .35, 2.45), V((1, .22 * o, -.05 * o)), FRENTE)})
T.guardar('choza_madera', 'reposo')

# ---- Un trozo de muralla ----
limpio(7)
BRAZOS = {'e': V((1, 0, 0)), 'o': V((-1, 0, 0)), 's': V((0, -1, 0)), 'n': V((0, 1, 0))}      # en el orden de sus bits
T.esqueleto({h: ((0, 0, 0), FRENTE, ARRIBA) for h in ('fijo', 'medio', *BRAZOS)})
estaca((0, 0, 0), 2.10, .17, 'medio')
estaca((0, 0, 0), 2.45, .22); atadura((0, 0, 1.32), (0, 0, 1.58), .26); manguera([((0, 0, 1.74), .245), ((0, 0, 1.92), .24)], 'azul', 'fijo', 8)
for k in range(5): a = k * math.tau / 5 + .5; bola((math.cos(a) * .30, math.sin(a) * .30, .08), (.17, .15, .13), 'piedra', 'fijo', (0, 0, a), 1, .05, False)
for b, d in BRAZOS.items():
    for k, lejos in enumerate((.36, .68, 1.0) if b in 'en' else (.36, .68)):      # la estaca de la junta es de uno solo
        # Hacia el fondo solo se ve de canto: van de dos en dos, para que no quede flaca.
        for x in (0,) if d.x else (-.17, .17):
            estaca(d * lejos + V((x, 0, 0)), (2.02, 2.24, 2.06)[k] + random.uniform(-.06, .06), .158, b, ('piel', 'corte', 'madera')[k])
    for z in (.72, 1.42):
        for lado in (V((0, -.17, 0)),) if d.x else (V((-.34, 0, 0)), V((.34, 0, 0))): tubo(lado + ARRIBA * z, lado + d * 1.02 + ARRIBA * (z + .03), .07, .07, 'madera', b, 6)
    q = d * .68 + ARRIBA * 1.44; atadura(q - ARRIBA * .10, q + ARRIBA * .10, .20, b)
T.unir('muralla'); accion('reposo')
for k in range(32):
    hay = k % 16 or 3                                             # suelta, de este a oeste
    poner(k, {}, escalas={'medio' if k < 16 else 'fijo': (.001,) * 3} | {b: (1, 1, 1) if hay >> i & 1 else (.001,) * 3 for i, b in enumerate(BRAZOS)})
T.guardar('muralla', 'reposo')

# ---- La torreta y sus dos mejoras ----
def torreta(nombre, nivel):
    limpio(9)
    Z = (2.35, 2.55, 3.05)[nivel - 1]; sube = Z - 2.35
    T.esqueleto({'fijo': ((0, 0, 0), FRENTE, ARRIBA), 'tela': ((.06, 0, 4.62 + sube), V((1, 0, 0)), FRENTE)})
    for x in (-1, 1):
        for y in (-1, 1):
            tubo((x * .86, y * .80, 0), (x * .66, y * .62, Z + .1), .13, .11, 'madera', 'fijo', 8); bola((x * .88, y * .82, .08), (.23, .20, .15), 'piedra', 'fijo', (0, 0, x + y), 1, .05, False)
            tubo((x * .66, y * .62, Z), (x * .60, y * .56, 3.75 + sube), .075, .06, 'madera', 'fijo', 7)
    for s in (-1, 1):                                            # aspas
        tubo((s * .82, -.80, .35), (-s * .70, -.66, 1.85), .06, .06, 'madera', 'fijo', 6); tubo((.80, s * .74, .35), (.68, -s * .62, 1.85), .06, .06, 'madera', 'fijo', 6); tubo((-.80, s * .74, .35), (-.68, -s * .62, 1.85), .06, .06, 'madera', 'fijo', 6)
    for k in range(6): y = -.80 + k * .32; tronco((-.96, y, Z + .08), (.96, y, Z + .08), .125)
    for k in range(7):                                           # parapeto
        x = -.84 + k * .28; estaca((x, -.86, Z + .05), .74 + .07 * (k % 2), .125, 'fijo', ('madera', 'corte')[k % 2])
    for s in (-1, 1):
        for k in range(5): estaca((s * .90, -.58 + k * .30, Z + .05), .72 + .07 * (k % 2), .12)
    tubo((-.98, -.98, Z + .40), (.98, -.98, Z + .40), .055, .055, 'cuero', 'fijo', 6)
    malla([V((-.64, -.50, Z + .2)), V((.64, -.50, Z + .2)), V((.64, -.50, 3.75 + sube)), V((-.64, -.50, 3.75 + sube))], [(0, 1, 2, 3)], 'oscuro', 'fijo', False)
    punta = V((0, 0, 4.50 + sube)); alero = [V((x * 1.00, y * .98, 3.55 + sube)) for x, y in ((-1, -1), (0, -1.06), (1, -1), (1.06, 0), (1, 1), (0, 1.06), (-1, 1), (-1.06, 0))]
    for k in range(8): malla([alero[k], alero[(k + 1) % 8], punta], [(0, 1, 2)], 'piel' if k % 2 else 'cuero', 'fijo', False)
    tubo(punta - ARRIBA * .2, punta + ARRIBA * .42, .06, .04, 'madera', 'fijo', 7)
    malla([punta + V((x, -.05, z)) for z in (.36, .06) for x in (.03, .30, .58)], [(0, 1, 4, 3), (1, 2, 5, 4)], 'azul', 'tela')
    c = V((0, -1.16, Z + .62))                                   # el gran arco de hueso, que asoma por delante
    for s in (-1, 1): cuerno([c, c + V((s * .36, .02, .13)), c + V((s * .72, .10, .10)), c + V((s * .96, .22, -.10))], .105, 'hueso', 'fijo', 8)
    atadura(c + V((-.11, 0, 0)), c + V((.11, 0, 0)), .13); tubo(c + V((0, .42, .10)), c + V((0, -.40, -.05)), .045, .04, 'madera', 'fijo', 6); bola(c + V((0, -.46, -.06)), (.07, .16, .07), 'piedra', 'fijo', detalle=1, suave=False)
    for x in (-.17, .17): tubo((x, -1.42, 0), (x, -.92, Z), .045, .045, 'madera', 'fijo', 6)
    for k in range(6): f = (k + .6) / 6.4; tubo((-.22, -1.42 + .5 * f, Z * f), (.22, -1.42 + .5 * f, Z * f), .04, .04, 'madera', 'fijo', 6)
    if nivel > 1:                                            # zocalo de piedra y pieles en el parapeto
        for k in range(14):
            a = k * math.tau / 14 + .2; bola((math.cos(a) * 1.02, math.sin(a) * .96, .16), (.30, .26, .24), 'piedra', 'fijo', (0, 0, a), 1, .05, False)
        for k in range(9):
            a = k * math.tau / 9; bola((math.cos(a) * .92, math.sin(a) * .86, .50), (.24, .21, .20), 'piedra', 'fijo', (0, 0, a), 1, .05, False)
        for x in (-.60, .60):
            malla([V((x - .30, -1.02, Z + .66)), V((x + .30, -1.02, Z + .66)), V((x + .26, -1.05, Z - .10)), V((x + .04, -1.05, Z - .26)), V((x - .24, -1.05, Z - .08))], [(0, 1, 2, 3, 4)], 'piel', 'fijo', False)
            manguera([((x - .30, -1.06, Z + .52), .05), ((x + .30, -1.06, Z + .52), .05)], 'azul', 'fijo', 6)
        for x in (-1, 1): atadura((x * .74, -.70, 1.42), (x * .72, -.68, 1.66), .17)
    if nivel > 2:                                            # colmillos de mamut, segundo arco y calavera en lo alto
        for s in (-1, 1):
            cuerno([V((s * .98, -.95, .30)), V((s * 1.52, -1.10, .95)), V((s * 1.60, -1.10, 1.75)), V((s * 1.22, -1.05, 2.45))], .16, 'hueso', 'fijo', 9)
            atadura((s * 1.00, -.96, .34), (s * 1.22, -1.02, .58), .21)
            cuerno([V((s * .92, -.90, 3.62 + sube)), V((s * 1.24, -1.00, 3.78 + sube)), V((s * 1.34, -1.02, 4.12 + sube))], .10, 'hueso', 'fijo', 7)
        c = V((0, -1.24, Z + .26))
        for s in (-1, 1): cuerno([c, c + V((s * .40, .02, -.10)), c + V((s * .82, .10, -.04)), c + V((s * 1.10, .22, .16))], .115, 'hueso', 'fijo', 8)
        atadura(c + V((-.11, 0, 0)), c + V((.11, 0, 0)), .14); tubo(c + V((0, .42, .08)), c + V((0, -.44, -.05)), .05, .045, 'madera', 'fijo', 6); bola(c + V((0, -.50, -.06)), (.08, .18, .08), 'piedra', 'fijo', detalle=1, suave=False)
    T.unir(nombre); accion('reposo')
    for k in range(4):
        o = math.sin(k * math.tau / 4); poner(k, {'tela': marco((.06, 0, 4.62 + sube), V((1, .25 * o, -.06 * o)), FRENTE)})
    T.guardar(nombre, 'reposo')
for nivel in 1, 2, 3: torreta('torreta' + ('' if nivel == 1 else f'_{nivel}'), nivel)

# ---- La puerta de la muralla: ocupa dos trozos ----
# Fotogramas: 0 cerrada, 1 a medias y 2 abierta, de este a oeste; 3, 4 y 5, lo mismo de norte a sur.
limpio(11)
LADOS = {'h': V((1, 0, 0)), 'v': V((0, 1, 0))}
HOJAS = {b + s: (d * (n * 1.58), d * -n) for b, d in LADOS.items() for s, n in (('1', -1), ('2', 1))}      # bisagra y hacia donde cierra
T.esqueleto({'fijo': ((0, 0, 0), FRENTE, ARRIBA), **{b: ((0, 0, 0), FRENTE, ARRIBA) for b in LADOS}, **{b: (tuple(p), d, ARRIBA) for b, (p, d) in HOJAS.items()}})
for b, d in LADOS.items():
    for n in (-1, 1):
        p = d * (n * 1.76); estaca(p, 3.25, .23, b); atadura(p + ARRIBA * 2.62, p + ARRIBA * 2.94, .28, b)
        manguera([(p + ARRIBA * 2.12, .255), (p + ARRIBA * 2.34, .25)], 'azul', b, 8)
        for k in range(5): a = k * math.tau / 5 + .5; bola(p + V((math.cos(a) * .30, math.sin(a) * .30, .08)), (.17, .15, .13), 'piedra', b, (0, 0, a), 1, .05, False)
    tronco(d * -2.0 + ARRIBA * 2.78, d * 2.0 + ARRIBA * 2.78, .13, b)
    c = V((0, -.14, 2.86)) if d.x else V((-.14, 0, 2.86))                # unos cuernos en el dintel
    for n in (-1, 1): cuerno([c + d * (n * .08), c + d * (n * .40) + ARRIBA * .12, c + d * (n * .56) + ARRIBA * .42], .085, 'hueso', b, 7)
for b, (p, d) in HOJAS.items():
    canto = V((0, -1, 0)) if d.x else V((1, 0, 0))
    for k in range(5): q = p + d * (.16 + k * .30); estaca(q + ARRIBA * .06, 2.12 + .08 * (k % 2), .135, b, ('corte', 'piel')[k % 2])
    for z in (.55, 1.55):
        for n in (-1, 1): q = canto * (.15 * n) + ARRIBA * z; tubo(p + q, p + d * 1.46 + q, .06, .06, 'madera', b, 6)
T.unir('puerta'); accion('reposo')
for k in range(6):
    eje = 'hv'[k // 3]; giro = (k % 3) * .72; hacia = V((0, 1, 0)) if eje == 'h' else V((1, 0, 0)); posturas, escalas = {}, {}
    for b, (p, d) in HOJAS.items():
        if b[0] == eje: posturas[b] = marco(tuple(p), d * math.cos(giro) + hacia * math.sin(giro), ARRIBA)
        else: posturas[b] = marco(tuple(LADOS[eje] * 1.76 + ARRIBA * .5), d, ARRIBA)      # escondida dentro de un poste
        escalas[b] = (1, 1, 1) if b[0] == eje else (.001,) * 3
    for b in LADOS: escalas[b] = (1, 1, 1) if b == eje else (.001,) * 3
    poner(k, posturas, escalas=escalas)
T.guardar('puerta', 'reposo')
