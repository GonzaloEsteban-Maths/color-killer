import { Pared, mano, raptor, PIGMENTO, ROCA, ns, grano, png, hx } from '../pinturas/lapiz.js';
import { fileURLToPath } from 'node:url';
const lado = 64;
const pared = new Pared(lado, lado);
pared.con(30, 30, 1.22, d => mano(d, 'blanco'));
pared.con(32, 38, .85, d => raptor(d));
pared.tu('negro', 11, 30, 1, 16, 29, 1.5);
const cerca = [-1, 1, -64, 64, -65, 65, -63, 63];
function nueva(x,y) {
  const i = y * lado + x, g = grano(x,y);
  const u = x-31, v = y-31;
  const r = Math.hypot(u,v);
  const borde = 30.4 - r + 3.6*(ns(x/6,y/6)-.5);
  if (borde < 0) return [0,0,0,0];
  const luz = Math.floor((-u-v)/14 + g);
  let color = PIGMENTO.negro;
  if (borde > 1.5) color = ROCA[Math.max(0,Math.min(5,2+luz))];
  if (borde > 4 + g*1.5) color = PIGMENTO.negro;
  if (r > 25 && r < 28 && Math.cos(20*Math.atan2(v,u)) > .4) color = dorado;
  if (r < 24 + 3*(g-.5)) color = v+g*6 > 9 ? PIGMENTO.ocre : PIGMENTO.rojo;
  const sol = Math.hypot(u,v+1);
  if (sol < 19 && sol > 16 || sol < 23 && sol >= 19 && Math.cos(18*Math.atan2(v+1,u))>.65) color = dorado;
  if (y < 22 && (x===24 || x===30 || x===36)) pared.blanco[i]=0;
  if (pared.blanco[i] && g>.09) color = PIGMENTO.blanco;
  if (cerca.some(p => pared.negro[i+p])) color = PIGMENTO.blanco;
  if (pared.negro[i]) color = PIGMENTO.negro;
  if (x===14 && y===28) color = dorado;
  return [...color,255];
}
const dorado = hx('efa336');
function emblema(x,y) {
  const piedra = nueva(x-8,y-8);
  if (piedra[3]) return piedra;
  const a = Math.min(x,79-x), b = Math.min(y,79-y);
  const t = a+b, d = a-b, ancho = Math.abs(d);
  const negro = PIGMENTO.negro;
  let c;
  if (y<40 && t>=4 && t<26 && ancho<=Math.min((t-4)*.68+1, 29-t)) {
    c = ancho>Math.min((t-4)*.68-1,26-t) ? negro : d<0 ? PIGMENTO.blanco : d<3 ? ROCA[5] : ROCA[3];
  } else if (ancho <= 5 && t>=10) {
    c = ancho>=4 ? negro : d<0 ? ROCA[4] : ROCA[2];
    if (t<14 && y>40) c=negro;
    if ((t>=24 && t<33 || y>40 && t>=16 && t<24) && ancho<5) c=t%4<2 ? dorado : PIGMENTO.rojo;
  }
  return c ? [...c,255] : piedra;
}
png(fileURLToPath(new URL('icono.png',import.meta.url)),80,80,emblema,8);

