// Tablas del informe a partir de las partidas simuladas y de los numeros del juego.
const fs=require('fs'),d=__dirname+'/datos/';
const T=[['Guerreros',100,5,120,15,1,0,0],['Lanceros',120,3,60,20,1.5,5,0],['Arqueros',150,2,70,25,1.5,16,0],['Hechiceros',180,2,50,15,2,5,1.5],['Mamut',250,1,600,40,2,0,0]];
console.log('tropa | dps escuadron | vida escuadron | dps/100 monedas | vida/100 monedas');
for(const [n,c,q,v,da,p] of T)console.log(n,'|',(q*da/p).toFixed(1),'|',q*v,'|',(q*da/p/c*100).toFixed(1),'|',(q*v/c*100).toFixed(0));
const g=fs.readdirSync(d).filter(f=>f.startsWith('sim_')).map(f=>JSON.parse(fs.readFileSync(d+f)));
g.sort((a,b)=>(a.opciones.nivel+a.opciones.nombre).localeCompare(b.opciones.nivel+b.opciones.nombre));
for(const x of g){const o=x.opciones,w=x.oleadas;const tot=w.reduce((s,k)=>s+k.dura_s,0),esp=w.reduce((s,k)=>s+Math.max(0,k.contacto_s),0);
console.log([o.nombre,o.sitio,o.nivel.replace('nivel_',''),'s'+o.semilla,'c'+o.carta,x.gana?'GANA':'pierde ol.'+x.ultima,'hog '+Math.round(x.hoguera),'gasto '+x.gasto,'min '+(tot/60).toFixed(1),'espera '+Math.round(esp/tot*100)+'%','hoguera por oleada '+w.map(k=>Math.round(k.hoguera)).join(' ')].join(' | '));}
if(process.argv[2]){const x=g.find(x=>x.opciones.nombre==process.argv[2]&&x.gana);for(const w of x.oleadas)console.log(w.n,'tropas',w.aliados,'enem',w.enemigos,'dura',w.dura_s.toFixed(0),'contacto',w.contacto_s.toFixed(0),'pelea',(w.dura_s-w.contacto_s).toFixed(0),'hog',w.hoguera,'monedas',w.dinero_antes,'caidos',w.caidos)}
