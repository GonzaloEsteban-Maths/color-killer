"""El mapa grande de la selva, pensado para dibujos en 8 direcciones: senderos, rio y mesetas solo van en horizontal,
en vertical o en diagonal de 45 grados, igual que miran las tropas.

    blender --background --factory-startup --python modelar_selva.py -- carpeta piezas    (arboles, plantas, troncos y rocas: unos 2 minutos)
    blender --background --factory-startup --python modelar_selva.py -- carpeta mapa      (suelo, sombras, alturas y trazado)

El trazado se cambia aqui, con puntos en unidades del juego (una casilla son 12). El suelo se pinta punto a punto con los tonos de
"suelo" de paleta.json, mas apagados que los de las tropas. Las sombras van aparte: el juego las une con las de las tropas.
"""
import json, math, os, sys, time
import numpy as np
import bpy
from mathutils import Vector as V
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
args = sys.argv[sys.argv.index('--') + 1:]
sys.argv = ['x', '--', args[0], 'nada']                 # para que modelar_vado solo preste sus funciones
import modelar_vado as T
import renderizar as R
fuera, orden = os.path.abspath(args[0]), args[1]
inicio = time.time()

ANCHO, ALTO, E, M = 1920, 1080, 2, R.PIXELES_POR_METRO
NIVEL = round(3.0 * T.COSENO * M)                       # lo que sube en pantalla cada meseta de 3 metros, en pixeles
SOMBRA = (45, 16)                                       # lo que se aleja la sombra de algo de 3 metros, con el sol de renderizar.py
SENDA, RIO, CENTRO, RADIO_CLARO = 46, 44, (310, 790), 200

# ---- Trazado: cada tramo va en una de las 8 direcciones ----
PUNTOS = [
    [(1700, -60), (1700, 30), (1560, 170), (860, 170), (800, 230), (540, 230), (310, 460), CENTRO],
    [(1980, 40), (1700, 320), (1500, 320), (1300, 520), (700, 520), (430, 790), CENTRO],
    [(1980, 440), (1880, 440), (1480, 840), (760, 840), (710, 790), CENTRO]]
CAUCE = [(1100, -90), (1100, 260), (1000, 360), (1000, 640), (1120, 760), (1120, 1190)]
MESETAS = [      # (nivel, contorno)
    (1, [(-90, -90), (430, -90), (430, 20), (330, 120), (-90, 120)]),
    (1, [(560, -90), (1000, -90), (1000, 50), (950, 100), (620, 100), (560, 40)]),
    (1, [(1200, -90), (1590, -90), (1590, 40), (1530, 100), (1260, 100), (1200, 40)]),
    (1, [(440, 436), (564, 312), (880, 312), (915, 347), (915, 420), (875, 460), (660, 460), (560, 560), (480, 560), (440, 520)]),
    (1, [(1170, 290), (1208, 252), (1440, 252), (1460, 272), (1290, 442), (1200, 442), (1170, 412)]),
    (1, [(724, 602), (890, 602), (920, 632), (920, 740), (885, 775), (780, 775), (700, 695), (700, 626)]),
    (1, [(1250, 705), (1553, 402), (1750, 402), (1790, 442), (1455, 780), (1280, 780), (1250, 750)]),
    (1, [(600, 1190), (600, 980), (658, 922), (1000, 922), (1040, 962), (1040, 1190)]),
    (1, [(1200, 1190), (1200, 960), (1238, 922), (1533, 922), (1933, 522), (2030, 522), (2030, 1190)]),
    (1, [(-90, 250), (180, 250), (225, 295), (225, 470), (145, 550), (-90, 550)]),
    (1, [(-90, 1040), (200, 1040), (260, 1100), (260, 1190), (-90, 1190)]),
    (2, [(1500, 1190), (1500, 1080), (1560, 1020), (1650, 1020), (1900, 770), (2030, 770), (2030, 1190)])]

def camino(p, radio=26):
    """Redondea un poco cada esquina y devuelve un punto cada 26 unidades."""
    p = [np.array(q, float) for q in p]; s = [p[0]]
    for a, b, c in zip(p, p[1:], p[2:]):
        r = min(radio, np.hypot(*(a - b)) / 2, np.hypot(*(c - b)) / 2); u, v = b + (a - b) / np.hypot(*(a - b)) * r, b + (c - b) / np.hypot(*(c - b)) * r
        s += [(1 - t) ** 2 * u + 2 * t * (1 - t) * b + t * t * v for t in np.linspace(0, 1, 7)]
    s = np.array(s + [p[-1]]); l = np.r_[0, np.cumsum(np.hypot(*np.diff(s, axis=0).T))]; k = np.linspace(0, l[-1], round(l[-1] / 26) + 1)
    return np.stack([np.interp(k, l, s[:, 0]), np.interp(k, l, s[:, 1])], -1)

