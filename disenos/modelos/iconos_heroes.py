"""Dibuja las caras de los heroes que ya tienen modelo nuevo, con las herramientas de iconos_tropas.py.

    blender --background --factory-startup --python iconos_heroes.py

Crea en disenos/interfaz/ retratos_heroes.png: 64x64, una fila por heroe y los mismos 8 fotogramas que las tropas.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import numpy as np
import iconos_tropas as I
from mathutils import Vector as V

HEROES = {'bruk': (56, (33, 192), 18, I.cielo('2e2a1c 453d24 625630 80723f'))}
I.CARAS.update(HEROES)
I.MONTADOS['bruk'] = V((0, .16, 1.48))

I.R.guardar_png(os.path.join(I.AQUI, '..', 'interfaz', 'retratos_heroes.png'), np.concatenate([I.cara(n) for n in HEROES], 0))
print('HECHO')
