// Mejor puntuacion de cada modo, guardada en el movil.
const clave = (modo) => `color-killer:record:${modo}`;

export function leerRecord(modo) {
  try {
    return Number(localStorage.getItem(clave(modo))) || 0;
  } catch {
    return 0; // almacenamiento bloqueado (modo privado) o fuera del navegador
  }
}

export function guardarRecord(modo, puntos) {
  if (puntos <= leerRecord(modo)) return false;
  try {
    localStorage.setItem(clave(modo), String(puntos));
  } catch {
    // Sin almacenamiento se puede jugar igual; solo no se recuerda el record.
  }
  return true;
}
