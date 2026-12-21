'use strict';
const MumboView=(()=>{
 // Original interpretive 3D diagram, not surveyed track. [x,height,z,bank-degrees].
 // Feature order follows the Flamingo Land installation; projection/profile not to scale.
 // Plan trace: © OpenStreetMap contributors (ODbL), see docs/mumbo-osm-plan.json.
 // Heights, roll angles and drop interpolation remain estimates.
 const sections=[
  [[19.5,2.8,10.0,0],[21.22,2.8,12.03,0],[22.47,2.8,13.38,0],[23.69,2.8,14.86,0]],
  [[23.69,2.8,14.86,0],[23.98,2.8,15.71,0],[23.81,2.8,16.57,0],[23.2,2.8,17.51,0],[20.68,3,19.89,0],[18.2,3,21.03,0],[15.69,3.2,20.74,0],[11.81,4.6,16.97,0],[-11.85,28,-12.88,0],[-12.97,29.7,-16.17,0],[-13.5,29.7,-18.53,8],[-14.91,29.7,-20.29,15],[-16.67,29.7,-21.35,15],[-18.03,29.7,-21.35,6]],
  [[-18.03,29.7,-21.35,6],[-17.540000000000003,28.2,-20.69,0],[-16.43,23,-20.55,0],[-15.430000000000001,17,-20.450000000000003,0],[-16.03,11,-19.05,0],[-19.56,7,-19.7,0],[-17.09,5.4,-14.11,0],[-14.56,3.5,-11.23,6],[-9.85,4.4,-5.4,30],[0.62,11,6.15,38],[1.63,13,7.26,10],[2.98,14,7.91,0]],
  [[2.98,14,7.91,0],[5.46,14.2,7.96,-32],[7.75,14,7.26,-45],[8.87,13.4,5.85,-32],[8.81,13,4.55,-16],[5.92,12.8,1.55,2],[-2.78,15,-7.81,60],[-4.43,16,-8.76,110],[-6.44,16,-8.58,160],[-8.14,15,-6.7,202],[-7.56,13,-4.81,247],[-4.31,8.5,-1.1,305],[0.74,6.4,4.85,342],[2.21,6.8,6.14,358],[4.63,8.5,6.44,366],[6.63,10,5.31,374],[6.87,10.6,4.2,372],[4.63,11,1.37,365],[-5.48,12.5,-7.11,360]],
  [[-5.48,12.5,-7.11,360],[-11.68,13,-10.85,360],[-14.99,14,-14.71,362],[-16.23,14.2,-16.83,364],[-16.65,14,-18.12,360],[-16.28,13.8,-18.9,360],[-15.5,13.3,-18.66,360],[-12.28,12,-16.55,383],[-7.27,11,-11.77,440],[15.99,10,12.59,705],[18.37,8,14.89,720],[19.02,6,16.31,730],[18.78,5.5,17.88,742],[17.96,5,19.22,748],[16.81,4.4,19.4,738],[15.61,4,18.75,730],[12.4,3.8,16.55,726]],
  [[12.4,3.8,16.55,726],[4.22,3.5,8.64,720],[-10.63,3.5,-7.31,720],[-19.59,3.5,-16.96,720],[-19.77,3.5,-17.71,720],[-19.08,3.5,-19.12,720],[-17.36,3.4,-20.55,720],[-16.41,3,-20.55,720],[-13.99,3,-19.95,720],[-8.85,2.8,-16.88,720],[6.88,2.8,-2.41,720],[19.5,2.8,10,720]]
 ];
 const colors={steel:'#283038',edge:'#a4a9a6',orange:'#df8a43',wood:'#536655'};
 const lerp=(a,b,u)=>a+(b-a)*u, len=v=>Math.hypot(...v), mix=(a,b,u)=>a.map((x,i)=>lerp(x,b[i],u));
 const sub=(a,b)=>a.map((x,i)=>x-b[i]), add=(a,b)=>a.map((x,i)=>x+b[i]), mul=(a,f)=>a.map(x=>x*f), norm=a=>mul(a,1/(len(a)||1));
 const cross=([x,y,z],[a,b,c])=>[y*c-z*b,z*a-x*c,x*b-y*a];
 function spline(a,b,c,d,t){return b.map((h,i)=>.5*((2*h)+(-a[i]+c[i])*t+(2*a[i]-5*h+4*c[i]-d[i])*t*t+(-a[i]+3*h-3*c[i]+d[i])*t*t*t))}
 const flatten=sections.flatMap((s,i)=>i?s.slice(1):s);
 const paths=sections.map((section,si)=>{
  const points=[];let start=sections.slice(0,si).reduce((n,s)=>n+s.length-1,0);
  for(let i=0;i<section.length-1;i++){
   const j=start+i, a=flatten[j-1]||flatten.at(-2).map((v,k)=>k===3?v-720:v),b=section[i],c=section[i+1],d=flatten[j+2]||flatten[1].map((v,k)=>k===3?v+720:v);
   for(let k=0;k<7;k++)points.push(spline(a,b,c,d,k/7));
  }
  points.push(section.at(-1));
  const distances=[0];
  for(let i=1;i<points.length;i++)distances.push(distances[i-1]+len(sub(points[i].slice(0,3),points[i-1].slice(0,3))));
  return {points,distances,length:distances.at(-1)};
 });
 function sampled({points,distances,length},u){
  const d=Math.max(0,Math.min(1,u))*length;let i=1;
  while(i<distances.length-1&&distances[i]<d)i++;
  const p=mix(points[i-1],points[i],(d-distances[i-1])/(distances[i]-distances[i-1]));
  const f=norm(sub(points[i].slice(0,3),points[i-1].slice(0,3))),r=norm(cross(f,[0,1,0])),v=norm(cross(r,f)),b=p[3]*Math.PI/180;
  return {p:p.slice(0,3),f,r:add(mul(r,Math.cos(b)),mul(v,Math.sin(b))),v:add(mul(v,Math.cos(b)),mul(r,-Math.sin(b)))};
 }
 const geometry=[];
 // Low-poly profile reduced from Poly Haven / Jorge Camacho's CC0 pipe01.
 const pipeProfile=[[0,.104],[.027,.104],[.075,.062],[.925,.062],[.973,.104],[1,.104]];
 function flangedPipe(a,b,size){
  const f=norm(sub(b,a)),r=norm(cross(f,Math.abs(f[1])>.9?[1,0,0]:[0,1,0])),v=cross(r,f);
  const rings=pipeProfile.map(([at,radius])=>Array.from({length:6},(_,i)=>{
   const theta=i*Math.PI/3;
   return add(mix(a,b,at),add(mul(r,Math.cos(theta)*radius*size),mul(v,Math.sin(theta)*radius*size)));
  }));
  for(let j=1;j<rings.length;j++)for(let i=0;i<6;i++){
   const n=(i+1)%6;geometry.push({face:[rings[j-1][i],rings[j-1][n],rings[j][n],rings[j][i]],color:['#a8562a','#d07838','#e59851','#f1a862','#d98342','#b56934'][i]});
  }
 }
 const line=(a,b,color,width)=>geometry.push({a,b,color,width});
 for(const [k,path] of paths.entries()){
  let prev;const steps=Math.ceil(path.length/1.5);
  for(let i=0;i<=steps;i++){
   const t=sampled(path,i/steps),a=add(t.p,mul(t.r,-.82)),b=add(t.p,mul(t.r,.82));
   if(prev){line(prev.a,a,colors.steel,3);line(prev.b,b,colors.edge,2);line(prev.p,t.p,colors.steel,4)}
   if(i%2===0)line(a,b,colors.edge,1.25);
   if(i%12===0&&i>0&&t.p[1]>4&&(k===1||k===2||k===3||k===4)){
    const [x,y,z]=t.p, foot=[x,-1,z-3];flangedPipe(foot,[x,y-.6,z],2.9);
    if(i%24===0)line([x+4,-1,z+3],[x,y-.6,z],colors.orange,2);
   }
   prev={a,b,p:t.p};
  }
 }
 let mount;
 function attach(canvas){
  if(mount)return mount;
  const ctx=canvas.getContext('2d',{alpha:false});let yaw,pitch,focus,drag,last=null,lastDraw=0,dirty=true;
  function reset(){yaw=-.65;pitch=.52;focus=null;dirty=true}
  const depot=sampled(paths[0],.47);
  function station(){yaw=-.38;pitch=.34;focus=depot.p;dirty=true}
  reset();
  canvas.addEventListener('pointerdown',e=>{drag=[e.pointerId,e.clientX,e.clientY];canvas.setPointerCapture(e.pointerId)});
  canvas.addEventListener('pointermove',e=>{if(drag?.[0]!==e.pointerId)return;yaw+=(e.clientX-drag[1])*.011;pitch=Math.max(.1,Math.min(1.2,pitch+(e.clientY-drag[2])*.008));drag=[e.pointerId,e.clientX,e.clientY];dirty=true});
  canvas.addEventListener('lostpointercapture',()=>{drag=null});
  canvas.addEventListener('keydown',e=>{const moves={ArrowLeft:[-.12,0],ArrowRight:[.12,0],ArrowUp:[0,.09],ArrowDown:[0,-.09]};const m=moves[e.key];if(!m)return;e.preventDefault();yaw+=m[0];pitch=Math.max(.1,Math.min(1.2,pitch+m[1]));dirty=true});
  function draw(s,times,now=performance.now()){
   if(!ctx||(!dirty&&now-lastDraw<32))return;
   const sig=s.trains.map(t=>t.b+':'+t.p+':'+t.load).join(',')+' '+s.gate+' '+s.locked+' '+s.exitOpen; const w=canvas.clientWidth,h=canvas.clientHeight;
   if(!w||!h)return;if(!dirty&&last===sig+' '+w+' '+h)return;
   last=sig+' '+w+' '+h;lastDraw=now;dirty=false;
   const dpr=Math.min(1.5,devicePixelRatio||1),bw=Math.round(w*dpr),bh=Math.round(h*dpr);
   if(canvas.width!==bw||canvas.height!==bh){canvas.width=bw;canvas.height=bh}
   ctx.setTransform(dpr,0,0,dpr,0,0);
   const sky=ctx.createLinearGradient(0,0,0,h);sky.addColorStop(0,'#253d45');sky.addColorStop(1,'#10252a');ctx.fillStyle=sky;ctx.fillRect(0,0,w,h);
   const scale=focus?Math.min(w/23,h/14):Math.min(w/69,h/56),cy=Math.cos(yaw),sy=Math.sin(yaw),cp=Math.cos(pitch),sp=Math.sin(pitch);
   function pr([x,y,z]){if(focus){x-=focus[0];y-=focus[1]+1;z-=focus[2]}else y-=11;const X=cy*x-sy*z,Z=sy*x+cy*z;return [w*.5+X*scale,h*.53+(-y*cp+Z*sp)*scale,y*sp+Z*cp]}
   function poly(pts,fill,stroke){ctx.beginPath();pts.forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));ctx.closePath();ctx.fillStyle=fill;ctx.fill();if(stroke){ctx.strokeStyle=stroke;ctx.lineWidth=1;ctx.stroke()}}
   const segment=(a,b,color,width)=>{ctx.beginPath();ctx.moveTo(a[0],a[1]);ctx.lineTo(b[0],b[1]);ctx.lineWidth=width;ctx.strokeStyle=color;ctx.stroke()};
   poly([[-25,-1,-28],[28,-1,-28],[28,-1,27],[-25,-1,27]].map(pr),'#384e46','#526455');
   for(let x=-24;x<=24;x+=8)segment(pr([x,-.96,-24]),pr([x,-.96,24]),'#4a5f53',.7);
   for(let z=-24;z<=24;z+=8)segment(pr([-25,-.96,z]),pr([28,-.96,z]),'#4a5f53',.7);
   const corner=(f,r,y)=>pr(add(depot.p,add(mul(depot.f,f),add(mul(depot.r,r),[0,y,0]))));
   poly([corner(-4,-3,-.25),corner(4,-3,-.25),corner(4,3,-.25),corner(-4,3,-.25)],colors.wood,'#b5ac86');
   for(const r of [-3.1,3.1]){
    segment(corner(-4,r,1.15),corner(4,r,1.15),'#a48a60',2.8);
    segment(corner(-4,r,.47),corner(4,r,.47),'#7e694d',2);
    for(let f=-4;f<=4;f+=1.6)segment(corner(f,r,0),corner(f,r,1.2),'#887052',2.6);
   }
   // Queue-side timber pen and shelter, inferred from visitor photographs.
   poly([corner(-6,-7,-.31),corner(5,-7,-.31),corner(5,-3.3,-.31),corner(-6,-3.3,-.31)],'#655c47','#a29673');
   for(const r of [-7,-5.2,-3.35]){
    for(let f=-6;f<=4;f+=2)segment(corner(f,r,-.3),corner(f,r,.76),'#9c8055',2);
    segment(corner(-6,r,.72),corner(4,r,.72),'#765a39',2.6);
    segment(corner(-6,r,.23),corner(4,r,.23),'#8e714a',1.8);
   }
   const jobs=geometry.map(g=>{
    if(g.face){const pts=g.face.map(pr);return {pts,c:g.color,d:pts.reduce((n,p)=>n+p[2],0)/4,bare:true}}
    const a=pr(g.a),b=pr(g.b);return {a,b,d:(a[2]+b[2])/2,c:g.color,w:g.width};
   });
   const face=(pts,c,bare=true)=>jobs.push({pts,c,bare,d:pts.reduce((n,p)=>n+p[2],0)/pts.length});
   const rail=(a,b,c,w)=>jobs.push({a,b,c,w,d:(a[2]+b[2])/2});
   for(const f of [-5,3])for(const r of [-6.8,-4])rail(corner(f,r,-.2),corner(f,r,2.65),'#62482d',2.6);
   face([corner(-5.4,-7.2,2.6),corner(3.4,-7.2,2.6),corner(3.4,-5.4,3.55),corner(-5.4,-5.4,3.55)],'#a18953');
   face([corner(-5.4,-5.4,3.55),corner(3.4,-5.4,3.55),corner(3.4,-3.65,2.6),corner(-5.4,-3.65,2.6)],'#8b7446');
   for(const [side,open] of [[-1,s.gate],[1,s.exitOpen]]){
    const near=side*1.65, far=side*(open?2.32:1.65);
    rail(corner(.2,near,.6),corner(open?.2:1.3,far,.6),open?'#a8b18e':'#d49745',2.1);
    rail(corner(.2,near,1.04),corner(open?.2:1.3,far,1.04),open?'#a8b18e':'#d49745',2.1);
   }
   for(const t of s.trains){
    const u=t.b===0?.47:Math.min(1,t.p/times[t.b]), {p,f,r,v}=sampled(paths[t.b],t.b===2?u*u:u);
    const corner=(x,y,z)=>pr(add(p,add(mul(f,x),add(mul(v,y),mul(r,z)))));
    const p0=corner(-1.8,.42,-1.04),p1=corner(1.8,.42,-1.04),p2=corner(1.8,.42,1.04),p3=corner(-1.8,.42,1.04);
    const q0=corner(-1.8,1.65,-1.04),q1=corner(1.8,1.65,-1.04),q2=corner(1.8,1.65,1.04),q3=corner(-1.8,1.65,1.04);
    const car=t.id?'#d47431':'#ee983f';
    face([p0,p1,q1,q0],'#302622');face([p1,p2,q2,q1],car);face([p2,p3,q3,q2],'#302622');face([p3,p0,q0,q3],car);face([q0,q1,q2,q3],'#332d2a');
    for(const z of [-1.05,1.05])face([corner(-1.65,.55,z),corner(-.4,1.24,z),corner(-.72,.91,z),corner(.45,1.31,z),corner(1.5,.56,z)],'#dd722a');
    let seat=0;
    for(const x of [-.8,.8])for(const z of [-.49,.49]){
     face([corner(x-.29,1.53,z-.32),corner(x-.29,2.09,z-.32),corner(x-.29,2.09,z+.32),corner(x-.29,1.53,z+.32)],'#102027');
     if(seat++<t.load){const pt=corner(x+.08,2.07,z);jobs.push({seat:pt,c:'#e3b392',d:pt[2]+.01})}
     const down=t.b!==0||s.locked;
     rail(corner(x-.25,2.02,z-.19),corner(x+(down?.32:.02),down?1.73:2.42,z-.19),'#f49236',2);
     rail(corner(x-.25,2.02,z+.19),corner(x+(down?.32:.02),down?1.73:2.42,z+.19),'#f49236',2);
    }
   }
   jobs.sort((a,b)=>a.d-b.d);ctx.lineCap='round';
   for(const g of jobs)if(g.pts)poly(g.pts,g.c,g.bare?null:'#3a392d');else if(g.seat){ctx.fillStyle=g.c;ctx.beginPath();ctx.arc(g.seat[0],g.seat[1],Math.max(1.1,scale*.24),0,6.284);ctx.fill()}else segment(g.a,g.b,g.c,g.w);
   ctx.font='600 11px system-ui';ctx.fillStyle='#eff4e7';ctx.fillText(focus?'MUMBO JUMBO  /  STATION':'MUMBO JUMBO  /  3D TRACK VIEW',10,20);
  }
  return mount={draw,reset,station};
 }
 return {attach,sections,paths,sampled};
})();
if(typeof module!=='undefined')module.exports=MumboView;