# ---- Plantas y restos, ademas de los arboles y las rocas de modelar_vado.py ----
CELDAS = {'arbol': ([176, 176], [88, 144]), 'palmera': ([176, 176], [88, 144]), 'roca': ([80, 72], [40, 48])}      # las demas, de 80 x 80
celda_de = lambda n: CELDAS.get(n.rsplit('_', 1)[0], ([80, 80], [40, 56]))
PIEZAS = list(T.PIEZAS) + ['palmera_1', 'palmera_2', 'helecho_1', 'helecho_2', 'arbusto_1', 'arbusto_2', 'junco_1', 'junco_2', 'tronco_1', 'tocon_1', 'huesos_1']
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
    pts, caras, leno, vetas = [], [], [], []
    if clase == 'palmera':
        alto = 3.0 + num * .5; curva = [V((.35 * math.sin(t * 2.2) * (1 if num == 1 else -1), 0, alto * t)) for t in np.linspace(0, 1, 9)]
        for k, (a, b) in enumerate(zip(curva, curva[1:])): T.rama(leno, vetas, a, b, .23 - k * .012, .17 - k * .012)
        for k in range(15): fronda(pts, caras, curva[-1], k * 2.4 + rng.uniform(-.2, .2), rng.uniform(1.4, 1.9), rng.uniform(.3, 1.4), rng.uniform(1.2, 1.9), .27)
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
        hoja = musgo
    elif clase == 'tocon':
        T.rama(leno, vetas, V((0, 0, -.05)), V((0, 0, .55)), .42, .33, 9)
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

if orden == 'piezas':
    for nombre in PIEZAS:
        T.escena(*celda_de(nombre)); hacer(nombre); mats = R.preparar_materiales([o for o in bpy.data.objects if o.type == 'MESH'])
        a = R.acabados(*T.dos_capas(mats), solo_a=True)[0]
        if a[[0, -1], :, 3].any() or a[:, [0, -1], 3].any(): print('AVISO', nombre, 'toca el borde')
        a[..., :3] = np.rint(a[..., :3] * (.80, .84, .86)); R.guardar_png(f'{fuera}/{nombre}.png', a)      # la vegetacion se queda detras de las tropas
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
senda = reja(lambda x, y: np.min([a_tramos(x, y, r) for r in RUTAS], 0)); claro = reja(lambda x, y: octogono(x, y) - RADIO_CLARO)
rio = reja(lambda x, y: a_tramos(x, y, camino(CAUCE, 40)))
borde = [reja(lambda x, y, k=k: np.max([dentro(x, y, p) for n, p in MESETAS if n == k], 0), 4) for k in (1, 2)]
bulto = (ruido(26) - .5) * 5 + (ruido(9) - .5) * 1.6
nivel = sum((b + bulto > 0).astype(np.uint8) for b in borde)
mancha, media, menuda, grano = nube(260), nube(76), nube(22), azar.random((H, W), dtype=np.float32)
pisado = np.minimum(senda - SENDA, claro) + (media - .5) * 16 + (menuda - .5) * 9            # negativo: sendero
orilla = rio - RIO + (media - .5) * 9 + (menuda - .5) * 4                                    # negativo: agua

F = {n: i for i, n in enumerate(('hierba', 'alta', 'tierra', 'sendero', 'agua', 'vado', 'roca'))}
SUELO = json.load(open(os.path.join(AQUI, 'paleta.json'), encoding='utf8'))['suelo']; COLOR = np.zeros((64, 3), np.uint8)
for n, i in F.items(): COLOR[i * 8:i * 8 + 6] = [R.rgb(t) for t in SUELO[n]]
print(f'trazado, {time.time() - inicio:.0f} s', flush=True)

# ---- Zonas y manchas de cada suelo. Tono 2 es el normal; 0 y 1, mas oscuros; 3 a 5, mas claros ----
def zona(f, donde, valor, *cortes):
    """cortes: a partir de que valor sube cada tono, empezando por el 1."""
    lienzo[donde] = (F[f] * 8 + 1 + sum((valor > c).astype(np.uint8) for c in cortes))[donde]
