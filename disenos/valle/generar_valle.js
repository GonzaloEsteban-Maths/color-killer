import fs from 'node:fs';
import {png,hx,cl} from '../pinturas/lapiz.js';
const carpeta='juego/Valle/Assets/Resources/';
const tonos='877d64 a59b76 696754 536259 818383 544034 374f44 69805a df9464 27191b 268ec8 f1b765 b65a29 d9ecff ac3824 fcf1c9'.split(' ').map(hx);
for(const bando of ['Pintura','Ocre']) png(carpeta+bando+'.png',512,512,(x,y)=>{
 const t=1-y/511,u=x%32, v=t+.04*Math.sin(u*.32+y*.037)+.024*Math.sin(y*.116-u*.17);
 const brillo=(u<3||u>29||v>.94)?22:0;
 return [...tonos[bando==='Ocre' && (x>>5)===10 ? 14 : x>>5].map((c,i)=>Math.round(cl(c*(.51+.61*v)+[2,2,33][i]*(1-v)+[24,15,0][i]*v+brillo,0,255))),255];
});
png(carpeta+'Chispas.png',384,64,(x,y)=>{
 const f=Math.floor(x/64)/6, a=Math.abs(x%64-32+Math.sin(y*.12)*2)/(10-6*f)+Math.abs(y-32)/(31-19*f);
 return [255,a<.55?245:133,a<.55?135:32,a<1?255:0];
});
const partes=[],pi=Math.PI;
let parte;
function grupo(nombre,x=0,y=0,z=0){
 parte={nombre,x,y,z,datos:[]};partes.push(parte);
}
// Anillos tallados. Cada cara ocupa su propia franja de pintura.
function pieza(c,x,y,z,w,h,d,n=7,perfil=[.54,1,.94,.52],sesgo=0){
 const punto=(j,i)=>{
  const t=j/(perfil.length-1),a=2*pi*i/n,r=perfil[j];
  return [x+w*r*Math.cos(a)+sesgo*(t-.5),y+h*(t-.5),z+d*r*Math.sin(a),t];
 };
 function cara(a,b,e){
  for(const [k,p] of [a,b,e].entries())parte.datos.push(...p.slice(0,3),(c+(parte.nombre==="Claro" && a[3]===b[3] && b[3]===e[3] ? .5 : [.06,.94,.5][k]))/16,parte.nombre==="Claro" && c<2 ? .54 : .02+.96*p[3]);
 }
 for(let i=0;i<n;i++){
  const m=perfil.length-1;
  for(let j=0;j<m;j++){
   const a=punto(j,i),b=punto(j+1,i),e=punto(j,i+1),f=punto(j+1,i+1);
   cara(a,b,e);cara(e,b,f);
  }
  if(i>0&&i<n-1){cara(punto(0,0),punto(0,i),punto(0,i+1));cara(punto(m,0),punto(m,i+1),punto(m,i))}
 }
}
grupo('Claro');
pieza(2,0,-.52,0,7.6,1,5.7,18,[.87,1,1,.95]);
pieza(0,0,-.05,0,6.9,.1,5.1,18,[1,1]);
let semilla=43;
const azar=()=> (semilla=semilla*16807%2147483647)/2147483647;
for(let i=-6;i<=6;i++)pieza(1,i,.009+i*.0006,.65*Math.sin(i*.65),1.32,.012,1.08+azar()*.45,9,[1,1]);
for(let i=0;i<34;i++){
 const a=i*2*pi/34,x=Math.cos(a)*6,z=Math.sin(a)*4.3,s=.45+azar()*.65;
 if(Math.abs(z)<1.25)continue;
 pieza(3,x,.008,z,s,.02,s*.84,8,[1,1]);
 pieza(4,x,.23*s,z,.68*s,.69*s,.58*s,6, [1,.94,.56],.19);
 if(z>1.5&&i%3){
  pieza(5,x,s,z,.18*s,2*s,.18*s,6,[1,.6]);
  for(let k=0;k<3;k++)pieza(k===2?7:6,x,(1.36+k*.56)*s,z,(1-k*.19)*s,1.4*s,(1-k*.19)*s,7,[.84,1,.04],.14);
 }
}
for(let i=0;i<70;i++){
 const x=azar()*9-4.5,z=(1.68+azar()*1.7)*(i%2?1:-1);
 for(let k=-1;k<=1;k++)pieza(i%4?7:11,x+k*.08,.11,z,.067,.2+azar()*.22,.05,4,[1,.04],k*.18);
}
for(let i=0;i<58;i++){
 const x=azar()*11-5.5,z=.65*Math.sin(x*.65)+(i%2?1:-1)*(.78+azar()*.5),s=.04+azar()*.13;
 pieza(i%3?0:4,x,.034,z,s*1.6,s*.38,s*.72,5,[1,.68]);
}
// Secciones por altura con centros y radios independientes.
function volumen(c,n,...filas){
 // Perfiles curvos con tangentes compartidas entre anillos.
 const lisa=filas.length>2 && n>=5;
 if(lisa){
  const perfil=filas;
  filas=perfil.flatMap((f,i)=>{
   if(i===perfil.length-1)return [f];
   const a=perfil[i-1]||f,b=perfil[i+1],d=perfil[i+2]||b;
   return [f,f.map((x,k)=>(x+b[k])*.5625-(a[k]+d[k])*.0625)];
  });
 }
 n=n>=5?n*2:8;
 const v=(j,i)=>{
  const [y,x,z,w,d]=filas[j],a=2*pi*i/n;
  let profundidad=d;
  if(pecho){
   const lateral=Math.abs(Math.cos(a));
   profundidad+=Math.max(0,-Math.sin(a))*(.084*Math.exp(-((y-1.61)**2/.009))*Math.sin(lateral*pi)
    +.023*Math.exp(-((y-1.37)**2/.028))*Math.sin(lateral*pi*1.35));
  }
  return [x+w*Math.cos(a),y,z+profundidad*Math.sin(a),(c+.5+.32*Math.cos(a))/16,.26+.52*j/(filas.length-1)];
 };
 const cara=(a,b,c)=>parte.datos.push(...a,...b,...c);
 const m=filas.length-1;
 for(let i=0;i<n;i++){
  for(let j=0;j<m;j++){
   const a=v(j,i),b=v(j+1,i),d=v(j,i+1),e=v(j+1,i+1);
   cara(a,b,d);cara(d,b,e);
  }
  if(i>0&&i<n-1){cara(v(0,0),v(0,i),v(0,i+1));cara(v(m,0),v(m,i+1),v(m,i))}
 }
}
const banda=(c,y,x,z,w,d,h,n=6,s=0)=>volumen(c,n,[y-h/2,x-s/2,z,w,d],[y+h/2,x+s/2,z,w,d]);
grupo('Tronco');
let pecho=true;
volumen(8,16,[1,0,0,.24,.17],[1.22,0,0,.226,.166],[1.36,0,-.008,.26,.18],
 [1.50,0,-.019,.317,.194],[1.56,0,-.023,.35,.216],[1.63,0,-.026,.396,.226],
 [1.7,0,-.025,.413,.215],[1.755,0,-.024,.362,.185],[1.793,0,-.028,.24,.151],
 [1.84,0,-.05,.153,.135],[1.96,0,-.07,.136,.125]);
