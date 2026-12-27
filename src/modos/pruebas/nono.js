// PRISMA · Laboratorio de Nono. Los bits 1, 2 y 4 representan luz RGB.
import { texto, circulo } from '../../nucleo/pintar.js';
import { nota } from '../../nucleo/sonido.js';

const C = {
  duracion:600, minuto:60, elites:[120,240,360,480], jefe:540, cambio:10, persecucion:30,
  vida:100, velocidad:137, radio:7, inmunidad:0.5, max:5, ranuras:3,
  doble:2, parcial:0.5, ventana:1, zona:1.5, fuera:0.75, radioZona:105, distanciaZona:142,
  xp:4, incremento:1, iman:105, recoger:15, atraccion:390, carga:12, estallido:65, alcance:155,
  precio:20, permanente:[15,0.12,0.07], pasiva:[0.1,20,0.14,0.12,24],
  cura:25, premio:10, descarga:100,
  rayo:{espera:0.39, dano:25, mejora:6, rapidez:0.045, alcance:320},
  orbita:{extra:2,radio:52, bola:13, giro:4.7, dano:28, mejora:5, espera:0.26},
  onda:{radio:118, espera:1.42, rapidez:0.115, dano:32, mejora:7, empuje:32},
  mezcla:1.25, blanca:1.6,
  mixtos:180, ritmo:0.68, crecimiento:0.26, resistencia:0.24, limite:165, distancia:305,
  retorno:550, celda:48, gemas:450, manchas:300, contacto:7, moneda:0.32,
  // vida, velocidad, radio
  tipos:[null,[12,82,8],[36,31,13],[18,43,10],[30,53,11],[26,47,12],[10,75,6]],
  enjambre:4, division:2, pequeno:0.55, dispersion:19, separacion:6,
  disparo:3.4, bala:124, radioBala:4, vidaBala:4, distanciaTiro:105,
  embestida:3, aviso:0.55, carrera:0.48, impulso:240,
  elite:{vida:290, velocidad:59, radio:20, golpe:17, monedas:6},
  final:{vida:7500, velocidad:76, radio:27, golpe:22, monedas:35, furia:164, blindaje:0.002},
};
const RGB = [1,2,4], TODOS = [1,2,4,3,5,6];
const COLOR = ['#9397a6','#ff5366','#52ed93','#ffda55','#559aff','#fa64da','#47eeee','#ffffff'];
const NOMBRE = ['', 'Rayo','Órbita','Corona solar','Onda','Pulso violeta','Marea polar','Luz blanca'];
const TONO = ['', 'Rojo','Verde','Amarillo','Azul','Magenta','Cian','Blanco'];
const FORMA = [0,3,4,4,6,5,8];
const SIGNO = ['', '›','+','!','•','×','≈'];
const PASIVAS = ['Velocidad','Vida máxima','Cadencia','Área','Recogida'];
const TIENDA = ['Vida','Daño','Velocidad'];
const CLAVE = 'prisma.nono.v1';
const TAU = Math.PI * 2;
const azar = lista => lista[Math.floor(Math.random()*lista.length)];
const distancia = (a,b) => Math.hypot(a.x-b.x,a.y-b.y);
const mixto = c => (c & (c-1)) !== 0;
const reloj = t => [Math.floor(t/60),Math.floor(t%60)].map(n=>String(n).padStart(2,'0')).join(':');
const sonido = (hz,d=0.1) => nota(hz,d,'triangle',0.085);

function leer() {
  try {
    const p = JSON.parse(globalThis.localStorage?.getItem(CLAVE) || 'null');
    if (Number.isSafeInteger(p?.monedas) && p.monedas>=0 && Array.isArray(p.niveles) &&
        p.niveles.length===3 && p.niveles.every(n=>Number.isInteger(n) && n>=0 && n<=C.max)) return p;
  } catch {}
  return {monedas:0,niveles:[0,0,0]};
}

// Listas compactas con reserva de objetos para las oleadas siguientes.
class Grupo extends Array {
  reserva = [];
  crear(datos) {
    const obj = Object.assign(this.reserva.pop() || {}, datos);
    this.push(obj);
    return obj;
  }
  quitar(i) {
    this.reserva.push(this[i]);
    const ultimo = this.pop();
    if (i<this.length) this[i]=ultimo;
  }
}

class Rejilla {
  mapa = new Map();
  libres = [];
  reconstruir(enemigos) {
    for (const lista of this.mapa.values()) {
      lista.length=0;
      this.libres.push(lista);
    }
    this.mapa.clear();
    for (const e of enemigos) {
      const k = Math.floor(e.x/C.celda)*65536 + Math.floor(e.y/C.celda);
      if (!this.mapa.has(k)) this.mapa.set(k,this.libres.pop() || []);
      this.mapa.get(k).push(e);
    }
  }
  cerca(x,y,r,visitar) {
    const paso=C.celda;
    for(let i=Math.floor((x-r)/paso);i<=Math.floor((x+r)/paso);i++)
      for(let j=Math.floor((y-r)/paso);j<=Math.floor((y+r)/paso);j++){
        const lista=this.mapa.get(i*65536+j);
        if(lista) for(const e of lista) if(e.vida>0 && (e.x-x)**2+(e.y-y)**2<=r*r) visitar(e);
      }
  }
}

class Prisma {
  static titulo='NONO';
  constructor(juego) {
    this.juego=juego;
    this.perfil=leer();
    this.estado='inicio';
    this.botones=[];
    this.t=0;
    this.aviso='';
    if(typeof document!=='undefined') this.controles();
  }

  controles() {
    this.eventos=new AbortController();
    const opciones={signal:this.eventos.signal};
    addEventListener('pointerdown', e=>{
      if(this.estado!=='juego' || !e.isPrimary) return;
      const r=document.getElementById('lienzo').getBoundingClientRect();
      this.pad={x:(e.clientX-r.left)*360/r.width,y:(e.clientY-r.top)*720/r.height};
    },opciones);
    for(const tipo of ['pointerup','pointercancel','blur'])
      addEventListener(tipo,()=>{this.pad=null;},opciones);
    document.addEventListener('visibilitychange',()=>{
      if(document.hidden && this.estado==='juego') this.estado='pausa';
      this.guardar();
    },opciones);
  }

  guardar(){
    try {
      globalThis.localStorage.setItem(CLAVE,JSON.stringify(this.perfil));
    } catch { this.sinGuardar=true; }
  }

