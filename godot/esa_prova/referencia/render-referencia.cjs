const fs=require('fs'),R=__dirname+'/../../..';
const three=fs.readFileSync(R+'/vendor/three.min.js','utf8');
const loader=fs.readFileSync(R+'/ui/modelo-glb.js','utf8').replace(/^export /gm,'');
const glb=fs.readFileSync(R+'/ui/modelo/amr-leve.glb').toString('base64');
const scene=`
const W=1600,H=950;
const buf=Uint8Array.from(atob(GLB),c=>c.charCodeAt(0)).buffer;
const amr=lerGlb(buf); amr.updateMatrixWorld(true);
const meshes=[]; amr.traverse(o=>{if(o.isMesh){let p=o,path=[];while(p){path.push(p.name);p=p.parent}meshes.push({o,path:path.join('/')})}});
const sc=new THREE.Scene(), glow=new THREE.Scene(), solid=new THREE.Group(), ghost=new THREE.Group();
sc.add(ghost,solid);
const std=(c,m,r,e)=>new THREE.MeshStandardMaterial({color:c,metalness:m,roughness:r,emissive:e||0,flatShading:true,side:THREE.DoubleSide});
const bb=new THREE.Box3(), mods=[new THREE.Box3(),new THREE.Box3()], scan=[];
for(const {o,path} of meshes){
  if(/ESA_Motor/.test(path)) continue;
  if(/ESA_Direcao|ESA_Roda/.test(path)) continue;
  const g=o.geometry, add=(parent,mat)=>{const m=new THREE.Mesh(g,mat);m.matrixAutoUpdate=false;m.matrix.copy(o.matrixWorld);parent.add(m);return m};
  g.computeBoundingBox(); const b=g.boundingBox.clone().applyMatrix4(o.matrixWorld); bb.union(b);
  const mod=/ESA_Direcao_Frente|ESA_Roda_Frente/.test(path)?0:/ESA_Direcao_Tras|ESA_Roda_Tras/.test(path)?1:-1;
  const nome=path.split('/').join(' ');
  if(mod>=0){ mods[mod].union(b); add(solid,/ESA_Roda/.test(path)?std(0xff8a1f,0.2,0.55,0x2a1200):std(new THREE.Color(0.78,0.82,0.88).lerp(o.material.color,0.15),0.35,0.38,0x2a3038)); }
  else if(/HC-48V105|TZDS-H1/.test(nome)) continue;
  else { const sz=b.getSize(new THREE.Vector3());
    const casca=/CHAPA_FRONTAL|CHAPA_TRASEIRA|LATERAL_FRONTAL|LATERAL_TRASEIRA|LATERAL_CENTRAL|LATERAL_CANTO|PORTA_LATERAL|TAMPA_LATERAL|FECHAMENTO_TRASEIRO/.test(nome); if(!(casca||(Math.max(sz.x,sz.z)>=1500 && !/SANFONA|PAINEL|LED|COMPLEMENTO/.test(nome)))) continue;
    const l=new THREE.LineSegments(new THREE.EdgesGeometry(g,casca?45:75),new THREE.LineBasicMaterial({color:0x2fe6e6,transparent:true,opacity:casca?0.8:0.4,depthWrite:false,blending:THREE.AdditiveBlending}));
    l.matrixAutoUpdate=false;l.matrix.copy(o.matrixWorld);ghost.add(l); }
}

const C={quadro:[0xe2e6ea,0.3,0.34],preto:[0x3a3f47,0.3,0.36],topo:[0x363b43,0.35,0.34],tracao:[0x353a42,0.25,0.4],direcao:[0x353a42,0.25,0.4],mola:[0x23262b,0.4,0.3],encoder:[0x353a42,0.25,0.4],fc:[0xe0e4e8,0.35,0.28],freio:[0xc3ccb4,0.35,0.3],cubo:[0xd6dade,0.35,0.3],roda:[0xffd200,0.05,0.5],aro:[0x2b3038,0.6,0.35]};
const M={};for(const k in C)M[k]=new THREE.MeshStandardMaterial({color:C[k][0],metalness:C[k][1],roughness:C[k][2],emissive:new THREE.Color(C[k][0]).multiplyScalar(0.16),side:THREE.DoubleSide});
const edgeM=new THREE.LineBasicMaterial({color:0xaab4c0,transparent:true,opacity:0.38});
const tri=(src,list)=>{const P=src.attributes.position,I=src.index.array,a=new Float32Array(list.length*9);let n=0;for(const t of list)for(let k=0;k<3;k++){const v=I[t+k];a[n++]=P.getX(v);a[n++]=P.getY(v);a[n++]=P.getZ(v)}const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.BufferAttribute(a,3));g.computeVertexNormals();return g};
const classe=(x,y,z,sx,sy,sz)=>{ if(Math.abs(x)<70&&z<-70&&y<170&&Math.max(sx,sy)>60) return 'freio'; if(Math.max(sx,sz)>250) return 'quadro'; if(x<-60&&z<-80&&y<240&&Math.abs(y-158)<60) return 'direcao'; if(x<-50&&z>60&&y>165) return 'encoder'; if(Math.abs(x)<30&&y>198&&y<228&&z<-70) return 'fc'; if(z>75&&y<150&&x>-125&&x<75) return 'tracao'; if(sy>85&&Math.max(sx,sz)<95&&x>100) return 'mola'; if(y>215) return 'topo'; return 'quadro'; };
for(const {o,path} of meshes){ const tipo=(path.match(/ESA_Motor_(Corpo|Topo|Roda)/)||[])[1]; if(!tipo) continue;
  const src=o.geometry,P=src.attributes.position,I=src.index.array,key=new Map(),id=[];for(let i=0;i<P.count;i++){const k=[P.getX(i),P.getY(i),P.getZ(i)].map(v=>Math.round(v*5)).join();if(!key.has(k))key.set(k,i);id[i]=key.get(k)}
  const pa=id.map((_,i)=>i),f=a=>{while(pa[a]!==a)a=pa[a]=pa[pa[a]];return a};for(let t=0;t<I.length;t+=3){const a=f(id[I[t]]);pa[f(id[I[t+1]])]=a;pa[f(id[I[t+2]])]=a}
  const comp=new Map();for(let t=0;t<I.length;t+=3){const r=f(id[I[t]]);let q=comp.get(r);if(!q)comp.set(r,q={t:[],b:new THREE.Box3()});q.t.push(t);for(let k=0;k<3;k++)q.b.expandByPoint(new THREE.Vector3().fromBufferAttribute(P,I[t+k]))}
  const por={};for(const q of comp.values()){const ct=q.b.getCenter(new THREE.Vector3()),sz=q.b.getSize(new THREE.Vector3());const k=tipo==='Roda'?'roda':tipo==='Topo'?'topo':classe(ct.x,ct.y,ct.z,sz.x,sz.y,sz.z);if(k==='quadro'){for(const t of q.t){const yy=(P.getY(I[t])+P.getY(I[t+1])+P.getY(I[t+2]))/3;const kk=yy>212?'preto':'quadro';(por[kk]||(por[kk]=[])).push(t)}}else (por[k]||(por[k]=[])).push(...q.t)}
  for(const k in por){const g=tri(src,por[k]);const e=new THREE.EdgesGeometry(g,32);
    for(const [j,X] of [[0,735],[1,-735]]){const m=new THREE.Mesh(g,M[k]);m.position.set(X,3.5,0);solid.add(m);const l=new THREE.LineSegments(e,edgeM);l.position.set(X,3.5,0);solid.add(l);m.updateMatrixWorld();const b=new THREE.Box3().setFromObject(m);mods[j].union(b);bb.union(b)}}
}
{let ro=1e9,rx=0,Rb=new THREE.Box3();for(const {o,path} of meshes)if(/ESA_Motor_Roda/.test(path)){const P=o.geometry.attributes.position;for(let i=0;i<P.count;i++)Rb.expandByPoint(new THREE.Vector3().fromBufferAttribute(P,i));const c0=Rb.getCenter(new THREE.Vector3());for(let i=0;i<P.count;i++){const r=Math.hypot(P.getX(i)-c0.x,P.getY(i)-c0.y);ro=Math.min(ro,r);rx=Math.max(rx,r)}
const sz=Rb.getSize(new THREE.Vector3());console.log('roda',ro,rx,JSON.stringify(c0),JSON.stringify(sz));
for(const X of [735,-735])for(const [r,w,k] of [[ro+1,sz.z*0.82,'cubo'],[ro*0.42,sz.z*1.05,'preto']]){const g=new THREE.CylinderGeometry(r,r,w,48);g.rotateX(Math.PI/2);const m=new THREE.Mesh(g,M[k]);m.position.set(X+c0.x,3.5+c0.y,c0.z);solid.add(m);const l=new THREE.LineSegments(new THREE.EdgesGeometry(g,32),edgeM);l.position.copy(m.position);solid.add(l)}}}
const c=bb.getCenter(new THREE.Vector3()), s=bb.getSize(new THREE.Vector3());
// piso
const piso=new THREE.Mesh(new THREE.PlaneGeometry(20000,20000),new THREE.MeshStandardMaterial({color:0x23272c,roughness:0.75,metalness:0.2}));
piso.rotation.x=-Math.PI/2;piso.position.y=bb.min.y-4;sc.add(piso);
for(let z=-8000;z<=8000;z+=520){const l=new THREE.Mesh(new THREE.PlaneGeometry(20000,7),new THREE.MeshBasicMaterial({color:0x0d0f12}));l.rotation.x=-Math.PI/2;l.position.set(0,bb.min.y-2,z);sc.add(l)}
sc.background=new THREE.Color(0x15181c);sc.fog=new THREE.Fog(0x15181c,3800,9000);
sc.add(new THREE.HemisphereLight(0xdfe9ff,0x20242a,0.8));const d=new THREE.DirectionalLight(0xffffff,0.9);d.position.set(-1500,2500,1200);sc.add(d);const d2=new THREE.DirectionalLight(0x9fdfff,0.4);d2.position.set(1800,900,-1500);sc.add(d2);
const cam=new THREE.PerspectiveCamera(28,W/H,50,30000);
const R=Math.max(s.x,s.z); cam.position.set(c.x+R*0.85,c.y+R*1.05,c.z+R*1.25);cam.lookAt(c.x,c.y-90,c.z);
const rd=new THREE.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});rd.setSize(W,H);
rd.render(sc,cam);
const out=document.getElementById('out'),x=out.getContext('2d');out.width=W;out.height=H;x.drawImage(rd.domElement,0,0);
const gr=new THREE.WebGLRenderer({antialias:true,alpha:true,preserveDrawingBuffer:true});gr.setSize(W,H);gr.render(glow,cam);
const lines=new THREE.Scene();ghost.traverse(o=>{if(o.isLineSegments){const k=o.clone();lines.add(k)}});
const lr=new THREE.WebGLRenderer({antialias:true,alpha:true,preserveDrawingBuffer:true});lr.setSize(W,H);lr.render(lines,cam);
x.globalCompositeOperation='lighter';x.filter='blur(5px)';x.globalAlpha=0.3;x.drawImage(lr.domElement,0,0);x.filter='blur(9px)';x.globalAlpha=1;x.drawImage(gr.domElement,0,0);x.filter='none';x.globalCompositeOperation='source-over';x.drawImage(gr.domElement,0,0);
const xray=new THREE.Scene();xray.add(new THREE.HemisphereLight(0xffffff,0x30343c,0.85));const dd=d.clone();xray.add(dd);{const f=new THREE.DirectionalLight(0xffffff,0.75);f.position.set(1400,1200,1800);xray.add(f);const t=new THREE.DirectionalLight(0xbfd8ff,0.55);t.position.set(-1600,700,-1400);xray.add(t)}xray.add(solid);
const tr=new THREE.WebGLRenderer({antialias:true,alpha:true,preserveDrawingBuffer:true});tr.setSize(W,H);tr.render(xray,cam);x.drawImage(tr.domElement,0,0);
const z=document.createElement('canvas');z.width=900;z.height=700;const cz=new THREE.PerspectiveCamera(30,900/700,10,9000);const ct=mods[0].getCenter(new THREE.Vector3());const zr=new THREE.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});zr.setSize(900,700);zr.setClearColor(0x15181c);
const zx=z.getContext('2d');window.zoom={};for(const [n,dx,dy,dz] of [['a',-500,420,800],['b',-600,420,-800],['c',900,220,250]]){cz.position.set(ct.x+dx,ct.y+dy,ct.z+dz);cz.lookAt(ct);zr.render(xray,cz);window.zoom[n]=zr.domElement.toDataURL()}
document.title='ok '+meshes.length;
`;
fs.writeFileSync('p.html',`<!doctype html><meta charset=utf-8><body style="margin:0;background:#000"><canvas id=out></canvas><script>${three}</script><script>const GLB="${glb}";${loader.replace('export ','')}${scene}</script>`);
