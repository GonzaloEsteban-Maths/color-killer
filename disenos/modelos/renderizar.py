"""Convierte un modelo 3D en hojas de sprites, en 8 direcciones y con dos acabados.

    blender --background --factory-startup --python renderizar.py -- ficha.json carpeta_de_salida [opciones]

La ficha es un JSON al lado del modelo:
    {"modelo": "guerrero.blend", "celda": [96, 96], "apoyo": [48, 72], "direcciones": 8,
     "animaciones": {"caminar": {"fotogramas": 8, "velocidad": 10}}}
"escala" (opcional) agranda el modelo entero sin agrandar los pixeles: 1.65 hace que uno de 4,8 m mida 8.
"paletas" (opcional) cambia la familia de color de un material: {"hueso": "rojo"}.
"modelo" puede ser .blend o .glb. El modelo mide en metros, pisa el suelo en (0, 0, 0) y mira hacia -Y.
Cada animacion es una accion con ese nombre, con un fotograma por numero desde el 0. Sin animaciones, hace una imagen fija.
Los materiales con la propiedad "paleta" usan esa familia de paleta.json; los demas, la mas parecida a su color.

Opciones: --angulo 45   --solo caminar   --direccion 0   --sin-sombra   --final

Salida: a/ (pixel art marcado) y b/ (prerrenderizado clasico), con un PNG por animacion: columnas = fotogramas y
filas = direcciones (sur, suroeste, oeste, noroeste, norte, noreste, este, sureste). Las sombras van aparte.
Con --final solo hace el acabado elegido, el A, y lo deja como lo usa el juego: caminar.png y sombra_caminar.png.
Un material con la propiedad "brillo" (de 0 a 1) no recibe luz: siempre tiene ese tono. Es para el fuego y los ojos.
"""
import bpy, json, math, os, struct, sys, tempfile, time, zlib
import numpy as np
from mathutils import Matrix, Vector

# Lo que NO cambia de un modelo a otro. Si se toca algo, hay que volver a renderizarlo todo.
PIXELES_POR_METRO = 24
ANGULO = 45.0                       # inclinacion de la camara respecto al suelo
SOL = Vector((0.72, -0.36, -1.15))   # hacia donde viaja la luz: viene de arriba a la izquierda
FUERZA_SOL, FUERZA_RELLENO, FUERZA_CIELO = 2.1, 1.25, 0.24
MUESTRAS = 4                        # se renderiza a 4x y luego se reduce
CORTES = (0.30, 0.62)               # de sombra a medio y de medio a luz, en el acabado A
AQUI = os.path.dirname(os.path.abspath(__file__))
PALETA = json.load(open(os.path.join(AQUI, 'paleta.json'), encoding='utf8'))['familias']
FAMILIAS = list(PALETA)
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32)
TONOS = np.array([[rgb(t) for t in PALETA[f]['tonos']] for f in FAMILIAS])
CONTORNOS = np.array([rgb(PALETA[f]['contorno']) for f in FAMILIAS])


def guardar_png(ruta, px):
    """px: alto x ancho x 4, uint8. Se escribe a mano para que ningun color cambie."""
    alto, ancho = px.shape[:2]
    datos = np.zeros((alto, ancho * 4 + 1), np.uint8)
    datos[:, 1:] = px.reshape(alto, -1)
    trozo = lambda t, b: struct.pack('>I', len(b)) + t + b + struct.pack('>I', zlib.crc32(t + b))
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    with open(ruta, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + trozo(b'IHDR', struct.pack('>IIBBBBB', ancho, alto, 8, 6, 0, 0, 0))
                + trozo(b'IDAT', zlib.compress(datos.tobytes(), 9)) + trozo(b'IEND', b''))