  iniciar(color){
    this.estado='juego';
    this.t=this.bajas=this.indiceElite=this.proxima=this.avisoHasta=0;
    this.minuto=-1;
    this.jefe=null;
    this.pad=null;
    this.mover={x:0,y:0};
    const vida=C.vida+this.perfil.niveles[0]*C.permanente[0];
    this.jugador={x:0,y:0,vida,max:vida,inmune:0,nivel:1,xp:0,meta:C.xp};
    this.armas=[];
    this.arma(color,1);
    this.pasivas=[0,0,0,0,0];
    this.cargas=[0,0,0];
    this.rejilla=new Rejilla();
    this.enemigos=new Grupo();
    this.balas=new Grupo();
    this.gemas=new Grupo();
    this.manchas=new Grupo();
    this.efectos=new Grupo();
    this.zonas=[];
    this.zona=0;
    this.hito();
    sonido(440,0.3);
  }

  arma(color,nivel){
    this.armas.push({color,nivel,rayo:0,onda:0,fase:0});
  }

  mensaje(s){
    this.aviso=s;
    this.avisoHasta=this.t+2.6;
    sonido(780,0.32);
  }

  monedas(n){
    this.perfil.monedas+=n;
    this.guardar();
  }

  opciones(){
    const lista=[];
    const agregar=(nombre,detalle,color,aplicar)=>lista.push({nombre,detalle,color,aplicar});
    for(const c of RGB){
      const a=this.armas.find(a=>a.color===c);
      if(a && a.nivel<C.max) agregar(NOMBRE[c]+' · '+(a.nivel+1),'Mejora de arma',c,()=>a.nivel++);
      if(!a && this.armas.length<C.ranuras)
        agregar(NOMBRE[c],'Nueva arma · '+TONO[c],c,()=>this.arma(c,1));
    }
    this.pasivas.forEach((n,i)=>{
      if(n>=C.max) return;
      const valor=C.pasiva[i];
      agregar(PASIVAS[i]+' · '+(n+1),'+'+(valor<1?Math.round(valor*100)+'%':valor),7,()=>{
        this.pasivas[i]++;
        if(i===1){ this.jugador.max+=valor; this.jugador.vida+=valor; }
      });
    });
    if(lista.length<3){
      const j=this.jugador;
      agregar('Restaurar','Recupera '+C.cura+' de vida',2,()=>j.vida=Math.min(j.max,j.vida+C.cura));
      agregar('Tesoro','+'+C.premio+' monedas',3,()=>this.monedas(C.premio));
      agregar('Supernova','Explosión de luz blanca',7,()=>this.explotar(7,C.descarga));
    }
    return lista;
  }

  cofre(){
    const listas=this.armas.filter(a=>a.nivel===C.max && a.color!==7);
    listas.sort((a,b)=>Number(mixto(b.color))-Number(mixto(a.color)));
    for(const a of listas){
      const b=listas.find(b=>!(a.color & b.color));
      if(!b) continue;
      this.armas=this.armas.filter(x=>x!==a && x!==b);
      this.arma(a.color|b.color,C.max);
      this.mensaje('Fusión · '+NOMBRE[a.color|b.color]);
      return;
    }
    const mejora=azar(this.opciones());
    mejora.aplicar();
    this.mensaje('Cofre · '+mejora.nombre);
  }

  actualizar(dt,entrada){
    for(const toque of entrada.toques){
      const b=this.botones.find(b=>Math.abs(toque.x-b.x)<=b.w/2 && Math.abs(toque.y-b.y)<=b.h/2);
      if(b){ this.botones=[]; b.accion(); return; }
    }
    if(this.estado!=='juego') return;
    const j=this.jugador;
    this.t+=dt;
    if(this.t+1e-8>=C.duracion){
      this.t=C.duracion;
      this.estado='victoria';
      this.guardar();
      sonido(990,0.8);
      return;
    }
    this.mover=entrada.mover;
    const v=C.velocidad*(1+this.perfil.niveles[2]*C.permanente[2]+this.pasivas[0]*C.pasiva[0]);
    j.x+=this.mover.x*v*dt;
    j.y+=this.mover.y*v*dt;
    this.hito();
    this.zona=this.zonas.find(z=>distancia(j,z)<C.radioZona)?.color || 0;
    if(this.t>=this.proxima){
      this.proxima=this.t+1/(C.ritmo+C.crecimiento*this.minuto);
      if(this.enemigos.length<C.limite){
        const c=azar(this.t>=C.mixtos?TODOS:RGB);
        const e=this.crear(c);
        if(c===6) for(let i=1;i<C.enjambre;i++)
          this.crear(c,'normal',e.x+i*C.dispersion,e.y-i*C.dispersion);
      }
    }
    this.avanzar(dt);
    this.rejilla.reconstruir(this.enemigos);
    this.separar(dt);
    this.rejilla.reconstruir(this.enemigos);
    for(const a of this.armas) this.atacar(a,dt);
    this.rejilla.cerca(j.x,j.y,C.radio+C.final.radio,e=>{
      if(distancia(j,e)<=C.radio+e.r) this.herir(e.golpe);
    });
    if(j.vida<=0){
      this.estado='derrota';
      this.guardar();
      sonido(82,0.6);
      return;
    }
    this.recoger(dt);
    this.limpiar();
    for(let i=this.efectos.length-1;i>=0;i--)
      if(this.t>=this.efectos[i].fin) this.efectos.quitar(i);
    if(j.xp>=j.meta){
      j.xp-=j.meta;
      j.meta+=C.incremento;
      j.nivel++;
      const lista=this.opciones();
      this.ofertas=[];
      while(this.ofertas.length<3) this.ofertas.push(lista.splice(Math.floor(Math.random()*lista.length),1)[0]);
      this.estado='nivel';
      sonido(660,0.4);
    }
  }

  hito(){
    const minuto=Math.floor(this.t/C.minuto);
    const j=this.jugador;
    if(minuto!==this.minuto){
      this.minuto=minuto;
      const giro=Math.random()*TAU;
      this.zonas=RGB.map((color,i)=>({
        color,x:j.x+C.distanciaZona*Math.cos(giro+i*TAU/3),y:j.y+C.distanciaZona*Math.sin(giro+i*TAU/3)
      }));
    }
    if(this.t>=C.elites[this.indiceElite]){
      this.crear(azar(this.t<C.mixtos?RGB:TODOS),'elite');
      this.indiceElite++;
      this.mensaje('Élite · Custodio');
    }
    if(this.t>=C.jefe && !this.jefe){
      this.jefe=this.crear(1,'jefe');
      this.mensaje('Jefe · El Vacío');
    }
    if(this.jefe?.vida>0){
      const e=this.jefe;
      const color=TODOS[Math.floor((this.t-C.jefe)/C.cambio)%TODOS.length];
      if(color!==e.color){ e.color=color; e.marcas.fill(-10); }
      if(!e.furia && this.t>=C.duracion-C.persecucion){
        e.furia=true;
        e.v=C.final.furia;
        this.mensaje('¡Huye del Vacío!');
      }
    }
  }

