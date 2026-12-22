'use strict';
const StealthView=(()=>{
 const data=typeof module==='undefined'?StealthData:require('./stealth-data');
 const {samples,length,start,travel,duration,station:site}=data;
 const detail=typeof module==='undefined'?StealthDetail:require('./stealth-detail');
 const COUNTDOWN=.9;
 const wrap=d=>((d%length)+length)%length;
 const mix=(a,b,t)=>a.map((x,i)=>x+(b[i]-x)*t);
 function at(d){
  d=wrap(d);let a=0,b=samples.length-1;
  while(b-a>1){const i=(a+b)>>1;if(samples[i][0]<=d)a=i;else b=i}
  const x=samples[a], y=samples[b], v=mix(x,y,(d-x[0])/(y[0]-x[0]));
  return {p:v.slice(1,4),u:v.slice(4,7),r:v.slice(7,10)};
 }
 const dot=(a,b)=>a.reduce((n,x,i)=>n+x*b[i],0);
 const sub=(a,b)=>a.map((x,i)=>x-b[i]),unit=a=>{const l=Math.hypot(...a);return a.map(x=>x/(l||1))};
 const add=(p,r,a,u=[0,0,0],b=0)=>p.map((x,i)=>x+r[i]*a+u[i]*b);
 function distAt(seconds){
  const i=Math.min(travel.length-1,Math.max(0,seconds/duration*(travel.length-1)));
  const j=Math.floor(i);return travel[j]+(travel[Math.min(j+1,travel.length-1)]-travel[j])*(i-j);
 }
 function signal(s){
  const t=s.trains.find(t=>t.b===1);
  if(s.stop)return {label:'Launch held',red:0,green:false,phase:'held'};
  if(!t)return {label:'Launch idle',red:0,green:false,phase:'idle'};
  if(t.p<COUNTDOWN)return {label:'Launch countdown',red:Math.min(5,1+Math.floor(t.p/COUNTDOWN*5)),green:false,phase:'countdown'};
  return {label:'Train launching',red:0,green:true,phase:'go'};
 }
 function pose(t,times,car=0){
  const adjusted=t.b===1?Math.max(0,(t.p-COUNTDOWN)/(times[1]-COUNTDOWN))*times[1]:t.p;
  const elapsed=t.b>0?times.slice(0,t.b).reduce((a,b)=>a+b,0)+adjusted:0;
  const total=times.reduce((a,b)=>a+b,0);
  const active=start+distAt(elapsed/total*duration)-car*3.18;
  const {p,u,r}=at(active);
  const f=unit(sub(at(active+.45).p,at(active-.45).p));
  return {p,u,r,f,s:active};
 }
 function frontSeat(train,times,side=1){
  const sample=pose(train,times),look=at(sample.s+1.65);
  const ahead=unit(sub(look.p,sample.p));
  const primary=mix(sample.f,ahead,.32);
  const f=unit(primary.map((x,i)=>x-.15*sample.u[i]));
  const alignment=sample.u[0]*f[0]+sample.u[1]*f[1]+sample.u[2]*f[2];
  const u=unit(sample.u.map((x,i)=>x-f[i]*alignment));
  const eye=add(add(sample.p,sample.f,.56),sample.r,side<0?-.34:.34,sample.u,1.62);
  return {eye,f,u};
 }
 let attached;
 function attach(canvas){
  if(attached)return attached;
  const ctx=canvas.getContext('2d',{alpha:false});
  const bg=document.createElement('canvas'),op=bg.getContext('2d',{alpha:false});
  let view='orbit', yaw=.49,pitch=.62,drag=null,dirty=true,pr=null,scale=1,dw=0,dh=0,last=0,sig='';
  function reset(){view='orbit';yaw=.49;pitch=.62;dirty=true}
  function station(){view='station';yaw=.48;pitch=.65;dirty=true}
  function launch(){view='launch';yaw=0;pitch=0;dirty=true}
  const steer=(a,b)=>{yaw+=a;pitch=view==='launch'?Math.max(-.36,Math.min(.54,pitch+b)):Math.max(.16,Math.min(1.28,pitch+b));dirty=true};
  canvas.addEventListener('pointerdown',e=>{drag=[e.pointerId,e.clientX,e.clientY];canvas.setPointerCapture(e.pointerId)});
  canvas.addEventListener('pointermove',e=>{if(drag?.[0]!==e.pointerId)return;steer((e.clientX-drag[1])*.009,(e.clientY-drag[2])*.007);drag=[e.pointerId,e.clientX,e.clientY]});
  canvas.addEventListener('lostpointercapture',()=>{drag=null});
  canvas.addEventListener('keydown',e=>{const step={ArrowLeft:[-.12,0],ArrowRight:[.12,0],ArrowUp:[0,-.09],ArrowDown:[0,.09]}[e.key];if(step){e.preventDefault();steer(...step)}});
  const rgba=(ctx,p,c,s)=>{ctx.beginPath();p.forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));ctx.closePath();ctx.fillStyle=c;ctx.fill();if(s){ctx.strokeStyle=s;ctx.lineWidth=.85;ctx.stroke()}};
  const line=(ctx,a,b,c,l)=>{ctx.beginPath();ctx.moveTo(...a.slice(0,2));ctx.lineTo(...b.slice(0,2));ctx.lineWidth=l;ctx.strokeStyle=c;ctx.stroke()};
  function build(w,h,dpr){
   bg.width=Math.round(w*dpr);bg.height=Math.round(h*dpr);
   op.setTransform(dpr,0,0,dpr,0,0);
   const g=op.createLinearGradient(0,0,0,h);g.addColorStop(0,'#233950');g.addColorStop(1,'#10242f');op.fillStyle=g;op.fillRect(0,0,w,h);
   const y=Math.cos(yaw), ys=Math.sin(yaw), p=Math.cos(pitch),ps=Math.sin(pitch);
   const orbit=view==='orbit', fp=view==='launch';scale=orbit?Math.min(w/179,h/94):Math.min(w/60,h/38);
   const X=orbit?76:111,Y=orbit?-2:4,Z=orbit?23:4;
   const eye=[108.60,11.05,4.81],focal=Math.min(w,h)*.94;
   const heading=Math.PI+yaw*.6,look=.10-pitch*.72;
   const f=[Math.cos(heading)*Math.cos(look),Math.sin(heading)*Math.cos(look),Math.sin(look)];
   const right=[Math.sin(heading),-Math.cos(heading),0], up=[-Math.cos(heading)*Math.sin(look),-Math.sin(heading)*Math.sin(look),Math.cos(look)];
   pr=fp?([x,y,z])=>{
    const q=[x-eye[0],y-eye[1],z-eye[2]], dep=dot(q,f);
    const inv=focal/Math.max(dep,.5);return [w*.52+dot(q,right)*inv,h*.52-dot(q,up)*inv,-dep,dep>.48];
   }:([x,yy,z])=>{const dx=x-X,dy=yy-Y,dz=z-Z;const xx=y*dx-ys*dy,far=ys*dx+y*dy;return [w*.50+xx*scale,h*.54+(-dz*p+far*ps)*scale,-far*p-dz*ps,true]};
   const plane=(pts,z,c,stroke)=>{const pp=pts.map(([x,y])=>pr([x,y,z]));if(pp.every(v=>v[3]))rgba(op,pp,c,stroke)};
   if(fp){op.fillStyle='#2e423e';op.fillRect(0,h*.59,w,h*.41)}else plane([[-17,-32],[178,-32],[178,24],[-17,24]],-.25,'#2e423e','#436152');
   plane(site.plaza,0,'#4c5252','#5b6056');
   const faces=[];
   function building(pts,z,roof,c1,c2){
    const low=pts.map(([x,y])=>pr([x,y,z])),up=pts.map(([x,y])=>pr([x,y,roof]));
    for(let i=0;i<pts.length;i++){let j=(i+1)%pts.length;const face=[low[i],low[j],up[j],up[i]];faces.push([face,i%2?c1:c2])}
    faces.push([up,'#777467']);
   }
   building(site.photoShop,0,3,'#9a7655','#815f4b');
   const jobs=[];
   function seg(a,b,c,l){let x=pr(a),y=pr(b);if(!x[3]||!y[3])return;jobs.push({a:x,b:y,d:(x[2]+y[2])*.5,c,w:l})}
   function face(q,c){if(q.some(v=>!v[3]))return;jobs.push({q,c,d:q.reduce((n,x)=>n+x[2],0)/q.length})}
   for(const [q,c] of faces)face(q,c);
   for(const [q,c] of detail.faces)face(q.map(pr),c);
   for(const [pp,r,c] of detail.lines)for(let i=1;i<pp.length;i++)seg(pp[i-1],pp[i],c,Math.max(.65,scale*r*1.75));
   face(site.innerDeck.map(([x,y])=>pr([x,y,2.36])),'#777d79');
   face(site.outerDeck.map(([x,y])=>pr([x,y,2.36])),'#5c6c69');
   const stairs=site.stairs;
   for(let i=0;i<11;i++){
    const a=mix(stairs[3],stairs[0],i/10),b=mix(stairs[2],stairs[1],i/10);seg([...a,.2+i*.205],[...b,.2+i*.205],'#a1a496',Math.max(1,scale*.11));
   }
   function fences(pts,z,col,height=.95){
    for(let i=0;i<pts.length-1;i++){
     const a=pts[i],b=pts[i+1];const N=Math.ceil(Math.hypot(b[0]-a[0],b[1]-a[1])/1.9);
     seg([...a,z+height],[...b,z+height],col,.93);seg([...a,z+.38],[...b,z+.38],col,.65);
     for(let k=0;k<=N;k++){const q=mix(a,b,k/N);seg([...q,z],[...q,z+height],col,.88)}
    }
   }
   fences(site.queue,.05,'#ab9a7e');fences(site.fence,0,'#7b9b88',1.35);
   for(const [pts,r,c] of data.staticLines)for(let i=1;i<pts.length;i++)seg(pts[i-1],pts[i],c,Math.max(.65,scale*r*1.85));
   let prev;
   for(let i=0;i<samples.length;i+=2){
    const v=samples[i],pos=v.slice(1,4),u=v.slice(4,7),r=v.slice(7,10), depth=.92-.71*Math.max(0,Math.min(1,(pos[0]-106)/13));
    const section=[add(pos,r,-.55),add(pos,r,.55),add(pos,r,-.49,u,-depth),add(pos,r,.49,u,-depth)];
    const dark=pos[2]>27?'#95aeb6':pos[2]>19?'#557f90':'#324d64';
    if(prev){for(let k=0;k<4;k++)seg(prev[k],section[k],k<2?'#d0dae1':dark,k<2?1.15:.82);if(i%4===0){seg(section[0],section[1],'#8ca0aa',.7);if(depth>.31){seg(prev[0],section[2],dark,.68);seg(prev[1],section[3],dark,.68)}}}
    if(i%6===0&&((pos[1]>9&&pos[0]>49&&pos[0]<104)||(pos[1]<-9&&pos[0]>73&&pos[0]<115)))seg(add(pos,r,-.11),add(pos,r,.11),'#c28b57',.9);
    prev=section;
   }
   jobs.sort((a,b)=>a.d-b.d);op.lineCap='round';
   for(const j of jobs)if(j.q)rgba(op,j.q,j.c);else line(op,j.a,j.b,j.c,j.w);
   op.font='600 11px system-ui';op.fillStyle='#e6edf0';op.fillText(orbit?'STEALTH  /  FULL CIRCUIT':fp?'STEALTH  /  LAUNCH VIEW':'STEALTH  /  STATION & QUEUE',11,19);
  }
  function draw(s,times,now=performance.now()){
   const w=canvas.clientWidth,h=canvas.clientHeight;
   if(!w||!h||(!dirty&&now-last<33))return;
   const dpr=Math.min(1.5,window.devicePixelRatio||1);
   const key=s.trains.map(t=>[t.b,t.p,t.load].join(':')).join()+' '+s.gate+' '+s.exitOpen+' '+s.locked;
   if(dirty||w!==dw||h!==dh){
    canvas.width=Math.round(w*dpr);canvas.height=Math.round(h*dpr);ctx.setTransform(dpr,0,0,dpr,0,0);
    build(w,h,dpr);dw=w;dh=h;dirty=false;
   }else if(sig===key)return;
   last=now;sig=key;ctx.drawImage(bg,0,0,w,h);
   if(view!=='launch')for(const [x,g,z] of [[110.4,s.gate,10.08],[117.3,s.exitOpen,12.14]]){
    for(const dx of [0,1.45,2.90,4.35])line(ctx,pr([x+dx,z,3.16]),pr([x+dx+(g?.15:.99),z+(g?-1.03:0),3.16]),g?'#9bb78f':'#e0ac69',1.55);
   }
   const cars=[];
   for(const t of s.trains)for(let i=0;i<5;i++){const v=pose(t,times,i);const sp=pr(v.p);if(sp[3])cars.push({...v,n:i,t,d:sp[2]})}
   cars.sort((a,b)=>a.d-b.d);
   for(const {p,u,r,f,n,t} of cars){
    const q=(x,y,z)=>pr(add(add(p,f,x),r,y,u,z));
    const top=[q(-1.18,-.68,.79),q(1.18,-.68,.79),q(1.18,.68,.79),q(-1.18,.68,.79)];
    if(top.some(v=>!v[3]))continue;
    rgba(ctx,[q(-1.18,-.68,.28),q(1.18,-.68,.28),top[1],top[0]],'#ac2e2d');rgba(ctx,[q(-1.18,.68,.28),q(1.18,.68,.28),top[2],top[3]],'#bc3430');
    rgba(ctx,top,'#df473c','#f58a62');
    if(view==='station'||view==='launch')for(let i=0;i<4;i++){
     const x=(i<2?.54:-.51),y=i%2?.36:-.36;const p=q(x,y,1.28);
     line(ctx,q(x-.13,y-.17,1.11),q(x-.13,y+.17,1.11),'#252128',Math.max(1,scale*.1));
     if(n*4+i<t.load){ctx.beginPath();ctx.arc(p[0],p[1],Math.max(1.0,scale*.12),0,Math.PI*2);ctx.fillStyle='#ecd0a7';ctx.fill()}
     if(t.b!==0||s.locked)line(ctx,q(x-.03,y-.17,1.11),q(x+.21,y+.17,1.01),'#aeb6ba',1);
    }
   }
   const lamp=signal(s);const active=detail.heads.filter(([i,g])=>g?lamp.green:i<=lamp.red);
   if(view==='launch'||(view==='station'&&Math.cos(yaw)>.22))for(const [i,g,head] of active){
    const [x,y,z,ok]=pr(head);if(!ok)continue;
    const r=view==='launch'?Math.min(8,220/Math.max(-z,1)):Math.min(4,scale*.14);
    ctx.beginPath();ctx.arc(x,y,r,0,Math.PI*2);ctx.fillStyle=g?'#77efa2':'#fd6456';ctx.fill();
   }
  }
  return attached={draw,reset,station,launch};
 }
 return {attach,at,pose,frontSeat,signal,data,detail};
})();
if(typeof module!=='undefined')module.exports=StealthView;
else window.StealthView=StealthView;