# ---- Escena: camara, luces y materiales ----
def preparar_escena(celda, apoyo, angulo=ANGULO):
    e = bpy.context.scene
    if os.getenv('RENDER_CPU'):
        e.render.engine = 'CYCLES'
        e.cycles.device = 'CPU'
        e.cycles.samples = 2
        e.cycles.max_bounces = 0
        e.cycles.use_denoising = False
        e.render.use_persistent_data = True
    else:
        e.render.engine = 'BLENDER_EEVEE'
    e.render.resolution_x, e.render.resolution_y = celda[0] * MUESTRAS, celda[1] * MUESTRAS
    e.render.resolution_percentage = 100
    e.render.film_transparent = True
    e.render.dither_intensity = 0
    e.render.filter_size = 0.01
    e.render.image_settings.file_format = 'PNG'
    e.render.image_settings.color_mode = 'RGBA'
    e.render.image_settings.compression = 0
    e.view_settings.view_transform = 'Raw'
    e.eevee.taa_render_samples = 16
    e.world = bpy.data.worlds.new('cielo')
    e.world.color = (FUERZA_CIELO,) * 3
    a = math.radians(angulo)
    arriba, atras = Vector((0, math.sin(a), math.cos(a))), Vector((0, -math.cos(a), math.sin(a)))
    cam = bpy.data.objects.new('camara', bpy.data.cameras.new('camara'))
    e.collection.objects.link(cam)
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = max(celda) / PIXELES_POR_METRO
    cam.data.clip_end = 400
    cam.rotation_euler = (math.pi / 2 - a, 0, 0)
    # El punto de apoyo del modelo cae siempre en el mismo pixel de la celda.
    cam.location = atras * 100 + Vector(((celda[0] / 2 - apoyo[0]) / PIXELES_POR_METRO, 0, 0)) \
        + arriba * ((apoyo[1] - celda[1] / 2) / PIXELES_POR_METRO)
    e.camera = cam
    def sol(nombre, hacia, fuerza, sombra):
        o = bpy.data.objects.new(nombre, bpy.data.lights.new(nombre, 'SUN'))
        e.collection.objects.link(o)
        o.rotation_euler = hacia.to_track_quat('-Z', 'Y').to_euler()
        o.data.energy, o.data.use_shadow, o.data.angle = fuerza, sombra, math.radians(1)
    sol('sol', SOL, FUERZA_SOL, True)
    sol('relleno', Vector((0.55, 1.0, -0.75)), FUERZA_RELLENO, False)   # desde la camara, para que el frente no quede negro
    return e


def familia_de(mat):
    if mat.get('paleta') in PALETA:
        return FAMILIAS.index(mat['paleta'])
    color = np.array(mat.diffuse_color[:3])
    if mat.node_tree:
        for n in mat.node_tree.nodes:
            if n.type == 'BSDF_PRINCIPLED':
                entrada = n.inputs['Base Color']
                color = np.array(entrada.default_value[:3])
                if entrada.is_linked and entrada.links[0].from_node.type == 'TEX_IMAGE':
                    px = np.array(entrada.links[0].from_node.image.pixels[:]).reshape(-1, 4)
                    color = px[px[:, 3] > .5][:, :3].mean(0) ** 2.2
    srgb = np.clip(color, 0, 1) ** (1 / 2.2) * 255
    return int(np.argmin(((TONOS[:, 1] - srgb) ** 2).sum(1)))


def preparar_materiales(objetos):
    """Cada material tiene dos caras: 'luz' (blanco mate, con su relieve) e 'id' (que familia de color es)."""
    usados = {r.material for o in objetos for r in o.material_slots if r.material}
    for m in usados:
        fam, relieve, grano = familia_de(m), m.get('relieve', 0.0), m.get('grano', 14.0)
        m.use_nodes = True
        n = m.node_tree
        n.nodes.clear()
        fin = n.nodes.new('ShaderNodeOutputMaterial'); fin.name = 'fin'
        luz = n.nodes.new('ShaderNodeBsdfDiffuse'); luz.name = 'luz'
        luz.inputs['Color'].default_value = (.8, .8, .8, 1)
        if relieve:
            pos, ruido, bulto = (n.nodes.new('ShaderNode' + t) for t in ('TexCoord', 'TexNoise', 'Bump'))
            ruido.inputs['Scale'].default_value = grano
            bulto.inputs['Strength'].default_value = relieve
            bulto.inputs['Distance'].default_value = .05
            n.links.new(pos.outputs['Object'], ruido.inputs['Vector'])
            n.links.new(ruido.outputs['Fac'] if 'Fac' in ruido.outputs else ruido.outputs[0], bulto.inputs['Height'])
            n.links.new(bulto.outputs['Normal'], luz.inputs['Normal'])
        if 'brillo' in m:
            n.nodes.remove(luz); luz = n.nodes.new('ShaderNodeEmission'); luz.name = 'luz'
            luz.inputs['Color'].default_value = (m['brillo'],) * 3 + (1,)
        ident = n.nodes.new('ShaderNodeEmission'); ident.name = 'id'
        ident.inputs['Color'].default_value = ((fam + 1) * 10 / 255,) * 3 + (1,)
    return usados


