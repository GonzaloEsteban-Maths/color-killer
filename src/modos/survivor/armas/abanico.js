// Varias balas abiertas en abanico. Cada nivel anade una bala.
import { anguloHacia } from '../../../nucleo/utiles.js';

const SEPARACION = 0.22; // radianes entre bala y bala

export default {
  nombre: 'Abanico',
  descripcion: 'varias balas a la vez',
  espera: 1.3,
  disparar(api, nivel) {
    const objetivo = api.objetivo();
    if (!objetivo) return;
    const centro = anguloHacia(api.jugador, objetivo);
    const cantidad = 2 + nivel;
    for (let i = 0; i < cantidad; i++) {
      api.disparar({ angulo: centro + (i - (cantidad - 1) / 2) * SEPARACION, vida: 0.8 });
    }
  },
};
