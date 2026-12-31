// Dibuja los proyectiles: flechas de la torreta, flecha de la hoguera, jabalina, flecha y orbe.
// Uso: node disenos/efectos/generar_proyectiles.js  ->  proyectiles.png
//
// Casillas de 56 x 24, cuatro fotogramas por fila. Miran a la derecha y su centro es el de la casilla.
// Un pixel del PNG es un pixel del juego. Filas:
//   0, 1 y 2  flecha de la torreta, de nivel 1, 2 y 3     3  flecha ardiente de la hoguera
//   4         jabalina del lancero                        5  flecha del arquero        6  orbe del hechicero

import { writeFileSync } from 'node:fs';
import zlib from 'node:zlib';

const ANCHO = 56, ALTO = 24, FOTOGRAMAS = 4, FILAS = 8;
const W = ANCHO * FOTOGRAMAS, H = ALTO * FILAS;
const d = Buffer.alloc(W * H * 4);

// Colores de disenos/modelos/paleta.json, por letras.
const LETRAS = {
	V: 'b465dd', k: '71328f', U: 'ebbbff', // veneno
	W: 'a87648', w: '74492f', v: '3e2820',          // madera y cuero
	H: 'f0e6c8', h: 'cdbd98', j: '8f7f62',          // hueso
	R: 'a89783', r: '7d6e5e', q: '4b4036',          // silex
	O: 'e8b25a', P: 'b8681f', Q: '7a3f1c',          // ocre
	E: 'f08a3c', D: 'c2402e', d: '6e2028',          // pluma roja
	L: 'fffbe8', Y: 'ffe27a', N: 'ff942e', G: 'd9481f',          // fuego
	B: 'e8fff4', M: 'a6ffdc', m: '49c9ae', n: '2c8c7c', // magia
};
const CALIDO = '2a1a18', BRASA = '6e2028', FRIO = '16233f';

const rgb = h => [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16));
const lugar = (fila, foto, x, y) => ((fila * ALTO + ALTO / 2 + y) * W + foto * ANCHO + ANCHO / 2 + x) * 4;
const dentro = (x, y) => x >= -ANCHO / 2 && x < ANCHO / 2 && y >= -ALTO / 2 && y < ALTO / 2;

function pon(fila, foto, x, y, color) {
	if (!dentro(x, y)) throw new Error(`Se sale de la casilla: fila ${fila}, ${x}, ${y}`);
	d.set([...rgb(color), 255], lugar(fila, foto, x, y));
}

/** Pone un dibujo hecho con letras. El punto deja ver lo de debajo. */
const sello = (fila, foto, x, y, renglones) => renglones.forEach((r, j) =>
	[...r].forEach((c, i) => c !== '.' && pon(fila, foto, x + i, y + j, LETRAS[c])));

/** Un palo: cada letra es una hilera, de arriba abajo. */
const palo = (fila, foto, x0, x1, y, hileras) => [...hileras].forEach((c, j) => {
	for (let x = x0; x <= x1; x++) pon(fila, foto, x, y + j, LETRAS[c]);
});

/** Rodea lo dibujado con un borde de un pixel. */
function contorno(fila, foto, color) {
	const lleno = (x, y) => dentro(x, y) && d[lugar(fila, foto, x, y) + 3] > 0;
	const borde = [];
	for (let y = -ALTO / 2; y < ALTO / 2; y++) for (let x = -ANCHO / 2; x < ANCHO / 2; x++)
		if (!lleno(x, y) && (lleno(x - 1, y) || lleno(x + 1, y) || lleno(x, y - 1) || lleno(x, y + 1))) borde.push([x, y]);
	for (const [x, y] of borde) pon(fila, foto, x, y, color);
}

// ---- Flechas de la torreta: cada nivel es mas larga, mas gruesa y con otra punta ----
function torreta1(f) {
	palo(0, f, -19, 13, -1, 'Ww');
	sello(0, f, -20, -4, [
		'OO........',
		'.OOOP.....',
		'..OPPPP...',
		'..........',
		'..........',
		'..PPPPQ...',
		'.PPPQ.....',
		'PQ........']);
	sello(0, f, -10, -1, ['vP', 'vQ']);
	sello(0, f, 11, -3, [
		'..HH.....',
		'.vRRHH...',
		'PvRRRRHHH',
		'QvrrrrrrR',
		'.vrrrr...',
		'..rq.....']);
}

