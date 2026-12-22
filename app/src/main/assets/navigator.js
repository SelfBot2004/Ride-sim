'use strict';
const NavigatorRide=(()=>{
 const radius=19.1,angle=1.02,twopi=2*Math.PI;
 const ease=x=>{x=Math.max(0,Math.min(1,x));return x*x*(3-2*x)};
 function track(a){return {x:radius*Math.sin(a),y:1.03+radius*(1-Math.cos(a)),tilt:a}}
 function pose(train,times){
  if(!train||train.b===0)return {...track(0),spin:0,elapsed:0};
  const end=times.slice(1).reduce((s,v)=>s+v,0);
  const t=Math.min(end,times.slice(1,train.b).reduce((s,v)=>s+v,0)+train.p);
  const gain=ease(t/25)*ease((end-t)/24);
  const a=angle*.96*gain*Math.sin(t*twopi/8.9);
  // 16 whole turns in the illustrative two-minute cycle, eased near docking.
  const ramp=Math.min(16,end*.2), integral=u=>u**3-.5*u**4;
  const area=t<ramp?ramp*integral(t/ramp):t>end-ramp?end-ramp-ramp*integral((end-t)/ramp):t-ramp*.5;
  const spin=twopi*16*area/(end-ramp);
  return {...track(a),spin,elapsed:t};
 }
 function diagram(canvas){
  const c=canvas.getContext('2d');let prev='';
  return {draw(state,times){
   if(!c)return;const t=state.trains[0],p=pose(t,times),w=canvas.clientWidth,h=canvas.clientHeight;if(!w||!h)return;
   const key=[w,h,t.b,t.p,t.load,state.stop].join(':');if(key===prev)return;prev=key;
   canvas.width=w*2;canvas.height=h*2;c.setTransform(2,0,0,2,0,0);
   const sky=c.createLinearGradient(0,0,0,h);sky.addColorStop(0,'#70a7c6');sky.addColorStop(1,'#dae5e2');c.fillStyle=sky;c.fillRect(0,0,w,h);
   const scale=Math.min(w/42,h/25),X=x=>w*.5+x*scale,Y=y=>h*.80-y*scale;
   c.fillStyle='#879080';c.fillRect(0,Y(0),w,h);
   c.strokeStyle='#b6c4c8';c.lineWidth=3;
   for(let i=-4;i<=4;i++){const a=i*angle/4,q=track(a);c.beginPath();c.moveTo(X(q.x),Y(q.y));c.lineTo(X(q.x*1.1),Y(.1));c.lineTo(X(q.x*.82),Y(.1));c.stroke();}
   c.strokeStyle='#183f64';c.lineWidth=4;c.beginPath();
   for(let i=0;i<=90;i++){const q=track((i/90*2-1)*angle);if(i)c.lineTo(X(q.x),Y(q.y));else c.moveTo(X(q.x),Y(q.y))}
   c.stroke();c.save();c.translate(X(p.x),Y(p.y+.95));c.rotate(-p.tilt);
   c.fillStyle='#267b93';c.beginPath();c.ellipse(0,0,scale*4.4,scale*1.11,0,0,twopi);c.fill();
   for(let i=0;i<40;i++){const a=i*twopi/40+p.spin;if(Math.sin(a)<-.12)continue;c.fillStyle='#eacb4b';c.beginPath();c.arc(Math.cos(a)*scale*4.05,Math.sin(a)*scale*.83,1.6,0,twopi);c.fill()}
   c.restore();c.fillStyle='#253e49';c.font='bold 13px system-ui';c.fillText('NAVIGATOR · SIDE VIEW',12,23);
  }};
 }
 return {radius,angle,track,pose,diagram};
})();
if(typeof module!=='undefined')module.exports=NavigatorRide;
else window.NavigatorRide=NavigatorRide;
