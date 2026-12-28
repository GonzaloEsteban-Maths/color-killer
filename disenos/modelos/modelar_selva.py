"""El mapa grande de la selva: abierto, con mesetas limpias y senderos anchos, como un mapa de estrategia.

    blender --background --factory-startup --python modelar_selva.py -- carpeta datos          (trazado, arboles, rocas y alturas)
    blender --background --factory-startup --python modelar_selva.py -- carpeta suelo 0 3      (trozos 0, 3, 6... del suelo; luego 1 3 y 2 3)
    blender --background --factory-startup --python modelar_selva.py -- carpeta unir           (junta los 16 trozos en suelo.png)

Los senderos, el rio y las mesetas se dibujan aqui, con puntos. Las medidas van en unidades del juego: una casilla son 12.
Aprovecha el ruido, los arboles, las rocas y la escena de modelar_vado.py.
"""
import json, math, os, sys, time
import numpy as np
import bpy
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
args = sys.argv[sys.argv.index('--') + 1:]
sys.argv = ['x', '--', args[0], 'nada']                 # para que modelar_vado solo preste sus funciones
import modelar_vado as T
import renderizar as R
fuera, orden = os.path.abspath(args[0]), args[1]

ANCHO, ALTO, E, M = 1920, 1080, 2, R.PIXELES_POR_METRO
NX, NY = 4, 4; TW, TH = ANCHO * E // NX, ALTO * E // NY   # el suelo se hace a trozos
NIVEL = 3.0                                              # altura de cada meseta, en metros
SENDA = 46                                               # medio ancho de los senderos
CENTRO, RADIO_CLARO = (310, 790), 205
F = {n: i for i, n in enumerate(R.FAMILIAS)}
nube, ruido, paso = T.nube, T.ruido, T.paso

PUNTOS = [
    [(1700, -60), (1650, 60), (1480, 170), (1240, 190), (1060, 184), (800, 170), (560, 200), (400, 300), (330, 450), (320, 620), CENTRO],
    [(1980, 40), (1800, 250), (1560, 330), (1360, 440), (1180, 520), (1000, 528), (800, 480), (640, 540), (520, 640), (420, 720), CENTRO],
    [(1980, 420), (1860, 500), (1700, 620), (1560, 780), (1360, 870), (1120, 862), (900, 870), (700, 850), (520, 830), CENTRO]]
MESETAS = [      # (nivel, contorno)
    (1, [(560, -90), (1000, -90), (975, 60), (880, 85), (650, 75)]), (1, [(1200, -90), (1540, -90), (1490, 45), (1390, 75), (1225, 70)]),
    (1, [(475, 335), (620, 295), (860, 275), (925, 310), (915, 375), (790, 385), (630, 435), (540, 510), (455, 500)]),
    (1, [(1215, 300), (1400, 270), (1440, 290), (1330, 360), (1210, 410)]),
    (1, [(620, 695), (740, 615), (870, 625), (885, 690), (840, 755), (700, 760), (610, 745)]),
    (1, [(1190, 660), (1380, 560), (1540, 460), (1600, 500), (1555, 640), (1440, 735), (1240, 760)]),
    (1, [(560, 965), (970, 970), (1000, 1190), (540, 1190)]), (1, [(1240, 990), (1420, 975), (1620, 905), (1765, 745), (2030, 640), (2030, 1190), (1225, 1190)]),
    (1, [(-90, 250), (175, 235), (225, 330), (195, 480), (110, 555), (-90, 570)]), (1, [(-90, -90), (430, -90), (375, 55), (200, 110), (-90, 120)]),
    (1, [(-90, 1035), (240, 1050), (420, 1080), (420, 1190), (-90, 1190)]),
    (2, [(1560, 1030), (1700, 980), (1830, 870), (2030, 800), (2030, 1190), (1540, 1190)])]

def curva(p):
    """Pasa por los puntos sin esquinas y devuelve un punto cada 26 unidades."""
    p = np.array(p, float); q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); s = []
    for a, b, c, d in zip(q[:-3], q[1:-2], q[2:-1], q[3:]):
        for t in np.linspace(0, 1, 40, False): s.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    s = np.array(s + [p[-1]]); l = np.r_[0, np.cumsum(np.hypot(*np.diff(s, axis=0).T))]; k = np.linspace(0, l[-1], round(l[-1] / 26) + 1)
    return np.stack([np.interp(k, l, s[:, 0]), np.interp(k, l, s[:, 1])], -1)