  colocar(e){
    const a=Math.random()*TAU;
    const r=C.distancia/Math.max(1.38*Math.abs(Math.cos(a)),0.76*Math.abs(Math.sin(a)));
    e.x=this.jugador.x+r*Math.cos(a);
    e.y=this.jugador.y+r*Math.sin(a);
  }

  crear(color,tipo='normal',x,y){
    const [vida,v,r]=C.tipos[color];
    const especial=tipo==='jefe'?C.final:tipo==='elite'?C.elite:null;
    const escala=tipo==='hijo'?C.pequeno:1;
    const max=tipo==='jefe'?C.final.vida:(especial?.vida??vida)*escala*(1+this.minuto*C.resistencia);
    const e=this.enemigos.crear({x,y,color,tipo,max,vida:max,v:especial?.velocidad??v,
      r:especial?.radio??r*escala,golpe:especial?.golpe??C.contacto,furia:false,
      accion:this.t+Math.random()*C.disparo,carrera:0,dx:0,dy:0,brillo:0,marcas:[-10,-10,-10],toques:new Map()});
    if(x===undefined) this.colocar(e);
    return e;
  }

  separar(dt){
    // Separacion suave para que la horda no se apile en un solo punto.
    for(const e of this.enemigos){
      if(e.tipo==='jefe' || e.carrera>this.t) continue;
      this.rejilla.cerca(e.x,e.y,e.r+C.final.radio,otro=>{
        if(otro===e) return;
        const x=e.x-otro.x,y=e.y-otro.y,r=e.r+otro.r;
        if(x*x+y*y>=r*r) return;
        const d=Math.hypot(x,y)||1;
        const f=(r-d)/d*Math.min(1,dt*C.separacion);
        e.x+=x*f;
        e.y+=y*f;
      });
    }
  }

  avanzar(dt){
    const j=this.jugador;
    for(const e of this.enemigos){
      if(e.vida<=0) continue;
      const d=distancia(j,e)||0.001;
      if(d>C.retorno){ this.colocar(e); continue; }
      const dx=(j.x-e.x)/d,dy=(j.y-e.y)/d;
      let v=e.v;
      if(e.tipo!=='jefe' && e.color===4 && d<C.distanciaTiro){
        v=0;
        if(this.t>=e.accion){
          e.accion=this.t+C.disparo;
          this.balas.crear({x:e.x,y:e.y,dx,dy,fin:this.t+C.vidaBala});
        }
      }
      if(e.tipo!=='jefe' && e.color===3){
        if(this.t>=e.accion){
          e.dx=dx; e.dy=dy;
          e.carrera=this.t+C.aviso+C.carrera;
          e.accion=e.carrera+C.embestida;
        }
        if(this.t<e.carrera){
          if(this.t>e.carrera-C.carrera){
            e.x+=dt*e.dx*C.impulso;
            e.y+=dt*e.dy*C.impulso;
          }
          continue;
        }
      }
      e.x+=dx*v*dt;
      e.y+=dy*v*dt;
    }
    for(let i=this.balas.length-1;i>=0;i--){
      const b=this.balas[i];
      b.x+=b.dx*dt*C.bala;
      b.y+=b.dy*dt*C.bala;
      if(distancia(j,b)<C.radio+C.radioBala){ this.herir(C.contacto); this.balas.quitar(i); }
      else if(this.t>b.fin) this.balas.quitar(i);
    }
  }

  herir(dano){
    if(this.t<this.jugador.inmune) return;
    this.jugador.vida=Math.max(0,this.jugador.vida-dano);
    this.jugador.inmune=this.t+C.inmunidad;
    sonido(115,0.22);
  }

  golpear(e,c,dano){
    if(e.vida<=0) return;
    let factor=C.parcial;
    if(c===7 || c===e.color || (!mixto(e.color) && (c&e.color))) factor=C.doble;
    if(mixto(e.color) && (e.color&c)){
      let completo=true;
      for(let i=0;i<3;i++){
        if(!(e.color&RGB[i])) continue;
        if(c&RGB[i]) e.marcas[i]=this.t;
        if(this.t-e.marcas[i]>=C.ventana) completo=false;
      }
      if(completo && factor===C.parcial) factor=1;
    }
    if(this.zona && c!==7){
      const suma=(c&this.zona)?C.zona:C.fuera;
      factor*=mixto(c)?(suma+C.fuera)/2:suma;
    }
    e.vida-=dano*factor*(1+this.perfil.niveles[1]*C.permanente[1])*(e.furia?C.final.blindaje:1);
    e.brillo=this.t+0.07;
  }

  get area(){return 1+this.pasivas[3]*C.pasiva[3];}
  get cadencia(){return 1+this.pasivas[2]*C.pasiva[2];}

  esferas(a,visitar){
    const n=a.nivel+C.orbita.extra;
    const r=C.orbita.radio*this.area;
    for(let i=0;i<n;i++){
      const b=a.fase+i*TAU/n;
      visitar(this.jugador.x+r*Math.cos(b),this.jugador.y+r*Math.sin(b),C.orbita.bola*this.area);
    }
  }

  atacar(a,dt){
    const j=this.jugador,c=a.color,n=a.nivel-1;
    const potencia=c===7?C.blanca:mixto(c)?C.mezcla:1;
    if((c&1) && this.t>=a.rayo){
      let blanco,menor=C.rayo.alcance;
      for(const e of this.enemigos){
        if(e.vida<=0) continue;
        const d=distancia(e,j);
        if(d<menor){menor=d; blanco=e;}
      }
      if(blanco){
        a.rayo=this.t+(C.rayo.espera-n*C.rayo.rapidez)/this.cadencia;
        this.golpear(blanco,c,potencia*(C.rayo.dano+n*C.rayo.mejora));
        this.efectos.crear({x:j.x,y:j.y,x2:blanco.x,y2:blanco.y,c,r:0,fin:this.t+0.09});
        nota(390+n*60,0.065,'triangle',0.028);
      }
    }
    if(c&2){
      a.fase+=dt*C.orbita.giro*this.cadencia;
      this.esferas(a,(x,y,r)=>{
        this.rejilla.cerca(x,y,r+C.final.radio,e=>{
          if((e.x-x)**2+(e.y-y)**2>(r+e.r)**2 || this.t<e.toques.get(a)) return;
          e.toques.set(a,this.t+C.orbita.espera/this.cadencia);
          this.golpear(e,c,potencia*(C.orbita.dano+n*C.orbita.mejora));
        });
      });
    }
    if((c&4) && this.t>=a.onda){
      a.onda=this.t+(C.onda.espera-n*C.onda.rapidez)/this.cadencia;
      this.explotar(c,potencia*(C.onda.dano+n*C.onda.mejora),true);
      this.rejilla.reconstruir(this.enemigos);
      nota(175,0.32,'sine',0.08);
    }
  }

