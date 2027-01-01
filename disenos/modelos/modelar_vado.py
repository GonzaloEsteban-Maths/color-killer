"""El vado central de la selva, para la escena de prueba. Crea la imagen del suelo y los arboles y rocas sueltos.

    blender --background --factory-startup --python modelar_vado.py -- carpeta_de_salida [suelo|piezas]

El trazado (rio, sendas y mesetas) sale de las mismas formulas que disenos/mapas, asi que coincide con el mapa del juego.
Usa la camara, el sol, la paleta y los acabados de renderizar.py.
"""
import bpy, json, math, os, re, sys, time
import numpy as np
from mathutils import Matrix, Vector as V
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
import renderizar as R

X0, Y0, ANCHO, ALTO = 190, 40, 740, 480      # trozo del mapa, en unidades del juego (960 x 540)
E = 2                                         # pixeles por unidad
W, H, SUR = ANCHO * E, ALTO * E, 70           # SUR: terreno de mas por abajo, para que las paredes no se corten
M = R.PIXELES_POR_METRO
SENO, COSENO = math.sin(math.radians(R.ANGULO)), math.cos(math.radians(R.ANGULO))
PARED = 1.9                                   # altura de las mesetas, en metros
SEMILLA = 7
fuera = os.path.abspath(sys.argv[sys.argv.index('--') + 1])
partes = sys.argv[sys.argv.index('--') + 2:] or ['suelo', 'piezas']

# ---- Ruido y medidas, iguales que en generar_mapa.js ----
def mul(a, b): return (np.uint64(a & 0xffffffff) * np.uint64(b)) & np.uint64(0xffffffff) if np.isscalar(a) else ((a.astype(np.int64).astype(np.uint64) & np.uint64(0xffffffff)) * np.uint64(b)) & np.uint64(0xffffffff)
def azar2(x, y, k):
    h = (mul(np.asarray(x), 374761393) + mul(np.asarray(y), 668265263) + np.uint64(((k + SEMILLA) * 974711) & 0xffffffff)) & np.uint64(0xffffffff)
    h = mul(h ^ (h >> np.uint64(13)), 1274126177); return (h ^ (h >> np.uint64(16))).astype(np.float64) / 4294967296
suave = lambda t: t * t * (3 - 2 * t)
def ruido(x, y, esc, k):
    x, y = x / esc, y / esc; i, j = np.floor(x).astype(np.int64), np.floor(y).astype(np.int64); u, v = suave(x - i), suave(y - j)
    return (azar2(i, j, k) * (1 - u) + azar2(i + 1, j, k) * u) * (1 - v) + (azar2(i, j + 1, k) * (1 - u) + azar2(i + 1, j + 1, k) * u) * v
nube = lambda x, y, e, k: ruido(x, y, e, k) * .6 + ruido(x, y, e / 2, k + 1) * .27 + ruido(x, y, e / 4, k + 2) * .13
paso = lambda a, b, v: suave(np.clip((v - a) / (b - a), 0, 1))
rio = lambda y: 530 + np.sin(y / 78 + .6) * 48 + np.sin(y / 27) * 7
dist_rio = lambda x, y: np.abs(x - rio(y)) + (ruido(x, y, 9, 40) - .5) * 5
vado = lambda x, y: np.min([np.abs(y - v) for v in (92, 264, 428)], 0)
claro = lambda x, y: np.hypot((x - 155) / 1.25, y - 406) + (nube(x, y, 40, 50) - .5) * 50 - 99
texto = open(os.path.join(AQUI, '../../referencia_godot/juego/claros.gd'), encoding='utf8').read().split('"rutas"')[1].split('],\n\t},')[0]
RUTAS = [np.array(re.findall(r'Vector2\((-?\d+), (-?\d+)\)', l), float) for l in texto.splitlines() if 'Vector2' in l]
def dist_senda(x, y):
    d = np.full(x.shape, 1e9)
    for r in RUTAS:
        for (ax, ay), (bx, by) in zip(r[:-1], r[1:]):
            if max(ax, bx) < X0 - 60 or min(ax, bx) > X0 + ANCHO + 60: continue
            ux, uy = bx - ax, by - ay; t = np.clip(((x - ax) * ux + (y - ay) * uy) / (ux * ux + uy * uy + 1e-9), 0, 1)
            d = np.minimum(d, np.hypot(x - ax - t * ux, y - ay - t * uy))
    return d
