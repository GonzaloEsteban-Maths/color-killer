// Bucle de 16 pulsos: bombo en los pares, platillo en los impares y un bajo.
const BAJO = [110, 0, 110, 131, 0, 110, 0, 165, 98, 0, 98, 131, 0, 98, 147, 0]; // 0 = silencio

export default {
  nombre: 'Base',
  bpm: 120,
  alPulso(n, sonido) {
    if (n % 2 === 0) sonido.bombo();
    else sonido.platillo();
    const frecuencia = BAJO[n % BAJO.length];
    if (frecuencia) sonido.nota(frecuencia, 0.22, 'sawtooth', 0.12);
    if (n % 16 === 12) sonido.nota(440, 0.3, 'triangle', 0.1);
  },
};