  explotar(c,dano,onda=false){
    const j=this.jugador;
    const r=(onda?C.onda.radio:C.alcance)*this.area;
    this.efectos.crear({x:j.x,y:j.y,c,r,fin:this.t+0.36});
    this.rejilla.cerca(j.x,j.y,r,e=>{
      this.golpear(e,c,dano);
      if(onda && e.tipo!=='jefe'){
        const f=C.onda.empuje/(distancia(e,j)||1);
        e.x+=(e.x-j.x)*f;
        e.y+=(e.y-j.y)*f;
      }
    });
  }

  limpiar(){
    for(let i=this.enemigos.length-1;i>=0;i--){
      const e=this.enemigos[i];
      if(e.vida>0) continue;
      this.bajas++;
      const {x,y,color,tipo}=e;
      if(this.manchas.length>=C.manchas) this.manchas.quitar(Math.floor(Math.random()*this.manchas.length));
      this.manchas.crear({x,y,color,r:e.r*2.7});
      this.gemas.crear({x,y,color,atraida:false,cofre:false,moneda:Math.random()<C.moneda?1:0,cantidad:1});
      if(tipo==='elite') this.gemas.crear({x,y,color:3,atraida:false,cofre:true,moneda:C.elite.monedas,cantidad:0});
      if(tipo==='jefe'){
        this.monedas(C.final.monedas);
        this.mensaje('El Vacío ha caído');
        this.jefe={vida:0};
      }
      if(color===5 && tipo!=='hijo' && tipo!=='jefe')
        for(let k=0;k<C.division;k++) this.crear(color,'hijo',x+C.dispersion*Math.cos(k*TAU/C.division),y+C.dispersion*Math.sin(k*TAU/C.division));
      this.enemigos.quitar(i);
    }
    // Combinar gemas lejanas del mismo color sin perder carga ni monedas.
    if(this.gemas.length>C.gemas){
      const grupos=[];
      for(let i=this.gemas.length-1;i>=0 && this.gemas.length>C.gemas;i--){
        const g=this.gemas[i];
        if(g.cofre || g.atraida) continue;
        const otra=grupos[g.color];
        if(!otra){grupos[g.color]=g;continue;}
        otra.cantidad+=g.cantidad;
        otra.moneda+=g.moneda;
        this.gemas.quitar(i);
      }
    }
  }

  recoger(dt){
    const j=this.jugador;
    const alcance=C.iman+this.pasivas[4]*C.pasiva[4];
    let monedas=0;
    for(let i=this.gemas.length-1;i>=0;i--){
      const g=this.gemas[i],d=distancia(j,g);
      if(d<alcance) g.atraida=true;
      if(!g.atraida) continue;
      if(d>C.recoger){
        const f=Math.min(1,dt*C.atraccion/d);
        g.x+=(j.x-g.x)*f;
        g.y+=(j.y-g.y)*f;
        continue;
      }
      monedas+=g.moneda;
      if(g.cofre) this.cofre();
      else {
        j.xp+=g.cantidad;
        for(let k=0;k<3;k++) if(g.color&RGB[k]){
          this.cargas[k]+=g.cantidad/(mixto(g.color)?2:1);
          while(this.cargas[k]>=C.carga){
            this.cargas[k]-=C.carga;
            this.explotar(RGB[k],C.estallido);
            sonido(300+k*130,0.38);
          }
        }
        nota(480+g.color*75,0.09,'sine',0.055);
      }
      this.gemas.quitar(i);
    }
    if(monedas) this.monedas(monedas);
  }