pecho=false;
volumen(5,9,[.824,0,0,.317,.243],[1.041,0,0,.281,.191],[1.17,0,0,.223,.171]);
for(let i=0;i<9;i++){
 const a=i*2*pi/9;
 volumen(i%3?5:12,3,[.711+azar()*.13,.33*Math.sin(a),-.25*Math.cos(a),.038,.033],[1.063,.237*Math.sin(a),-.168*Math.cos(a),.104,.061]);
}
banda(9,1.108,0,0,.272,.211,.116,7);
banda(11,1.104,.025,-.213,.068,.025,.066);
// Bandolera de cuero cosido con remaches de hueso.
for(const [c,r] of [[9,.079],[12,.061]])volumen(c,8,[1.11,.172,-.143,r,.041],
 [1.29,.096,-.194,r,.037],[1.464,-.024,-.23,r,.028],
 [1.61,-.135,-.314,r,.022],[1.727,-.224,-.216,r,.041],[1.784,-.251,-.133,r,.046]);
for(const [y,x,z] of [[1.23,.12,-.223],[1.34,.066,-.245],[1.45,-.014,-.26],[1.62,-.145,-.34]])
 banda(11,y,x,z,.016,.012,.03);
banda(9,1.539,-.084,-.303,.086,.029,.084,6,-.054);
banda(11,1.539,-.084,-.327,.057,.018,.055,6,-.034);
for(let i=-3;i<=3;i++)banda(11,1.112,i*.057,-.22+i*i*.005,.011,.014,.025);
// Capas de piel sobre la espalda
volumen(5,12,[.915,0,.222,.29,.076],[1.27,0,.213,.313,.087],[1.59,0,.166,.414,.114],[1.747,0,.094,.357,.128],[1.804,0,.05,.21,.076]);
// Piel sobre el hombro izquierdo
volumen(5,8,[1.55,-.371,-.04,.232,.235],[1.764,-.331,-.04,.251,.256],[1.887,-.27,-.054,.155,.137]);
for(let fila=0;fila<2;fila++)for(let i=0;i<23;i++){
 const a=(i+fila*.5)*2*pi/23,x=Math.cos(a),z=Math.sin(a),r=.29-.035*fila,h=.138*fila;
 volumen(i%5===0?9:5,5,[1.39+h+azar()*.125,-.37+x*r,-.04+z*r,.004,.005],
 [1.598+h,-.354+x*(r-.04),-.04+z*(r-.04),.054,.05],
 [1.73+h*.69,-.325+x*.181,-.04+z*.176,.047,.048],[1.82+h*.37,-.31+x*.12,-.04+z*.118,.022,.024]);
}
const inicioCabeza=parte.datos.length;
// Mandibula, pomulos, nariz, ojos y cejas
volumen(8,14,[1.882,0,-.166,.084,.085],[1.936,0,-.145,.144,.146],[2.014,0,-.135,.173,.169],
 [2.062,0,-.122,.186,.194],[2.103,0,-.115,.182,.183],[2.153,0,-.105,.181,.2],[2.246,0,-.088,.173,.155],[2.304,0,-.06,.107,.116]);