def piedras(x, y, celda, k):
    """Bloques irregulares encajados: grieta (0 en la junta), altura y cuesta de cada uno."""
    i, j = np.floor(x / celda).astype(np.int64), np.floor(y / celda).astype(np.int64)
    a = np.full(x.shape, 1e9); b = a.copy(); alto = np.zeros(x.shape); cuesta = np.zeros(x.shape)
    for v in range(-1, 2):
        for u in range(-1, 2):
            p, q = i + u, j + v; ex, ey = x / celda - p - azar2(p, q, k), y / celda - q - azar2(p, q, k + 1); d = np.hypot(ex, ey)
            cerca = d < a; b = np.where(cerca, a, np.minimum(b, d))
            alto = np.where(cerca, azar2(p, q, k + 2), alto); cuesta = np.where(cerca, ex * (azar2(p, q, k + 3) - .5) + ey * (azar2(p, q, k + 4) - .5), cuesta); a = np.where(cerca, d, a)
    return b - a, alto, cuesta

def terreno(x, y):
    """Altura en metros y familia de color de cada punto (x, y en unidades del juego)."""
    se, ri, cl, va = dist_senda(x, y), dist_rio(x, y), claro(x, y), vado(x, y)
    forma = np.min([se - 38, cl - 30, ri - 44, (nube(x, y, 150, 300) - .43) * 260], 0) + (nube(x, y, 34, 310) - .5) * 34
    meseta = np.min([forma, se - 27, cl - 16, ri - 32], 0)
    g, ga, gc = piedras(x + ruido(x, y, 5, 341) * 4, y * 1.25, 11, 340); q, qa, qc = piedras(x, y * 1.2, 4.6, 350)
    orilla = meseta + (ga - .5) * 7; pared = paso(-1, 4, orilla)
    roca = paso(-3, 0, orilla) * (1 - paso(6, 11, orilla + (qa - .5) * 5))
    alto = (nube(x, y, 40, 320) - .5) * .22 + (ruido(x, y, 5, 330) - .5) * .05 + PARED * pared
    alto += roca * (ga * .55 + gc * .8 + qa * .2 + qc * .3 - .16 * (1 - paso(0, .14, g)) - .10)
    canto = paso(29, 25, ri) * paso(17, 20, ri) * paso(13, 20, va)        # piedras de la orilla
    k, ka, kc = piedras(x, y * 1.2, 6, 360)
    alto += canto * (ka * .35 + kc * .4) - .5 * paso(23, 17, ri) * (.25 + .75 * paso(8, 18, va))
    fino, mancha = ruido(x, y, 3, 390), nube(x, y, 26, 380)
    s2 = se + (ruido(x, y, 7, 60) - .5) * 10 + (ruido(x, y, 2.5, 61) - .5) * 4
    fam = np.full(x.shape, R.FAMILIAS.index('tierra'))
    musgo = nube(x, y, 62, 400) + (fino - .5) * .10 + paso(3, 7, orilla) * .06
    fam[(musgo > .47) & (s2 > 12) & (cl > 4)] = R.FAMILIAS.index('musgo')
    fam[(s2 < 9.5) | (cl + (fino - .5) * 6 < 0)] = R.FAMILIAS.index('sendero')
    # Las piedras del cauce poco hondo del vado son de sendero mojado y roca.
    fam[roca > .35] = R.FAMILIAS.index('roca'); fam[(roca > .35) & (nube(x, y, 17, 430) > .60)] = R.FAMILIAS.index('musgo')
    fam[(canto > .4) & (ka > .3)] = R.FAMILIAS.index('roca')
    agua = ri + (fino - .5) * 2 < 18.5
    fam[agua] = R.FAMILIAS.index('agua')
    # Tono propio del suelo: manchas y briznas grandes, para que no quede liso ni compita con las tropas.
    tinte = (mancha - .5) * .55 + (fino - .5) * .22
    tinte = np.where(fam == R.FAMILIAS.index('musgo'), tinte + (ruido(x, y * .5, 1.8, 410) - .5) * .22, tinte)
    onda = ruido(x * .8, y * .32, 3.2, 440) * .6 + ruido(x, y * .4, 8, 441) * .4
    somero = 1 - paso(6, 15, va + (ruido(x, y, 6, 70) - .5) * 7)
    tinte = np.where(agua, (onda - .5) * .9 - .22 + .34 * somero + .3 * paso(14, 18, ri), tinte)
    fam[agua & (somero > .5) & (ka > .62) & (k > .16)] = R.FAMILIAS.index('roca')
    alto = np.where(agua & (fam == R.FAMILIAS.index('roca')), alto + .22, np.where(agua, -.30, alto))
    return alto, fam, tinte

