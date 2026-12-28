// node disenos/interfaz/generar_pergamino.js
import { deflateSync, crc32 } from 'node:zlib'
import { writeFileSync } from 'node:fs'

const ancho = 272, alto = 354
let semilla = 591
const azar = () => (semilla = semilla * 16807 % 2147483647) / 2147483647
const { abs, sin, exp, hypot, floor, min, max } = Math
const grano = Float32Array.from({ length: 65536 }, () => azar() - .5)
function ruido(x, y) {
  const i = floor(x) + 256 * floor(y)
  const fila = j => grano[j & 65535] * (1 - x % 1) + grano[(j+1) & 65535] * (x % 1)
  return fila(i) * (1 - y % 1) + fila(i+256) * (y % 1)
}

const paso = ancho * 4 + 1
const datos = Buffer.alloc(paso * alto)
const manchas = Array.from({length: 48}, () => [azar()*ancho, azar()*alto, 2+azar()**3*38])
for (let y=0; y<alto; y++) {
  for (let x=0; x<ancho; x++) {
    const lado = min(x,271-x)
    const fin = min(y,353-y)
    const fibra = ruido(x/9,y) * 13 + ruido(x,y/14) * 6 + (azar()-.5)*17
    const nube = ruido(x/39,y/39)*24 + ruido(x/9,y/9)*13 + ruido(x/3,y/3)*8
    const borde = lado - 9 + ruido(x/100,y/11)*6 + ruido(x/50,y/2)*3
    const curva = 1.4*sin(x/51) + .5*sin(x/14)
    const vuelta = fin - 11 + curva + (lado < 9 ? (9-lado)*.28 : 0)
    let luz = nube + fibra
    if (abs(vuelta) < 10 && lado >= 1) {
      // Luz rasante sobre el rollo y hueco en cada extremo.
      luz += 8 - .98*(vuelta+2)**2 - 35*exp(-lado/12)
      if (lado < 13) {
        const radio = hypot((lado-7)*1.55,vuelta)
        if (radio > 10 && lado < 7) continue
        if (radio < 10) luz -= 54 + 43*sin(radio*1.65 + Math.atan2(vuelta,lado-7))
      }
    } else {
      if (fin < 12 || borde < 0) continue
      luz -= 88*exp(-borde/8) + 85*exp(-(fin-19)/6)
      luz -= 22*exp(-lado/38)
      for (const [a,b,r] of manchas) {
        const d = hypot(x-a,y-b) + nube*.18
        if (d < r) luz -= 3 + 7*exp((d-r)/1.5)
      }
      for (const pliegue of [112,251]) {
        const d = y - pliegue + x*.032 + nube*.07
        luz += (d<0 ? 13 : -18)*exp(-abs(d)/2)
      }
    }
    const i = paso*y + 4*x + 1
    datos[i] = min(255,max(38,242+luz))
    datos[i+1] = min(255,max(17,211+luz*1.2))
    datos[i+2] = min(255,max(7,150+luz*1.12))
    datos[i+3] = 255
  }
}

function entero(n) {
  const b = Buffer.alloc(4)
  b.writeUInt32BE(n)
  return b
}
function bloque(tipo, contenido) {
  const b = Buffer.concat([Buffer.from(tipo), contenido])
  return Buffer.concat([entero(contenido.length), b, entero(crc32(b))])
}
writeFileSync(new URL('pergamino.png', import.meta.url), Buffer.concat([
  Buffer.from('89504e470d0a1a0a','hex'),
  bloque('IHDR',Buffer.concat([entero(ancho),entero(alto),Buffer.from([8,6,0,0,0])])),
  bloque('IDAT',deflateSync(datos)), bloque('IEND',Buffer.alloc(0))
]))