RUTAS = [curva(p) for p in PUNTOS]

def a_tramos(x, y, pts):
    d = np.full(x.shape, 1e9)
    for (ax, ay), (bx, by) in zip(pts[:-1], pts[1:]):
        ux, uy = bx - ax, by - ay; t = np.clip(((x - ax) * ux + (y - ay) * uy) / (ux * ux + uy * uy + 1e-9), 0, 1)
        d = np.minimum(d, np.hypot(x - ax - t * ux, y - ay - t * uy))
    return d
# La distancia a los senderos cambia poco a poco: se calcula cada 6 unidades y se interpola.
G = 6; gx, gy = np.meshgrid(np.arange(-120, ANCHO + 121, G) + 0., np.arange(-120, ALTO + 121, G) + 0.)
REJA = np.min([a_tramos(gx, gy, r) for r in RUTAS], 0)
def dist_senda(x, y):
    u, v = np.clip((x + 120) / G, 0, gx.shape[1] - 1.001), np.clip((y + 120) / G, 0, gx.shape[0] - 1.001); i, j = u.astype(int), v.astype(int); u, v = u - i, v - j
    return (REJA[j, i] * (1 - u) + REJA[j, i + 1] * u) * (1 - v) + (REJA[j + 1, i] * (1 - u) + REJA[j + 1, i + 1] * u) * v
def dentro(x, y, pol):
    """Distancia al borde de una meseta: positiva dentro."""
    s = np.zeros(x.shape, bool)
    for (ax, ay), (bx, by) in zip(pol, pol[1:] + pol[:1]):
        if ay != by: s ^= ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay) + ax)
    return np.where(s, 1, -1) * a_tramos(x, y, pol + pol[:1])
rio = lambda y: 1060 + np.sin(y / 156 + .6) * 80
dist_rio = lambda x, y: np.abs(x - rio(y)) + (nube(x, y, 40, 40) - .5) * 10
VADOS = [float(r[np.argmin(np.abs(r[:, 0] - rio(r[:, 1])))][1]) for r in RUTAS]
vado = lambda y: np.min([np.abs(y - v) for v in VADOS], 0)
claro = lambda x, y: np.hypot((x - CENTRO[0]) / 1.15, y - CENTRO[1]) + (nube(x, y, 90, 50) - .5) * 40 - RADIO_CLARO

def bordes(x, y):
    """Distancia al borde de las mesetas de nivel 1 y 2. El contorno ondula despacio y se parte en bloques grandes."""
    _, a, _ = T.piedras(x + y * .15, y, 17, 340); onda = (nube(x, y, 90, 310) - .5) * 22 + (a - .5) * 5 + 12
    return [np.max([dentro(x, y, p) for n, p in MESETAS if n == k], 0) + onda for k in (1, 2)]

def terreno(x, y):
    """Altura en metros, familia de color y tono de cada punto."""
    se, ri, cl, va = dist_senda(x, y), dist_rio(x, y), claro(x, y), vado(y); b = bordes(x, y)
    borde = np.where(np.abs(b[1]) < np.abs(b[0]), b[1], b[0])          # el de la pared mas cercana
    alto = sum(NIVEL * (.55 * paso(0, 2.5, d) + .45 * paso(3.5, 6, d)) for d in b)          # pared en dos escalones
    lento, medio, fino = nube(x, y, 170, 400), nube(x, y, 46, 380), ruido(x, y, 3, 390)
    fam = np.full(x.shape, F['musgo'])
    fam[(lento + (medio - .5) * .12 < .40) | ((borde < 0) & (borde > -9 - medio * 8)) | (ri < 62 + medio * 10)] = F['tierra']
    cam = np.minimum(se - SENDA + (medio - .5) * 20, cl) + (fino - .5) * 2.5
    fam[cam < 9] = F['tierra']; fam[cam < 0] = F['sendero']
    alto = alto - 1.0 * paso(50, 42, ri) * (.12 + .88 * paso(46, 66, va))
    agua = (ri + (fino - .5) * 1.5 < 45)
    pared = (borde > -.8) & (borde < 9 + (medio - .5) * 3)
    fam[pared] = F['roca']
    tinte = (medio - .5) * .22 + (fino - .5) * .07
    tinte = np.where(pared, np.where(borde > 6, .22, 0), tinte)
    onda = ruido(x * .5, y * .22, 3.2, 440) * .6 + ruido(x, y * .4, 14, 441) * .4; somero = 1 - paso(44, 62, va + (medio - .5) * 16)
    tinte = np.where(agua, (onda - .5) * .45 * (1 - somero) - .16 + .75 * somero, tinte); fam[agua] = F['agua']     # el vado, claro y uniforme
    alto = np.where(agua, -.35, alto)
    return alto, fam, tinte

