// Dibuja la cueva del menu de inicio. Uso: node disenos/menu/generar_menu.js
// Todo se ve a triple tamano. cueva.png: 720x240, con la pared del titulo a la izquierda, un pasadizo y la de los
// niveles a la derecha. mano.png: senala la opcion elegida. nivel_1.png...: la pintura de cada nivel. aro.png: la elegida.
import z from 'node:zlib';
import fs from 'node:fs';
import { fileURLToPath } from 'node:url';
const D = fileURLToPath(new URL('.', import.meta.url));
const T=[...Array(256)].map((_,n)=>{for(let k=0;k<8;k++)n=n&1?0xedb88320^(n>>>1):n>>>1;return n>>>0});
const crc=b=>{let c=~0;for(const x of b)c=T[(c^x)&255]^(c>>>8);return ~c>>>0};
const ch=(t,d)=>{const b=Buffer.concat([Buffer.from(t),d]),l=Buffer.alloc(4),c=Buffer.alloc(4);l.writeUInt32BE(d.length);c.writeUInt32BE(crc(b));return Buffer.concat([l,b,c])};
function png(n,w,h,f){const r=Buffer.alloc((w*4+1)*h);for(let y=0;y<h;y++)for(let x=0;x<w;x++)r.set(f(x,y),y*(w*4+1)+1+x*4);const i=Buffer.alloc(13);i.writeUInt32BE(w,0);i.writeUInt32BE(h,4);i[8]=8;i[9]=6;
fs.writeFileSync(D+n,Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),ch('IHDR',i),ch('IDAT',z.deflateSync(r,{level:9})),ch('IEND',Buffer.alloc(0))]))}
const hx=h=>[0,2,4].map(i=>parseInt(h.slice(i,i+2),16)),cl=(v,a,b)=>Math.max(a,Math.min(b,v));
const az=(a,b)=>{const h=Math.sin(a*12.9898+b*78.233)*43758.5453;return h-Math.floor(h)};
const ns=(x,y)=>{const i=Math.floor(x),j=Math.floor(y),s=t=>t*t*(3-2*t),u=s(x-i),v=s(y-j);return (az(i,j)*(1-u)+az(i+1,j)*u)*(1-v)+(az(i,j+1)*(1-u)+az(i+1,j+1)*u)*v};
const fb=(x,y)=>ns(x,y)*.5+ns(x*2+9,y*2)*.28+ns(x*4,y*4+5)*.15+ns(x*8,y*8)*.07;
const B=[0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5],by=(x,y)=>(B[(y&3)*4+(x&3)]+.5)/16;
// cueva
let W=720,H=240;const m={};const capa=n=>m[n]=new Float32Array(W*H);
// En las pinturas de los niveles, lo ultimo que se pinta tapa lo de debajo
let tapar=false;
const pinta=(c,f)=>{for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(f(x+.5,y+.5)){if(tapar)for(const k in m)m[k][y*W+x]=0;c[y*W+x]=1}};
const el=(c,x,y,a,b,r=0)=>{const C=Math.cos(r),S=Math.sin(r);pinta(c,(i,j)=>{const u=(i-x)*C+(j-y)*S,v=(j-y)*C-(i-x)*S;return(u/a)**2+(v/b)**2<=1})};
const tu=(c,x1,y1,r1,x2,y2,r2)=>pinta(c,(i,j)=>{const vx=x2-x1,vy=y2-y1,q=cl(((i-x1)*vx+(j-y1)*vy)/(vx*vx+vy*vy),0,1);return Math.hypot(i-x1-vx*q,j-y1-vy*q)<=r1+(r2-r1)*q});
const ca=(c,p,r1,r2)=>{for(let i=0;i<p.length-1;i++){const k=p.length-1;tu(c,...p[i],r1+(r2-r1)*i/k,...p[i+1],r1+(r2-r1)*(i+1)/k)}};
const po=(c,p)=>pinta(c,(a,b)=>{let d=false;for(let i=0,j=p.length-1;i<p.length;j=i++)if(p[i][1]>b!==p[j][1]>b&&a<(p[j][0]-p[i][0])*(b-p[i][1])/(p[j][1]-p[i][1])+p[i][0])d=!d;return d});
let rojo=capa('rojo'),negro=capa('negro'),ocre=capa('ocre'),blanco=capa('blanco'),halo=capa('halo'),hueco=capa('hueco');
// mamut, mira a la derecha
const mam=(X,Y,e)=>{const p=(x,y)=>[X+x*e,Y+y*e];el(rojo,...p(0,0),27*e,17*e);el(rojo,...p(-8,2),20*e,18*e);el(rojo,...p(12,-9),15*e,13*e);el(rojo,...p(29,-12),12*e,14*e);
 for(const[x,l]of[[-22,31],[-11,32],[10,32],[20,30]])tu(rojo,...p(x,8),5.5*e,...p(x+1,l),4*e);
 ca(rojo,[p(37,-6),p(41,6),p(41,18),p(46,25),p(51,22)],5*e,1.8*e);ca(rojo,[p(-27,-4),p(-32,6),p(-31,14)],2*e,1*e);
 ca(blanco,[p(33,1),p(38,11),p(48,14),p(56,7)],2*e,.8*e);el(negro,...p(33,-14),1.3*e,1.3*e);
 for(let i=0;i<9;i++)tu(negro,...p(-20+i*5,8),.6,...p(-22+i*5,17),.5)};
