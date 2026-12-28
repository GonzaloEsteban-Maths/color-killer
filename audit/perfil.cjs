// Suma el perfil de Godot (-d --profiling): tiempo propio y total por funcion.
const t=require('fs').readFileSync(process.argv[2],'utf8');
const re=/\d+:(res:\S+?)::(\d+)::([^\r\n]+)\s+total: ([\d.e-]+)\/\S+ % \s*self: ([\d.e-]+)\/\S+ % tcalls: (\d+)/g;
const trozos=t.split('FRAME: ').slice(1).filter(x=>!/_ready|_crear_tropa|_montar|::_caso/.test(x));console.log('fotogramas con pelea:',trozos.length);const t2=trozos.join('');
const f={};let m,s=0;
while(m=re.exec(t2)){if(m[1].includes('audit/'))continue;const k=m[3].trim()+' '+m[1].split('/').pop()+':'+m[2];const x=f[k]??={self:0,total:0,n:0};x.total+=+m[4];x.self+=+m[5];x.n+=+m[6];s+=+m[5];}
console.log('tiempo de codigo sumado',s.toFixed(2),'s');
for(const [k,x] of Object.entries(f).sort((a,b)=>b[1].self-a[1].self).slice(0,20))console.log((x.self/s*100).toFixed(1).padStart(5)+'% propio',(x.total/s*100).toFixed(1).padStart(5)+'% con lo que llama',String(x.n).padStart(8),k);