def capa(materiales, cual):
    for m in materiales:
        n = m.node_tree
        n.links.new(n.nodes[cual].outputs[0], n.nodes['fin'].inputs['Surface'])
    bpy.context.scene.eevee.taa_render_samples = 1 if cual == 'id' else 16


TEMPORAL = os.path.join(tempfile.mkdtemp(), 'capa.png')
def renderizar():
    e = bpy.context.scene
    e.render.filepath = TEMPORAL
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(TEMPORAL)
    im.colorspace_settings.name = 'Non-Color'
    px = np.empty(im.size[0] * im.size[1] * 4, np.float32)
    im.pixels.foreach_get(px)
    px = px.reshape(im.size[1], im.size[0], 4)[::-1]
    bpy.data.images.remove(im)
    return px


# ---- De las dos capas a los dos acabados ----
def bloques(m):
    """Agrupa cada cuadro de 4x4 puntos, que sera un pixel."""
    h, w = m.shape[0] // MUESTRAS, m.shape[1] // MUESTRAS
    return m.reshape(h, MUESTRAS, w, MUESTRAS).transpose(0, 2, 1, 3).reshape(h, w, -1)


def acabados(ident, luz, contorno=True, solo_a=False):
    fam = np.rint(ident[..., 0] * 255 / 10).astype(int) - 1
    fam[ident[..., 3] < .5] = -1
    fam = np.clip(fam, -1, len(FAMILIAS) - 1)
    f, l = bloques(fam), bloques(luz[..., 0])
    votos = np.stack([(f == k).sum(-1) for k in range(len(FAMILIAS))], -1)
    lleno = votos.sum(-1) >= MUESTRAS * MUESTRAS / 2
    gana = votos.argmax(-1)
    igual = f == gana[..., None]
    media = (l * igual).sum(-1) / np.maximum(igual.sum(-1), 1)
    h, w = lleno.shape
    # A: tres tonos por material, bordes duros y contorno.
    a = np.zeros((h, w, 4), np.uint8)
    tono = (media > CORTES[0]).astype(int) + (media > CORTES[1])
    a[..., :3] = TONOS[gana, tono]
    a[..., 3] = lleno * 255
    if contorno:
        vecino = np.zeros((h, w), bool); de = np.zeros((h, w), int)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            q = np.roll(lleno, (dy, dx), (0, 1)); g = np.roll(gana, (dy, dx), (0, 1))
            if dy: q[0 if dy > 0 else -1] = False
            if dx: q[:, 0 if dx > 0 else -1] = False
            nuevo = q & ~vecino; de[nuevo] = g[nuevo]; vecino |= q
        borde = vecino & ~lleno
        a[borde, :3] = CONTORNOS[de[borde]]; a[borde, 3] = 255
    if solo_a:
        return a, a
    # B: la luz se reparte de forma continua entre los tonos y cada pixel mezcla sus 16 puntos.
    v = np.clip(l * 1.0, 0, 1.15)
    t = np.clip((v - .12) / .68, 0, 1) * 2
    i = np.minimum(t.astype(int), 1); r = (t - i)[..., None]
    k = np.maximum(f, 0)
    color = TONOS[k, i] * (1 - r) + TONOS[k, i + 1] * r
    color *= np.clip(.62 + v * 2.2, 0, 1)[..., None]                              # los rincones se hunden
    color += (255 - color) * np.clip(v - .92, 0, .2)[..., None]                    # y los cantos brillan un poco
    peso = (f >= 0)[..., None]
    b = np.zeros((h, w, 4), np.uint8)
    b[..., :3] = np.clip((color * peso).sum(2) / np.maximum(peso.sum(2), 1), 0, 255)
    b[..., 3] = lleno * 255
    b[~lleno] = 0
    return a, b


# ---- Carga y bucle principal ----
def cargar(ruta):
    if ruta.endswith('.blend'):
        with bpy.data.libraries.load(ruta) as (de, a):
            a.objects, a.actions = de.objects, de.actions
        objetos = [o for o in a.objects if o and o.type in ('MESH', 'ARMATURE', 'EMPTY')]
        for o in objetos:
            bpy.context.scene.collection.objects.link(o)
    else:
        antes = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=ruta)
        objetos = [o for o in bpy.data.objects if o not in antes]
    return objetos


