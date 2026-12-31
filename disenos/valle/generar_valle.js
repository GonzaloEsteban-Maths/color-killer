import fs from 'node:fs';
import {png,hx,cl} from '../pinturas/lapiz.js';
const carpeta='juego/Valle/Assets/Resources/';
const tonos='877d64 a59b76 696754 536259 818383 544034 374f44 69805a ad6848 291c17 1479a9 c4a574 866343 aeb5ae ac3824 fcf1c9'.split(' ').map(hx);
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
 const v=(j,i)=>{
  const [y,x,z,w,d]=filas[j],a=2*pi*i/n;
  return [x+w*Math.cos(a),y,z+d*Math.sin(a),(c+.5+.35*Math.cos(a))/16,.16+.68*j/(filas.length-1)];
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
volumen(8,10,[1,0,0,.24,.17],[1.23,0,0,.203,.153],[1.45,0,-.015,.29,.19],[1.67,0,-.04,.365,.213],[1.75,0,-.036,.32,.172],[1.84,0,-.05,.13,.119],[1.96,0,-.07,.116,.11]);
for(const l of [-1,1])volumen(8,6,[1.54,l*.136,-.192,.091,.029],[1.6,l*.146,-.193,.148,.085],[1.72,l*.148,-.166,.134,.045]);
volumen(5,9,[.824,0,0,.317,.243],[1.041,0,0,.281,.191],[1.17,0,0,.223,.171]);
for(let i=0;i<9;i++){
 const a=i*2*pi/9;
 volumen(i%3?5:12,3,[.711+azar()*.13,.33*Math.sin(a),-.25*Math.cos(a),.038,.033],[1.063,.237*Math.sin(a),-.168*Math.cos(a),.104,.061]);
}
banda(9,1.108,0,0,.272,.211,.116,7);
banda(11,1.104,.025,-.213,.068,.025,.066);
volumen(5,5,[1.132,.172,-.113,.059,.041],[1.405,.034,-.192,.065,.037],[1.59,-.106,-.264,.064,.03],[1.77,-.251,-.133,.06,.035]);
banda(11,1.394,.043,-.232,.058,.017,.041,4,-.035);
// Piel sobre el hombro izquierdo
volumen(12,8,[1.55,-.371,-.04,.232,.235],[1.764,-.331,-.04,.251,.256],[1.887,-.27,-.054,.155,.137]);
for(let i=0;i<15;i++){
 const a=i*2*pi/15,x=Math.cos(a),z=Math.sin(a);
 volumen(i%4===0?11:i%3===0?5:12,3,[1.385+azar()*.21,-.37+x*.289,-.04+z*.271,.009,.009],[1.69,-.34+x*.207,-.04+z*.22,.09,.078],[1.82,-.309+x*.16,-.04+z*.158,.038,.044]);
}
const inicioCabeza=parte.datos.length;
// Mandibula, pomulos, nariz, ojos y cejas
volumen(8,10,[1.905,0,-.183,.079,.077],[1.97,0,-.134,.148,.16],[2.074,0,-.122,.18,.196],[2.174,0,-.095,.177,.193],[2.269,0,-.081,.151,.139]);
volumen(8,5,[2.005,0,-.322,.038,.038],[2.043,0,-.337,.039,.037],[2.142,0,-.298,.017,.024]);
for(const l of [-1,1]){
 banda(8,2.053,l*.175,-.087,.031,.053,.105,5);
 banda(9,2.098,l*.073,-.297,.055,.02,.026,5);
 banda(11,2.097,l*.071,-.317,.026,.004,.009,4);
 banda(9,2.133,l*.078,-.299,.052,.025,.029,5,l*.051);
 banda(10,2.05,l*.109,-.278,.036,.014,.017,4,l*.029);
}
volumen(9,8,[1.784,0,-.257,.038,.038],[1.934,0,-.222,.135,.111],[2.01,0,-.175,.161,.132]);
for(let i=-2;i<=2;i++)volumen(9,4,[1.765+.048*Math.abs(i),i*.041,-.279,.008,.008],[1.969,i*.054,-.281+.014*Math.abs(i),.053,.052]);
banda(5,1.957,0,-.333,.057,.01,.014,5);
volumen(9,10,[2.103,0,.016,.188,.161],[2.232,0,-.061,.21,.252],[2.345,0,-.035,.152,.181],[2.38,0,.004,.072,.097]);
banda(10,2.19,0,-.075,.218,.25,.063,10);
for(let i=-3;i<=3;i++){
 const x=i*.047;
 volumen(i%3?9:5,3,[2.205,x,-.243+.016*Math.abs(i),.05,.075],[2.336,x*.83,-.105,.056,.104],[2.397,x*.47,.075,.016,.045]);
}
volumen(9,6,[1.777,0,.235,.061,.05],[2.031,0,.158,.147,.116],[2.273,0,.117,.127,.106]);
banda(11,1.926,0,.204,.124,.119,.039);
// Alzar la mirada hacia el frente desde el cuello
for(let i=inicioCabeza;i<parte.datos.length;i+=5){
 const y=parte.datos[i+1]-1.89,z=parte.datos[i+2]+.105;
 parte.datos[i+1]=1.89+y*Math.cos(.26)-z*Math.sin(.26);
 parte.datos[i+2]=-.105+y*Math.sin(.26)+z*Math.cos(.26);
}
for(const l of [-1,1]){
 grupo(l<0?'PiernaI':'PiernaD',l*.151,1.003,0);
 volumen(8,7,[-.823,l*.106,.013,.067,.073],[-.673,l*.096,.049,.103,.119],[-.496,l*.075,-.042,.096,.105],[-.41,l*.069,-.041,.121,.137],[-.205,l*.038,-.012,.144,.146],[.016,0,0,.124,.135]);
 volumen(5,7,[-.998,l*.111,-.062,.114,.193],[-.922,l*.111,-.079,.12,.194],[-.837,l*.101,.012,.09,.097],[-.639,l*.094,.049,.117,.133]);
 for(let j=0;j<3;j++)banda(j===1?11:12,-.812+j*.066,l*.103,.021+j*.013,.106+j*.006,.123+j*.007,.03);
 grupo(l<0?'BrazoI':'BrazoD',l*.365,1.668,-.036);
 volumen(8,7,[-.675,.098*l,-.294,.064,.071],[-.493,.114*l,-.124,.106,.123],[-.374,.114*l,-.043,.086,.092],[-.24,.088*l,-.052,.129,.133],[-.122,.059*l,-.036,.111,.117],[-.037,.028*l,0,.157,.16],[.09,0,0,.089,.092]);
 banda(10,-.159,.063*l,-.039,.137,.144,.071,7,.01*l);
 volumen(5,6,[-.679,l*.097,-.296,.086,.095],[-.514,l*.11,-.141,.112,.128]);
 for(let j=0;j<3;j++)banda(j===1?10:11,-.653+.057*j,l*.102,-.274+.054*j,.096+j*.01,.12+j*.009,.029);
 banda(8,-.729,l*.097,-.348,.092,.083,.167,6);
 for(let j=0;j<4;j++)banda(8,-.795+.043*j,l*.086,-.413,.078,.048,.036,5);
 banda(8,-.712,l*.022,-.388,.031,.062,.109,5,l*.034);
}
grupo('Hacha',.365,1.668,-.036);
volumen(5,7,[-1.035,.1,-.344,.056,.051],[-.744,.1,-.374,.039,.041],[-.173,.1,-.423,.05,.046],[.164,.1,-.394,.058,.056]);
volumen(4,6,[-.09,.1,-.555,.056,.17],[.007,.1,-.521,.105,.27],[.153,.1,-.533,.09,.252],[.191,.1,-.664,.043,.115]);
volumen(13,5,[-.123,.1,-.783,.013,.034],[.019,.1,-.745,.069,.119],[.199,.1,-.741,.021,.075]);
for(let j=0;j<4;j++)banda(j%2?11:5,-.084+j*.071,.1,-.411,.118,.123,.048,6);
for(const p of partes)p.datos=p.datos.map(v=>+v.toFixed(5));
const datos=JSON.stringify({partes,tonos});
fs.writeFileSync(carpeta+'Valle.json',datos);
console.log('Guerrero',partes.slice(1).reduce((a,p)=>a+p.datos.length/15,0),'triangulos');
fs.writeFileSync('juego/Valle/Probar.html',fs.readFileSync('disenos/valle/visor.html','utf8').replace('/*MODELO*/',datos));







