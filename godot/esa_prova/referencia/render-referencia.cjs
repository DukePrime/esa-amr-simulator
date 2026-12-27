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
const xray=new THREE.Scene();xray.add(new THREE.HemisphereLight(0xffffff,0x30343c,0.85));const dd=d.clone();xray.add(dd);xray.add(solid);
const tr=new THREE.WebGLRenderer({antialias:true,alpha:true,preserveDrawingBuffer:true});tr.setSize(W,H);tr.render(xray,cam);x.drawImage(tr.domElement,0,0);
document.title='ok '+meshes.length;
`;
fs.writeFileSync('p.html',`<!doctype html><meta charset=utf-8><body style="margin:0;background:#000"><canvas id=out></canvas><script>${three}</script><script>const GLB="${glb}";${loader.replace('export ','')}${scene}</script>`);
