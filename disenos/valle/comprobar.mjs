import fs from 'node:fs';
import vm from 'node:vm';
import assert from 'node:assert/strict';
const codigo=fs.readFileSync('juego/Valle/Probar.html','utf8').split('<script>')[1].split('</script>')[0];
let vertices=0;
const gl=new Proxy({
 getShaderParameter:()=>true,
 bufferData:(_,datos)=>{assert(datos.every(Number.isFinite));},
 drawArrays:(_,inicio,n)=>{vertices+=n}
},{get:(obj,k)=>obj[k]||(()=>{})});
const lienzo={getContext:()=>gl,clientWidth:1280,clientHeight:720};
let tiempo=0;
const contexto=vm.createContext({document:{querySelector:()=>lienzo},requestAnimationFrame:()=>{},performance:{now:()=>tiempo}});
const evaluar=texto=>vm.runInContext(texto,contexto);
evaluar(codigo);
function paso(ms){vertices=0;tiempo+=ms;contexto.cuadro(tiempo)}
function tecla(code){contexto.onkeydown({code})}
paso(10);
const base=vertices;
assert.equal(base,evaluar('partes[0].indices.length+4*(partes.slice(1).reduce((s,p)=>s+p.indices.length,0)+72)'));
assert.equal(evaluar('partes.slice(1).reduce((s,p)=>s+p.indices.length/3,0)'),26650);
lienzo.onclick({offsetX:900,offsetY:300});
for(let i=0;i<6;i++)paso(40);
assert(evaluar('x>0 && z>0'));
tecla('Space');
paso(490);
assert.equal(vertices,base+4*36);
paso(410);
assert.equal(vertices,base);
tecla('KeyM');paso(650);
assert(evaluar('m>=0'));
tecla('KeyR');tecla('KeyB');paso(20);
assert(evaluar('m<0&&rojo&&X===x&&Z===z'));
lienzo.onwheel({deltaY:-500});paso(20);
assert(evaluar('zoom<2.25'));
console.log('Vista previa correcta. Movimiento, cuatro guerreros, muerte, reinicio, bando y zoom.');



// Verificar la pisada en coordenadas del mundo y la altura del filo.
evaluar('giro=0;x=z=0;marcha=1');
function alturaMinima(matriz,nombre){
 const d=evaluar('partes.find(p=>p.nombre=="'+nombre+'").datos');
 let altura=Infinity;
 for(let j=0;j<d.length;j+=5){
  altura=Math.min(altura,matriz[4]*d[j]+matriz[5]*d[j+1]+matriz[6]*d[j+2]+matriz[7]);
 }
 return altura;
}
for(let i=0;i<64;i++){
 const pie=evaluar('reloj='+i+'/64;postura(1,0)[10]');
 const altura=alturaMinima(pie,'PiernaD');
 assert(altura>=0);
 if(i<=32){
  assert(altura<.01);
  const fondo=pie[8]*.26+pie[9]*.1+pie[11]-i*1.364/64;
  assert(Math.abs(fondo+.341)<.002);
 }
}
evaluar('marcha=0');
for(let i=0;i<=86;i++){
 const altura=alturaMinima(evaluar('postura('+i+'/100,0)[13]'),'Hacha');
 assert(altura>-.01);
 if(i===46)assert(altura<.01);
}
console.log('Pisada estable y contacto del hacha comprobados.');