function torreta2(f) {
	palo(1, f, -23, 13, -2, 'WWwv');
	sello(1, f, -24, -6, [
		'EE...........',
		'.EEED........',
		'.DEEEDDD.....',
		'..DEEDDDDD...',
		'.............',
		'.............',
		'.............',
		'.............',
		'..DDDDDDd....',
		'.DDDDDdd.....',
		'.DDDd........',
		'Dd...........']);
	for (const x of [-10, 2]) sello(1, f, x, -2, ['PvP', 'PvP', 'QvQ', 'QvQ']);
	sello(1, f, 10, -5, [
		'.HH...........',
		'.RRHHH........',
		'..vRRRHHH.....',
		'PPvRRRRRRHHH..',
		'PPvRRHRRRRRRHH',
		'QQvrrrrrrrrrR.',
		'QQvrrrrrrrr...',
		'..vrrrrqq.....',
		'.rrrrqq.......',
		'.rq...........']);
}

function torreta3(f) {
	palo(2, f, -25, 11, -2, 'WWwv');
	sello(2, f, -27, -8, [
		'HHH...............',
		'.HHHEE............',
		'.hHHEEEDD.........',
		'..HHEEEDDDHH......',
		'..hHDEEDDDHHDDD...',
		'...hDDEDDDhHDDDD..',
		'..................',
		'..................',
		'..................',
		'..................',
		'...hDDDDDdhhDDDd..',
		'..hhDDDDddhhddd...',
		'..hhDDDddd........',
		'.hhhDDd...........',
		'.hhdd.............',
		'hhj...............']);
	// Anillas de hueso y dientes colgando.
	for (const x of [-7, 1]) sello(2, f, x, -3, ['.HH.', 'vHHv', 'vHhv', 'vhhv', 'vhjv', '.hj.', '.h..']);
	// Punta de colmillo, con rayas de ocre y dos ganchos.
	sello(2, f, 7, -7, [
		'HH.................',
		'.HHH...............',
		'.hHHHH.............',
		'..hHHHDHH..........',
		'PPPHHHDHHHHH.......',
		'PvPHHHDHHHDHHHH....',
		'PvPHHHDHHHDHHHHHHH.',
		'PvPhhhDhhhDhhhhhhhH',
		'QvQhhhDhhhDhhhhj...',
		'QQQhhhdhhhhhj......',
		'..jhhhdhhj.........',
		'.jhhhjj............',
		'.hhjj..............',
		'jj.................']);
}

// ---- Flecha de la hoguera: el palo arde por delante y la llama se va hacia atras ----
function hoguera(f) {
	palo(3, f, -22, 14, -1, 'wv');
	sello(3, f, -23, -3, ['PP....', '.PPQ..', '......', '......', '.QQd..', 'Qd....']);
	const onda = (x, fase) => Math.sin(x * .62 + (f + fase) * Math.PI / 2);
	for (let x = -14; x <= 21; x++) {
		// Gorda en la punta y cada vez mas fina hacia la cola.
		const t = (x + 14) / 35, cuerpo = t > .8 ? 5.6 * Math.sqrt(Math.max(0, 1 - ((t - .8) / .2) ** 2)) : 5.6 * (t / .8) ** 1.25;
		const arriba = cuerpo * 1.12 + onda(x, 0) * 1.7 * Math.min(1, t * 2), abajo = cuerpo * .82 + onda(x, 1.6) * 1.3 * Math.min(1, t * 2);
		for (let y = -8; y <= 7; y++) {
			const k = y < 0 ? -y / arriba : (y + 1) / abajo;
			if (!(k <= 1) || (y < 0 ? arriba : abajo) < 1) continue;
			const calor = k + (1 - t) * .62;
			pon(3, f, x, y, LETRAS[calor < .55 ? 'Y' : calor < .95 ? 'N' : 'G']);
		}
	}
	// Lenguas sueltas que se quedan atras, y la punta de piedra al rojo dentro del fuego.
	const lenguas = [[-13, -5], [-17, -4], [-21, -6], [-25, -5]];
	const [lx, ly] = lenguas[f], [bx, by] = lenguas[(f + 2) % 4];
	sello(3, f, lx, ly, f < 2 ? ['.N', 'NN', 'G.'] : ['N.', 'G.']);
	sello(3, f, bx + 2, by + 8, f % 2 ? ['NG'] : ['G.', '.N']);
	sello(3, f, 9, -2, ['LL....', 'YLLLL.', 'NYYYLL', '.NNY..']);
}

// ---- Tropas ----
function jabalina(f) {
	palo(4, f, -20, 12, -1, 'Ww');
	sello(4, f, -21, -1, ['v', 'v']);
	sello(4, f, -5, -1, ['vWvWvWv', 'wvwvwvw']);
	sello(4, f, 9, -3, [
		'...HH.......',
		'...RRHHH....',
		'vOvRRRRRHHHH',
		'vPvrrrrrrrR.',
		'...rrrrq....',
		'...rq.......']);
}

function flecha(f) {
	palo(5, f, -13, 7, -1, 'Ww');
	sello(5, f, -14, -4, [
		'HHH.....',
		'.HHHHH..',
		'..hHHHHH',
		'........',
		'........',
		'..hhhhhj',
		'.hhhhj..',
		'hhj.....']);
	sello(5, f, 6, -3, [
		'.HH....',
		'vHHHH..',
		'vHHHHHH',
		'vhhhhhH',
		'vhhhj..',
		'.hj....']);
}