def main():
    global PIXELES_POR_METRO
    args = sys.argv[sys.argv.index('--') + 1:]
    ruta, salida = os.path.abspath(args[0]), os.path.abspath(args[1])
    final = '--final' in args
    opcion = lambda n, d=None: args[args.index(n) + 1] if n in args else d
    ficha = json.load(open(ruta, encoding='utf8'))
    celda, apoyo = ficha['celda'], ficha['apoyo']
    PIXELES_POR_METRO *= ficha.get('escala', 1)
    dirs = [int(opcion('--direccion'))] if '--direccion' in args else range(ficha.get('direcciones', 8))
    inicio = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    e = preparar_escena(celda, apoyo, float(opcion('--angulo', ANGULO)))
    objetos = cargar(os.path.join(os.path.dirname(ruta), ficha['modelo']))
    eje = bpy.data.objects.new('eje', None); e.collection.objects.link(eje)
    for o in objetos:
        if not o.parent:
            o.parent = eje
    mallas = [o for o in objetos if o.type == 'MESH']
    for o in mallas:
        for m in o.data.materials:
            if m and m.name.split('.')[0] in ficha.get('paletas', {}):
                m['paleta'] = ficha['paletas'][m.name.split('.')[0]]
    mats = preparar_materiales(mallas)
    esqueleto = next((o for o in objetos if o.type == 'ARMATURE'), None)
    # Suelo blanco que solo se usa para recoger la sombra.
    bpy.ops.mesh.primitive_plane_add(size=60)
    suelo = bpy.context.object
    blanco = bpy.data.materials.new('suelo'); suelo.data.materials.append(blanco)
    preparar_materiales([suelo]); capa([blanco], 'luz')
    anims = ficha.get('animaciones') or {'fijo': {'fotogramas': 1, 'velocidad': 1}}
    renders, avisos = 0, []
    for nombre, datos in anims.items():
        if opcion('--solo', nombre) != nombre:
            continue
        n = datos['fotogramas']
        if esqueleto and nombre in bpy.data.actions:
            ad = esqueleto.animation_data_create()
            ad.action = bpy.data.actions[nombre]
            ad.action_slot = ad.action.slots[0]
        hojas = {q: np.zeros((celda[1] * len(dirs), celda[0] * n, 4), np.uint8) for q in 'abs'}
        for fila, d in enumerate(dirs):
            eje.rotation_euler.z = -d * math.pi / 4      # gira el modelo; la camara y el sol no se mueven
            for k in range(n):
                e.frame_set(k)
                sitio = np.s_[fila * celda[1]:(fila + 1) * celda[1], k * celda[0]:(k + 1) * celda[0]]
                suelo.hide_render = True
                capa(mats, 'id'); ident = renderizar()
                capa(mats, 'luz'); luz = renderizar()
                a, b = acabados(ident, luz, ficha.get('contorno', True), final)
                hojas['a'][sitio], hojas['b'][sitio] = a, b
                if a[[0, -1], :, 3].any() or a[:, [0, -1], 3].any():
                    avisos.append(f'{nombre} direccion {d} fotograma {k}: toca el borde de la celda')
                renders += 2
                if '--sin-sombra' not in args:
                    suelo.hide_render = False
                    for o in mallas: o.visible_camera = False
                    s = bloques(renderizar()[..., 0]).mean(-1)
                    for o in mallas: o.visible_camera = True
                    claro = s[0, 0]
                    som = s < claro * .72
                    hojas['s'][sitio][..., 3] = som * 255
                    if som[[0, -1]].any() or som[:, [0, -1]].any():
                        avisos.append(f'{nombre} direccion {d} fotograma {k}: la sombra toca el borde')
                    renders += 1
        if final:
            guardar_png(os.path.join(salida, nombre + '.png'), hojas['a'])
        else:
            for q in 'ab':
                guardar_png(os.path.join(salida, q, nombre + '.png'), hojas[q])
        if '--sin-sombra' not in args:
            guardar_png(os.path.join(salida, f'sombra_{nombre}.png' if final else f'sombra/{nombre}.png'), hojas['s'])
        for q in 'a' if final else 'ab':
            px = hojas[q].reshape(-1, 4)
            print(f'HOJA {nombre} {q}: {len(np.unique(px[px[:, 3] > 0], axis=0))} colores')
    if esqueleto:      # lo que necesita Godot para montar las animaciones
        json.dump({'celda': celda, 'apoyo': apoyo, 'animaciones': ficha['animaciones']}, open(os.path.join(salida, 'datos.json'), 'w'), indent=1)
    print(f'HECHO {renders} renders en {time.time() - inicio:.0f} s')
    for v in avisos:
        print('AVISO', v)


if __name__ == '__main__':
    main()
