"""Vistas de referencia y control de silueta para la migracion a 3D (skills/migrar-unidad-3d-unity).

    blender --background --factory-startup --python vistas.py -- guerrero_maza_1 [--modelo nuevo.blend] [--solo-control | --solo-vistas] [--solo reposo]

Deja en migracion/<unidad>/ una lamina por momento (reposo, golpe, caida y paso). Cada lamina tiene cuatro filas:
    1. modelo en grande: sur, suroeste, oeste, noroeste     2. sprites del juego en esas mismas direcciones
    3. modelo en grande: norte, noreste, este, sureste      4. sprites del juego en esas mismas direcciones
y control.json, con cuanto coincide la silueta (interseccion entre union) en todas las poses y direcciones.
Con --modelo mide otro modelo contra los mismos sprites y lo deja en una subcarpeta con su nombre, sin pisar la referencia.
En ese caso cada lamina lleva una fila mas con la diferencia: gris coincide, verde sobra y rojo falta.
Con --solo mide una sola animacion y no guarda nada. Las opciones --solo-control y --solo-vistas se pueden lanzar a la vez.
--malla elige una malla del archivo, si tiene varias. --cerca saca solo cerca_<malla>.png, con la camara baja.
--tira atacar:1:19 saca una animacion entera: accion, direccion (0 sur, 1 suroeste...) y cuantas imagenes.
--video saca animaciones.mp4 con andar, atacar y morir, y luego lo repite cuatro veces mas lento.
--poses elige cuales, y vale entre dos fotogramas: --poses atacar:1,atacar:2.5
No cambia nada del juego ni de los modelos: solo los lee. La camara y las luces son las de renderizar.py.
"""
import json, math, os, sys
AQUI = os.path.dirname(os.path.abspath(__file__)); MODELOS = os.path.join(AQUI, '..', 'modelos')
sys.path.insert(0, MODELOS); sys.dont_write_bytecode = True
import bpy, numpy as np
import renderizar as R

AUMENTO = 4                                             # cuanto mas grandes que el sprite son las vistas
MOMENTOS = {'reposo': ('reposo', 0), 'golpe': ('atacar', 3), 'caida': ('morir', 2), 'paso': ('caminar', 1)}
DIRECCIONES = ('sur', 'suroeste', 'oeste', 'noroeste', 'norte', 'noreste', 'este', 'sureste')
FONDO = (92, 88, 82, 255)
BASE = R.PIXELES_POR_METRO
MALLA = None                                            # con --malla, la unica del archivo que se mira


def leer_png(ruta):
    im = bpy.data.images.load(os.path.abspath(ruta)); im.colorspace_settings.name = 'Non-Color'
    px = np.array(im.pixels[:], np.float32).reshape(im.size[1], im.size[0], 4)[::-1]
    bpy.data.images.remove(im)
    return np.rint(px * 255).astype(np.uint8)


def montar(ficha, modelo, aumento, angulo=R.ANGULO):
    R.PIXELES_POR_METRO = BASE * ficha.get('escala', 1) * aumento
    bpy.ops.wm.read_factory_settings(use_empty=True)
    R.preparar_escena([c * aumento for c in ficha['celda']], [a * aumento for a in ficha['apoyo']], angulo)
    objetos = R.cargar(modelo)
    for o in [o for o in objetos if o.type == 'MESH' and MALLA not in (None, o.name)]:
        objetos.remove(o); bpy.data.objects.remove(o)
    for o in objetos: o.hide_render = False
    eje = bpy.data.objects.new('eje', None); bpy.context.scene.collection.objects.link(eje)
    for o in objetos:
        if not o.parent: o.parent = eje
    mallas = [o for o in objetos if o.type == 'MESH']
    for o in mallas:
        for m in o.data.materials:
            if m and m.name.split('.')[0] in ficha.get('paletas', {}): m['paleta'] = ficha['paletas'][m.name.split('.')[0]]
    return eje, mallas, next((o for o in objetos if o.type == 'ARMATURE'), None), R.preparar_materiales(mallas)


def poner(eje, esqueleto, accion, k, d):
    ad = esqueleto.animation_data_create(); ad.action = bpy.data.actions[accion]; ad.action_slot = ad.action.slots[0]
    eje.rotation_euler.z = -d * math.pi / 4
    k = k * ad.action.get('paso', 1)                    # las animaciones nuevas tienen varios pasos por fotograma del juego
    bpy.context.scene.frame_set(int(k), subframe=k - int(k))


def silueta(mats, contorno):
    """Solo el hueco que ocupa: no necesita la luz, y asi tarda la mitad."""
    R.capa(mats, 'id'); ident = R.renderizar()
    return R.acabados(ident, ident, contorno, True)[0][..., 3] > 127


