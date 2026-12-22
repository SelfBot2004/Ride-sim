import {WebGLRenderer,Scene,PerspectiveCamera,Fog,Color,Vector3,Group,Mesh,CanvasTexture,SRGBColorSpace,
 MeshStandardMaterial,MeshBasicMaterial,PlaneGeometry,BoxGeometry,CylinderGeometry,TorusGeometry,
 SphereGeometry,InstancedMesh,Object3D,HemisphereLight,DirectionalLight,ACESFilmicToneMapping,
 DoubleSide,RepeatWrapping,PCFSoftShadowMap} from 'three';
const V=(x=0,y=0,z=0)=>new Vector3(x,y,z);
const mat=(color,roughness=.8,metalness=0)=>new MeshStandardMaterial({color,roughness,metalness});
const TAU=2*Math.PI,Y=V(0,1,0),boxGeometry=new BoxGeometry(1,1,1),poleGeometry=new CylinderGeometry(.5,.5,1,9);
function put(g,geo,m,x,y,z,sx=1,sy=1,sz=1){const p=new Mesh(geo,m);p.position.set(x,y,z);p.scale.set(sx,sy,sz);p.receiveShadow=true;g.add(p);return p}
function beams(group,segments,material){
 const o=new Object3D(),b=new InstancedMesh(poleGeometry,material,segments.length);
 for(let i=0;i<segments.length;i++){
  const [a,c,w]=segments[i],p=V(...a),v=V(...c).sub(p),l=v.length();
  o.position.copy(p).addScaledVector(v,.5);o.quaternion.setFromUnitVectors(Y,v.normalize());o.scale.set(w,l+.018,w);o.updateMatrix();b.setMatrixAt(i,o.matrix);
 }
 b.castShadow=true;b.receiveShadow=true;group.add(b);
}
function grain(){
 const c=document.createElement('canvas');c.width=c.height=256;
 const z=c.getContext('2d');z.fillStyle='#9a8d77';z.fillRect(0,0,256,256);
 let seed=8871;const rand=()=>((seed=(1664525*seed+1013904223)>>>0)/4294967296);
 for(let y=0;y<16;y++)for(let x=-1;x<=11;x++){const l=48+rand()*10+3*Math.sin(x*.8+y*.1);z.fillStyle=`hsl(${26+rand()*7},${15+rand()*7}%,${l}%)`;z.fillRect(x*25.6+(y%2)*12.8+.7,y*16+.65,24.3,14.7)}
 for(let i=0;i<1100;i++){z.fillStyle=rand()<.5?'#422f1b25':'#f4ede027';z.fillRect(rand()*256,rand()*256,1+rand()*2,1+rand()*2)}
 const t=new CanvasTexture(c);t.colorSpace=SRGBColorSpace;t.wrapS=t.wrapT=RepeatWrapping;t.repeat.set(15,9);t.anisotropy=4;return t;
}
function label(text,sub){
 const c=document.createElement('canvas');c.width=768;c.height=220;const g=c.getContext('2d');
 const l=g.createLinearGradient(0,0,0,220);l.addColorStop(0,'#157887');l.addColorStop(1,'#17465e');
 g.fillStyle=l;g.fillRect(0,0,768,220);g.strokeStyle='#efde9c';g.lineWidth=7;g.strokeRect(12,12,744,196);
 g.font='italic 900 95px system-ui';g.textAlign='center';g.textBaseline='middle';g.fillStyle='#f9e3a3';g.fillText(text,381,96,708);
 g.font='bold 29px system-ui';g.fillStyle='#d5f2eb';g.fillText(sub,384,167,700);
 const t=new CanvasTexture(c);t.colorSpace=SRGBColorSpace;return new MeshBasicMaterial({map:t,side:DoubleSide});
}
function make(scene){
 const model=window.NavigatorRide, navy=mat('#234665',.5,.2),rail=mat('#4b7f92',.44,.36),support=mat('#91a4a8',.66,.20),anchor=mat('#a09b86'),rubber=mat('#252c33',.92),
 turquoise=mat('#297f90',.55,.09),blue=mat('#27596f',.61,.14),shine=mat('#67b4b3',.52,.10),yellow=mat('#d3ad3b',.55,.08),saddle=mat('#313944',.89),shell=mat('#d4d1bb',.65,.16);
 const ground=new MeshStandardMaterial({color:'#ded2b9',map:grain(),roughness:1});
 put(scene,new PlaneGeometry(90,65),ground,0,-.085,6).rotation.x=-Math.PI/2;
 const grass=mat('#516b49');
 put(scene,boxGeometry,grass,-18.6,-.02,-13,32,.10,11);put(scene,boxGeometry,grass,16.4,-.02,-14,37,.10,13);put(scene,boxGeometry,grass,26,-.04,4,12,.12,26);
 const A=model.angle,tracks=[],steel=[];
 for(let j=0;j<70;j++){
  const a=-A+j*2*A/70,b=-A+(j+1)*2*A/70,u=model.track(a),v=model.track(b);
  for(const z of [-.95,.95]){
   tracks.push([[u.x,u.y,z],[v.x,v.y,z],.145]);
   tracks.push([[u.x,u.y-.53,z],[v.x,v.y-.53,z],.19]);
   if(j%2===0)tracks.push([[u.x,u.y,z],[v.x,v.y-.53,z],.084]);
  }
  if(j%3===0)tracks.push([[u.x,u.y-.21,-.98],[u.x,u.y-.21,.98],.105]);
 }
 for(const a of [-1.006,-.87,-.71,-.54,-.34,0,.34,.54,.71,.87,1.006]){
  const {x,y}=model.track(a);
  for(const z of [-1,1]){
   const s=z*3.15, shift=-Math.sign(x)*(y*.22);
   steel.push([[x+shift,.18,s],[x,y-.48,z],.28+Math.min(y*.018,.18)]);
   steel.push([[x+shift,.2,s],[x+shift*.62,y*.57,s*.54],.135]);
   put(scene,boxGeometry,anchor,x+shift,.09,s,1.02,.22,.90);
   if(a!==0)steel.push([[x,y*.48,z],[x+shift,y*.42,-s*.82],.12]);
  }
 }
 beams(scene,tracks,navy);beams(scene,steel,support);
 // Side loading deck, turquoise public railing and separate exit-ramp interpretation.
 const cladding=mat('#4d6768'), decking=mat('#b5b3a3'), fence=mat('#489996',.64,.17);
 for(const side of [-1,1]){
  put(scene,boxGeometry,cladding,0,.26,side*4.92,14.4,.58,2.8);
  put(scene,boxGeometry,decking,0,.59,side*4.92,14.4,.14,2.8);
  for(let i=-7;i<=7;i++)put(scene,boxGeometry,cladding,i,.622,side*4.91,.026,.02,2.74);
 }
 const fenceBars=[];
 function fenceRun(x1,z1,x2,z2,grade=0){
  const len=Math.hypot(x2-x1,z2-z1),n=Math.ceil(len/1.75);
  for(let i=0;i<=n;i++){const f=i/n,x=x1+(x2-x1)*f,z=z1+(z2-z1)*f;fenceBars.push([[x,grade,z],[x,grade+1.22,z],.085]);}
  for(const h of [.23,1.18])fenceBars.push([[x1,grade+h,z1],[x2,grade+h,z2],.073]);
  for(let i=1;i<Math.ceil(len/.21);i++){const f=i*.21/len,x=x1+(x2-x1)*f,z=z1+(z2-z1)*f;fenceBars.push([[x,grade+.25,z],[x,grade+1.16,z],.031]);}
 }
 fenceRun(-20,-4.1,20,-4.1);fenceRun(-20,-4.1,-20,6.3);fenceRun(20,-4.1,20,6.3);
 fenceRun(-20,6.3,-6.1,6.3);fenceRun(-3.9,6.3,5.2,6.3);fenceRun(7.9,6.3,20,6.3);
 fenceRun(-6.1,6.3,-6.1,11.2);fenceRun(-3.9,6.3,-3.9,10.2);fenceRun(-6.1,11.2,-9.7,11.2);
 const ramp=put(scene,boxGeometry,decking,6.48,.24,8.32,2.42,.16,4.42);ramp.rotation.x=.138;
 fenceRun(7.77,6.3,7.77,10.4);fenceRun(5.24,6.3,5.24,10.4);
 beams(scene,fenceBars,fence);
 const boothWalls=mat('#326c75'),boothGlass=mat('#759b9f',.30,.26);
 put(scene,boxGeometry,boothWalls,-11.2,1.10,5.24,3.35,2.2,2.35);
 put(scene,boxGeometry,boothGlass,-11.24,1.55,6.432,2.62, .82,.047);
 for(const x of [-12.47,-11.2,-9.94])put(scene,boxGeometry,boothWalls,x,1.54,6.46,.075,.90,.10);
 put(scene,boxGeometry,blue,-11.2,2.27,5.23,3.65,.16,2.62);
 const title=put(scene,new PlaneGeometry(7.35,2.06),label('NAVIGATOR','FLAMINGO 1'),-3.5,2.46,6.48);title.castShadow=false;
 for(const x of [-6.9,-.16])put(scene,boxGeometry,fence,x,1.75,6.37,.11,3.49,.11);
 const entry=new Group();entry.position.set(-5.0,.50,6.25);scene.add(entry);
 const exit=new Group();exit.position.set(6.55,.52,6.24);scene.add(exit);
 for(const gate of [entry,exit]){
  for(const y of [.31,.92])put(gate,boxGeometry,fence,.02,y,0,2.03,.066,.076);
  for(let i=0;i<11;i++)put(gate,boxGeometry,fence,-.97+i*.195,.63,0,.039,.63,.046);
 }
 const trees=[];
 for(const [x,z,h] of [[-23,-11,7],[-17,-11,5],[-11,-13,6],[-7,-11,5],[-2,-13,7],[5,-12,6],[10,-13,7],[16,-11,6],[25,-10,7],[24,0,5],[25,7,6],[-26,2,8]])trees.push([x,z,h]);
 const treeMat=mat('#5d7f51'),bark=mat('#6b6053');
 const leaves=new SphereGeometry(1,11,7);
 for(let i=0;i<trees.length;i++){
  const [x,z,h]=trees[i];put(scene,poleGeometry,bark,x,h*.25,z,.28,h*.52,.28);
  const p=put(scene,leaves,treeMat,x,h*.66,z,h*.35,h*.43,h*.31);p.rotation.z=.15*Math.sin(i);
  put(scene,leaves,treeMat,x+h*.18,h*.51,z+.29,h*.23,h*.34,h*.25);
 }
 const rack=new Group(),disc=new Group();rack.add(disc);scene.add(rack);
 const circ=(r1,r2,h,m,x,y,z,n=48)=>put(disc,new CylinderGeometry(r1,r2,h,n),m,x,y,z);
 circ(2.15,1.85,.47,blue,0,.15,0);
 circ(4.58,3.92,1.05,turquoise,0,.72,0,64).castShadow=true;
 circ(4.62,4.62,.15,shine,0,1.25,0,64);
 circ(4.13,4.13,.15,navy,0,1.30,0,60);
 circ(2.06,2.15,.33,turquoise,0,1.46,0);
 circ(1.55,1.89,.38,shine,0,1.775,0);
 circ(1.34,1.45,.18,blue,0,2.04,0);
 const band=put(disc,new TorusGeometry(4.39,.052,7,88),shine,0,1.12,0);band.rotation.x=-Math.PI/2;
 const seatMats=[shell,saddle,blue,yellow,rubber];
 const seats=seatMats.map((m)=>new InstancedMesh(boxGeometry,m,40));
 const lamps=new InstancedMesh(new SphereGeometry(.091,9,6),yellow,40);
 const dummy=new Object3D();
 for(let i=0;i<40;i++){
  const a=i*TAU/40,c=Math.cos(a),s=Math.sin(a);
  const props=[[3.74,1.65,.40,.49,.43],[3.98,1.83,.37,.15,.42],[3.61,2.10,.28,.55,.41],[3.47,2.37,.21,.26,.30],[3.45,1.78,.15,.40,.25]];
  props.forEach(([r,y,w,h,d],j)=>{dummy.position.set(c*r,y,s*r);dummy.rotation.set(0,-a,0);dummy.scale.set(w,h,d);dummy.updateMatrix();seats[j].setMatrixAt(i,dummy.matrix);});
  dummy.position.set(c*4.47,.93,s*4.47);dummy.rotation.set(0,0,0);dummy.scale.set(1.15,1.08,1.15);dummy.updateMatrix();lamps.setMatrixAt(i,dummy.matrix);
 }
 seats.forEach(s=>{s.castShadow=true;s.receiveShadow=true;disc.add(s)});disc.add(lamps);
 const riders=new InstancedMesh(new SphereGeometry(.18,8,5),mat('#b78866',.86),40);
 for(let i=0;i<40;i++){const a=i*TAU/40;dummy.position.set(Math.cos(a)*3.98,2.19,Math.sin(a)*3.98);dummy.scale.set(.9,1.75,1);dummy.updateMatrix();riders.setMatrixAt(i,dummy.matrix);}
 riders.count=0;disc.add(riders);
 return {rack,disc,entry,exit,riders,seats:40};
}
function attach(canvas,onFail){
 let renderer;
 try{
  const context=canvas.getContext('webgl2',{alpha:false,antialias:true,powerPreference:'default'});
  if(!context)return false;
  renderer=new WebGLRenderer({canvas,context});renderer.outputColorSpace=SRGBColorSpace;
  renderer.setPixelRatio(Math.min(window.devicePixelRatio||1,1.35));
  renderer.toneMapping=ACESFilmicToneMapping;renderer.toneMappingExposure=1.20;
  renderer.shadowMap.enabled=true;renderer.shadowMap.type=PCFSoftShadowMap;
  const scene=new Scene();
  scene.background=new Color('#a7cbde');scene.fog=new Fog('#a7cbde',61,117);
  scene.add(new HemisphereLight('#d4ecff','#9b835d',2.12));
  const sun=new DirectionalLight('#fff0cd',2.6);sun.position.set(-20,33,20);sun.target.position.set(-1,0,0);sun.castShadow=true;
  Object.assign(sun.shadow.camera,{left:-27,right:27,top:22,bottom:-22,near:1,far:75});
  sun.shadow.mapSize.set(1024,1024);sun.shadow.normalBias=.068;sun.shadow.bias=-.00065;scene.add(sun,sun.target);
  const view=make(scene),camera=new PerspectiveCamera(41,1,.1,130);
  let yaw=.96,tilt=.34,near=false,dirty=true,last=0,w0=0,h0=0,prev='',d,dead=false,pose=null,frames=0,lastState,lastTimes;
  canvas.addEventListener('webglcontextlost',e=>{e.preventDefault();dead=true;renderer.dispose();onFail?.()},{once:true});
  function redraw(){dirty=true;if(lastState)draw(lastState,lastTimes,performance.now())}
  canvas.addEventListener('pointerdown',e=>{d=[e.pointerId,e.clientX,e.clientY];canvas.setPointerCapture(e.pointerId)});
  canvas.addEventListener('lostpointercapture',()=>{d=null});
  canvas.addEventListener('pointermove',e=>{if(d?.[0]!==e.pointerId||near)return;yaw+=(e.clientX-d[1])*.010;tilt=Math.max(.12,Math.min(1.04,tilt+(e.clientY-d[2])*.007));d=[e.pointerId,e.clientX,e.clientY];redraw()});
  canvas.addEventListener('keydown',e=>{if(near)return;const q={ArrowLeft:[-.14,0],ArrowRight:[.14,0],ArrowUp:[0,-.08],ArrowDown:[0,.08]}[e.key];if(!q)return;e.preventDefault();yaw+=q[0];tilt=Math.max(.12,Math.min(1.04,tilt+q[1]));redraw()});
  function draw(state,times,now=performance.now()){
   if(dead)return;lastState=state;lastTimes=times;
   const w=canvas.clientWidth,h=canvas.clientHeight;if(!w||!h)return;
   if(w!==w0||h!==h0){w0=w;h0=h;renderer.setSize(w,h,false);camera.aspect=w/h;camera.updateProjectionMatrix();dirty=true}
   const t=state.trains[0],sig=[t.b,t.p,t.load,state.gate,state.exitOpen,state.stop].join(':');
   if(!dirty&&(sig===prev||now-last<33))return;
   if(near){camera.position.set(-13.8,6.05,19.65);camera.lookAt(0,4.2,0)}
   else{const R=53;camera.position.set(Math.cos(yaw)*Math.cos(tilt)*R,4.8+Math.sin(tilt)*R,Math.sin(yaw)*Math.cos(tilt)*R);camera.lookAt(0,5.2,1)}
   pose=window.NavigatorRide.pose(t,times);
   view.rack.position.set(pose.x,pose.y+.23,0);view.rack.rotation.z=pose.tilt;
   view.disc.rotation.y=pose.spin;view.riders.count=t.load;
   view.entry.rotation.y=state.gate?-.96:0;view.exit.rotation.y=state.exitOpen?.96:0;
   renderer.render(scene,camera);dirty=false;prev=sig;last=now;frames++;
  }
  return {draw,reset:()=>{near=false;yaw=.96;tilt=.34;redraw()},platform:on=>{near=on;redraw()},status:()=>({frames,pose,seats:view.seats,triangles:renderer.info.render.triangles})};
 }catch(e){renderer?.dispose();console.warn('Navigator fell back to its diagram',e.message);return false}
}
export const NavigatorWorld={attach};