lienzo = np.zeros((H, W), np.uint8); trama = (np.indices((H, W)).sum(0) % 2) * .035; todo = np.ones((H, W), bool)
v = media * .6 + menuda * .4 + trama
zona('hierba', todo, v, .40, .63)
zona('alta', nivel > 0, v, .40, .62)
calva = (mancha * .7 + media * .3 + (menuda - .5) * .16 < .37) & (nivel == 0) | (pisado < 8 + (menuda - .5) * 10) | (orilla < 15 + (media - .5) * 16)
zona('tierra', calva & (nivel == 0), v, .41, .62)
es_senda = (pisado < 0) & (nivel == 0)
zona('sendero', es_senda, v + np.clip(-pisado, 0, 20) * .004, .45, .60)
surco = es_senda & (np.abs(np.abs(senda + (media - .5) * 26) - 15) < 2.6) & (menuda > .47); lienzo[surco] = F['sendero'] * 8 + 1          # rodadas del paso de las manadas
agua = (orilla < 0) & (nivel == 0); vado = agua & (np.minimum(senda - SENDA, claro) + (media - .5) * 34 + (menuda - .5) * 26 < 3)
onda = nube(40) * .5 + ruido(14) * .3 + np.repeat(ruido(6)[::3], 3, 0)[:H] * .2
zona('agua', agua, onda * .5 + np.clip((orilla + 30) / 30, 0, 1) * .5, .40, .72)
zona('vado', vado, onda * .5 + menuda * .5, .42, .62)

# ---- Bordes: la hierba tiene grosor y la orilla, espuma ----
hierba = lienzo // 8 <= F['alta']; seco = ~agua
for k, t in ((1, 0), (2, 0), (3, 1)):                   # sombra que la hierba deja en la tierra de debajo
    b = ~hierba & mover(hierba, 0, k) & seco & (nivel == 0); lienzo[b] = lienzo[b] // 8 * 8 + t
b = hierba & ~mover(hierba, 0, -2) & (nivel == 0); lienzo[b] = lienzo[b] // 8 * 8 + 3
b = es_senda & ~mover(es_senda, 1, 3) & seco; lienzo[b] = F['tierra'] * 8            # el sendero esta hundido: canto oscuro arriba
for k in range(1, 7): b = agua & mover(seco, 1, k); lienzo[b & ~vado] = F['agua'] * 8 + (k > 4)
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
def sembrar(cuantos, dibujos, sirve, familia=None, llano=True):
    """sirve: donde puede caer. Con familia, el dibujo usa sus colores; si no, los del suelo donde cae."""
    m = sirve.copy(); m[:12] = m[-12:] = False; m[:, :12] = m[:, -12:] = False; sitio = np.flatnonzero(m)
    for y, x in zip(*np.divmod(azar.choice(sitio, min(cuantos, len(sitio))), W)):
        f = lienzo[y, x] // 8
        for dy, dx, t in dibujos[azar.integers(len(dibujos))]:
            if not llano or lienzo[y + dy, x + dx] // 8 == f: lienzo[y + dy, x + dx] = (f if familia is None else F[familia]) * 8 + t
hierba = lienzo // 8 <= F['alta']; tierra = lienzo // 8 == F['tierra']; centro = pisado < -9
corro = nube(120)
sembrar(15000, MATAS, hierba & (corro > .47)); sembrar(5000, MATAS, hierba); sembrar(5200, ALTAS, hierba & (corro > .57))
sembrar(4200, TREBOL, hierba & (corro < .46)); sembrar(420, FLORES, hierba & (mancha > .52) & (corro < .52)); sembrar(900, SECAS, hierba, 'tierra', False)
sembrar(3400, CHINAS, tierra); sembrar(1300, GRIETAS, tierra); sembrar(900, RAMAS, tierra); sembrar(1500, SECAS, tierra); sembrar(1500, MATAS, tierra & (corro > .5), 'hierba', False)
camino_seco = es_senda & ~agua; sembrar(2600, CHINAS, camino_seco & ~centro); sembrar(1500, CHINAS, camino_seco & centro); sembrar(1700, GRIETAS, camino_seco); sembrar(700, SECAS, camino_seco)
sembrar(1500, MATAS, camino_seco & ~centro & (corro > .5), 'hierba', False); sembrar(230, CANTOS, camino_seco & ~centro, 'roca', False)
sembrar(1700, RAYAS, agua & ~vado); sembrar(900, RAYAS, vado); sembrar(170, CANTOS, vado, 'roca', False); sembrar(420, CANTOS, (np.abs(orilla) < 9) & (nivel == 0) & ~es_senda, 'roca', False)
sembrar(620, CANTOS, tierra & (corro > .52), 'roca', False)
# Briznas que asoman sobre el borde del sendero.
sembrar(5200, MATAS, hierba & ~mover(hierba, 0, 6) & (nivel == 0), 'hierba', False)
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
print(f'texturas, {time.time() - inicio:.0f} s', flush=True)