def sacar(mats, contorno):
    R.capa(mats, 'id'); ident = R.renderizar()
    R.capa(mats, 'luz'); luz = R.renderizar()
    return R.acabados(ident, luz, contorno)


def sobre_fondo(px):
    return np.where(px[..., 3:] > 127, px, np.array(FONDO, np.uint8))


def diferencia(grande, sprite):
    """En gris lo que coincide, en verde lo que sobra y en rojo lo que falta respecto al sprite."""
    h, w = sprite.shape[:2]; x = np.pad(grande[..., 3].reshape(h, AUMENTO, w, AUMENTO).mean((1, 3)) >= 127, 1)
    x = (x | np.roll(x, 1, 0) | np.roll(x, -1, 0) | np.roll(x, 1, 1) | np.roll(x, -1, 1))[1:-1, 1:-1]     # el contorno
    y = sprite[..., 3] > 127; px = np.zeros((h, w, 4), np.uint8)
    for zona, color in ((x & y, (150, 146, 140)), (x & ~y, (90, 220, 90)), (y & ~x, (230, 60, 50))): px[zona] = (*color, 255)
    return px.repeat(AUMENTO, 0).repeat(AUMENTO, 1)


def control(ficha, modelo, salida, casilla, solo):
    """Todas las poses, al tamano del juego."""
    medir = {a: q for a, q in ficha['animaciones'].items() if solo in (None, a)}
    eje, mallas, esq, mats = montar(ficha, modelo, 1)
    for o in mallas: print('MALLA', o.name, len(o.data.polygons), 'caras', len(o.data.materials), 'materiales')
    print('HUESOS', len(esq.data.bones), 'con padre', sum(b.parent is not None for b in esq.data.bones))
    medidas = []
    for a, datos in medir.items():
        for d in range(8):
            for k in range(datos['fotogramas']):
                poner(eje, esq, a, k, d)
                x = silueta(mats, ficha.get('contorno', True)); y = casilla(a, d, k)[..., 3] > 127
                medidas.append((round(float((x & y).sum() / (x | y).sum() * 100), 2), a, DIRECCIONES[d], k))
    resumen = {a: {'peor': min(m[0] for m in medidas if m[1] == a),
                   'media': round(float(np.mean([m[0] for m in medidas if m[1] == a])), 2)} for a in medir}
    print('CONTROL', len(medidas), 'poses', resumen, 'peor', min(medidas))
    if solo: return
    json.dump({'modelo': os.path.basename(modelo), 'poses': len(medidas), 'resumen': resumen, 'peores': sorted(medidas)[:10]},
              open(os.path.join(salida, f'control{"_" + MALLA if MALLA else ""}.json'), 'w', encoding='utf8'), indent=1)


def laminas(ficha, modelo, salida, casilla, original):
    """El modelo en grande y, debajo, el sprite del juego al mismo tamano."""
    eje, mallas, esq, mats = montar(ficha, modelo, AUMENTO)
    for momento, (a, k) in MOMENTOS.items():
        grandes, sprites = [], []
        for d in range(8):
            poner(eje, esq, a, k, d)
            grandes.append(sacar(mats, False)[1])
            sprites.append(casilla(a, d, k).repeat(AUMENTO, 0).repeat(AUMENTO, 1))
        todo = np.any([g[..., 3] > 0 for g in grandes + sprites], axis=0)
        ys, xs = np.where(todo.any(1))[0], np.where(todo.any(0))[0]
        corte = np.s_[max(ys[0] - 12, 0):ys[-1] + 13, max(xs[0] - 12, 0):xs[-1] + 13]
        filas = [np.concatenate([sobre_fondo(p[corte]) for p in q[i:i + 4]], 1) for i in (0, 4) for q in ((grandes, sprites, [diferencia(g, s[::AUMENTO, ::AUMENTO]) for g, s in zip(grandes, sprites)]) if original is False else (grandes, sprites))]
        R.guardar_png(os.path.join(salida, f'vista_{momento}.png'), np.concatenate(filas, 0))
        print('LAMINA', momento)


def cerca(ficha, modelo, salida, poses):
    """De cerca y con la camara baja, para juzgar el modelo. No se compara con nada."""
    R.MUESTRAS = 2; filas = []
    eje, mallas, esq, mats = montar(ficha, modelo, 10, 15)
    for a, k in poses:
        fila = []
        for d in (0, 1, 3, 6):
            poner(eje, esq, a, k, d); fila.append(sobre_fondo(sacar(mats, False)[1]))
        filas.append(np.concatenate([q[200:1060, 180:960] for q in fila], 1))
    R.guardar_png(os.path.join(salida, f'cerca{"_" + MALLA if MALLA else ""}.png'), np.concatenate(filas, 0)); print('CERCA')


