"""Alternativa por CPU para equipos sin EEVEE. Usa el acabado A del juego."""
import json, math, os, sys
import bpy
import numpy as np

aqui = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, aqui)
sys.dont_write_bytecode = True
import renderizar as R

with open(os.path.join(aqui, 'sarka.json')) as archivo:
    ficha = json.load(archivo)
salida = os.path.join(aqui, '..', 'unidades', 'sarka')
os.makedirs(salida, exist_ok=True)
ancho, alto = ficha['celda']
escala = R.PIXELES_POR_METRO * R.MUESTRAS * ficha.get('escala', 1)
forma = (alto*R.MUESTRAS, ancho*R.MUESTRAS)
sol = np.array(R.SOL.normalized())
relleno = np.array([-.55, -1, .75])
relleno /= np.linalg.norm(relleno)
angulo = math.radians(R.ANGULO)
sen, cos = math.sin(angulo), math.cos(angulo)


def proyectar(puntos):
    x, y, z = puntos.T
    return np.column_stack((x, -sen*y-cos*z, -cos*y+sen*z))*escala + [*np.multiply(ficha['apoyo'], R.MUESTRAS), 0]


def cubrir(vertices, caras):
    # Coordenadas baricentricas de cada muestra dentro de cada triangulo.
    tri = proyectar(vertices)[caras]
    inicio = np.floor(tri[:,:,:2].min(1)).astype(int)
    ancho_caja, alto_caja = (np.ceil(tri[:,:,:2].max(1)).astype(int)-inicio).T
    n = ancho_caja*alto_caja
    indice = np.repeat(np.arange(len(n)), n)
    local = np.arange(len(indice)) - (np.cumsum(n)-n)[indice]
    x = inicio[indice,0]+local%ancho_caja[indice]
    y = inicio[indice,1]+local//ancho_caja[indice]
    a, b, c = tri.transpose(1,0,2)
    u, v = b-a, c-a
    det = u[:,0]*v[:,1]-u[:,1]*v[:,0]
    dx, dy = x+.5-a[indice,0], y+.5-a[indice,1]
    with np.errstate(divide='ignore', invalid='ignore'):
        p = (dx*v[indice,1]-dy*v[indice,0])/det[indice]
        q = (dy*u[indice,0]-dx*u[indice,1])/det[indice]
        dentro = (p>=0)&(q>=0)&(p+q<=1)
    i = indice[dentro]
    z = a[i,2]+p[dentro]*u[i,2]+q[dentro]*v[i,2]
    return y[dentro], x[dentro], i, z


def dibujar(vertices, normales, caras, materiales, giro):
    ca, sa = math.cos(giro), math.sin(giro)
    rotacion = np.array([[ca,sa,0],[-sa,ca,0],[0,0,1]])
    puntos = vertices @ rotacion
    suelo = puntos - puntos[:,2:]*sol/sol[2]
    sy, sx, _, _ = cubrir(suelo, caras)
    sombra = np.zeros(forma, np.uint8)
    sombra[sy,sx] = 1
    y,x,i,z = cubrir(puntos, caras)
    fondo = np.full(forma, -np.inf)
    np.maximum.at(fondo, (y,x), z)
    visible = z == fondo[y,x]
    y,x,i = y[visible],x[visible],i[visible]
    normal = normales @ rotacion
    luz = .13 + (R.FUERZA_SOL*np.maximum(0, normal @ -sol) +
                 R.FUERZA_RELLENO*np.maximum(0, normal @ relleno))/math.pi
    familia, brillo = materiales.T
    valores = np.where(brillo>=0, brillo, luz)
    ident = np.zeros((*forma,4), np.float32)
    ident[y,x,0] = familia[i]
    ident[y,x,3] = 1
    tonos = np.zeros((*forma,1), np.float32)
    tonos[y,x,0] = valores[i]
    dibujo = R.acabados(ident, tonos, solo_a=True)[0]
    return dibujo, R.bloques(sombra).mean(-1) >= .5


escena = bpy.context.scene
arm = next(o for o in escena.objects if o.type == 'ARMATURE')
obj = next(o for o in escena.objects if o.type == 'MESH')
for nombre, datos in ficha['animaciones'].items():
    accion = bpy.data.actions[nombre]
    arm.animation_data.action = accion
    arm.animation_data.action_slot = accion.slots[0]
    hoja = np.zeros((alto*ficha['direcciones'], ancho*datos['fotogramas'], 4), np.uint8)
    sombras = np.zeros_like(hoja)
    for k in range(datos['fotogramas']):
        escena.frame_set(k)
        m = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
        m.calc_loop_triangles()
        vertices = np.array([v.co[:] for v in m.vertices])
        caras = np.array([t.vertices[:] for t in m.loop_triangles])
        normales = np.array([t.normal[:] for t in m.loop_triangles])
        paleta = np.array([((R.FAMILIAS.index(mat['paleta'])+1)*10/255, mat.get('brillo',-1)) for mat in m.materials])
        materiales = paleta[[t.material_index for t in m.loop_triangles]]
        for d in range(ficha['direcciones']):
            dibujo, sombra = dibujar(vertices, normales, caras, materiales, -d*math.pi/4)
            for mascara in (dibujo[:,:,3], sombra):
                assert mascara.any() and not (mascara[[0,-1]].any() or mascara[:,[0,-1]].any()), (nombre,k,d)
            sitio = np.s_[d*alto:(d+1)*alto,k*ancho:(k+1)*ancho]
            hoja[sitio] = dibujo
            sombras[sitio][:,:,3] = sombra*255
    R.guardar_png(os.path.join(salida, nombre+'.png'), hoja)
    R.guardar_png(os.path.join(salida, 'sombra_'+nombre+'.png'), sombras)
    print(nombre, flush=True)
with open(os.path.join(salida, 'datos.json'), 'w') as archivo:
    json.dump({k:ficha[k] for k in ('celda','apoyo','animaciones')}, archivo, indent=1)