def repartir():
    """Bosques sobre las mesetas y en los bordes; el campo de batalla queda despejado."""
    rng = np.random.default_rng(11); sitios = []
    for _ in range(16000):
        ux, uy = rng.uniform(10, ANCHO - 10), rng.uniform(34, ALTO - 4); a, b = np.array([ux]), np.array([uy]); es_roca = rng.random() < .05
        radio = 9 if es_roca else 15
        if any(math.hypot(ux - s[1], (uy - s[2]) * 1.2) < radio + s[4] for s in sitios): continue
        cx, cy = np.meshgrid(ux + np.array([-22., 0, 22]), uy - np.arange(0, 60, 12.))
        if dist_senda(cx, cy).min() < SENDA + 12 or claro(cx, cy).min() < 12 or dist_rio(a, b)[0] < 66: continue
        d = max(bordes(a, b), key=lambda v: -abs(v[0]))[0]; z = float(terreno(a, b)[0][0])
        if abs(d) < 15 or (d < 0 and max(v[0] for v in bordes(a, b - 30.)) > -8 and not es_roca): continue
        if nube(a, b, 130, 20)[0] < (.40 if es_roca else .50 if z > 1 else .60): continue
        sitios.append((f'roca_{rng.integers(1, 4)}' if es_roca else f'arbol_{rng.integers(1, 5)}', ux, uy, z, radio))
        if len(sitios) >= 300: break
    return sitios

inicio = time.time()
if orden == 'datos':
    for nombre in T.PIEZAS:
        celda, apoyo = ([176, 176], [88, 144]) if nombre.startswith('arbol') else ([80, 72], [40, 48])
        T.escena(celda, apoyo); T.hacer_pieza(nombre); mats = R.preparar_materiales([o for o in bpy.data.objects if o.type == 'MESH'])
        R.guardar_png(f'{fuera}/{nombre}.png', R.acabados(*T.dos_capas(mats), solo_a=True)[0])
    s = repartir(); sube = lambda z: round(max(0, z) * T.COSENO * M)
    json.dump({'tamano': [ANCHO, ALTO], 'centro': CENTRO, 'rutas': [[[round(v) for v in p] for p in r] for r in RUTAS],
               'piezas': [{'n': n, 'x': round(x * E), 'y': round(y * E), 'z': z, 'sube': sube(z)} for n, x, y, z, _ in s]}, open(f'{fuera}/mapa.json', 'w'))
    x, y = np.meshgrid(np.arange(0, ANCHO, 4) + 2., np.arange(0, ALTO, 4) + 2.); g = np.zeros((*x.shape, 4), np.uint8)
    g[..., :3] = np.rint(np.clip(terreno(x, y)[0], 0, None) * T.COSENO * M)[..., None]; g[..., 3] = 255; R.guardar_png(f'{fuera}/alturas.png', g)
    print(f'HECHO datos: {len(s)} piezas, vados en {[round(v) for v in VADOS]}, {time.time() - inicio:.0f} s')

