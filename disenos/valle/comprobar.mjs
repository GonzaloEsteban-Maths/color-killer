import fs from 'node:fs';
import vm from 'node:vm';
import assert from 'node:assert/strict';
const codigo=fs.readFileSync('juego/Valle/Probar.html','utf8').split('<script>')[1].split('</script>')[0];
let vertices=0;
const gl=new Proxy({
 getShaderParameter:()=>true,
 bufferData:(_,datos)=>{assert(datos.every(Number.isFinite));},
 drawArrays:(_,inicio,n)=>{vertices=n}
},{get:(obj,k)=>obj[k]||(()=>{})});
const lienzo={getContext:()=>gl,clientWidth:1280,clientHeight:720};
let tiempo=0;
const contexto=vm.createContext({document:{querySelector:()=>lienzo},requestAnimationFrame:()=>{},performance:{now:()=>tiempo}});
const evaluar=texto=>vm.runInContext(texto,contexto);
evaluar(codigo);
function paso(ms){tiempo+=ms;contexto.cuadro(tiempo)}
function tecla(code){contexto.onkeydown({code})}
paso(10);
const base=vertices;
assert.equal(base,evaluar('partes.reduce((s,p)=>s+p.datos.length/5,0)+72'));
assert.equal(evaluar('partes.slice(1).reduce((s,p)=>s+p.datos.length/15,0)'),2498);
lienzo.onclick({offsetX:900,offsetY:300});
paso(40);
assert(evaluar('x>0 && z>0'));
tecla('Space');
paso(490);
assert.equal(vertices,base+36);
paso(410);
assert.equal(vertices,base);
tecla('KeyM');paso(650);
assert(evaluar('m>=0'));
tecla('KeyR');tecla('KeyB');paso(20);
assert(evaluar('m<0&&rojo&&X===x&&Z===z'));
lienzo.onwheel({deltaY:-500});paso(20);
assert(evaluar('zoom<5.1'));
console.log('Vista previa correcta. Movimiento, 12 chispas, muerte, reinicio, bando y zoom.');