mam(92,128,1.12);
// cazadores
const caz=(X,Y,s)=>{el(negro,X,Y-13,2.6,2.8);tu(negro,X,Y-10,2.2,X-1,Y,1.7);ca(negro,[[X-1,Y],[X+5,Y+5],[X+3,Y+12]],1.5,1);ca(negro,[[X-1,Y],[X-5,Y+6],[X-10,Y+10]],1.5,1);ca(negro,[[X,Y-8],[X-6,Y-10],[X-4,Y-14]],1.1,.9);ca(negro,[[X,Y-8],[X+7,Y-7]],1.1,.9);if(s){tu(negro,X-14,Y-13,.7,X+16,Y-17,.7);po(negro,[[X+15,Y-20],[X+22,Y-18],[X+15,Y-14.5]])}};
caz(352,136,1);caz(374,154,1);caz(28,142,1);caz(46,158,1);caz(163,154,1);
// triceratops, mira a la izquierda
const tri=(X,Y,e)=>{const p=(x,y)=>[X+x*e,Y+y*e];el(ocre,...p(0,0),26*e,14*e);ca(ocre,[p(18,-2),p(34,3),p(48,10)],8*e,1*e);for(const[x,l]of[[-16,24],[-8,25],[12,25],[19,24]])tu(ocre,...p(x,6),5*e,...p(x-1,l),3.6*e);
 el(rojo,...p(-24,-9),8*e,16*e,.35);el(ocre,...p(-34,-1),13*e,7.5*e,-.35);po(ocre,[p(-44,0),p(-50,9),p(-38,6)]);
 tu(blanco,...p(-33,-7),2*e,...p(-51,-19),.6*e);tu(blanco,...p(-30,-8),2*e,...p(-45,-25),.6*e);tu(blanco,...p(-43,-1),1.6*e,...p(-49,-7),.5*e);el(negro,...p(-34,-3),1.2*e,1.2*e)};
tri(262,122,1);
const rap=(X,Y,e)=>{const p=(x,y)=>[X+x*e,Y+y*e];el(negro,...p(0,0),10*e,5*e,.15);ca(negro,[p(8,0),p(18,-2),p(29,-6)],3.4*e,.6*e);ca(negro,[p(-8,-2),p(-13,-9),p(-16,-12)],3*e,2.4*e);el(negro,...p(-20,-12),6*e,2.8*e,-.1);ca(negro,[p(2,2),p(-3,8),p(3,13),p(-2,17)],2.8*e,.9*e);ca(negro,[p(4,2),p(9,8),p(6,13),p(13,17)],2.6*e,.9*e);ca(negro,[p(-8,2),p(-12,6),p(-15,4)],1.1*e,.6*e)};
rap(222,153,1);rap(248,163,.85);rap(293,166,.8);
// manos en negativo
const mano=(c,X,Y,e,s=1)=>{const p=(x,y)=>[X+s*x*e,Y+y*e];el(c,...p(0,4),7*e,8*e);tu(c,...p(0,9),5*e,...p(0,18),4.4*e);tu(c,...p(-5,0),2.1*e,...p(-8,-11),1.6*e);tu(c,...p(-1.7,-2),2.2*e,...p(-2.4,-16),1.7*e);tu(c,...p(2,-2),2.2*e,...p(3,-15),1.7*e);tu(c,...p(5.5,0),2*e,...p(8,-10),1.5*e);tu(c,...p(5,7),2.3*e,...p(14,0),1.7*e)};
const hs=[[30,46,1.1,1],[292,44,1.15,-1],[341,196,.8,1],[392,82,.75,-1],[424,42,1,1],[697,40,1.05,-1]];for(const h of hs){mano(hueco,...h);const d=halo;for(let y=0;y<H;y++)for(let x=0;x<W;x++){const r=Math.hypot(x-h[0],(y-h[1])*.95)/(25*h[2]);d[y*W+x]=Math.max(d[y*W+x],cl(1.35-r*1.15,0,.9))}}
const R=['33261f','483529','5f4735','785b42','917153','a88765'].map(hx),P={rojo:hx('8c2a1c'),negro:hx('221716'),ocre:hx('b8681f'),blanco:hx('efe2c2')};
png('cueva.png',W,H,(x,y)=>{const f=fb(x/46,y/34),r=fb(x/46+.05,y/34+.05),vi=Math.hypot((x-(x<360?160:560))/200,(y-118)/150);let l=2.5+f*3.2+(f-r)*13-vi*1.7;const g=Math.abs(fb(x/60+20,y/60)-.5);if(g<.006)l-=1.5;
 let c=R[cl(Math.floor(l+by(x,y)*.8-.4),0,5)],i=y*W+x,gr=az(x,y)*.55+ns(x/5,y/5)*.45;
 const mez=(q,a)=>c=c.map((v,k)=>Math.round(v*(1-a)+q[k]*a));
 if(!hueco[i]&&halo[i]>gr*.7+.08)mez(P.rojo,.85);
 for(const n of['ocre','rojo','negro','blanco'])if(m[n][i]&&(gr>.17))mez(P[n],gr>.3?.86:.6);
 return[...c,255]});