  pintar(ctx){
    this.botones.length=0;
    ctx.fillStyle='#0a0c13';
    ctx.fillRect(0,0,360,720);
    const rot=(s,x,y,t=14,color='#f4f6ff',alinear='center')=>
      texto(ctx,String(s),x,y,{tamano:t,hex:color,alinear,negrita:true});
    const caja=(x,y,w,h,color,r=12)=>{
      ctx.fillStyle=color;
      ctx.beginPath();
      ctx.roundRect(x-w/2,y-h/2,w,h,r);
      ctx.fill();
    };
    const boton=(x,y,w,h,s,accion,color='#232738')=>{
      caja(x,y,w,h,color);
      rot(s,x,y,15);
      this.botones.push({x,y,w,h,accion});
    };
    const aro=(x,y,r,color,g=1)=>{
      ctx.beginPath();
      ctx.arc(x,y,r,0,TAU);
      ctx.strokeStyle=color;
      ctx.lineWidth=g;
      ctx.stroke();
    };
    const linea=(x,y,u,v,color,g=1)=>{
      ctx.beginPath();ctx.moveTo(x,y);ctx.lineTo(u,v);
      ctx.strokeStyle=color;ctx.lineWidth=g;ctx.stroke();
    };
    const barra=(x,y,w,h,f,color)=>{
      ctx.fillStyle='#303444';ctx.fillRect(x,y,w,h);
      ctx.fillStyle=color;ctx.fillRect(x,y,w*Math.max(0,Math.min(f,1)),h);
    };
    const menu=()=>{
      this.guardar();
      this.eventos?.abort();
      this.juego.ir('menu');
    };
    const inicio=()=>{this.estado='inicio';};
    const tienda=()=>{this.estado='tienda';};
    const volver=()=>{this.estado='juego';this.pad=null;};
    const tarjeta=(i,nombre,detalle,c,accion)=>{
      const y=281+i*90;
      boton(180,y,312,76,'',accion,'#1b1e2c');
      caja(32,y,4,43,COLOR[c],2);
      circulo(ctx,62,y,16,COLOR[c],0.16);
      circulo(ctx,62,y,7,COLOR[c]);
      rot(nombre,91,y-11,17,COLOR[c],'left');
      rot(detalle,91,y+13,12,'#bac2d5','left');
      rot('›',312,y,24);
    };
    const p=this.perfil,j=this.jugador;
    if(this.estado==='inicio' || this.estado==='tienda'){
      boton(55,40,82,38,'‹ Menú',menu);
      rot('◆ '+p.monedas,310,40,16,COLOR[3]);
      for(let i=0;i<3;i++){
        const x=180+(i-1)*15,y=i===1?101:114;
        circulo(ctx,x,y,29,COLOR[RGB[i]],0.12);
        aro(x,y,19,COLOR[RGB[i]],2);
      }
      circulo(ctx,180,111,6,'white');
      rot('P R I S M A',180,165,32);
      if(this.estado==='inicio'){
        rot('Elige tu primera luz',180,211,15,'#abb4ce');
        RGB.forEach((c,i)=>tarjeta(i,NOMBRE[c],['Dispara al más cercano','Esferas a tu alrededor','Expande un anillo y empuja'][i],c,()=>this.iniciar(c)));
        boton(180,553,312,50,'Mejoras permanentes',tienda);
        rot('Arrastra para moverte · WASD o flechas',180,615,13);
        rot('Ataque automático   /   Sobrevive 10:00',180,641,13,'#9aa4bc');
      }else{
        rot('Mejoras permanentes',180,210,17);
        TIENDA.forEach((s,i)=>{
          const n=p.niveles[i],precio=C.precio*(n+1);
          const valor=C.permanente[i];
          tarjeta(i,s+'  '+n+'/'+C.max,n===C.max?'Al máximo':
            '+'+(i?Math.round(valor*100)+'%':valor)+'    ·    ◆ '+precio, n===C.max?2:p.monedas>=precio?3:0,()=>{
            if(n>=C.max || p.monedas<precio) return;
            p.niveles[i]++;
            this.monedas(-precio);
            sonido(880,0.22);
          });
        });
        boton(180,556,312,52,'Volver',inicio);
      }
      if(this.sinGuardar) rot('Almacenamiento no disponible',180,684,12,COLOR[1]);
      return;
    }
    if(this.estado!=='juego'){
      const nivel=this.estado==='nivel',pausa=this.estado==='pausa';
      rot('P R I S M A    /    '+reloj(this.t),180,70,14,'#939db7');
      rot(nivel?'Nivel '+j.nivel:pausa?'Pausa':this.estado==='victoria'?'Vuelve el color':'Luz extinguida',180,133,30);
      rot(this.bajas+' bajas    ·    ◆ '+p.monedas,180,181,15,COLOR[3]);
      if(nivel){
        rot('Elige una mejora',180,211,14);
        this.ofertas.forEach((o,i)=>tarjeta(i,o.nombre,o.detalle,o.color,()=>{o.aplicar();volver();sonido(720);}));
        rot('Dos armas al 5 + cofre = fusión',180,549,14,'#bfc9e3');
        rot('Mismo color primario ×2 · Luz blanca ×2',180,582,13);
        rot('Mezclados: combina sus colores en < 1 s',180,606,13);
      }else{
        this.armas.forEach((a,i)=>rot(NOMBRE[a.color]+'  '+a.nivel+'/'+C.max,180,235+i*29,17,COLOR[a.color]));
        this.pasivas.forEach((n,i)=>rot(PASIVAS[i]+'   '+n,180,345+i*23,14,'#bfc9e3'));
        boton(180,506,286,52,pausa?'Continuar':'Otra partida',pausa?volver:inicio,'#43418c');
        boton(180,575,286,48,pausa?'Salir de la partida':'Mejoras permanentes',pausa?inicio:tienda);
      }
      boton(180,660,130,38,'‹ Menú',menu);
      return;
    }

    ctx.save();
    ctx.translate(180-j.x,360-j.y);
    const visible=(o,m=30)=>Math.abs(o.x-j.x)<180+m && Math.abs(o.y-j.y)<360+m;
    for(let x=Math.floor((j.x-180)/40)*40;x<j.x+180;x+=40)
      linea(x,j.y-360,x,j.y+360,'#161923');
    for(let y=Math.floor((j.y-360)/40)*40;y<j.y+360;y+=40)
      linea(j.x-180,y,j.x+180,y,'#161923');
    for(const m of this.manchas) if(visible(m,m.r)){
      circulo(ctx,m.x,m.y,m.r,COLOR[m.color],0.09);
      circulo(ctx,m.x+m.r/3,m.y,m.r/2,COLOR[m.color],0.1);
    }
    for(const z of this.zonas) if(visible(z,C.radioZona)){
      const color=COLOR[z.color];
      circulo(ctx,z.x,z.y,C.radioZona,color,0.095);
      aro(z.x,z.y,C.radioZona,color+'77',1.5);
      rot(TONO[z.color]+' +50%',z.x,z.y-65,11,color);
    }
    for(const g of this.gemas) if(visible(g)){
      if(g.cofre){
        caja(g.x,g.y,22,17,COLOR[3],3);
        caja(g.x,g.y,22,3,'#743d1f',1);
        caja(g.x,g.y,5,7,'white',1);
      }else{
        ctx.fillStyle=COLOR[g.color];
        ctx.beginPath();ctx.moveTo(g.x,g.y-5);ctx.lineTo(g.x+4,g.y);
        ctx.lineTo(g.x,g.y+5);ctx.lineTo(g.x-4,g.y);ctx.fill();
        if(g.moneda) circulo(ctx,g.x+5,g.y-4,2.7,COLOR[3]);
      }
    }
    for(const e of this.enemigos) if(visible(e,42)){
      const {x,y,r,color:c}=e;
      if(e.carrera>this.t+C.carrera)
        linea(x,y,x+e.dx*C.impulso*C.carrera,y+e.dy*C.impulso*C.carrera,'#ffda5566',4);
      if(e.tipo==='elite' || e.tipo==='jefe'){
        aro(x,y,r+5,COLOR[c],2);
        barra(x-r,y-r-12,2*r,3,e.vida/e.max,COLOR[c]);
      }
      ctx.beginPath();
      for(let k=0;k<FORMA[c];k++){
        const b=k*TAU/FORMA[c]+(c===2?TAU/8:-TAU/4);
        ctx.lineTo(x+r*Math.cos(b),y+r*Math.sin(b));
      }
      ctx.closePath();
      ctx.fillStyle=e.brillo>this.t?'#ffffff':COLOR[c];
      ctx.fill();
      rot(SIGNO[c],x,y+(c===1?1:0),Math.max(9,r*1.35),'#090b13');
    }
    for(const b of this.balas){
      circulo(ctx,b.x,b.y,C.radioBala,COLOR[4]);
      circulo(ctx,b.x,b.y,1.8,'white');
    }
    for(const a of this.armas) if(a.color&2)
      this.esferas(a,(x,y,r)=>{
        circulo(ctx,x,y,r,COLOR[a.color],0.22);
        circulo(ctx,x,y,r*0.62,COLOR[a.color]);
      });
    for(const f of this.efectos){
      if(f.r){
        const t=Math.min(1,(f.fin-this.t)/0.36);
        ctx.globalAlpha=t;
        aro(f.x,f.y,f.r*(1-t*t),COLOR[f.c],3);
        ctx.globalAlpha=1;
      }else linea(f.x,f.y,f.x2,f.y2,COLOR[f.c],2.5);
    }
    circulo(ctx,j.x,j.y,22,'white',0.07);
    circulo(ctx,j.x,j.y,13,'white',0.2);
    circulo(ctx,j.x,j.y,C.radio,'white');
    if(j.inmune>this.t) aro(j.x,j.y,16,COLOR[1],2);
    ctx.restore();

    caja(180,54,340,86,'#10121ef0',16);
    rot('♥ '+j.vida,27,32,14,COLOR[1],'left');
    rot(reloj(this.t),180,32,18);
    rot('Nv. '+j.nivel,263,32,13);
    boton(319,35,42,38,'Ⅱ',()=>{this.estado='pausa';});
    barra(26,52,123,5,j.vida/j.max,COLOR[1]);
    barra(156,52,125,5,j.xp/j.meta,'#cfbfff');
    RGB.forEach((c,i)=>barra(26+i*105,74,97,5,this.cargas[i]/C.carga,COLOR[c]));
    if(this.jefe?.vida>0){
      const e=this.jefe;
      barra(30,108,300,5,e.vida/e.max,COLOR[e.color]);
      rot(e.furia?'EL VACÍO  /  HUYE':'EL VACÍO',180,130,12,COLOR[e.color]);
    }
    if(this.t<this.avisoHasta){
      caja(180,165,260,36,'#17192ae6');
      rot(this.aviso,180,165,14);
    }
    if(this.pad){
      const {x,y}=this.pad;
      aro(x,y,45,'#ffffff77',2);
      circulo(ctx,x+45*this.mover.x,y+45*this.mover.y,17,'white',0.46);
    }
  }
}


