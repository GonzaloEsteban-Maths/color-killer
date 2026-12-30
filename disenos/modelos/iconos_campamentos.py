"""Dibuja los iconos y los retratos de los seis campamentos a partir de sus modelos.

    blender --background --factory-startup --python iconos_campamentos.py

Crea en disenos/interfaz/ iconos_campamentos.png (6 iconos de 32x32) y retratos_campamentos.png (64x64: una fila por
campamento y 4 fotogramas). Se miran mas de frente que en el mapa, para que se reconozca la tienda en tan poco sitio.
"""
import os, sys
import bpy, numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI); sys.dont_write_bytecode = True
import renderizar as R

CAMPAMENTOS = ('guerreros', 'lanceros', 'lanzapiedras', 'hechiceros', 'jinetes', 'guardianes', 'raptores')
ANGULO = 24
CIELO = [R.rgb(c) for c in ('23283A', '34405A', '4F5F78', '74808E')]
SUELO = [R.rgb(c) for c in ('5C4A33', '7A6446')]


def dibujar(nombre, lado, escala, apoyo, fotogramas):
    R.PIXELES_POR_METRO = escala
    bpy.ops.wm.read_factory_settings(use_empty=True)
    e = R.preparar_escena((lado, lado), apoyo, ANGULO)
    objetos = R.cargar(os.path.join(AQUI, f'campamento_{nombre}.blend'))
    mats = R.preparar_materiales([o for o in objetos if o.type == 'MESH'])
    arm = next(o for o in objetos if o.type == 'ARMATURE')
    ad = arm.animation_data_create(); ad.action = next(a for a in bpy.data.actions if a.name.startswith('reposo')); ad.action_slot = ad.action.slots[0]
    fotos = []
    for k in range(fotogramas):
        e.frame_set(k)
        R.capa(mats, 'id'); ident = R.renderizar()
        R.capa(mats, 'luz'); fotos.append(R.acabados(ident, R.renderizar(), True, True)[0])
    return np.concatenate(fotos, 1)


def fondo(lado, horizonte, cielo=CIELO):
    """Cielo con halo, como en los demas retratos, y una franja de tierra."""
    j, i = np.mgrid[:lado, :lado]; trama = ((i + j) & 1) * .35
    luz = 1 - np.hypot(i - lado * .4, j - lado * .35) / lado
    px = np.array(cielo)[np.clip((luz * 4 + trama).astype(int), 0, 3)]
    tierra = j > horizonte + ((i - lado / 2) / lado) ** 2 * 10
    px[tierra] = np.array(SUELO)[(j > horizonte + 8).astype(int)][tierra]
    return np.dstack([px, np.full((lado, lado), 255)]).astype(np.uint8)


def actualizar(ruta, nuevo, eje, indice):
    """Conservar las demas filas o columnas al generar una sola unidad."""
    im = bpy.data.images.load(ruta)
    im.colorspace_settings.name = 'Non-Color'
    w, h = im.size
    hoja = np.rint(np.array(im.pixels[:]).reshape(h, w, 4)[::-1] * 255).astype(np.uint8)
    partes = np.split(hoja, hoja.shape[eje] // nuevo.shape[eje], eje)
    partes[indice:indice+1] = [nuevo]
    R.guardar_png(ruta, np.concatenate(partes, eje))


if __name__ == '__main__' and ('--guardianes' in sys.argv or '--raptores' in sys.argv):
    indice = 6 if '--raptores' in sys.argv else 5
    salida = os.path.join(AQUI, '..', 'interfaz')
    actualizar(os.path.join(salida, 'iconos_campamentos.png'), dibujar(CAMPAMENTOS[indice],32,6.7,(15,26),1),1,indice)
    hoja = dibujar(CAMPAMENTOS[indice],64,13.4,(30,52),4)
    base = np.tile(fondo(64,42),(1,4,1))
    actualizar(os.path.join(salida,'retratos_campamentos.png'),np.where(hoja[...,3:] > 0,hoja,base),0,indice)
    print('HECHO')
elif __name__ == '__main__':
    iconos = [dibujar(n, 32, 6.7, (15, 26), 1) for n in CAMPAMENTOS]
    retratos = []
    for n in CAMPAMENTOS:
        hoja, base = dibujar(n, 64, 13.4, (30, 52), 4), np.tile(fondo(64, 42), (1, 4, 1))
        retratos.append(np.where(hoja[..., 3:] > 0, hoja, base))
    salida = os.path.join(AQUI, '..', 'interfaz')
    R.guardar_png(os.path.join(salida, 'iconos_campamentos.png'), np.concatenate(iconos, 1))
    R.guardar_png(os.path.join(salida, 'retratos_campamentos.png'), np.concatenate(retratos, 0))
    print('HECHO')