const w2=32,h2=40,mm=new Float32Array(W*H);mano(mm,14,19,1);
png('mano.png',w2,h2,(x,y)=>{const o=mm[y*W+x]&&az(x+3,y)*.6+ns(x/3,y/3)*.4>.18;return o?[240,226,190,255]:[0,0,0,0]});
// Las pinturas de los niveles: una mancha redonda de color con su escena encima
const nuevo=(w,h)=>{W=w;H=h;tapar=true;for(const k in m)delete m[k];rojo=capa('rojo');negro=capa('negro');ocre=capa('ocre');blanco=capa('blanco')};
const redondo=(x,y,r)=>r+(ns(Math.atan2(y-46,x-46)*4+20,3)-.5)*5-Math.hypot(x-46,y-46);
const nivel=(n,mancha,escena)=>{nuevo(92,92);escena();png('nivel_'+n+'.png',92,92,(x,y)=>{const i=y*W+x,g=az(x,y)*.55+ns(x/5,y/5)*.45,d=redondo(x,y,42);if(d<0)return[0,0,0,0];
 for(const c of['blanco','negro','rojo','ocre'])if(m[c][i]&&g>.16)return[...P[c],255];
 return d<5&&g<.6-d*.08?[0,0,0,0]:[...hx(mancha[by(x,y)<fb(x/20+n*9,y/20)*1.3-.15?1:0]),g>.12?235:130]})};
const palmera=(x,y,h)=>{ca(negro,[[x,y],[x+1,y-h*.5],[x+3,y-h]],1.6,1);for(const[a,b]of[[-9,3],[-7,-4],[0,-6],[7,-3],[9,4]])ca(negro,[[x+3,y-h],[x+3+a*.6,y-h+b-2],[x+3+a,y-h+b+2]],1.5,.6)};
nivel(1,['5f6b34','74803f'],()=>{el(ocre,64,22,7,7);palmera(18,60,30);palmera(76,64,24);mam(42,54,.62);ca(blanco,[[8,80],[24,77],[40,81],[58,77],[84,80]],1.3,1.3)});
nivel(2,['7f97a8','9db3c1'],()=>{po(negro,[[4,62],[26,20],[44,62]]);po(negro,[[34,62],[60,12],[88,62]]);po(blanco,[[26,20],[18,35],[24,32],[28,37],[34,35]]);po(blanco,[[60,12],[49,32],[56,29],[61,35],[66,29],[71,34]]);mam(42,63,.55);for(let i=0;i<34;i++)el(blanco,6+az(i,1)*80,8+az(i,2)*76,1,1)});
nivel(3,['3a2322','4f2c26'],()=>{po(negro,[[8,66],[34,30],[56,30],[84,66]]);ca(rojo,[[45,32],[42,42],[47,52],[42,66]],3.4,2.2);ca(ocre,[[45,31],[50,42],[56,50],[58,62]],2.2,1.4);el(ocre,45,29,10,2.6);for(let i=0;i<26;i++){const a=-Math.PI*(.12+az(i,5)*.76),r=5+az(i,6)*20;el(i%3?rojo:ocre,45+Math.cos(a)*r,27+Math.sin(a)*r,1.5,1.5)}tri(48,70,.55)});
png('aro.png',100,100,(x,y)=>{const a=Math.atan2(y-50,x-50),k=Math.round(a/(Math.PI/15))*(Math.PI/15);return Math.hypot(x+.5-50-Math.cos(k)*46.5,y+.5-50-Math.sin(k)*46.5)<2.9&&az(x,y)>.12?[...hx('ffc766'),255]:[0,0,0,0]});