// La plaga gris · Distrito de entrada
import { PASO, ANCHO, ALTO } from '../../config.js';

const reglas = {
  dinero:200, precio:100, recompensa:2, nucleo:20, impacto:1,
  lado:2, velocidad:2, entrada:20, costes:[50,100,150],
  atributos:[
    {nombre:'Daño', base:10, extra:5},
    {nombre:'Cadencia', base:5, extra:2},
    {nombre:'Alcance', base:6, extra:1}
  ],
  oleadas:[[60,30],[100,30],[150,40],[200,50],[300,60]]
};
const ancho=1280, alto=720, paso=24, izquierda=24, arriba=104;
const menta='#62f5c2', oro='#ffcc69', rojo='#ff7868', humo='#a3b9c9', papel='#edf7ff';
const ruta=(x,y)=>(x<34 && y>=3 && y<=6) ||
  (x>=30 && x<34 && y>=3 && y<=18) || (x>=3 && x<34 && y>=15 && y<=18);
const valor=(t,i)=>reglas.atributos[i].base+t.niveles[i]*reglas.atributos[i].extra;
const tono=(f,d=.15)=>nota(f,d,'triangle',.11);

export default class Plaga {
  static titulo='NONO';
  constructor(juego){
    this.juego=juego;
    this.botones=[];
    this.reiniciar();
  }

  reiniciar(){
    this.fase='preparar';
    this.dinero=reglas.dinero;
    this.vida=reglas.nucleo;
    this.indice=this.emitidos=this.tiempo=this.ganado=0;
    this.ritmo=1;
    this.pausa=this.comprando=false;
    this.elegida=null;
    this.torres=[];
    this.enemigos=[];
  }

  // Solo la vista adapta el lienzo compartido al formato de escritorio.
  adaptar(lienzo){
    if(!lienzo?.style || this.salir) return;
    const eventos=new AbortController();
    const opciones={signal:eventos.signal};
    const ajustar=()=>{
      const escala=Math.min(innerWidth/ancho,innerHeight/alto);
      const densidad=Math.min(devicePixelRatio || 1,2);
      lienzo.style.width=ancho*escala+'px';
      lienzo.style.height=alto*escala+'px';
      lienzo.width=Math.round(ancho*escala*densidad);
      lienzo.height=Math.round(alto*escala*densidad);
    };
    ajustar();
    addEventListener('resize',ajustar,opciones);
    lienzo.addEventListener('pointermove',e=>{
      const r=lienzo.getBoundingClientRect();
      this.raton={x:(e.clientX-r.left)*ancho/r.width,y:(e.clientY-r.top)*alto/r.height};
    },opciones);
    lienzo.addEventListener('pointerleave',()=>this.raton=null,opciones);
    this.salir=prisma=>{
      eventos.abort();
      dispatchEvent(new Event('resize'));
      if(prisma) this.juego.escena=new Prisma(this.juego);
      else this.juego.ir('menu');
    };
  }

  casilla(x,y){
    return {x:Math.floor((x-izquierda)/paso),y:Math.floor((y-arriba)/paso)};
  }

  torreEn(x,y){
    return this.torres.find(t=>Math.abs(t.x-x-.5)<reglas.lado/2 && Math.abs(t.y-y-.5)<reglas.lado/2);
  }

  libre(x,y){
    if(x<0 || y<0 || x+reglas.lado>40 || y+reglas.lado>22) return false;
    for(let i=x;i<x+reglas.lado;i++)
      for(let j=y;j<y+reglas.lado;j++)
        if(ruta(i,j) || this.torreEn(i,j)) return false;
    return true;
  }

  tablero(x,y){
    if(this.fase!=='preparar') return;
    if(!this.comprando){
      this.elegida=this.torreEn(x,y);
      return;
    }
    if(!this.libre(x,y) || this.dinero<reglas.precio) return;
    this.dinero-=reglas.precio;
    this.elegida={x:x+reglas.lado/2,y:y+reglas.lado/2,niveles:[0,0,0],angulo:0,espera:0};
    this.torres.push(this.elegida);
    this.comprando=false;
    tono(480);
  }

  mejorar(i){
    const t=this.elegida;
    if(!t || this.fase!=='preparar') return;
    const coste=reglas.costes[t.niveles[i]];
    if(this.dinero>=coste){
      this.dinero-=coste;
      tono(520+110*++t.niveles[i]);
    }
  }