volumen(8,8,[2.013,0,-.319,.024,.021],[2.034,0,-.344,.042,.034],[2.057,0,-.339,.034,.037],[2.14,0,-.293,.021,.022]);
for(const l of [-1,1]){
 volumen(8,6,[1.994,l*.17,-.087,.015,.022],[2.06,l*.183,-.088,.033,.048],[2.105,l*.185,-.09,.025,.023]);
 // Parpados, esclerotica, pupila y arco superciliar.
 banda(9,2.095,l*.074,-.293,.056,.021,.035,7,l*.012);
 banda(15,2.094,l*.074,-.309,.038,.009,.019,7,l*.01);
 banda(9,2.095,l*.066,-.318,.015,.004,.023);
 banda(15,2.101,l*.061,-.322,.004,.002,.006);
 volumen(5,6,[2.109,l*.034,-.315,.026,.014],[2.127,l*.076,-.307,.06,.021],[2.149,l*.109,-.284,.034,.016]);
 for(let j=0;j<2;j++)banda(10,2.052-j*.027,l*(.104+j*.008),-.275+j*.008,.026,.008,.012,5,l*.026);
}
volumen(5,12,[1.799,0,-.255,.054,.043],[1.902,0,-.241,.137,.106],[1.97,0,-.201,.169,.131],[2.026,0,-.163,.169,.127]);
for(let i=-7;i<=7;i++){
 const x=i*.021,a=Math.abs(i);
 volumen(i%3?12:5,5,[1.786+a*.022,x*.75,-.319+.002*a*a,.002,.003],
 [1.882+.012*a,x,-.324+.002*a*a,.024,.029],[1.956+.012*a,x,-.299+.0018*a*a,.023,.023]);
}
banda(9,1.951,0,-.349,.061,.009,.013);
for(const l of [-1,1])volumen(12,6,[1.918,l*.111,-.323,.008,.009],[1.978,l*.062,-.345,.061,.031],[2.011,l*.033,-.319,.031,.018]);
// Melena continua y mechones curvos peinados hacia atras.
volumen(12,14,[1.856,0,.133,.154,.094],[2.07,0,.079,.208,.182],[2.185,0,-.036,.218,.268],[2.292,0,-.033,.194,.233],[2.361,0,-.014,.115,.159],[2.386,0,0,.04,.063]);
for(let i=-9;i<=9;i++){
 const x=i*.021,a=Math.abs(i)/9;
 volumen(12,5,[2.164+.031*a,x,-.288+.117*a*a,.009,.014],
 [2.239,x*1.03,-.246+.097*a*a,.032,.059],[2.322-.041*a,x*.95,-.163+.066*a,.037,.089],
 [2.378-.077*a,x*.85,-.016,.031,.119],[2.392-.086*a,x*.68,.076,.011,.051]);
 volumen(12,5,[1.717+azar()*.138,x*1.1,.251-.129*a*a,.004,.006],
 [1.99,x*1.09,.218-.104*a*a,.044,.069],[2.196,x*1.06,.166-.097*a*a,.039,.096],
 [2.319-.042*a,x*.86,.11,.027,.063],[2.38-.086*a,x*.68,.065,.016,.035]);
}
for(const l of [-1,1])for(let i=0;i<5;i++){
 volumen(i===2?5:12,5,[1.962-i*.049,l*(.163+i*.014),-.163+.052*i,.006,.009],
 [2.134,l*(.187+.008*i),-.155+.047*i,.035,.057],[2.242,l*.177,-.138+.037*i,.042,.063],
 [2.326,l*.133,-.063+.024*i,.028,.052]);
}
// Alzar la mirada hacia el frente desde el cuello
for(let i=inicioCabeza;i<parte.datos.length;i+=5){
 parte.datos[i]*=.79;
 const y=(parte.datos[i+1]-1.89)*.81,z=(parte.datos[i+2]+.105)*.8;
 parte.datos[i+1]=1.89+y*Math.cos(.26)-z*Math.sin(.26);
 parte.datos[i+2]=-.105+y*Math.sin(.26)+z*Math.cos(.26);
}
for(const l of [-1,1]){
 grupo(l<0?'PiernaI':'PiernaD',l*.151,1.003,0);
 volumen(8,7,[-.823,l*.106,.013,.067,.073],[-.673,l*.096,.049,.103,.119],[-.496,l*.075,-.042,.096,.105],[-.41,l*.069,-.041,.121,.137],[-.205,l*.038,-.012,.144,.146],[.016,0,0,.124,.135]);
 volumen(5,7,[-.998,l*.111,-.062,.114,.193],[-.922,l*.111,-.079,.12,.194],[-.837,l*.101,.012,.09,.097],[-.639,l*.094,.049,.117,.133]);
 for(let j=0;j<3;j++)banda(j===1?11:12,-.812+j*.066,l*.103,.021+j*.013,.106+j*.006,.123+j*.007,.03);
 grupo(l<0?'BrazoI':'BrazoD',l*.365,1.668,-.036);
 volumen(8,7,[-.675,.098*l,-.294,.064,.071],[-.493,.114*l,-.124,.106,.123],[-.374,.114*l,-.043,.086,.092],[-.24,.088*l,-.052,.129,.133],[-.122,.059*l,-.036,.137,.139],[-.037,.022*l,0,.168,.17],[.065,-.013*l,0,.146,.136],[.108,-.038*l,0,.078,.073]);
 banda(10,-.159,.063*l,-.039,.15,.155,.112,7,.01*l);
 volumen(10,6,[-.679,l*.097,-.296,.086,.095],[-.514,l*.11,-.141,.112,.128]);
 for(let j=0;j<3;j++)banda(j===1?10:9,-.653+.057*j,l*.102,-.274+.054*j,.096+j*.01,.12+j*.009,.029);
 volumen(8,7,[-.818,l*.097,-.348,.064,.067],[-.747,l*.097,-.348,.098,.092],[-.66,l*.097,-.308,.076,.081]);
 for(let j=0;j<4;j++)banda(8,-.795+.043*j,l*.086,-.413,.078,.048,.036,5);
 banda(8,-.712,l*.022,-.388,.031,.062,.109,5,l*.034);
}
grupo('Hacha',.365,1.668,-.036);
volumen(5,7,[-1.035,.1,-.344,.056,.051],[-.744,.1,-.374,.039,.041],[-.173,.1,-.423,.05,.046],[.164,.1,-.394,.058,.056]);
// Hacha de silex con lomo oscuro y filo convexo tallado.
volumen(9,6,[-.111,.1,-.419,.08,.102],[.012,.1,-.438,.133,.195],[.197,.1,-.426,.121,.155]);
// Secciones del filo. Las dos caras convergen en una arista curva.
const secciones=[
 [-.42,.061,.092,.087,0],[-.562,.064,.115,.096,0],
 [-.676,.067,.154,.082,.022],[-.738,.064,.206,.063,.029],
 [-.798,.055,.269,.043,.039],[-.842,.055,.271,.003,.067]
];
for(let j=0;j<secciones.length-1;j++){
 const c=j===4?13:j===0?9:10;
 function borde(k,i){
  const [z,y,h,w,r]=secciones[k],f=i/16*2*pi;
  return [.1+w*Math.sign(Math.cos(f))*Math.abs(Math.cos(f))**.45,
   y+h*Math.sin(f),z-r*Math.cos(f)**2,(c+.5+.31*Math.cos(f))/16,.32+.43*k/5+.12*Math.sin(f)];
 }
 for(let i=0;i<16;i++){
  const a=borde(j,i),b=borde(j+1,i),d=borde(j,i+1),e=borde(j+1,i+1);
  parte.datos.push(...a,...b,...d,...d,...b,...e);
  if(j===4&&i>0&&i<15)parte.datos.push(...borde(5,0),...e,...b);
 }
}
banda(9,-.993,.1,-.347,.067,.064,.082);
banda(11,-.941,.1,-.35,.061,.056,.028);
for(let j=0;j<4;j++)banda(j%2?11:5,-.084+j*.071,.1,-.411,.143,.142,.037,6);
// Orientar el filo hacia fuera manteniendo el mango en el puno.
for(let i=0;i<parte.datos.length;i+=5){
 const x=parte.datos[i]-.1,z=parte.datos[i+2]+.374;
 parte.datos[i]=.1+x*Math.cos(.36)-z*Math.sin(.36);
 parte.datos[i+2]=-.374+x*Math.sin(.36)+z*Math.cos(.36);
}
for(const p of partes)p.datos=p.datos.map(v=>+v.toFixed(5));
import {huesos,pesos,reposo,andar,atacar} from './movimiento.js';
// Un solo vertice por punto y material para interpolar las normales.
for(const p of partes.slice(1)){
 const puntos=new Map(),datos=[],indices=[],mezcla=[];
 for(let i=0;i<p.datos.length;i+=5){
  const [x,y,z,u,v]=p.datos.slice(i,i+5),clave=[x,y,z,Math.floor(u*16)].join();
  if(!puntos.has(clave)){
   puntos.set(clave,datos.length/5);
   datos.push(+(x+p.x).toFixed(5),+(y+p.y).toFixed(5),+(z+p.z).toFixed(5),u,v);
   mezcla.push(...pesos(p.nombre,y+p.y));
  }
  indices.push(puntos.get(clave));
 }
 Object.assign(p,{datos,indices,mezcla});
}
const escala=.88;
const puestos=[{x:0,z:0},{x:-1.72,z:.25},{x:-1.26,z:1.88},{x:.51,z:1.68}];
const datos=JSON.stringify({escala,puestos,partes,tonos,huesos,reposo,andar,atacar});
fs.writeFileSync(carpeta+'Valle.json',datos);
console.log('Guerrero',partes.slice(1).reduce((a,p)=>a+p.indices.length/3,0),'triangulos');
fs.writeFileSync('juego/Valle/Probar.html',fs.readFileSync('disenos/valle/visor.html','utf8').replace('/*MODELO*/',datos));







