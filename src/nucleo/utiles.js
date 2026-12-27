// Funciones pequenas que usa todo el mundo.
export const VUELTA = Math.PI * 2;

export const chocan = (a, b) => (a.x - b.x) ** 2 + (a.y - b.y) ** 2 < (a.r + b.r) ** 2;
export const distancia = (a, b) => Math.hypot(a.x - b.x, a.y - b.y);
export const anguloHacia = (desde, hasta) => Math.atan2(hasta.y - desde.y, hasta.x - desde.x);
export const limitar = (valor, min, max) => Math.max(min, Math.min(max, valor));

export const azar = (min, max) => min + Math.random() * (max - min);
export const azarEntero = (cuantos) => Math.floor(Math.random() * cuantos);
export const elegir = (lista) => lista[azarEntero(lista.length)];
export const barajar = (lista) =>
  lista.map((v) => [Math.random(), v]).sort((a, b) => a[0] - b[0]).map(([, v]) => v);

/** Quita de la lista (sin crear otra) los elementos que no cumplan la condicion. */
export function conservar(lista, condicion) {
  let n = 0;
  for (const elemento of lista) if (condicion(elemento)) lista[n++] = elemento;
  lista.length = n;
}
