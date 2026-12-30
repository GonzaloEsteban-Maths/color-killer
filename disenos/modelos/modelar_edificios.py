"""Modela la gran hoguera y el campamento de los guerreros. Crea hoguera.blend y campamento_guerreros.blend.

    blender --background --factory-startup --python modelar_edificios.py

Solo se ven desde un lado. La hoguera tiene tres estados (fuerte, debil y apagada) y la llamarada al disparar (atacar y atacar_debil).
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T
from taller import V, Matrix, FRENTE, ARRIBA, bola, tubo, manguera, cuerno, malla, marco, accion, poner

MATERIALES = {'piedra': ('roca', .5, 4), 'madera': ('cuero', .6, 7), 'hueso': ('hueso', .15, 6), 'azul': ('azul', .4, 8), 'cuero': ('cuero', .35, 5), 'piel': ('sendero', .45, 4),
              'ceniza': ('pelo', .5, 6), 'fuera': ('fuego', 0, 1, .15), 'medio': ('fuego', 0, 1, .45), 'dentro': ('fuego', 0, 1, .95), 'brasa': ('fuego', 0, 1, .45)}
giro = lambda a, r, z=0: V((math.sin(a) * r, -math.cos(a) * r, z))      # a = 0 es delante, hacia la camara
def limpio():
    T.piezas.clear(); T.REPOSO.clear(); T.MATS.clear(); T.empezar(MATERIALES)
def colmillo(base, hacia, alto, r, hueso='fijo'):
    """Colmillo de mamut clavado en el suelo, que se curva hacia un punto."""
    d = V((hacia[0], hacia[1], 0)); cuerno([base, base + V((0, 0, alto * .45)) - d * .16, base + V((0, 0, alto * .82)) + d * .10, base + V((0, 0, alto)) + d * .62], r, 'hueso', hueso, 9)
def atadura(p, r, hueso='fijo'): manguera([(p - ARRIBA * .07, r), (p + ARRIBA * .07, r)], 'cuero', hueso, 8)

# ---- La gran hoguera: base del poblado y su defensa ----
limpio()
LLAMAS = [(0, .10, 1.0, 2.5), (-.50, -.05, .72, 1.7), (.52, 0, .74, 1.8), (-.22, -.42, .62, 1.35), (.28, -.45, .60, 1.25), (0, .5, .8, 1.9)]
T.esqueleto({'fijo': ((0, 0, 0), FRENTE, ARRIBA), 'brasas': ((0, 0, .4), FRENTE, ARRIBA), **{f'llama{i}': ((x, y, .75), ARRIBA, FRENTE) for i, (x, y, _, _) in enumerate(LLAMAS)}})
for k in range(17):      # dos anillos de piedras
    a = k * math.tau / 17; bola(giro(a, 1.72, .22), (random.uniform(.30, .40), random.uniform(.26, .34), random.uniform(.30, .42)), 'piedra', 'fijo', (0, 0, a), 2, .06, False)
for k in range(12):
    a = k * math.tau / 12 + .2; bola(giro(a, 1.28, .52), (.32, .27, random.uniform(.26, .34)), 'piedra', 'fijo', (0, 0, a), 2, .06, False)
manguera([((0, 0, .1), 1.45), ((0, 0, .55), 1.15)], 'ceniza', 'fijo', 20)
for k in range(11): bola(giro(k * 2.4, .25 + .07 * k, .60), (.15, .14, .09), 'brasa', 'brasas', detalle=1)
for k in range(9):       # troncos en cono
    a = k * math.tau / 9 + .15; tubo(giro(a, 1.02, .42), giro(a + .25, .20, 1.55), .13, .085, 'madera', 'fijo', 8)
for a in (.72, math.pi - .72, math.pi + .72, -.72):      # colmillos que rodean el fuego
    p = giro(a, 2.45); colmillo(p, -p.normalized(), 2.3, .22); bola(p + V((0, 0, .08)), (.38, .34, .22), 'piedra', 'fijo', detalle=2, rugoso=.07, suave=False); manguera([(p + V((0, 0, .50)) + p.normalized() * .06, .235), (p + V((0, 0, .72)) + p.normalized() * .10, .225)], 'azul', 'fijo', 9)
for a in (math.pi / 2, -math.pi / 2):                      # postes con craneo y tela de la tribu
    p = giro(a, 2.55); tubo(p, p + ARRIBA * 2.15, .10, .075, 'madera', 'fijo', 8); atadura(p + ARRIBA * 1.55, .13)
    bola(p + V((0, -.10, 2.20)), (.19, .24, .19), 'hueso', 'fijo', detalle=2)
    for s in (-1, 1): cuerno([p + V((.12 * s, -.05, 2.28)), p + V((.36 * s, -.05, 2.38)), p + V((.46 * s, -.08, 2.64))], .07, 'hueso', 'fijo', 6)
    malla([p + V((x, -.12 - .04 * abs(math.sin(x * 9)), z)) for z, w in ((1.98, .24), (1.45, .27), (1.0, .20)) for x in (-w, 0, w)] + [p + V((0, -.12, .72))], [(0, 1, 4, 3), (1, 2, 5, 4), (3, 4, 7, 6), (4, 5, 8, 7), (6, 7, 9), (7, 8, 9)], 'azul', 'fijo')
def llama(i, mat, r, alto, frente):
    x, y, _, _ = LLAMAS[i]; p = V((x, y - frente, .62)); b = .10 * (-1) ** i
    manguera([(p, r * .55), (p + V((0, 0, alto * .14)), r), (p + V((b, 0, alto * .38)), r * .82), (p + V((-b, 0, alto * .68)), r * .42), (p + V((b * .6, 0, alto)), .015)], mat, f'llama{i}', 9)
for i, (_, _, r, alto) in enumerate(LLAMAS):
    r *= .55; llama(i, 'fuera', r, alto, 0); llama(i, 'medio', r * .74, alto * .74, r * .62); llama(i, 'dentro', r * .46, alto * .46, r * 1.15)
T.unir('hoguera')
def fuego(k, fase, fuerza, viva=.16, ancho=1):
    P, E = {}, {}
    for i, (x, y, _, _) in enumerate(LLAMAS):
        f = fase + i * .37; a = fuerza * (1 + viva * math.sin(math.tau * f)); P[f'llama{i}'] = marco((x, y, .62 if fuerza > .01 else -3), ARRIBA + V((.12 * math.sin(math.tau * f + 1.3), 0, 0)), FRENTE)
        E[f'llama{i}'] = (max(.001, (.55 + .45 * min(1, fuerza)) * ancho * (1 - .4 * viva * math.sin(math.tau * f)) if fuerza > .01 else .001), max(.001, a), max(.001, .55 + .45 * min(1, fuerza)))
    if fuerza <= .01: E['brasas'] = (.001,) * 3               # sin brasas
    poner(k, P, escalas=E)
accion('fuerte')
for k in range(6): fuego(k, k / 6, 1)
accion('debil')
for k in range(6): fuego(k, k / 6, .42, .22)
accion('apagada'); fuego(0, 0, 0)
for nombre, fuerza in (('atacar', 1), ('atacar_debil', .5)):      # sube de golpe y vuelve a su sitio
    accion(nombre)
    for k, (a, w) in enumerate(((1.40, 1.12), (1.62, 1.22), (1.48, 1.18), (1.28, 1.1), (1.12, 1.04), (1.0, 1))): fuego(k, k / 6, a * fuerza, .10, w)
GUARDIANES = 'guardianes' in sys.argv
RAPTORES = 'raptores' in sys.argv
if not GUARDIANES and not RAPTORES: T.guardar('hoguera', 'fuerte')

# ---- Campamento de los guerreros con maza: tienda redonda de pieles ----
limpio()
T.esqueleto({'fijo': ((0, 0, 0), FRENTE, ARRIBA), 'fuego': ((1.25, -1.35, .15), ARRIBA, FRENTE), 'tela': ((-1.55, -.55, 2.5), V((1, 0, 0)), FRENTE)})
N = 9; cumbre = V((0, .25, 2.55)); pie = lambda k, r=1.55: giro(k * math.tau / N + math.pi / N, r) + V((0, .25, 0))
for k in range(N):
    if k == N - 1: continue                                   # el hueco de la puerta queda delante
    a, b = pie(k), pie(k + 1); m = 'piel' if k % 2 else 'cuero'
    pts = [a, b, a.lerp(cumbre, .5) * 1 + (a - V((0, .25, 0))) * .07, b.lerp(cumbre, .5) + (b - V((0, .25, 0))) * .07, a.lerp(cumbre, .92), b.lerp(cumbre, .92)]
    malla(pts, [(0, 1, 3, 2), (2, 3, 5, 4)], m, 'fijo', False)
for k in range(N): q = pie(k, 1.60); tubo(q, q.lerp(cumbre, 1.16), .062, .045, 'madera', 'fijo', 7)
a, b = pie(N - 1), pie(0)
malla([a + V((0, .25, 0)), b + V((0, .25, 0)), cumbre + V((0, -.02, -.5))], [(0, 1, 2)], 'ceniza', 'fijo')      # interior oscuro
malla([a.lerp(cumbre, .52), b.lerp(cumbre, .52), b.lerp(cumbre, .92), a.lerp(cumbre, .92)], [(0, 1, 2, 3)], 'piel', 'fijo')
manguera([(cumbre - ARRIBA * .30, .30), (cumbre - ARRIBA * .16, .20)], 'azul', 'fijo', 10)
for k in range(N * 2):                                          # franja pintada del color de la tribu
    if k >= N * 2 - 2: continue
    q = lambda j, t: pie(j // 2).lerp(pie(j // 2 + 1), .5 * (j % 2)).lerp(cumbre, t) + (pie(j // 2).lerp(pie(j // 2 + 1), .5 * (j % 2)) - V((0, .25, 0))) * .10
    malla([q(k, .34 + .05 * (k % 2)), q(k + 1, .39 - .05 * (k % 2)), q(k + 1, .50 - .05 * (k % 2)), q(k, .45 + .05 * (k % 2))], [(0, 1, 2, 3)], 'azul', 'fijo', False)
for s in (-1, 1): p = V((.78 * s, -1.50, 0)); colmillo(p, V((-s, 0, 0)), 1.75, .15)
for k in range(8): q = pie(k + .5, 1.72); bola(q + V((0, 0, .07)), (.17, .15, .12), 'piedra', 'fijo', detalle=1, suave=False)
# Mazas apoyadas en un caballete, fogata y estandarte
for x in (-1.75, -1.15): tubo((x, -1.30, 0), (x, -1.30, .85), .055, .05, 'madera', 'fijo', 7)
tubo((-1.88, -1.30, .80), (-1.02, -1.30, .80), .05, .05, 'madera', 'fijo', 7)
for x in (-1.62, -1.30): tubo((x, -1.62, 0), (x, -1.34, .82), .045, .075, 'madera', 'fijo', 7); bola((x, -1.29, 1.02), (.15, .14, .21), 'piedra', 'fijo', detalle=1, suave=False)
f = V((1.25, -1.35, 0))
for k in range(8): bola(f + giro(k * math.tau / 8, .32, .07), (.12, .11, .11), 'piedra', 'fijo', detalle=1, suave=False)
for m, r, h, d in (('fuera', .21, .72, 0), ('medio', .15, .50, .12), ('dentro', .09, .30, .22)): manguera([(f + V((0, -d, .10)), r * .6), (f + V((0, -d, .10 + h * .25)), r), (f + V((.02, -d, .10 + h * .6)), r * .5), (f + V((0, -d, .10 + h)), .01)], m, 'fuego', 8)
p = V((-1.58, -.55, 0)); tubo(p, p + ARRIBA * 2.75, .07, .05, 'madera', 'fijo', 7); bola(p + ARRIBA * 2.82, (.11, .13, .11), 'hueso', 'fijo', detalle=2)
malla([p + V((x, -.06, z)) for z in (2.55, 1.85) for x in (.04, .36, .66)] + [p + V((.20, -.06, 1.62)), p + V((.52, -.06, 1.66))], [(0, 1, 4, 3), (1, 2, 5, 4), (3, 4, 6), (4, 5, 7)], 'azul', 'tela')
if RAPTORES:
    bola((0,-.84,1.98),(.68,.18,.68),'azul','fijo',(-.4,0,0))
    for s in (-1,1):
        a,b = V((-.98*s,-1.23,.89)),V((.92*s,-.79,2.77))
        tubo(a,b,.055,.06,'madera','fijo')
        tubo(b,b+V((.29*s,.055,.32)),.14,.005,'hueso','fijo')
    for k in (-1,0,1):
        cuerno([V((.23*k,-1.12,2.31)),V((.21*k,-1.19,2.04)),V((.17*k-.09,-1.24,1.75))],.086,'hueso','fijo',8)
if GUARDIANES:
    # Costillar sobre las pieles y escudo de la guardia sobre la entrada.
    for s in (-1, 1):
        for k in range(3):
            y = .64 - .52*k
            cuerno([V((1.53*s,y,.13)), V((1.38*s,y,1.14)), V((.81*s,y,2.13)), V((.16*s,y,2.66))], .13, 'hueso','fijo',9)
        colmillo(V((s*1.52,.38,0)), V((-s,0,0)), 3.13,.205)
    bola((0,-.74,1.97),(.70,.17,.81),'cuero','fijo',(-.4,0,0))
    bola((0,-.81,2.00),(.60,.17,.70),'azul','fijo',(-.4,0,0))
    for k in range(3):
        z = 1.7+.26*k
        for s in (-1,1):
            tubo((0,-1+.4*(z-2),z),(.44*s,-.89+.4*(z-2),z+.14),.055,.046,'hueso','fijo')
    tubo((0,-1.16,1.56),(0,-.8,2.5),.056,.08,'hueso','fijo')
T.unir('campamento')
accion('reposo')
for k in range(4):
    o = math.sin(k * math.tau / 4); poner(k, {'fuego': marco((1.25, -1.35, .15), ARRIBA + V((.12 * o, 0, 0)), FRENTE), 'tela': marco((-1.55, -.55, 2.5), V((1, .22 * o, -.05 * o)), FRENTE)}, escalas={'fuego': (1, 1 + .18 * math.cos(k * math.tau / 4), 1)})
T.guardar('campamento_raptores' if RAPTORES else 'campamento_guardianes' if GUARDIANES else 'campamento_guerreros', 'reposo')