# ---- Pie de las paredes y canto de piedra de las mesetas ----
cerca = np.zeros((H, W), bool)
for k in range(1, 8): cerca |= (mover(nivel, 0, k) > nivel) & (menuda + k * .035 < .72)
lienzo[cerca] = F['tierra'] * 8 + (grano[cerca] > .8); sembrar(2600, CANTOS, cerca, 'roca', False)
sobre = nivel > 0
for dx, dy, t in ((3, 0, 4), (0, 3, 4), (-3, 0, 3), (0, -3, 5)): b = sobre & (mover(nivel, dx, dy) < nivel) & (menuda + (media - .5) * .5 > .37); lienzo[b] = F['roca'] * 8 + t

# ---- Arboles y plantas ----
bn = np.max([borde[0], borde[1]], 0); cercania = np.min(np.abs(borde), 0); bosque = nube(250); sitios = []
def plantar(cuantos, clases, radio, alto, prueba, intentos=9000):
    """alto: lo que tapa por arriba, en unidades. Ninguna pieza puede tapar un sendero ni el claro."""
    puestos = 0
    for _ in range(intentos):
        x, y = int(azar.integers(20, ANCHO - 20)), int(azar.integers(30, ALTO - 2)); i, j = y * E + MG, x * E + MG
        if not prueba(i, j) or any((x - s[1]) ** 2 + ((y - s[2]) * 1.2) ** 2 < (radio + s[4]) ** 2 for s in sitios): continue
        n = int(nivel[i, j]); ii = slice(max(0, i - (alto * E + n * NIVEL)), i + 6, 6); jj = slice(j - int(radio * 2.2), j + int(radio * 2.2) + 1, 6)
        if np.minimum(senda[ii, jj] - SENDA, claro[ii, jj]).min() < 7: continue
        sitios.append((str(azar.choice(clases)), x, y, n, radio)); puestos += 1
        if puestos >= cuantos: break
    return puestos
arboles = ['arbol_1', 'arbol_2', 'arbol_3', 'arbol_4']; libre = lambda i, j: cercania[i, j] > 13 and orilla[i, j] > 13
fondo = lambda i, j: libre(i, j) and nivel[max(0, i - 70), j] <= nivel[i, j]             # sin pegarse por delante a una pared
cuenta = [plantar(230, arboles, 14, 56, lambda i, j: fondo(i, j) and bosque[i, j] > (.44 if nivel[i, j] else .55), 14000),
    plantar(60, ['palmera_1', 'palmera_2'], 12, 56, lambda i, j: fondo(i, j) and (orilla[i, j] < 60 or bosque[i, j] < .47)),
    plantar(60, ['roca_1', 'roca_2', 'roca_3'], 10, 16, libre), plantar(75, ['junco_1', 'junco_2'], 7, 16, lambda i, j: -5 < orilla[i, j] < 9 and nivel[i, j] == 0),
    plantar(170, ['helecho_1', 'helecho_2'], 7, 12, libre), plantar(120, ['arbusto_1', 'arbusto_2'], 8, 14, libre),
    plantar(18, ['tronco_1'], 14, 12, libre), plantar(16, ['tocon_1'], 9, 12, libre), plantar(7, ['huesos_1'], 11, 12, lambda i, j: libre(i, j) and nivel[i, j] == 0)]
print('piezas', cuenta, f'{time.time() - inicio:.0f} s', flush=True)