def tira(ficha, modelo, salida, accion, d, cuantos):
    """Una animacion entera desde una direccion, de izquierda a derecha y de arriba abajo."""
    R.MUESTRAS = 2; eje, mallas, esq, mats = montar(ficha, modelo, 6, 15); q = ficha['animaciones'][accion]; fotos = []
    for i in range(cuantos):
        poner(eje, esq, accion, i * q['fotogramas'] / (cuantos - 1), d); fotos.append(sobre_fondo(sacar(mats, False)[1])[90:640, 40:660])
    while len(fotos) % 6: fotos.append(np.full_like(fotos[0], 60))
    R.guardar_png(os.path.join(salida, f'tira_{accion}_{DIRECCIONES[d]}.png'), np.concatenate([np.concatenate(fotos[i:i + 6], 1) for i in range(0, len(fotos), 6)], 0)); print('TIRA', accion)


def video(ficha, modelo, salida, d):
    """Andar, atacar y morir a la vez: primero a su velocidad y luego a la cuarta parte."""
    import tempfile, shutil
    R.MUESTRAS = 1; eje, mallas, esq, mats = montar(ficha, modelo, 4); lista = []
    for a in ('caminar', 'atacar', 'morir'):
        q = ficha['animaciones'][a]; n = round(30 * q['fotogramas'] / q['velocidad']); fotos = []
        for i in range(n + (a != 'caminar')): poner(eje, esq, a, i * q['fotogramas'] / n, d); fotos.append(sobre_fondo(sacar(mats, False)[1]))
        lista.append(fotos + [fotos[-1]] * {'caminar': 0, 'atacar': 11, 'morir': 23}[a])
    carpeta = tempfile.mkdtemp(); orden = [i for i in range(120)] + [i // 4 for i in range(240)]
    for k, i in enumerate(orden): R.guardar_png(os.path.join(carpeta, f'{k:04}.png'), np.concatenate([x[i % len(x)] for x in lista], 1))
    alto, ancho = lista[0][0].shape[0], lista[0][0].shape[1] * 3
    e = bpy.data.scenes.new('video'); e.sequence_editor_create(); t = e.sequence_editor.strips.new_image('v', os.path.join(carpeta, '0000.png'), 1, 1)
    for k in range(1, len(orden)): t.elements.append(f'{k:04}.png')
    r = e.render; r.resolution_x, r.resolution_y, r.resolution_percentage, r.fps = ancho, alto, 100, 30; e.frame_start, e.frame_end = 1, len(orden); e.view_settings.view_transform = 'Standard'
    r.image_settings.media_type = 'VIDEO'; r.image_settings.file_format = 'FFMPEG'; r.ffmpeg.format = 'MPEG4'; r.ffmpeg.codec = 'H264'; r.ffmpeg.constant_rate_factor = 'HIGH'
    r.filepath = os.path.join(salida, 'animaciones.mp4'); r.use_file_extension = False; bpy.context.window.scene = e; bpy.ops.render.render(animation=True); shutil.rmtree(carpeta); print('VIDEO', r.filepath, ancho, alto)


def main():
    global MALLA
    args = sys.argv[sys.argv.index('--') + 1:]
    unidad = args[0]
    MALLA = args[args.index('--malla') + 1] if '--malla' in args else None
    ficha = json.load(open(os.path.join(MODELOS, unidad + '.json'), encoding='utf8'))
    modelo = os.path.abspath(args[args.index('--modelo') + 1]) if '--modelo' in args else os.path.join(MODELOS, ficha['modelo'])
    salida = os.path.join(AQUI, unidad, *([os.path.splitext(os.path.basename(modelo))[0]] if '--modelo' in args else []))
    solo = args[args.index('--solo') + 1] if '--solo' in args else None
    if not solo: os.makedirs(salida, exist_ok=True)
    w, h = ficha['celda']
    hojas = {a: leer_png(os.path.join(AQUI, '..', 'unidades', unidad, a + '.png')) for a in ficha['animaciones']}
    casilla = lambda a, d, k: hojas[a][d * h:(d + 1) * h, k * w:(k + 1) * w]

    poses = args[args.index('--poses') + 1] if '--poses' in args else 'reposo:0,atacar:3'
    if '--tira' in args:
        a, d, n = args[args.index('--tira') + 1].split(':'); return tira(ficha, modelo, salida, a, int(d), int(n))
    if '--video' in args: return video(ficha, modelo, salida, 1)
    if '--cerca' in args: return cerca(ficha, modelo, salida, [(q.split(':')[0], float(q.split(':')[1])) for q in poses.split(',')])
    if '--solo-vistas' not in args: control(ficha, modelo, salida, casilla, solo)
    if not solo and '--solo-control' not in args: laminas(ficha, modelo, salida, casilla, '--modelo' not in args)


main()