# ---- El suelo no se aplasta: una casilla mide lo mismo a lo ancho que a lo alto ----
def lugar(px, py, z=0): return V((px / M, -py / M / SENO, z))      # de pixel del suelo a metros en la escena

def escena(celda, apoyo):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    e = R.preparar_escena(celda, apoyo); return e
def material(nombre, paleta, relieve=0, grano=8):
    m = bpy.data.materials.new(nombre); m['paleta'], m['relieve'], m['grano'] = paleta, float(relieve), float(grano); return m
def malla(nombre, pts, caras, mat=None, liso=True):
    d = bpy.data.meshes.new(nombre); d.from_pydata([tuple(p) for p in pts], [], caras); d.validate(); o = bpy.data.objects.new(nombre, d)
    bpy.context.scene.collection.objects.link(o)
    if mat: d.materials.append(mat)
    d.polygons.foreach_set('use_smooth', [liso] * len(d.polygons)); return o

# ---- Piezas sueltas: arboles retorcidos y rocas ----
def rama(pts, caras, a, b, r1, r2, lados=7):
    d = (b - a).normalized(); x = d.cross(V((.3, .9, .1))).normalized(); z = d.cross(x); n = len(pts)
    for c, r in ((a, r1), (b, r2)): pts += [c + (x * math.cos(t * math.tau / lados) + z * math.sin(t * math.tau / lados)) * r for t in range(lados)]
    caras += [(n + k, n + (k + 1) % lados, n + lados + (k + 1) % lados, n + lados + k) for k in range(lados)] + [tuple(range(n + lados, n + 2 * lados))]
def arbol(rng, corteza, hoja, tam):
    pts, caras, copas = [], [], []
    def crece(p, ang, sube, largo, r, queda):
        for i in range(3):
            ang += rng.uniform(-.5, .5); sube = float(np.clip(sube + rng.uniform(-.25, .25), .15, 1.4))
            q = p + V((math.cos(ang) * math.cos(sube), math.sin(ang) * math.cos(sube), math.sin(sube))) * largo / 3
            rama(pts, caras, p, q, r * (1 - i * .16), r * (.84 - i * .16)); p = q
        if queda:
            for s in (-1, 1): crece(p, ang + s * rng.uniform(.4, .8), sube * rng.uniform(.5, .9), largo * .7, r * .55, queda - 1)
        else: copas.append(p)
    base = V((rng.uniform(-.15, .15), 0, 1.3 * tam)); rama(pts, caras, V((0, 0, -.1)), base * .5, .34 * tam, .24 * tam); rama(pts, caras, base * .5, base, .24 * tam, .22 * tam)
    giro = rng.uniform(0, 6.28)
    for k in range(5): rama(pts, caras, V((0, 0, .25)), V((math.cos(giro + k * 1.26) * .62, math.sin(giro + k * 1.26) * .62, -.05)) * tam, .16 * tam, .04)
    for k in range(4): crece(base, giro + k * 1.57, rng.uniform(.6, 1.1), 1.5 * tam, .17 * tam, 1)
    tronco = malla('tronco', pts, caras, corteza)
    pts, caras = [], []           # copa: pinas de hojas grandes, no bolas lisas
    for c in copas + [base + V((0, 0, 1.5 * tam))]:
        r = rng.uniform(.55, .85) * tam
        for _ in range(95):
            n = V(rng.normal(size=3)); n.z = abs(n.z) * .9 + .05; n.normalize(); p = c + V((n.x * 1.15, n.y * 1.15, n.z * .62)) * r * rng.uniform(.75, 1.05)
            t = n.cross(V(rng.normal(size=3))).normalized(); s = n.cross(t); caido = (t - n * .35).normalized(); g = rng.uniform(.13, .22) * tam; q = len(pts)
            pts += [p - caido * g, p + s * g * .6 + n * .04, p + caido * g * 1.2, p - s * g * .6 + n * .04]; caras.append((q, q + 1, q + 2, q + 3))
    return [tronco, malla('copa', pts, caras, hoja, False)]
def roca(rng, piedra, musgo, radios):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1); o = bpy.context.object
    planos = [(V(rng.normal(size=3)).normalized(), rng.uniform(.62, .9)) for _ in range(12)]
    for v in o.data.vertices:
        for n, d in planos:      # se le cortan caras planas
            s = v.co.dot(n); v.co -= n * max(0, s - d)
        v.co = V((v.co.x * radios[0], v.co.y * radios[1], max(-.05, v.co.z * radios[2] + radios[2] * .45)))
    o.data.materials.append(piedra); o.data.materials.append(musgo)
    for p in o.data.polygons: p.use_smooth = False; p.material_index = int(p.normal.z > .93)
    return [o]

