// Todas las pantallas del juego. Se cambia con juego.ir('nombre', datos).
import { Menu } from './menu.js';
import { Resultado } from './resultado.js';
import { Ritmo } from '../modos/ritmo/modo.js';
import { Survivor } from '../modos/survivor/modo.js';

export const escenas = { menu: Menu, resultado: Resultado, ritmo: Ritmo, survivor: Survivor };
