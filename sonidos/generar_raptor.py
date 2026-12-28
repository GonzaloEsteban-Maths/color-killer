"""Crea los sonidos del velocirraptor (raptor_*.wav): siseos y bufidos de reptil.

    blender --background --factory-startup --python sonidos/generar_raptor.py -- carpeta_con_los_ogg

Usa Blender solo porque trae Python, numpy y un lector de sonidos. La carpeta debe tener descomprimidos los paquetes
libres (CC0) de rubberduck "80 CC0 creature SFX" y "80 CC0 creature SFX #2"; los enlaces estan en LICENCIAS.md.
"""
import glob, os, sys, wave
import aud, numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__)); SR = 44100
OGG = {os.path.basename(p)[:-4]: p for p in glob.glob(os.path.join(os.path.abspath(sys.argv[-1]), '**', '*.ogg'), recursive=True)}

# Cada capa: grabacion, tono (menos de 1 es mas grave), volumen y segundo en que empieza
SONIDOS = {
    'grito_1': [('monster_19', .80, 1, 0)],
    'grito_2': [('monster_19', .70, 1, 0), ('breath', .75, .4, .5)],
    'gorjeo_1': [('monster_18', .75, 1, 0)],
    'gorjeo_2': [('monster_16', .70, 1, 0), ('breath_02', .70, .4, .3)],
    'ataque_1': [('monster_17', .85, 1, 0), ('spit_02', .80, .5, 0)],
    'ataque_2': [('monster_17', .75, 1, 0), ('spit_02', .72, .5, 0)],
    'ataque_3': [('monster_17', .92, 1, 0), ('spit_01', .75, .5, 0)],
    'ataque_4': [('monster_18', .85, 1, 0), ('spit_02', .80, .5, 0)],
    'mordisco_1': [('eat_01', .85, 1, 0), ('attack_01', .80, .6, 0)],
    'mordisco_2': [('eat_01', .75, 1, 0), ('attack_01', .70, .6, 0)],
    'dolor_1': [('monster_05', .80, 1, 0)],
    'dolor_2': [('monster_05', .70, 1, 0)],
    'dolor_3': [('monster_05', .90, 1, 0), ('spit_03', .75, .4, 0)],
    'muerte_1': [('monster_18', .65, 1, 0), ('breath', .70, .5, .6)],
    'muerte_2': [('monster_18', .58, 1, 0), ('breath', .62, .5, .7)],
}


def cargar(nombre, tono):
    s = aud.Sound.file(OGG[nombre]); d = s.data().mean(1).astype(float)
    x = np.interp(np.arange(0, len(d) - 1, tono * s.specs[0] / SR), np.arange(len(d)), d)
    suena = np.flatnonzero(np.abs(x) > .03 * np.abs(x).max()); x = x[suena[0]:suena[-1] + 1]
    k = min(len(x) // 4, 1200); x[-k:] *= np.linspace(1, 0, k)
    return x / np.sqrt((x ** 2).mean())


for nombre, capas in SONIDOS.items():
    capas = [(cargar(g, tono) * volumen, int(inicio * SR)) for g, tono, volumen, inicio in capas]
    y = np.zeros(max(i + len(x) for x, i in capas))
    for x, i in capas: y[i:i + len(x)] += x
    f = np.fft.rfftfreq(len(y), 1 / SR); y = np.fft.irfft(np.fft.rfft(y) / (1 + (55 / np.maximum(f, 1)) ** 4), len(y))
    y = np.tanh(y / np.sqrt((y ** 2).mean()) * .45); y *= min(.2 / np.sqrt((y ** 2).mean()), .95 / np.abs(y).max())
    with wave.open(os.path.join(AQUI, f'raptor_{nombre}.wav'), 'wb') as w: w.setparams((1, 2, SR, 0, 'NONE', '')); w.writeframes((y * 32767).astype('<i2').tobytes())
print('HECHO', len(SONIDOS))