PIEZAS = {'arbol_1': ('arbol', 1.0), 'arbol_2': ('arbol', 1.18), 'arbol_3': ('arbol', .88), 'arbol_4': ('arbol', 1.08),
          'roca_1': ('roca', (.75, .6, .75)), 'roca_2': ('roca', (.5, .45, .4)), 'roca_3': ('roca', (1.0, .7, 1.15))}
def hacer_pieza(nombre):
    clase, tam = PIEZAS[nombre]; rng = np.random.default_rng(sum(map(ord, nombre)) * 7)
    mat = {n: bpy.data.materials.get(n) or material(n, p, r, g) for n, p, r, g in (('corteza', 'cuero', .7, 7), ('hoja', 'follaje', 0, 1), ('piedra', 'roca', .5, 4), ('verdin', 'musgo', .4, 6))}
    return arbol(rng, mat['corteza'], mat['hoja'], tam) if clase == 'arbol' else roca(rng, mat['piedra'], mat['verdin'], tam)

def repartir():
    """Donde va cada arbol y cada roca: fuera de sendas, rio y paredes, y sin tapar el paso."""
    rng = np.random.default_rng(11); sitios = []
    for _ in range(9000):
        ux, uy = rng.uniform(X0 + 14, X0 + ANCHO - 14), rng.uniform(Y0 + 40, Y0 + ALTO - 4); a = np.array([ux]), np.array([uy])
        es_roca = rng.random() < .045; bosque = nube(*a, 75, 20)[0]
        if not es_roca and bosque < .53: continue
        radio = 7 if es_roca else 13
        if dist_rio(*a)[0] < 26 + radio or claro(*a)[0] < 14 or dist_senda(*a)[0] < 13 + radio: continue
        if min(dist_senda(a[0], a[1] - t)[0] for t in range(6, 13 if es_roca else 49, 6)) < 11: continue
        z = [float(terreno(np.array([ux + dx]), np.array([uy + dy]))[0][0]) for dx, dy in ((0, 0), (7, 0), (-7, 0), (0, 6), (0, -6), (0, 14))]
        if max(z) - min(z) > .45 or any(math.hypot(ux - s[1], (uy - s[2]) * 1.2) < radio + s[4] for s in sitios): continue
        n = f'roca_{rng.integers(1, 4)}' if es_roca else f'arbol_{rng.integers(1, 5)}'
        sitios.append((n, ux, uy, z[0], radio))
        if len(sitios) >= 92: break
    return sitios

def dos_capas(mats):
    R.capa(mats, 'id'); i = R.renderizar(); R.capa(mats, 'luz'); return i, R.renderizar()

inicio = time.time()
if 'piezas' in partes:
    for nombre in PIEZAS:
        celda, apoyo = ([176, 176], [88, 144]) if nombre.startswith('arbol') else ([80, 72], [40, 48])
        escena(celda, apoyo); hacer_pieza(nombre)
        mats = R.preparar_materiales([o for o in bpy.data.objects if o.type == 'MESH'])
        a, b = R.acabados(*dos_capas(mats))
        if a[[0, -1], :, 3].any() or a[:, [0, -1], 3].any(): print('AVISO', nombre, 'toca el borde')
        R.guardar_png(f'{fuera}/a/{nombre}.png', a); R.guardar_png(f'{fuera}/b/{nombre}.png', b)
    print(f'HECHO piezas en {time.time() - inicio:.0f} s')

