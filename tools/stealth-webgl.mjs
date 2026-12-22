import {
 WebGLRenderer,Scene,PerspectiveCamera,Fog,Color,Vector3,Matrix4,BufferGeometry,BufferAttribute,
 Mesh,MeshStandardMaterial,Group,HemisphereLight,DirectionalLight,PlaneGeometry,Shape,ShapeGeometry,
 MeshBasicMaterial, CatmullRomCurve3, Path, CanvasTexture, SRGBColorSpace, RepeatWrapping, InstancedMesh, Object3D,
 TorusGeometry,BoxGeometry,CylinderGeometry,IcosahedronGeometry,SphereGeometry,
 PCFSoftShadowMap, ACESFilmicToneMapping, DoubleSide, FrontSide, EquirectangularReflectionMapping
} from 'three';
import {NavigatorWorld} from './navigator-world.mjs';
import {lake,island,inlet,lagoon} from './stealth-skyline-map.mjs';
import {queueWalk,queueShots,queueBankBounds,queueLand,plaza,publicPath,pool,towerEdge} from './stealth-aerial-placement.mjs';
// Blender X/east, Y/north, Z/up -> WebGL X, Y/up, -Z. Keep observed route motion independent of rendering.
const V=(x=0,y=0,z=0)=>new Vector3(x,y,z), fromB=([x,y,z])=>V(x,z,-y);
const MAT=(color,roughness=.78,metalness=0)=>new MeshStandardMaterial({color,roughness,metalness});
const SHADOW=1024;
const B=()=>new BoxGeometry(1,1,1);
async function bytes(items){
 const arr=Uint8Array.from(atob(items.join('')),c=>c.charCodeAt(0));
 return new DataView(await new Response(new Blob([arr]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer());
}
async function model(data,isRide){
 const dv=await bytes(data);let offset=0;
 const u16=()=>{const v=dv.getUint16(offset,true);offset+=2;return v};
 const u32=()=>{const v=dv.getUint32(offset,true);offset+=4;return v};
 const f32=()=>{const v=dv.getFloat32(offset,true);offset+=4;return v};
 const n=u16(),scale=u16();if(n<1||n>130||![100,1000].includes(scale))throw new Error('Invalid 3D mesh data');
 const group=new Group();
 for(let i=0;i<n;i++){
  const RGB=[f32(),f32(),f32()],roughness=f32(),metalness=f32(),v=u32(),count=u32();
  if(v>900000||count>2400000||count%3||offset+v*9+count*4>dv.byteLength)throw new Error('Invalid 3D mesh size');
  const p=new Float32Array(v*3),nr=new Float32Array(v*3);
  for(let k=0;k<v;k++){
   for(let j=0;j<3;j++)p[k*3+j]=dv.getInt16(offset+j*2,true)/scale;
   for(let j=0;j<3;j++)nr[k*3+j]=dv.getInt8(offset+6+j)/127;offset+=9;
  }
  const ind=v<65536?new Uint16Array(count):new Uint32Array(count);
  for(let k=0;k<count;k++)ind[k]=u32();
  const g=new BufferGeometry();
  g.setAttribute('position',new BufferAttribute(p,3));g.setAttribute('normal',new BufferAttribute(nr,3));g.setIndex(new BufferAttribute(ind,1));g.computeBoundingSphere();
  const kind=!isRide?({0:'aggregate',2:'boards',3:'boards',6:'concrete',7:'concrete',11:'roof',14:'roof',21:'boards'})[i]:null;
  if(kind){const uv=new Float32Array(v*2);for(let k=0;k<v;k++){const j=k*3,xx=Math.abs(nr[j]),yy=Math.abs(nr[j+1]),zz=Math.abs(nr[j+2]);uv[k*2]=(xx>zz&&xx>yy?p[j+2]:p[j])/(kind==='boards'?2.2:3.1);uv[k*2+1]=(yy>=xx&&yy>=zz?p[j+2]:p[j+1])/(kind==='boards'?2.4:3.2)}g.setAttribute('uv',new BufferAttribute(uv,2));}
  const c=new Color(RGB[0],RGB[1],RGB[2]);const m=new MeshStandardMaterial({color:c,roughness:Math.max(.32,roughness),metalness:Math.min(.55,metalness),side:DoubleSide});
  if(kind)m.map=surface(kind);
  // Sun bias and single-sided shadow depth avoid self-shadow striping on the station faces.
  m.shadowSide=FrontSide;
  const o=new Mesh(g,m);o.castShadow=isRide||v>200;o.receiveShadow=true;group.add(o);
 }
 if(offset!==dv.byteLength)throw new Error('Unexpected trailing 3D asset bytes');
 return group;
}
function mesh(scene,geo,mat,p,scale,rot=0,casts=true){
 const o=new Mesh(geo,mat);o.position.copy(p);if(scale)o.scale.copy(scale);o.rotation.y=rot;o.castShadow=casts;o.receiveShadow=true;scene.add(o);return o;
}
function texture(seed){
 const canvas=document.createElement('canvas');canvas.width=canvas.height=128;const ctx=canvas.getContext('2d'), img=ctx.createImageData(128,128);
 let r=seed;for(let k=0;k<img.data.length;k+=4){r=(1664525*r+1013904223)>>>0;const y=113+(r%53);img.data[k]=y;img.data[k+1]=y;img.data[k+2]=y;img.data[k+3]=255}
 ctx.putImageData(img,0,0);const t=new CanvasTexture(canvas);t.colorSpace=SRGBColorSpace;t.wrapS=t.wrapT=RepeatWrapping;t.anisotropy=4;return t;
}
const surfaceCache={};
function surface(type){
 if(surfaceCache[type])return surfaceCache[type];
 const c=document.createElement('canvas');c.width=c.height=256;const ctx=c.getContext('2d'),d=ctx.createImageData(256,256);
 const rnd=(x,y)=>{let n=Math.imul(1597334677,x+343)+Math.imul(3812015801,y+791);n=Math.imul(n^(n>>>13),1274126177);return (n>>>0)/4294967296};
 const lerp=(a,b,t)=>a+(b-a)*t;
 function ns(x,y,step){const a=Math.floor(x/step),b=Math.floor(y/step),f=x/step-a,g=y/step-b;return lerp(lerp(rnd(a,b),rnd(a+1,b),f),lerp(rnd(a,b+1),rnd(a+1,b+1),f),g)}
 for(let y=0;y<256;y++)for(let x=0;x<256;x++){
  let c=206+(rnd(x,y)-.5)*34+(ns(x,y,29)-.5)*33+(ns(x,y,8)-.5)*17;
  if(type==='boards'){c+=22*(rnd(Math.floor(x/16),1)-.5);if(x%16===0||x%16===1)c-=81;else if(x%16===2)c-=24;c+=7*Math.sin(x*1.7)+6*Math.sin(x*.49+y*.02);}
  if(type==='roof'){if(x%18<2)c-=68;else if(x%18===2)c+=24;c+=10*Math.sin(x*.36);}
  if(type==='concrete'&&y%64===0)c-=39;
  if(type==='aggregate'&&rnd(x*2,y*3)>.978)c-=47;
  const i=(y*256+x)*4;d.data[i]=c;d.data[i+1]=c;d.data[i+2]=Math.min(255,c+4);d.data[i+3]=255;
 }
 ctx.putImageData(d,0,0);
 const tx=new CanvasTexture(c);tx.colorSpace=SRGBColorSpace;tx.wrapS=tx.wrapT=RepeatWrapping;tx.anisotropy=4;
 return surfaceCache[type]=tx;
}
function paintSky(){
 const c=document.createElement('canvas');c.width=1024;c.height=512;let ctx=c.getContext('2d');const g=ctx.createLinearGradient(0,0,0,512);
 for(const [t,v] of [[0,'#3d75a9'],[.42,'#8cb8de'],[.52,'#d2e1ea'],[.67,'#aac6d7'],[1,'#8ca49f']])g.addColorStop(t,v);
 ctx.fillStyle=g;ctx.fillRect(0,0,1024,512);
 let v=4242;const rnd=()=>((v=(1664525*v+1013904223)>>>0)/4294967296);
 for(let i=0;i<24;i++){const x=rnd()*1024,y=100+rnd()*141,w=32+rnd()*107,h=4+rnd()*14;
  for(let j=0;j<14;j++){const xx=x+(rnd()-.5)*w*2,yy=y+(rnd()-.5)*h*1.9,rr=w*(.10+rnd()*.27);ctx.save();ctx.translate(xx,yy);ctx.scale(1,.36);const t=ctx.createRadialGradient(0,0,0,0,0,rr);t.addColorStop(0,'rgba(255,251,238,.24)');t.addColorStop(1,'rgba(245,249,255,0)');ctx.fillStyle=t;ctx.fillRect(-rr,-rr,rr*2,rr*2);ctx.restore();}
 }
 const tx=new CanvasTexture(c);tx.colorSpace=SRGBColorSpace;tx.mapping=EquirectangularReflectionMapping;return tx;
}
function flatPolygon(scene,pts,y,mat){
 const shape=new Shape();pts.forEach(([x,z],i)=>i?shape.lineTo(x,-z):shape.moveTo(x,-z));shape.closePath();
 const g=new ShapeGeometry(shape), m=mesh(scene,g,mat,V(0,y,0),null,0,false);m.rotation.x=-Math.PI/2;return m;
}
function billboard(s,text,sub,at,size,rotz=0){
 const c=document.createElement('canvas');c.width=768;c.height=320;const ctx=c.getContext('2d');
 ctx.fillStyle='#172a36';ctx.fillRect(0,0,768,320);ctx.strokeStyle='#e8dcc0';ctx.lineWidth=11;ctx.strokeRect(13,13,742,294);
 ctx.strokeStyle='#a9472a';ctx.lineWidth=12;ctx.beginPath();ctx.moveTo(59,85);ctx.lineTo(709,85);ctx.moveTo(59,249);ctx.lineTo(709,249);ctx.stroke();
 ctx.fillStyle='#eee3ca';ctx.font='bold 100px Georgia';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillText(text,384,163,660);
 ctx.font='bold 36px system-ui';ctx.fillText(sub,384,260,670);
 const tx=new CanvasTexture(c);tx.colorSpace=SRGBColorSpace;tx.anisotropy=4;
 return mesh(s,new PlaneGeometry(...size),new MeshBasicMaterial({map:tx,side:DoubleSide}),at,null,rotz,false);
}
function yard(scene){
 const tex=texture(271);tex.repeat.set(125,84);
 const gg=new PlaneGeometry(980,800,72,56),positions=gg.getAttribute('position'),colors=[];
 for(let i=0;i<positions.count;i++){
  const x=positions.getX(i),z=positions.getY(i);
  const outer=Math.min(1,Math.max(0,(Math.max(Math.abs(x)*.89,Math.abs(z))-52)/63));
  positions.setZ(i,outer*(Math.sin(x*.081+z*.023)*.068+Math.cos(z*.064)*.055));
  const l=.54+.14*Math.sin(x*.066+z*.024)+.11*Math.cos(z*.109-x*.023);
  const c=new Color().setHSL(.22+l*.10,.20+l*.20,.33+l*.21);colors.push(c.r,c.g,c.b);
 }
 gg.setAttribute('color',new BufferAttribute(new Float32Array(colors),3));gg.computeVertexNormals();
 const ground=mesh(scene,gg,new MeshStandardMaterial({color:'#f3eac8',roughness:1,map:tex,vertexColors:true}),V(72,-.31,-3),null,0,false);ground.rotation.x=-Math.PI/2;
 const asphalt=texture(73);asphalt.repeat.set(45,16);
 const paving=new MeshStandardMaterial({color:'#989285',roughness:.96,map:asphalt});
 const tyre=MAT('#292d32',.86), rib=MAT('#34383b',.82), signpost=MAT('#344b52',.75,.15);
 mesh(scene,new TorusGeometry(2.64,.46,14,64,Math.PI),tyre,V(52,.30,-5.9),V(1,1.05,.96),0);
 const cuts=new InstancedMesh(B(),rib,36);
 const obj=new Object3D();
 for(let k=0;k<36;k++){const a=k*Math.PI/35;obj.position.set(52+Math.cos(a)*2.89,.30+Math.sin(a)*3.0,-5.9);obj.scale.set(.063,.16,.48);obj.rotation.set(0,0,a-Math.PI/2);obj.updateMatrix();cuts.setMatrixAt(k,obj.matrix)}
 cuts.castShadow=true;scene.add(cuts);
 billboard(scene,'STEALTH','AMITY SPEEDWAY',V(52,4.27,-5.86),[4.95,1.52],0);
 billboard(scene,'0–80','MPH',V(55.7,4.46,-5.87),[2.24,1.18],0);
 billboard(scene,'AMITY','SPEEDWAY',V(51.89,5.26,-5.91),[2.4,.58],0);
 for(const x of [49.8,54.25,56.48])mesh(scene,B(),signpost,V(x,2.3,-6.15),V(.12,4.66,.13),0,true);
 // Striped trim and a readable photo kiosk sign in its referenced footprint.
 billboard(scene,'RIDE PHOTOS','AMITY SPEEDWAY',V(120.85,3.19,3.08),[4.5,1.20],0);
 const trunk=new CylinderGeometry(.10,.20,2.8,7),leaves=new IcosahedronGeometry(1,2);
 const pp=leaves.getAttribute('position');
 for(let i=0;i<pp.count;i++){const x=pp.getX(i),y=pp.getY(i),z=pp.getZ(i),n=1+.13*Math.sin(12*x+6*z)*Math.cos(11*y-4*z)+.08*Math.cos(9*z+7*y);pp.setXYZ(i,x*n,y*n,z*n)}
 leaves.computeVertexNormals();
 const timber=MAT('#5d4e38');const green=MAT('#aeb77d');
 const treeSites=[];let rnd=2141;const rand=()=>((rnd=(1664525*rnd+1013904223)>>>0)/4294967296);
 for(let i=0;i<44;i++){
  const x=-38+rand()*196,z=i%3===0?28+rand()*22:-22-rand()*13;
  // Leave the ride perimeter, maintenance tracks and station sight line clear.
  if(z<0&&x>-9&&x<156||z>0&&x>39)continue;
  treeSites.push([x,z,2.4+rand()*4.3,rand()]);
 }
 const trunks=new InstancedMesh(trunk,timber,treeSites.length),canopy=new InstancedMesh(leaves,green,treeSites.length*4);
 const tints=['#658247','#7d9758','#56804e','#829556','#3c684a'];
 for(let i=0;i<treeSites.length;i++){
  const [x,z,h,o]=treeSites[i];obj.position.set(x,h*.21-.2,z);obj.scale.set(h*.23,h*.22,h*.23);obj.rotation.set(0,0,0);obj.updateMatrix();trunks.setMatrixAt(i,obj.matrix);
  for(let j=0;j<4;j++){const q=j*2.4+o;obj.position.set(x+Math.cos(q)*h*.19,h*(.69+j*.065),z+Math.sin(q)*h*.16);obj.scale.set(h*(.25+j*.018),h*(.35-j*.025),h*.27);obj.rotation.set(o+j*.14,o*3+j,.19-j*.07);obj.updateMatrix();canopy.setMatrixAt(i*4+j,obj.matrix);canopy.setColorAt(i*4+j,new Color(tints[(i+j)%tints.length]));}
 }
 // Scenery is instanced and bounded. Shadow maps prioritize the ride, not the whole horizon.
 trunks.receiveShadow=true;canopy.receiveShadow=true;scene.add(trunks,canopy);
 return placement(scene,paving,rand,obj);
}
function queueBrick(){
 const c=document.createElement('canvas');c.width=c.height=256;
 const ctx=c.getContext('2d');
 ctx.fillStyle='#938074';ctx.fillRect(0,0,256,256);
 let seed=1828;const r=()=>((seed=(1664525*seed+1013904223)>>>0)/4294967296);
 for(let y=0;y<12;y++)for(let x=-1;x<6;x++){
  const hue=13+r()*11,s=17+r()*15,l=40+r()*15;
  ctx.fillStyle=`hsl(${hue},${s}%,${l}%)`;
  ctx.fillRect(x*42.67+(y%2)*21.33+1,y*21.33+1,40.67,19.33);
 }
 for(let i=0;i<600;i++){ctx.fillStyle=r()>.5?'#ffecd119':'#33251f19';ctx.fillRect(r()*256,r()*256,1+r()*2,1+r()*2);}
 const tx=new CanvasTexture(c);tx.colorSpace=SRGBColorSpace;tx.wrapS=tx.wrapT=RepeatWrapping;tx.anisotropy=4;
 return new MeshStandardMaterial({map:tx,bumpMap:tx,bumpScale:.019,roughness:.96,side:DoubleSide});
}
const clamp01=v=>Math.max(0,Math.min(1,v));
const groundY=(x,z)=>-.055+clamp01((z+41)/23)*.78*clamp01((x-52)/10)-.11*clamp01((x-113)/15);
const queueY=(x,z)=>groundY(x,z)+.038;
function placement(scene,paving,rand,obj){
 const group=new Group();group.name='Walkthrough-based Stealth grounds';scene.add(group);
 const brick=queueBrick(),oldUV=brick.map;
 const brickPlaza=brick.clone();brickPlaza.map=oldUV.clone();brickPlaza.map.repeat.set(.84,.84);brickPlaza.map.needsUpdate=true;brickPlaza.bumpMap=brickPlaza.map;
 flatPolygon(group,plaza,-.084,brickPlaza).receiveShadow=true;
 flatPolygon(group,publicPath,-.099,brickPlaza).receiveShadow=true;
 const rim=pool.map(([x,z])=>[165+(x-165)*1.035,78+(z-78)*1.032]);
 flatPolygon(group,rim,-.069,MAT('#95ad9e',.78));
 flatPolygon(group,pool,-.056,MAT('#569da7',.43,.06));
 const corners=pts=>{const shape=new Shape();pts.forEach(([x,z],i)=>i?shape.lineTo(x,-z):shape.moveTo(x,-z));shape.closePath();return new ShapeGeometry(shape)};
 // Fine subdivision lets the terrain carry the same changing grade as the brick walk.
 const grd=corners(queueLand),gp=grd.getAttribute('position'),gi=grd.index,verts=[],uvs=[];
 const emit=(a,b,c,depth)=>{
  if(depth>0){const half=(a,b)=>[(a[0]+b[0])*.5,(a[1]+b[1])*.5];const d=half(a,b),e=half(b,c),f=half(c,a);emit(a,d,f,depth-1);emit(d,b,e,depth-1);emit(f,e,c,depth-1);emit(d,e,f,depth-1);return}
  for(const [x,z] of [a,b,c]){verts.push(x,groundY(x,z),z);uvs.push(x*.35,z*.35)}
 };
 for(let i=0;i<gi.count;i+=3){const ids=[gi.getX(i),gi.getX(i+1),gi.getX(i+2)];emit(...ids.map(j=>[gp.getX(j),-gp.getY(j)]),4)}grd.dispose();
 const geom=(p,u)=>{const g=new BufferGeometry();g.setAttribute('position',new BufferAttribute(new Float32Array(p),3));g.setAttribute('uv',new BufferAttribute(new Float32Array(u),2));g.computeVertexNormals();return g;};
 const grassTexture=texture(271);
 const grass=new MeshStandardMaterial({color:'#839456',map:grassTexture,roughness:1,side:DoubleSide});
 mesh(group,geom(verts,uvs),grass,V(),null,0,false).receiveShadow=true;
 const walkwayPoints=queueWalk.map((p,i)=>{const a=queueWalk[Math.max(0,i-1)],b=queueWalk[Math.min(queueWalk.length-1,i+1)],x=b[0]-a[0],z=b[1]-a[1],len=Math.hypot(x,z)||1;
  return {l:[p[0]+z*.7/len,p[1]-x*.7/len],r:[p[0]-z*.7/len,p[1]+x*.7/len]};
 });
 const pp=[],pu=[];
 function brickTri(a,b,c){
  for(const [x,z] of [a,b,c]){pp.push(x,queueY(x,z),z);pu.push(x*.84,z*.84);}
 }
 const beams=[],metal=[],fenceV=[],fenceU=[];
 function beam(arr,x,z,y,u,v,k,w,h){
  const dx=u-x,dz=v-z,dy=k-y,len=Math.hypot(dx,dz,dy);
  if(len>.015)arr.push([x+dx*.5,y+dy*.5,z+dz*.5,dx,dy,dz,len,w,h]);
 }
 const wc=document.createElement('canvas');wc.width=128;wc.height=64;const wood=wc.getContext('2d');
 wood.fillStyle='#756457';wood.fillRect(0,0,128,64);
 for(let j=0;j<175;j++){const x=rand()*128,y=rand()*64,l=12+rand()*62;wood.fillStyle=rand()<.53?'#33272032':'#c2a99622';wood.fillRect(x,y,l,.3+rand()*.8);}
 const grain=new CanvasTexture(wc);grain.colorSpace=SRGBColorSpace;grain.anisotropy=2;
 const plank=new MeshStandardMaterial({color:'#8f847a',map:grain,bumpMap:grain,bumpScale:.011,roughness:.9});
 const steel=MAT('#303737',.69,.18);
 for(let i=1;i<queueWalk.length;i++){
  const [x,z]=queueWalk[i-1],[u,v]=queueWalk[i],dx=u-x,dz=v-z,L=Math.hypot(dx,dz);
  const cnt=Math.max(1,Math.ceil(L/1.9));
  const a=walkwayPoints[i-1],b=walkwayPoints[i];
  const get=(key,t)=>[a[key][0]+(b[key][0]-a[key][0])*t,a[key][1]+(b[key][1]-a[key][1])*t];
  for(let j=0;j<cnt;j++){
   const t=j/cnt,T=(j+1)/cnt,l=get('l',t),r=get('r',t),ll=get('l',T),rr=get('r',T);
   brickTri(l,r,ll);brickTri(r,rr,ll);
   if(i<5)continue; // Open tyre threshold and the under-track crossing.
   for(const side of ['l','r']){
    const [px,pz]=get(side,t),[qx,qz]=get(side,T),pxY=queueY(px,pz),qxY=queueY(qx,qz);
    const fixed=(side==='r'&&i>=6&&i<=8)||(side==='r'&&i>=queueWalk.length-5);
    const H=fixed?2.16:1.03,k=Math.hypot(qx-px,qz-pz);
    const target=fixed?metal:beams;
    beam(target,px,pz,pxY-.04,px,pz,pxY+H,.09,.09);
    if(j===cnt-1)beam(target,qx,qz,qxY-.04,qx,qz,qxY+H,.09,.09);
    for(const h of (fixed?[.15,H]:[.45,.99]))beam(target,px,pz,pxY+h,qx,qz,qxY+h,.075,fixed?.055:.09);
    if(!fixed&&(i+j)%3===0)beam(beams,px,pz,pxY+.18,qx,qz,qxY+.94,.045,.054);
    if(fixed||((i+j)%4!==0&&i>8)){
     const pts=[[px,pxY+.13,pz,0,0],[qx,qxY+.13,qz,k*12,0],[px,pxY+H-.035,pz,0,(H-.165)*12],[qx,qxY+H-.035,qz,k*12,(H-.165)*12]];
     for(const id of [0,1,2,1,3,2]){const q=pts[id];fenceV.push(...q.slice(0,3));fenceU.push(...q.slice(3));}
    }
   }
  }
 }
 mesh(group,geom(pp,pu),brick,V(),null,0,false).receiveShadow=true;
 const tex=document.createElement('canvas');tex.width=tex.height=32;const ctx=tex.getContext('2d');ctx.fillStyle='#5c6463';ctx.fillRect(0,0,3,32);ctx.fillRect(0,0,32,3);
 const grid=new CanvasTexture(tex);grid.colorSpace=SRGBColorSpace;grid.wrapS=grid.wrapT=RepeatWrapping;grid.anisotropy=4;
 mesh(group,geom(fenceV,fenceU),new MeshStandardMaterial({map:grid,alphaTest:.23,alphaToCoverage:true,side:DoubleSide,roughness:.84}),V(),null,0,false);
 const box=B(),axis=new Vector3(1,0,0);
 function assemble(arr,mat){
  if(!arr.length)return;
  const batch=new InstancedMesh(box,mat,arr.length);
  arr.forEach(([x,y,z,dx,dy,dz,L,w,h],i)=>{
   obj.position.set(x,y,z);obj.quaternion.setFromUnitVectors(axis,V(dx,dy,dz).normalize());obj.scale.set(L+.012,w,h);obj.updateMatrix();batch.setMatrixAt(i,obj.matrix);
  });group.add(batch);
 }
 // Ground-level return leads to a stair at the station boundary. Visual only.
 const [stairsX,stairsZ]=queueWalk.at(-1);const step=13,y0=queueY(stairsX,stairsZ),topY=2.36,len=3.5;
 const steps=new InstancedMesh(box,MAT('#726d65',.92),step);
 for(let i=1;i<=step;i++){
  const y=y0+(topY-y0)*i/step, x=stairsX-(i-.5)*len/step;
  obj.position.set(x,(y+y0)*.5,stairsZ);obj.rotation.set(0,0,0);obj.scale.set(len/step+.015,y-y0,1.48);obj.updateMatrix();steps.setMatrixAt(i-1,obj.matrix);
 }
 group.add(steps);
 for(const s of [-.74,.74]){
  const z=stairsZ+s;
  beam(metal,stairsX,z,y0+1.02,stairsX-len,z,topY+1.02,.061,.061);
  for(let i=0;i<=4;i++){const t=i/4,x=stairsX-t*len,y=y0+(topY-y0)*t;beam(metal,x,z,y,x,z,y+1.02,.077,.077)}
 }
 assemble(beams,plank);assemble(metal,steel);
 // Small references from the walkthrough, kept clear of the open brick walkway.
 for(const [x,z] of [[69.9,-18.6],[56.7,-24.3],[108,-21.7]])mesh(group,B(),MAT('#287eaf',.66),V(x,groundY(x,z)+.45,z),V(.46,.86,.43),0,false);
 const kiosk=MAT('#a44235',.85),kroof=MAT('#984037',.84);
 mesh(group,B(),kiosk,V(61,1.15,10.2),V(3.5,2.45,2.45),.12,false);
 mesh(group,new CylinderGeometry(.45,2.34,.72,4,1),kroof,V(61,2.72,10.2),V(1,1,.79),Math.PI*.25+.12,false);
 mesh(group,B(),MAT('#493833'),V(61.12,1.52,8.98),V(1.72,.81,.04),.12,false);
 for(const [x,z,r] of [[70,9.1,1.75],[82,9.7,1.6]]){mesh(group,new CylinderGeometry(r,r,.31,15),MAT('#dfd2b1'),V(x,.08,z),null,0,false);mesh(group,new CylinderGeometry(r*.78,r*.78,.034,15),MAT('#824d3d'),V(x,.25,z),null,0,false);}
 // Paved service bend near the tower, away from the public queue.
 const servicePos=[],serviceUV=[];
 for(let i=1;i<towerEdge.length;i++){
  const [x,z]=towerEdge[i-1],[u,v]=towerEdge[i],d=Math.hypot(u-x,v-z),a=(v-z)*1.12/d,b=(x-u)*1.12/d;
  for(const [X,Z] of [[x+a,z+b],[x-a,z-b],[u+a,v+b],[x-a,z-b],[u-a,v-b],[u+a,v+b]]){servicePos.push(X,-.075,Z);serviceUV.push(X,Z)}
 }
 mesh(group,geom(servicePos,serviceUV),brickPlaza,V(),null,0,false);
 mesh(group,B(),MAT('#636e70'),V(13.4,1.56,-23.4),V(16,3.2,9.7),-.08,false);
 const top=mesh(group,B(),MAT('#4f5f65'),V(13.4,3.38,-23.4),V(17,.28,10.7),-.08,false);top.rotation.x=.08;
 mesh(group,new CylinderGeometry(10.1,10.1,3,22),MAT('#667975'),V(51,1.48,44.4),null,0,false);
 mesh(group,new CylinderGeometry(8.2,10.5,1.25,22),MAT('#4d5c5c'),V(51,3.45,44.4),null,0,false);
 const near=(x,z)=>{
  for(let i=1;i<queueWalk.length;i++){
   const [a,b]=queueWalk[i-1],[c,d]=queueWalk[i],dx=c-a,dz=d-b,t=clamp01(((x-a)*dx+(z-b)*dz)/(dx*dx+dz*dz));
   if(Math.hypot(x-a-t*dx,z-b-t*dz)<2.3)return true;
  }
  return false;
 };
 const pointIn=(p,x,z)=>p.reduce((v,[a,b],i)=>{const [c,d]=p[(i+1)%p.length];return (b>z)!==(d>z)&&x<(c-a)*(z-b)/(d-b)+a?!v:v},false);
 const isWet=(x,z)=>((pointIn(lake,x,z)&&!pointIn(island,x,z))||pointIn(inlet,x,z)||pointIn(lagoon,x,z))&&!pointIn(queueLand,x,z);
 const inBank=(x,z)=>queueBankBounds.some(([a,b,c,d])=>x>a-.6&&x<c+.6&&z>b-.45&&z<d+.45);
 const grove=[];
 for(let n=0;n<250;n++){
  const x=-12+rand()*174,z=-25-rand()*23+2.1*Math.sin(x*.073);
  if(inBank(x,z)||near(x,z)||isWet(x,z)||(x<27&&x>-2&&z>-31)||(x>119&&z>-30))continue;
  grove.push([x,z,4.1+rand()*5.1,rand(),x>=52&&x<=125&&z>-44?groundY(x,z):-.22]);
 }
 const crown=new SphereGeometry(1,10,7),cp=crown.getAttribute('position');
 for(let i=0;i<cp.count;i++){const x=cp.getX(i),y=cp.getY(i),z=cp.getZ(i),r=1+.12*Math.sin(x*8+z*5)*Math.sin(y*8-3*z)+.06*Math.sin(z*11+y*6);cp.setXYZ(i,x*r,y*r,z*r)}
 crown.computeVertexNormals();
 const leafNoise=texture(8803);const leaf=new MeshStandardMaterial({color:'#adb785',map:leafNoise,roughness:.93});
 const foliage=new InstancedMesh(crown,leaf,grove.length*3);
 const trunks=new InstancedMesh(new CylinderGeometry(.11,.22,1,5),MAT('#655540'),grove.length);
 const shades=['#546d46','#49603e','#5b7849','#798650','#3e5b45'];
 grove.forEach(([x,z,h,r,g],i)=>{
  obj.position.set(x,g+h*.24,z);obj.rotation.set(0,0,0);obj.scale.set(h*.21,h*.52,h*.21);obj.updateMatrix();trunks.setMatrixAt(i,obj.matrix);
  for(let j=0;j<3;j++){const a=r*6.28+j*2.4;obj.position.set(x+Math.cos(a)*h*.24,g+h*(.63+j*.075),z+Math.sin(a)*h*.21);obj.rotation.set(r*.22,a,j*.22);obj.scale.set(h*(.31+j*.01),h*(.32-j*.025),h*(.35-j*.02));obj.updateMatrix();foliage.setMatrixAt(i*3+j,obj.matrix);foliage.setColorAt(i*3+j,new Color(shades[(i+j)%shades.length]));}
 });
 group.add(trunks,foliage);
 const under=[];
 for(let j=0;j<140;j++){
  const x=42+rand()*88,z=-17-rand()*24;
  if(near(x,z)||inBank(x,z)||isWet(x,z)||!pointIn(queueLand,x,z))continue;
  under.push([x,z,.28+rand()*.61,rand()]);
 }
 const hedge=new InstancedMesh(new IcosahedronGeometry(1,1),leaf,under.length);
 under.forEach(([x,z,r,k],i)=>{
  obj.position.set(x,groundY(x,z)+r*.44,z);obj.rotation.set(.07,k*8,.13);obj.scale.set(r*(1.1+k),r*.67,r*1.1);obj.updateMatrix();
  hedge.setMatrixAt(i,obj.matrix);hedge.setColorAt(i,new Color(shades[(i+2)%shades.length]));
 });group.add(hedge);
 for(const [x,z,angle] of [[45.5,3.4,.08],[64,5.4,-.04],[86,7.4,.07]]){
  const bench=new Group();bench.position.set(x,-.06,z);bench.rotation.y=angle;group.add(bench);
  for(const a of [-.67,.67])mesh(bench,B(),steel,V(a,.21,0),V(.11,.43,.32),0,false);
  for(const a of [-.15,0,.15])mesh(bench,B(),plank,V(0,.45,a),V(1.84,.077,.107),0,false);
  for(const y of [.70,.86])mesh(bench,B(),plank,V(0,y,-.175),V(1.84,.092,.054),0,false);
 }
 return {queuePaths:1,queueBanks:queueBankBounds.length,queueRailPieces:beams.length+metal.length,woodlandTrees:grove.length,splashPool:true,stairSteps:step,viewpoints:queueShots.length};
}
function skyline(scene){
 const group=new Group();group.name='Lakeside backdrop';scene.add(group);
 const ring=pts=>{const path=new Path();pts.forEach(([x,z],i)=>i?path.lineTo(x,-z):path.moveTo(x,-z));path.closePath();return path};
 const inside=(p,x,z)=>{let v=false;for(let a=0,b=p.length-1;a<p.length;b=a++)if((p[a][1]>z)!==(p[b][1]>z)&&x<(p[b][0]-p[a][0])*(z-p[a][1])/(p[b][1]-p[a][1])+p[a][0])v=!v;return v};
 const wet=(x,z)=>(inside(lake,x,z)&&!inside(island,x,z))||inside(inlet,x,z)||inside(lagoon,x,z);
 const waterCanvas=document.createElement('canvas');waterCanvas.width=waterCanvas.height=256;
 const ctx=waterCanvas.getContext('2d'), pix=ctx.createImageData(256,256);
 for(let y=0;y<256;y++)for(let x=0;x<256;x++){
  const u=x*Math.PI/128,v=y*Math.PI/128,n=Math.sin(v*11+Math.sin(u*4+v)*1.8)*.48+Math.cos(v*23+u*5)*.24+Math.sin(v*37-u*2)*.13+Math.cos(v*3+u*3)*.15;
  const p=(y*256+x)*4;pix.data.set([157+n*9,185+n*11,189+n*13,255],p);
 }
 ctx.putImageData(pix,0,0);const tx=new CanvasTexture(waterCanvas);tx.colorSpace=SRGBColorSpace;tx.wrapS=tx.wrapT=RepeatWrapping;tx.repeat.set(.026,.031);tx.anisotropy=4;
 const water=new MeshStandardMaterial({color:'#74a1a9',map:tx,roughness:.40,metalness:.08});
 for(const [outer,hole] of [[lake,island],[inlet],[lagoon]]){
  const shape=new Shape(ring(outer).getPoints());if(hole)shape.holes.push(ring(hole));
  mesh(group,new ShapeGeometry(shape),water,V(0,-.14,0),null,0,false).rotation.x=-Math.PI/2;
 }
 let seed=4706;const random=()=>((seed=(1664525*seed+1013904223)>>>0)/4294967296);
 const lowpoly=new IcosahedronGeometry(1,0), dummy=new Object3D(), palette=['#64764d','#5e795a','#687e5c','#778660','#526d57'];
 const groves=[];
 // Leave water, stations, the ride perimeter and the neighbouring skyline silhouettes clear.
 for(const [cx,cz,rx,rz,count] of [[-112,-38,66,33,51],[-156,107,79,63,55],[-33,163,72,31,48],[161,165,96,33,48],[224,-142,36,95,48],[-20,-274,153,33,64],[-168,-154,55,120,75],[292,-5,39,114,65]]){
  for(let i=0;i<count;i++){
   const x=cx+(random()*2-1)*rx,z=cz+(random()*2-1)*rz;
   if(wet(x,z)||(x>50&&x<122&&z>66&&z<139))continue;
   groves.push([x,z,4.8+random()*8.6,random()]);
  }
 }
 const crowns=new InstancedMesh(lowpoly,MAT('#9aac82'),groves.length*2);
 groves.forEach(([x,z,h,r],i)=>{
  for(let k=0;k<2;k++){
   dummy.position.set(x+(k-.5)*h*.28,h*(.42+k*.19),z+(r-.5)*h*.41);
   dummy.scale.set(h*(.42-k*.13),h*(.49-k*.05),h*.38);dummy.rotation.set(r*.16,r*3+k,r*.28);dummy.updateMatrix();
   crowns.setMatrixAt(i*2+k,dummy.matrix);crowns.setColorAt(i*2+k,new Color(palette[(i+k)%palette.length]));
  }
 });
 group.add(crowns);
 // Landmark meshes are deliberately silhouettes: positions anchored to map context, simplified profiles.
 const girders=[];
 const tube=(a,b,w,kind)=>{
  const A=V(...a),D=V(...b).sub(A);if(D.lengthSq()<1e-8)return;
  girders.push([A.addScaledVector(D,.5),D,w,kind]);
 };
 const trace=(points,w,kind,n=36)=>{
  const curve=new CatmullRomCurve3(points.map(p=>V(...p)),false,'centripetal');
  let previous=curve.getPoint(0);
  for(let j=1;j<=n;j++){
   const next=curve.getPoint(j/n);tube(previous.toArray(),next.toArray(),w,kind);previous=next;
  }
 };
 const wing=[[144,4,-86],[169,12,-119],[196,29,-121],[204,38.71,-103],[192,34,-81],[165,22,-58],[140,13,-45],[105,8,-62],[82,16,-80],[89,24,-106],[116,14,-114],[151,5,-111]];
 trace(wing,.59,0,72);
 for(let i=1;i<wing.length;i++){const [x,y,z]=wing[i];tube([x+(i%2?3:-2),-.2,z+3],[x,y,z],.5,1);}
 const flume=[[94,3,24],[99,25.9,29],[105,25.3,33],[121,11,43],[137,2,53],[155,1.2,67]];
 trace(flume,1.10,2,44);
 for(const [x,y,z] of flume.slice(1,-1))for(const o of [-2.0,2.0])tube([x+o,-.19,z-o],[x+o,y,z-o],.48,1);
 for(const dx of [-.86,.86])for(const dz of [-.86,.86])tube([76.8+dx,0,116.7+dz],[76.8+dx,35,116.7+dz],.34,1);
 for(let y=3;y<34;y+=4.5){
  tube([75.94,y,115.84],[77.66,y+3.9,115.84],.18,1);tube([77.66,y,115.84],[75.94,y+3.9,115.84],.18,1);
  tube([77.66,y,115.84],[77.66,y+3.9,117.56],.18,1);
 }
 mesh(group,B(),MAT('#875841'),V(76.8,32.2,116.7),V(3.25,2.6,3.25),0,false);
 const column=new CylinderGeometry(.5,.5,1,7),axis=V(0,1,0);
 ['#4c5353','#858783','#7d8172'].forEach((c,i)=>{
  const pieces=girders.filter(q=>q[3]===i),m=new InstancedMesh(column,MAT(c,.83),pieces.length);
  pieces.forEach(([a,d,w],j)=>{dummy.position.copy(a);dummy.scale.set(w,d.length()+.12,w);dummy.quaternion.setFromUnitVectors(axis,d.clone().normalize());dummy.updateMatrix();m.setMatrixAt(j,dummy.matrix)});
  group.add(m);
 });
 const roofs=[[60,73,21,14,5.6,0.7],[78,74,20,25,7,.68],[118,77,13,17,3.6,.40],[166,23,13,8,4.1,.45],[139,-89,21,11,5.4,-.46],[151,-93,14,12,4.4,.30]];
 const walls=new InstancedMesh(B(),MAT('#aab0a4'),roofs.length),tops=new InstancedMesh(B(),MAT('#747f79'),roofs.length);
 roofs.forEach(([x,z,w,d,h,rot],i)=>{
  dummy.position.set(x,h*.5-.21,z);dummy.rotation.set(0,rot,0);dummy.scale.set(w,h,d);dummy.updateMatrix();walls.setMatrixAt(i,dummy.matrix);
  dummy.position.set(x,h-.12,z);dummy.scale.set(w+.56,.32,d+.66);dummy.updateMatrix();tops.setMatrixAt(i,dummy.matrix);
 });
 group.add(walls,tops);
 return {lakes:3,landmarks:3,trees:groves.length};
}
let handle;
function attach(canvas,onFail){
 if(handle)return handle;
 let stopped=false,ready=false,renderer=null,scene,camera,train=[],lights=[],gates=[],focus='world',seatSide=1,theta=.64,tilt=.52,dirty=true,last=0,w0=0,h0=0,keyOld='',drag=null,frames=0,scenery=null,queueShot=0;
 const up=V(0,1,0),basis=new Matrix4();
 canvas.addEventListener('webglcontextlost',e=>{e.preventDefault();stopped=true;onFail?.('WebGL context lost');},{once:true});
 const input=(dx,dy)=>{theta+=dx;tilt=Math.max(.12,Math.min(1.18,tilt+dy));dirty=true};
 canvas.addEventListener('pointerdown',e=>{drag=[e.pointerId,e.clientX,e.clientY];canvas.setPointerCapture(e.pointerId)});
 canvas.addEventListener('pointermove',e=>{if(drag?.[0]!==e.pointerId||['launch','ride','queue'].includes(focus))return;input((e.clientX-drag[1])*.010,(e.clientY-drag[2])*.006);drag=[e.pointerId,e.clientX,e.clientY]});
 canvas.addEventListener('lostpointercapture',()=>{drag=null});
 canvas.addEventListener('keydown',e=>{const map={ArrowLeft:[-.15,0],ArrowRight:[.15,0],ArrowUp:[0,-.09],ArrowDown:[0,.09]};if(!['launch','ride','queue'].includes(focus)&&map[e.key]){e.preventDefault();input(...map[e.key])}});
 function change(n){focus=n;theta=n==='station'?.87:.64;tilt=n==='station'?.38:.52;dirty=true}
 function syncCamera(w,h,t,times){
  camera.up.set(0,1,0);
  if(focus==='ride'){
   const {eye,f,u}=window.StealthView.frontSeat(t,times,seatSide);
   camera.position.copy(fromB(eye));camera.up.copy(fromB(u));camera.lookAt(camera.position.clone().add(fromB(f)));
  }else if(focus==='queue'){const [eye,look]=queueShots[queueShot];camera.position.set(...eye);camera.lookAt(...look)}
  else if(focus==='launch'){camera.position.set(108.5,4.78,-11.12);camera.lookAt(16,11.6,-11)}
  else{
   const [x,y,z,R]=focus==='station'?[111,2.9,-3.9,29]:[73,17,-1,130];
   camera.position.set(x+R*Math.cos(theta)*Math.cos(tilt),y+R*Math.sin(tilt),z+R*Math.sin(theta)*Math.cos(tilt));
   camera.lookAt(x,y,z);
  }
  const fov=focus==='ride'?65:focus==='queue'?(queueShot===0?53:66):focus==='launch'?49:focus==='station'?55:52;
  const ar=w/h,near=focus==='ride'?.05:.12;
  if(camera.fov!==fov||camera.aspect!==ar||camera.near!==near){camera.fov=fov;camera.aspect=ar;camera.near=near;camera.updateProjectionMatrix();}
 }
 function draw(s,times,now=performance.now()){
  if(!ready||stopped)return;
  const w=canvas.clientWidth,h=canvas.clientHeight;
  if(!w||!h||(!dirty&&now-last<32))return;
  const sig=[...s.trains.flatMap(t=>[t.b,t.p,t.load]),s.stop,s.gate,s.exitOpen].join(':');
  if(!dirty&&sig===keyOld&&w===w0&&h===h0)return;
  if(w!==w0||h!==h0){renderer.setSize(w,h,false);w0=w;h0=h;dirty=true}
  const cue=window.StealthView.signal(s);
  const t=s.trains[0];
  if(dirty||focus==='ride')syncCamera(w,h,t,times);
  for(let i=0;i<train.length;i++){
   const {p,f,r,u}=window.StealthView.pose(t,times,i);const forward=fromB(f).normalize(),top=fromB(u).normalize();
   const right=forward.clone().cross(top).normalize();const positiveZ=forward.clone().negate();top.copy(positiveZ).cross(right).normalize();
   basis.makeBasis(right,top,positiveZ);train[i].quaternion.setFromRotationMatrix(basis);
   train[i].position.copy(fromB(p)).addScaledVector(top,.337);
  }
  for(const [lamp,i,green] of lights){const on=green?cue.green:i<=cue.red;lamp.material.emissiveIntensity=on?2.5:.02}
  for(const [g,exit] of gates)g.rotation.y=(exit?s.exitOpen:s.gate)?-1.32:0;
  renderer.render(scene,camera);frames++;dirty=false;last=now;keyOld=sig;
 }
 const loaded=(async()=>{
  if(typeof DecompressionStream!=='function')throw new Error('Offline decoder not supported');
  const pack=window.StealthWorldPack;
  if(!pack||!pack.site?.length||!pack.Lead?.length||!pack.Trailer?.length)throw new Error('Missing 3D data');
  const ctx=canvas.getContext('webgl2',{alpha:false,antialias:true,powerPreference:'default'});
  if(!ctx)throw new Error('WebGL2 unavailable');
  renderer=new WebGLRenderer({canvas,context:ctx,antialias:true});renderer.setPixelRatio(Math.min(1.35,window.devicePixelRatio||1));
  renderer.outputColorSpace=SRGBColorSpace;renderer.toneMapping=ACESFilmicToneMapping;renderer.toneMappingExposure=1.16;
  renderer.shadowMap.enabled=true;renderer.shadowMap.type=PCFSoftShadowMap;
  scene=new Scene();scene.background=paintSky();scene.fog=new Fog('#bdcedb',155,465);
  camera=new PerspectiveCamera(54,1,.12,510);
  scene.add(new HemisphereLight('#d0e8ff','#9b8270',2.03));
  const sun=new DirectionalLight('#fff1d4',2.52);sun.position.set(108,114,81);sun.target.position.set(86,1,0);sun.castShadow=true;
  Object.assign(sun.shadow.camera,{left:-64,right:64,top:62,bottom:-62,near:2,far:236});
  sun.shadow.mapSize.set(SHADOW,SHADOW);sun.shadow.bias=-.00135;sun.shadow.normalBias=.21;
  scene.add(sun,sun.target);
  const [site,lead,trailer]=await Promise.all([model(pack.site,false),model(pack.Lead,true),model(pack.Trailer,true)]);
  scene.add(site);scenery={...yard(scene),...skyline(scene)};
  train=[lead,...Array.from({length:4},()=>trailer.clone())];
  for(const g of train)scene.add(g);
  const bulb=new SphereGeometry(.113,12,7);
  for(const [i,green,pos] of window.StealthView.detail.heads){
   const c=new Color(green?'#73e89b':'#ff584a');
   const m=new MeshStandardMaterial({color:green?'#173c2b':'#532822',emissive:c,emissiveIntensity:.02,roughness:.37});
   const l=mesh(scene,bulb,m,fromB(pos).add(V(.007,0,0)),V(.14,1,1),0,false);lights.push([l,i,green]);
  }
  const gateMat=MAT('#bda06c',.73,.35);
  for(const [position,z,exit] of [[106.8,-9.55,false],[115.1,-12.26,true]])for(let i=0;i<5;i++){
   const pivot=new Group();pivot.position.set(position+i*.98,2.34,z);scene.add(pivot);
   mesh(pivot,B(),gateMat,V(.38,.73,0),V(.76,.058,.065),0,false);
   mesh(pivot,B(),gateMat,V(.38,.43,0),V(.76,.053,.065),0,false);
   mesh(pivot,B(),gateMat,V(0,.4,0),V(.07,.80,.07),0,false);
   gates.push([pivot,exit]);
  }
  ready=true;dirty=true;return true;
 })().catch(e=>{stopped=true;renderer?.dispose();onFail?.(e.message);return false});
 return handle={loaded,draw,reset:()=>change('world'),station:()=>change('station'),launch:()=>change('launch'),queue:()=>change('queue'),queueAngle:i=>{queueShot=Math.max(0,Math.min(queueShots.length-1,i|0));dirty=true},ride:()=>change('ride'),seat:side=>{seatSide=side<0?-1:1;dirty=true},status:()=>({ready,stopped,frames,eye:camera?.position.toArray(),cameraUp:camera?.up.toArray(),seatSide,queueShot,scenery,triangles:renderer?.info.render.triangles??0,calls:renderer?.info.render.calls??0,focus})};
}
window.StealthWorld={attach};
window.NavigatorWorld=NavigatorWorld;