  iniciar(){
    if(this.fase!=='preparar') return;
    this.fase='combate';
    this.comprando=false;
    this.elegida=null;
    this.emitidos=this.tiempo=this.ganado=0;
    this.proximoSonido=0;
    for(const t of this.torres) t.espera=0;
    tono(190,.45);
  }

  actualizar(dt,entrada){
    for(const p of entrada.toques){
      const x=p.x*ancho/ANCHO,y=p.y*alto/ALTO;
      const b=this.botones.find(b=>x>=b.x && x<b.x+b.w && y>=b.y && y<b.y+b.h);
      if(b){
        this.botones=[];
        b.accion();
        return;
      }
      const c=this.casilla(x,y);
      if(c.x>=0 && c.x<40 && c.y>=0 && c.y<22) this.tablero(c.x,c.y);
    }
    // El bucle comun llama una vez por PASO. A x4 hacemos cuatro pasos iguales.
    if(!this.pausa)
      for(let i=0;i<this.ritmo && this.fase==='combate';i++) this.avanzar(PASO);
  }

  avanzar(dt){
    const [total,vida]=reglas.oleadas[this.indice];
    while(this.emitidos<total && this.emitidos*reglas.entrada/total<=this.tiempo+1e-8){
      // Cuatro carriles concentricos, con recorridos de distinta longitud.
      const k=(this.emitidos++%4)-1.5;
      this.enemigos.push({vida,k,d:0,resto:71+4*k});
    }
    this.tiempo+=dt;
    for(const e of this.enemigos){
      e.d+=reglas.velocidad*dt;
      e.resto-=reglas.velocidad*dt;
      if(e.resto<=1e-8){
        e.vida=0;
        this.vida=Math.max(0,this.vida-reglas.impacto);
        tono(79,.22);
        if(!this.vida){this.fase='derrota';return;}
      }
      const giro=32+e.k;
      e.x=Math.min(e.d,giro,5+e.resto);
      e.y=Math.min(17+e.k,5-e.k+Math.max(0,e.d-giro));
    }
    for(const t of this.torres){
      t.destello=Math.max(0,(t.destello||0)-dt);
      t.espera-=dt;
      if(t.espera>1e-8) continue;
      let objetivo;
      const radio2=valor(t,2)**2;
      for(const e of this.enemigos){
        if(e.vida>0 && (!objetivo || e.resto<objetivo.resto) &&
          (e.x-t.x)**2+(e.y-t.y)**2<=radio2) objetivo=e;
      }
      if(!objetivo){t.espera=0;continue;}
      t.espera+=1/valor(t,1);
      t.angulo=Math.atan2(objetivo.y-t.y,objetivo.x-t.x);
      t.tiro={x:objetivo.x,y:objetivo.y};
      t.destello=.085;
      if(this.tiempo>=this.proximoSonido){
        nota(138,.045,'sawtooth',.035);
        this.proximoSonido=this.tiempo+.055*this.ritmo;
      }
      objetivo.vida-=valor(t,0);
      if(objetivo.vida<=0){
        this.dinero+=reglas.recompensa;
        this.ganado+=reglas.recompensa;
      }
    }
    this.enemigos=this.enemigos.filter(e=>e.vida>0);
    if(this.emitidos===total && !this.enemigos.length){
      for(const t of this.torres) t.destello=0;
      if(this.indice===reglas.oleadas.length-1) this.fase='victoria';
      else {this.indice++;this.fase='preparar';}
      tono(660,.45);
      tono(990,.32);
    }
  }