# ---- Sombras: las mesetas barren el suelo en la direccion del sol y cada pieza tumba su propia silueta ----
umbra = np.zeros((H, W), bool)
for k in range(1, 91): umbra |= mover(nivel, round(SOMBRA[0] * k / 45), round(SOMBRA[1] * k / 45)) > nivel + k / 45 - 1e-6
def silueta(nombre):
    """Donde cae la sombra de cada punto del dibujo, sin agujeros sueltos."""
    im = bpy.data.images.load(f'{fuera}/{nombre}.png'); w, h = im.size; a = np.array(im.pixels[:]).reshape(h, w, 4)[::-1, :, 3] > .5; ax, ay = celda_de(nombre)[1]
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
    n = nivel[s:]; b = n * NIVEL >= s; salto[:H - s][b] = s; alto[:H - s][b] = n[b] * NIVEL
filas, cols = np.arange(H)[:, None], np.arange(W)[None]; planta = np.minimum(filas + salto, H - 1)
suelo, sombra, pared = lienzo[planta, cols], umbra[planta, cols], salto < alto
# Pared: hiladas de bloques desiguales, con mas o menos luz segun hacia donde mira.
h = np.where(salto >= NIVEL, salto - NIVEL, salto).astype(int); pie = (filas + salto).astype(np.float32)
cuesta = np.roll(pie, -7, 1) - np.roll(pie, 7, 1); cuesta[np.abs(cuesta) > 40] = 0
cara = np.where(cuesta > 6, 3, np.where(cuesta < -6, 1, 2))
xx = cols + (ruido(30) - .5) * 30 + h * (ruido(90) - .5) * .9; tope = np.array([13, 27, 40, NIVEL + 1]); hh = h + (ruido(46) - .5) * 26; hilada = np.clip(np.searchsorted(tope, hh), 0, 3)
suma = np.array([5, 31, 14, 40])[hilada]; largo = np.array([71, 53, 62, 44])[hilada]; junta = ruido(13); pieza = np.floor((xx + suma) / largo).astype(int); resto = (xx + suma) - pieza * largo
baja = np.r_[0, tope[:3]][hilada]; suerte = ((pieza * 7919 + hilada * 104729) % 97) / 97
tono = cara + (suerte > .72) - (suerte < .2) + (menuda > .66) - (menuda < .33)
tono = np.where((tope[hilada] - hh < 2.2) & (junta > .42), tono + 1, tono); tono = np.where((resto < 1.8) | (hh - baja < 1.4) & (junta > .48), 0, tono); tono = np.where((resto > 1.8) & (resto < 3.4), tono + 1, tono)
tono = np.where(h < 5 + menuda * 5, np.minimum(tono, 1), tono); tono = np.where(h > NIVEL - 4, 5 - (cara == 1), tono)
suelo = np.where(pared, F['roca'] * 8 + np.clip(tono, 0, 5), suelo).astype(np.uint8)
cuelga = pared & (h > NIVEL - 3 - np.maximum(0, ruido(40) - .45) * 46 - ruido(5) * 9) & (ruido(60) > .36)            # hierba que cae por el borde
suelo[cuelga] = (F['alta'] * 8 + np.where(cara == 1, 1, 2) + (menuda > .58) - (ruido(4) < .3))[cuelga]
b = pared & ~cuelga & mover(cuelga, 0, 2); suelo[b] = F['roca'] * 8
sombra &= ~pared

# ---- Archivos ----
corte = (slice(MG, H - MG), slice(MG, W - MG)); a = np.full((ALTO * E, ANCHO * E, 4), 255, np.uint8); a[..., :3] = COLOR[suelo[corte]]; R.guardar_png(f'{fuera}/suelo.png', a)
a = np.zeros_like(a); a[..., :3] = 255; a[..., 3] = sombra[corte] * 255; R.guardar_png(f'{fuera}/sombras.png', a)
g = np.full((ALTO // 4, ANCHO // 4, 4), 255, np.uint8); g[..., :3] = (nivel[corte][4::8, 4::8] * NIVEL)[..., None]; R.guardar_png(f'{fuera}/alturas.png', g)
json.dump({'tamano': [ANCHO, ALTO], 'centro': CENTRO, 'rutas': [[[round(v) for v in p] for p in r] for r in RUTAS], 'apoyos': {n: celda_de(n)[1] for n in PIEZAS},
           'piezas': [{'n': n, 'x': x * E, 'y': y * E, 'sube': z * NIVEL} for n, x, y, z, _ in sitios]}, open(f'{fuera}/mapa.json', 'w'))
print(f'HECHO mapa: {len(sitios)} piezas, {len(np.unique(suelo))} colores, {time.time() - inicio:.0f} s')