if 'suelo' in partes:
    ex = 60                                            # margen a los lados, para que entren sombras de fuera
    NX, NY = W + 2 * ex, H + SUR + ex
    px, py = np.meshgrid(np.arange(NX) - ex + .0, np.arange(NY) - ex + .0); ux, uy = X0 + px / E, Y0 + py / E
    alto, fam, tinte = terreno(ux, uy)
    escena([W, H], [0, 0]); e = bpy.context.scene
    e.camera.data.ortho_scale = max(W, H) / M; e.camera.data.clip_end = 600
    pts = np.stack([px / M, -py / M / SENO, alto], -1).reshape(-1, 3).astype(np.float32)
    ids = np.arange(NX * NY).reshape(NY, NX); cu = np.stack([ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:], ids[:-1, :-1]], -1).reshape(-1, 4)
    d = bpy.data.meshes.new('suelo'); d.vertices.add(len(pts)); d.vertices.foreach_set('co', pts.ravel())
    d.loops.add(cu.size); d.loops.foreach_set('vertex_index', cu.ravel().astype(np.int32)); d.polygons.add(len(cu))
    d.polygons.foreach_set('loop_start', np.arange(0, cu.size, 4, dtype=np.int32)); d.update(calc_edges=True)
    d.polygons.foreach_set('use_smooth', np.ones(len(cu), bool))
    suelo = bpy.data.objects.new('suelo', d); e.collection.objects.link(suelo)
    # Familia y tinte viajan en cada punto: rojo = familia, verde = tinte.
    at = d.color_attributes.new('datos', 'FLOAT_COLOR', 'POINT'); c = np.ones((len(pts), 4), np.float32)
    c[:, 0] = (fam.ravel() + 1) * 10 / 255; c[:, 1] = np.clip(tinte.ravel() + .5, 0, 1); c[:, 2] = 0; at.data.foreach_set('color', c.ravel())
    m = material('suelo', 'tierra'); d.materials.append(m); mats = R.preparar_materiales([suelo])
    n = m.node_tree; leer = n.nodes.new('ShaderNodeVertexColor'); leer.layer_name = 'datos'; n.links.new(leer.outputs['Color'], n.nodes['id'].inputs['Color'])
    sitios = repartir()
    for nombre in PIEZAS:                              # solo dan sombra: se ven como sprites aparte
        modelo = None
        for s in [s for s in sitios if s[0] == nombre]:
            if modelo is None: modelo = hacer_pieza(nombre); copia = modelo
            else: copia = [o.copy() for o in modelo]; [e.collection.objects.link(o) for o in copia]
            for o in copia: o.location = lugar((s[1] - X0) * E, (s[2] - Y0) * E, s[3]); o.visible_camera = False
    ident, luz = dos_capas(mats)
    tin = ident[..., 1] - .5; ident = ident.copy()
    # Matas, chinas y brillos del agua: dibujitos de pocos pixeles repartidos por el suelo llano.
    dibujos = {'musgo': [(0, 0, -.8), (-1, -1, .9), (1, -1, .9), (0, -1, -.5), (-2, -2, .9), (2, -2, .9), (0, -2, .9)],
               'tierra': [(0, 0, .8), (1, 0, .8), (0, 1, -.8), (1, 1, -.8)], 'sendero': [(0, 0, .55), (1, 0, .55), (1, 1, -.7), (2, 1, -.7)],
               'agua': [(k, 0, .95) for k in range(-3, 4)] + [(k, 1, .95) for k in range(-1, 2)]}
    rng = np.random.default_rng(5); mapa = np.rint(R.bloques(ident[..., 0]).max(-1) * 255 / 10).astype(int) - 1; puestos = 0
    llano = R.bloques(luz[..., 0]); llano = (llano.min(-1) > .5) & (llano.max(-1) < .72)
    while puestos < 3300:
        x, y = int(rng.integers(6, W - 6)), int(rng.integers(6, H - 6)); nombre = R.FAMILIAS[mapa[y, x]]; puestos += 1
        if nombre not in dibujos or not llano[y - 2:y + 2, x - 2:x + 3].all() or (nombre != 'musgo' and rng.random() < .45): continue
        for dx, dy, v in dibujos[nombre]:
            if mapa[y + dy, x + dx] == mapa[y, x]: tin[(y + dy) * R.MUESTRAS:(y + dy + 1) * R.MUESTRAS, (x + dx) * R.MUESTRAS:(x + dx + 1) * R.MUESTRAS] = v
    # El suelo llano se queda en el tono medio, para que las tropas destaquen; la roca conserva toda su luz.
    es_roca = np.rint(ident[..., 0] * 255 / 10) - 1 == R.FAMILIAS.index('roca')
    sombra_de_tinte = luz.copy(); sombra_de_tinte[..., 0] = np.clip(luz[..., 0] * np.where(es_roca, 1, .74) * (1 + tin * .9), 0, 1)
    a, b = R.acabados(ident, sombra_de_tinte, False)
    a[..., 3] = b[..., 3] = 255
    R.guardar_png(f'{fuera}/a/suelo.png', a); R.guardar_png(f'{fuera}/b/suelo.png', b)
    # En pantalla, lo que esta alto se ve mas arriba: "sube" son esos pixeles.
    json.dump({'origen': [X0, Y0], 'piezas': [{'n': s[0], 'x': round((s[1] - X0) * E), 'y': round((s[2] - Y0) * E), 'sube': round(s[3] * COSENO * M)} for s in sitios]},
              open(f'{fuera}/vado.json', 'w'), indent=1)
    print(f'HECHO suelo con {len(sitios)} piezas en {time.time() - inicio:.0f} s; luz media {np.median(luz[..., 0]):.2f}')