// ---- Orbe: la bola late, la luz le da la vuelta y la cola ondea ----
function orbe(f) {
	const radio = [5.2, 5.8, 6.3, 5.8][f], cx = 6;
	for (let x = -16; x <= 6; x++) {
		const t = (x + 16) / 22, y0 = Math.sin(x * .5 + f * Math.PI / 2) * 1.8 * (1 - t), medio = .6 + 4 * t ** 1.4;
		for (let y = -8; y <= 7; y++) {
			const k = Math.abs(y + .5 - y0) / medio;
			if (k <= 1) pon(6, f, x, y, LETRAS[k + (1 - t) * .5 < .62 ? 'M' : y + .5 < y0 ? 'm' : 'n']);
		}
	}
	const giro = f * Math.PI / 2 - Math.PI * .75, lx = Math.cos(giro) * 1.9, ly = Math.sin(giro) * 1.9;
	for (let y = -8; y <= 7; y++) for (let x = -2; x <= 14; x++) {
		const px = x + .5 - cx, py = y + .5, r = Math.hypot(px, py);
		if (r > radio) continue;
		const luz = Math.hypot(px - lx, py - ly) / radio;
		pon(6, f, x, y, LETRAS[luz < .42 ? 'B' : luz < .82 ? 'M' : luz < 1.12 ? 'm' : 'n']);
	}
	// Dos chispas que le dan vueltas.
	for (const s of [0, Math.PI]) {
		const x = Math.round(cx + Math.cos(giro + s) * 8.5), y = Math.round(Math.sin(giro + s) * 8.5);
		pon(6, f, x, Math.max(-10, Math.min(9, y)), LETRAS.M);
	}
}

// Fila 7: gota de veneno, con reflejo lila y vientre morado.
function veneno(f) {
    // Dos chorros unidos por un cuello fino. El extremo se corta en perlas.
    const fase = f * Math.PI / 2;
    for (let x = -25; x <= 10; x++) {
        const cola = Math.max(0, -x / 25);
        const eje = cola * (2 * Math.sin(x * .33 + fase) + 1);
        const ancho = Math.max(0, 1.8 - cola * 1.7 + .8 * Math.cos(x * .65 + fase),
            6.1 - .074 * (x - 1) ** 2, 3.8 - .14 * (x + 8 + Math.sin(fase)) ** 2);
        if (x > 9 || (x < -14 && ancho < .27)) continue;
        for (let y = -8; y <= 8; y++) {
            const h = y - eje;
            if (Math.abs(h) > ancho) continue;
            const brillo = h < -ancho * .32 && h > -ancho * .83;
            pon(7, f, x, y, h > ancho * .34 ? LETRAS.k :
                brillo && x > -3 && x < 3 ? LETRAS.L : brillo ? LETRAS.U : LETRAS.V);
        }
    }
    sello(7, f, -20 + f, -6 + f, ['....UUUV', 'VVVVVVVk', '.....kk.']);
    sello(7, f, -13 - f * 2, 4 + f, ['..UVV', 'VVVkk']);
}
const PINTORES = [[torreta1, CALIDO], [torreta2, CALIDO], [torreta3, CALIDO], [hoguera, BRASA], [jabalina, CALIDO], [flecha, CALIDO], [orbe, FRIO], [veneno, '321638']];
PINTORES.forEach(([pintor, borde], fila) => {
	for (let f = 0; f < FOTOGRAMAS; f++) { pintor(f); contorno(fila, f, borde); }
});

const filas = Buffer.alloc((W * 4 + 1) * H);
for (let y = 0; y < H; y++) d.copy(filas, y * (W * 4 + 1) + 1, y * W * 4, (y + 1) * W * 4);
const trozo = (tipo, datos) => {
	const cuerpo = Buffer.concat([Buffer.from(tipo), datos]), t = Buffer.alloc(8 + cuerpo.length);
	t.writeUInt32BE(datos.length); cuerpo.copy(t, 4); t.writeUInt32BE(zlib.crc32(cuerpo) >>> 0, 4 + cuerpo.length);
	return t;
};
const cabecera = Buffer.alloc(13);
cabecera.writeUInt32BE(W); cabecera.writeUInt32BE(H, 4); cabecera.set([8, 6, 0, 0, 0], 8);
writeFileSync(new URL('./proyectiles.png', import.meta.url), Buffer.concat([
	Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), trozo('IHDR', cabecera),
	trozo('IDAT', zlib.deflateSync(filas, { level: 9 })), trozo('IEND', Buffer.alloc(0))]));
console.log(`proyectiles.png: ${W} x ${H}`);
