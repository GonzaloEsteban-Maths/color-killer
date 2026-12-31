// Los pivotes estan en coordenadas del personaje en reposo.
// Cada muestra contiene desplazamiento de cadera y rotaciones locales XYZ.
export const huesos=[];
function hueso(nombre,padre,x,y,z){
 huesos.push({nombre,padre:huesos.findIndex(h=>h.nombre===padre),x,y,z});
}
hueso('Pelvis',null,0,1.003,0);
hueso('Espalda','Pelvis',0,1.16,0);
hueso('Cuello','Espalda',0,1.86,-.07);
for(const l of [-1,1]){
 const lado=l<0?'I':'D';
 hueso('Muslo'+lado,'Pelvis',l*.151,1.003,0);
 hueso('Rodilla'+lado,'Muslo'+lado,l*.226,.507,-.042);
 hueso('Pie'+lado,'Rodilla'+lado,l*.252,.164,.012);
 hueso('Hombro'+lado,'Espalda',l*.365,1.668,-.036);
 hueso('Codo'+lado,'Hombro'+lado,l*.479,1.294,-.079);
}
hueso('Muneca','CodoD',.465,.938,-.410);
const {sin,cos,acos,atan2,hypot,PI}=Math,grados=180/PI;
const suave=t=>t<=0?0:t>=1?1:t*t*(3-2*t);
export function pesos(nombre,y){
 const lado=nombre.slice(-1),i=lado==='I'?3:8;
 if(nombre==='Tronco')return y>1.8?[1,2,suave((y-1.8)/.12)]:[0,1,suave((y-1.09)/.34)];
 if(nombre==='Hacha')return [13,13,0];
 if(nombre.startsWith('Pierna'))return y<.32?[i+1,i+2,1-suave((y-.13)/.16)]:[i,i+1,1-suave((y-.41)/.2)];
 return y>1.49?[1,i+3,1-suave((y-1.6)/.22)*.69]:[i+3,i+4,1-suave((y-1.2)/.19)];
}
function pose(fase,a){
 const anda=a===null,ritmo=anda?1:0,s=sin(fase),c=cos(fase);
 // Carga, aceleracion, contacto, arrastre y recuperacion.
 const curva=(...v)=>{
  const claves=[0,.12,.31,.37,.46,.53,.69,.86];
  let i=1;while(i<7&&a>claves[i])i++;
  if(anda)return 0;
  // Hermite: conservar la velocidad entre claves sin rebasar los extremos.
  const pendiente=j=>(v[j+1]-v[j])/(claves[j+1]-claves[j]);
  const tangente=j=>{
   if(j===0||j===7)return 0;
   const p=pendiente(j-1),q=pendiente(j);
   return p*q<=0?0:2*p*q/(p+q);
  };
  const h=claves[i]-claves[i-1],t=(a-claves[i-1])/h;
  return v[i-1]+(v[i]-v[i-1])*suave(t)+h*t*(1-t)*((1-t)*tangente(i-1)-t*tangente(i));
 };
 const carga=curva(0,.35,1,.76,0,0,0,0),golpe=curva(0,0,0,.13,1,.91,.29,0);
 const y=-.034-ritmo*(.014+.046*c*c)-.061*carga-.148*golpe;
 const z=.077*carga-.132*golpe;
 const giro=ritmo*5*c-12*carga+13*golpe;
 const inclina=-4*ritmo+9*carga-32*golpe;
 const torsion=-13*c*ritmo-24*carga+21*golpe;
 const r=[.036*s*ritmo+.039*carga-.034*golpe,y,z,0,giro,0,
  inclina,torsion,-3*c*ritmo-7*carga+8*golpe,
  -inclina*.68,-(giro+torsion)*.8,2*c*ritmo+4*carga-5*golpe];
 for(const l of [-1,1]){
  // Resolver muslo y pantorrilla desde el tobillo. En apoyo el pie
  // retrocede a la velocidad de avance y al despegar describe un arco.
  const t=(fase/(2*PI)+(l<0?.5:0))%1;
  const vuelo=Math.max(0,(t-.5)*2);
  const avance=t<.5?4*t-1:1+2*vuelo-12*vuelo**2+8*vuelo**3;
  const altura=.839+y-.147*sin(PI*vuelo)**2*ritmo;
  const fondo=.012+.341*avance*ritmo-z+l*.151*sin(giro/grados)+l*.106*golpe;
  const d=Math.min(.842,hypot(altura,fondo)),u=.498,v=.347;
  const muslo=grados*(acos((d*d+u*u-v*v)/(2*d*u))-atan2(fondo,altura))-4.84;
  const rodilla=13.79-grados*acos((d*d-u*u-v*v)/(2*u*v));
  r.push(muslo,-giro,0,rodilla,0,0,-muslo-rodilla-18*sin(2*PI*vuelo)*sin(PI*vuelo)**2*ritmo,0,0);
  const balanceo=-l*c*ritmo;
  if(l<0)r.push(-10+29*balanceo+22*carga-32*golpe,0,-6-21*carga-28*golpe,
   15+8*ritmo+39*carga+21*golpe,0,0);
  else r.push(-10+23*balanceo+curva(0,23,111,93,29,27,1,0),9*carga-6*golpe,6+17*carga+7*golpe,
   12+7*ritmo+curva(0,14,32,28,5,4,12,0),0,0);
 }
 r.push(-8-9*s*ritmo+curva(0,-6,-37,-61,-119,-111,-65,0),0,0);
 return r.map(x=>+x.toFixed(5));
}
export const reposo=pose(0,0);
export const andar=Array.from({length:65},(_,i)=>pose(2*PI*i/64,null)).flat();
export const atacar=Array.from({length:87},(_,i)=>pose(0,i/100)).flat();