  pintar(ctx){
    this.adaptar(ctx.canvas);
    ctx.save();
    if(this.salir) ctx.setTransform(ctx.canvas.width/ancho,0,0,ctx.canvas.height/alto,0,0);
    this.botones=[];
    const caja=(x,y,w,h,c)=>{
      ctx.fillStyle=c;
      ctx.fillRect(x,y,w,h);
    };
    const letra=(s,x,y,t=16,c=papel,a='left')=>{
      ctx.font='bold '+t+'px system-ui';
      ctx.textBaseline='middle';
      ctx.textAlign=a;
      ctx.fillStyle=c;
      ctx.fillText(s,x,y);
    };
    const disco=(x,y,r,c,borde)=>{
      ctx.beginPath();
      ctx.arc(x,y,r,0,TAU);
      ctx.fillStyle=c;
      ctx.fill();
      if(borde){ctx.strokeStyle=borde;ctx.lineWidth=1.5;ctx.stroke();}
    };
    const boton=(x,y,w,h,s,accion,c)=>{
      const p=this.raton;
      const sobre=accion && p && p.x>=x && p.x<x+w && p.y>=y && p.y<y+h;
      caja(x,y,w,h,accion?c||'#263e51':'#182835');
      if(sobre) caja(x,y,w,h,'#ffffff22');
      letra(s,x+w/2,y+h/2,16,accion?c?'#09232a':papel:'#8196a6','center');
      if(accion) this.botones.push({x,y,w,h,accion});
    };
    const preparar=this.fase==='preparar', combate=this.fase==='combate';
    const [total,vida]=reglas.oleadas[this.indice];
    caja(0,0,ancho,alto,'#09131f');
    for(let i=0;i<3;i++) caja(24+i*10,24,6,40-i*7,menta);
    letra('LA PLAGA GRIS',68,37,28);
    letra('Distrito de entrada',69,66,16,humo);
    const datos=[['OLEADA', (this.indice+1)+' / '+reglas.oleadas.length,papel],
      ['NÚCLEO',this.vida+' / '+reglas.nucleo,this.vida<6?rojo:menta],
      ['CRÉDITOS','◆ '+this.dinero,oro]];
    datos.forEach(([s,n,c],i)=>{
      const x=370+i*196;
      letra(s,x,29,13,humo);
      letra(n,x,60,24,c);
      if(i===1) caja(x,80,120*this.vida/reglas.nucleo,3,c);
    });
    boton(1010,26,112,44,'Prisma',()=>this.salir?.(true));
    boton(1134,26,122,44,'‹ Menú',()=>this.salir?.(false));
    ctx.save();
    ctx.translate(izquierda,arriba);
    ctx.beginPath();
    ctx.rect(0,0,960,528);
    ctx.clip();
    caja(0,0,960,528,'#293f51');
    for(let i=0;i<40;i++) for(let j=0;j<22;j++){
      const x=i*paso,y=j*paso;
      if(ruta(i,j)){
        caja(x,y,24,24,'#354658');
        if(!ruta(i,j-1)) caja(x,y,24,2,'#7893a8');
        if(!ruta(i,j+1)) caja(x,y+22,24,2,'#7893a8');
        if(!ruta(i+1,j)) caja(x+22,y,2,24,'#7893a8');
        if(!ruta(i-1,j)) caja(x,y,2,24,'#7893a8');
      }else{
        caja(x+1,y+1,23,23,(i*7+j*3)%11<3?'#182c3d':'#142637');
        if((i+j*7)%13===0) caja(x+5,y+5,5,2,'#325065');
      }
    }
    for(let i=1;i<30;i+=4){
      letra('›',i*24,117,34,i===1?rojo:'#718499','center');
      if(i>4) letra('‹',i*24,405,34,'#718499','center');
    }
    for(let i=8;i<15;i+=3) letra('⌄',768,i*24,28,'#718499','center');
    caja(0,74,5,92,rojo);
    caja(72,360,48,96,menta);
    caja(75,363,42,90,'#0e4047');
    for(let i=0;i<5;i++) caja(82,372+i*17,28,3,'#308279');
    disco(96,408,20,'#10373f',menta);
    disco(96,408,12,menta);
    disco(96,408,6,papel);
    const p=this.raton && this.casilla(this.raton.x,this.raton.y);
    const foco=(p && this.torreEn(p.x,p.y)) || this.elegida;
    if(foco) disco(foco.x*24,foco.y*24,valor(foco,2)*24,'#62f5c21c',menta);
    if(this.comprando && p && p.x>=0 && p.y>=0 && p.x<40 && p.y<22){
      const c=this.libre(p.x,p.y)?menta:rojo;
      disco((p.x+1)*24,(p.y+1)*24,reglas.atributos[2].base*24,c+'13',c);
      caja(p.x*24,p.y*24,48,48,c+'88');
    }
    for(const e of this.enemigos){
      const x=e.x*24,y=e.y*24;
      caja(x-7,y-4,14,8,'#111a25');
      caja(x-5,y-6,10,12,'#bac5ce');
      caja(x-4,y-3,8,7,'#485162');
      caja(x-2,y-2,4,4,rojo);
      if(e.vida<vida) caja(x-6,y-10,12*e.vida/vida,2,oro);
    }
    for(const t of this.torres){
      ctx.save();
      ctx.translate(t.x*24,t.y*24);
      const c=t===foco?oro:menta;
      caja(-22,-22,44,44,c);
      caja(-20,-20,40,40,'#0a1c29');
      for(let i=0;i<3;i++) caja(-15+i*11,15,3*t.niveles[i],3,oro);
      if(t.destello){
        ctx.beginPath();
        ctx.moveTo(0,0);
        ctx.lineTo((t.tiro.x-t.x)*24,(t.tiro.y-t.y)*24);
        ctx.strokeStyle=oro;
        ctx.lineWidth=2;
        ctx.stroke();
      }
      ctx.rotate(t.angulo);
      disco(0,0,15,'#2e5564',c);
      caja(3,-6,25,12,'#071522');
      for(const y of [-4,1]) caja(6,y,22,3,t.destello?oro:papel);
      disco(0,0,7,c);
      ctx.restore();
    }
    ctx.restore();

    caja(1008,104,248,528,'#112334');
    letra(preparar?'PREPARACIÓN':this.pausa?'EN PAUSA':'EN DEFENSA',1024,133,18,menta);
    letra(total+' máquinas  ·  '+vida+' de vida',1024,165,15,humo);
    caja(1024,187,216,2,'#2d4458');
    if(preparar){
      boton(1024,208,216,50,this.comprando?'Cancelar': 'Ametralladora  ◆ '+reglas.precio,
        this.dinero>=reglas.precio?()=>{this.comprando=!this.comprando;this.elegida=null;}:null,oro);
      const t=this.elegida;
      if(t){
        letra('TORRE '+(this.torres.indexOf(t)+1)+'   /   MEJORAS',1024,292,15,humo);
        reglas.atributos.forEach(({nombre,extra},i)=>{
          const y=325+i*77, coste=reglas.costes[t.niveles[i]];
          letra(nombre+'  '+valor(t,i),1024,y,16);
          letra('Nv. '+t.niveles[i],1238,y,14,menta,'right');
          boton(1024,y+16,216,36,coste?'+'+extra+'     ◆ '+coste:'Máximo',
            this.dinero>=coste?()=>this.mejorar(i):null);
        });
      }else{
        letra(this.comprando?'Elige un espacio libre':'Ficha de la torreta',1024,301,17);
        ['Daño por disparo','Disparos por segundo','Alcance en casillas'].forEach((s,i)=>{
          letra(s,1024,350+i*39,15,humo);
          letra(reglas.atributos[i].base,1236,350+i*39,17,papel,'right');
        });
        letra('Ocupa 2 × 2 casillas',1024,476,15,humo);
        if(this.indice) letra('Última oleada   +'+this.ganado,1024,526,16,oro);
      }
      boton(1024,562,216,52,'Iniciar oleada',()=>this.iniciar(),menta);
    }else if(combate){
      const resueltos=this.emitidos-this.enemigos.length;
      letra('Quedan '+(total-resueltos),1024,244,24);
      caja(1024,279,216,6,'#29465a');
      caja(1024,279,216*resueltos/total,6,menta);
      letra('Ganado   ◆ '+this.ganado,1024,324,17,oro);
      letra('Fuego automático',1024,395,17);
      letra('Tienda cerrada hasta',1024,432,15,humo);
      letra('el fin de la oleada.',1024,456,15,humo);
      boton(1024,562,216,52,this.pausa?'Continuar':'Ⅱ   Pausa',()=>this.pausa=!this.pausa,menta);
    }else{
      caja(24,104,960,528,'#06101aca');
      letra(this.vida?'¡Distrito a salvo!':'Núcleo destruido',504,360,44,this.vida?menta:rojo,'center');
      letra(this.vida?'Has superado las cinco oleadas.':'El enjambre ha tomado la ciudad.',504,411,19,papel,'center');
      boton(1024,562,216,52,'Reintentar',()=>this.reiniciar(),menta);
    }
    letra(this.comprando?'Haz clic para colocar la torreta. El rojo indica una posición bloqueada.':
      preparar?'Compra una torreta y colócala en la rejilla. Haz clic en una torreta para mejorarla.':
      'Pasa el ratón por una torreta para ver su alcance.',24,673,17,humo);
    letra('VELOCIDAD',904,673,14,humo);
    if(preparar || combate) [1,2,4].forEach((v,i)=>boton(1008+i*85,652,78,42,'×'+v,()=>this.ritmo=v,this.ritmo===v?menta:null));
    ctx.restore();
  }
}