if orden == 'suelo':
    piezas = json.load(open(f'{fuera}/mapa.json'))['piezas']; m1, m2 = 110, 180      # margenes, para sombras y paredes de fuera
    for trozo in range(int(args[2]), NX * NY, int(args[3])):
        x0, y0 = trozo % NX * TW, trozo // NX * TH; e = T.escena([TW, TH], [0, 0])
        w, h = TW + 2 * m1, TH + m1 + m2; px, py = np.meshgrid(np.arange(w) - m1 + 0., np.arange(h) - m1 + 0.)
        alto, fam, tinte = terreno((x0 + px) / E, (y0 + py) / E)
        pts = np.stack([px / M, -py / M / T.SENO, alto], -1).reshape(-1, 3).astype(np.float32); ids = np.arange(w * h).reshape(h, w)
        cu = np.stack([ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:], ids[:-1, :-1]], -1).reshape(-1, 4); d = bpy.data.meshes.new('suelo')
        d.vertices.add(len(pts)); d.vertices.foreach_set('co', pts.ravel()); d.loops.add(cu.size); d.loops.foreach_set('vertex_index', cu.ravel().astype(np.int32))
        d.polygons.add(len(cu)); d.polygons.foreach_set('loop_start', np.arange(0, cu.size, 4, dtype=np.int32)); d.update(calc_edges=True); d.polygons.foreach_set('use_smooth', np.ones(len(cu), bool))
        o = bpy.data.objects.new('suelo', d); e.collection.objects.link(o)
        at = d.color_attributes.new('datos', 'FLOAT_COLOR', 'POINT'); c = np.ones((len(pts), 4), np.float32); c[:, 0] = (fam.ravel() + 1) * 10 / 255; c[:, 1] = np.clip(tinte.ravel() + .5, 0, 1); c[:, 2] = 0; at.data.foreach_set('color', c.ravel())
        m = T.material('suelo', 'tierra'); d.materials.append(m); mats = R.preparar_materiales([o]); n = m.node_tree; leer = n.nodes.new('ShaderNodeVertexColor'); leer.layer_name = 'datos'; n.links.new(leer.outputs['Color'], n.nodes['id'].inputs['Color'])
        modelos = {}
        for p in piezas:                                 # solo dan sombra: se ven como sprites aparte
            x, y = p['x'] - x0, p['y'] - y0
            if not (-m1 - 90 < x < TW + 60 and -90 < y < TH + m2): continue
            if p['n'] not in modelos: copia = modelos[p['n']] = T.hacer_pieza(p['n'])
            else:
                copia = [q.copy() for q in modelos[p['n']]]
                for q in copia: e.collection.objects.link(q)
            for q in copia: q.location = T.lugar(x, y, p['z']); q.visible_camera = False
        ident, luz = T.dos_capas(mats); tin = ident[..., 1] - .5; es_roca = np.rint(ident[..., 0] * 255 / 10) - 1 == F['roca']
        luz = luz.copy(); luz[..., 0] = np.clip(luz[..., 0] * np.where(es_roca, 1, .74) * (1 + tin * .9), 0, 1)
        a = R.acabados(ident, luz, False, True)[0]
        # Unas pocas briznas sueltas en la hierba.
        rng = np.random.default_rng(trozo); medio = R.TONOS[F['musgo'], 1].astype(np.uint8)
        for _ in range(260):
            x, y = int(rng.integers(6, TW - 6)), int(rng.integers(6, TH - 6))
            if (a[y - 3:y + 2, x - 3:x + 4, :3] == medio).all():
                for dx, dy in ((-1, -1), (1, -1), (0, 0), (-2, -2), (2, -2)): a[y + dy, x + dx, :3] = R.TONOS[F['musgo'], 2]
        a[..., 3] = 255; np.save(os.path.join(bpy.app.tempdir, '..', f'selva_{trozo}.npy'), a); print(f'HECHO trozo {trozo}, {time.time() - inicio:.0f} s', flush=True)

if orden == 'unir':
    t = [np.load(os.path.join(bpy.app.tempdir, '..', f'selva_{k}.npy')) for k in range(NX * NY)]
    a = np.concatenate([np.concatenate(t[f * NX:(f + 1) * NX], 1) for f in range(NY)]); R.guardar_png(f'{fuera}/suelo.png', a)
    print('HECHO suelo', a.shape, len(np.unique(a.reshape(-1, 4), axis=0)), 'colores')
