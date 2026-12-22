const assert=require('node:assert/strict'),g=require('./app/src/main/assets/engine');
for(const mode of ['practice','peak']){
 const s=g.create(mode),b=s.trains[0];
 assert(!g.act(s,'dispatch'));assert(g.act(s,'restraints'));assert(g.act(s,'gates'));
 assert(!g.act(s,'restraints'));assert(!g.act(s,'dispatch'));
 for(let i=0;i<205;i++)g.tick(s,.025);
 assert.equal(b.load,24);
 assert(g.act(s,'gates'));assert(g.act(s,'restraints'));assert(g.act(s,'dispatch'));
 assert(g.act(s,'emergency'));const snap=JSON.stringify(s);g.tick(s,.1);assert.equal(JSON.stringify(s),snap);assert(!g.act(s,'gates'));assert(g.act(s,'emergency'));
 for(let i=0;i<7000&&s.riders<g.goal&&!s.ended;i++){
  const a=g.next(s)[0];if(a)assert(g.act(s,a));g.tick(s,.025);
  assert.equal(new Set(s.trains.map(t=>t.b)).size,2);
 }
 assert(s.riders>=g.goal,mode);assert.deepEqual(g.restore(JSON.stringify(s)),s);
 if(mode==='peak'){while(!s.ended)g.tick(s,.1);assert.equal(s.time,150);assert.equal(g.next(s)[0],null);}
 console.log(mode,s.riders,'riders served; interlocks and save round-trip passed.');
}
assert.equal(g.restore('{"trains":[null,null]}'),null);

const mumbo=g.forRide('mumbo'), view=require('./app/src/main/assets/mumbo');
assert.equal(mumbo.blocks.length,view.paths.length);
const tip=view.sections[2].slice(0,3);
assert(tip[0][1]>tip[1][1]&&tip[1][1]>tip[2][1]);
assert(Math.max(...view.sections.flat().map(p=>p[1]))>=29);
for(const [i,path] of view.paths.entries()){
 assert(path.length>0); const end=view.sampled(path,1), start=view.sampled(view.paths[(i+1)%view.paths.length],0);
 assert.deepEqual(end.p,start.p);
 for(let j=0;j<=20;j++)assert(Object.values(view.sampled(path,j/20)).flat().every(Number.isFinite));
}
for(const mode of ['practice','peak']){
 const s=mumbo.create(mode);
 for(let i=0;i<7000&&s.riders<mumbo.goal&&!s.ended;i++){
  const a=mumbo.next(s)[0];if(a)assert(mumbo.act(s,a));mumbo.tick(s,.025);
  assert.equal(new Set(s.trains.map(t=>t.b)).size,s.trains.length);
  assert(s.trains.every(t=>t.load<=4));
 }
 assert(s.riders>=mumbo.goal,mode+': '+s.riders+' riders');
 assert.deepEqual(mumbo.restore(JSON.stringify(s)),s);
 assert.equal(mumbo.restore('not json'),null);
 console.log('Mumbo Jumbo',mode,s.riders,'riders served');
}

const operator=mumbo.create('operator');
assert.equal(mumbo.duration(operator),210);
assert(!mumbo.act(operator,'dispatch'));
assert.equal(operator.prevented,1);
let sawReseat=false,sawExitWait=false,lastRiders=0;
for(let i=0;i<9000&&!operator.ended;i++){
 const station=mumbo.station(operator);
 const [action]=mumbo.next(operator);
 if(station?.returning&&!operator.locked&&!operator.exitOpen){
  const riders=operator.riders;
  mumbo.tick(operator,.1);assert.equal(operator.riders,riders);
  sawExitWait=true;
  if(operator.ended)break;
 }
 if(action){
  if(action==='dispatch')assert.equal(mumbo.permit(operator),'');
  assert(mumbo.act(operator,action),action+JSON.stringify(operator));
 }else if(station&&!station.returning&&station.load&&operator.locked&&!operator.gate&&operator.checked!==(1<<station.load)-1){
  if(operator.issue>=0)sawReseat=true;
  for(let j=0;j<station.load;j++)if(!(operator.checked&(1<<j)))mumbo.act(operator,'seat:'+j);
 }
 mumbo.tick(operator,.025);
 assert(operator.riders>=lastRiders);lastRiders=operator.riders;
 if(i%100===0)assert.deepEqual(mumbo.restore(JSON.stringify(operator)),operator);
}
assert(sawExitWait&&sawReseat);
assert(operator.ended&&operator.riders>=mumbo.goal);
console.log('Operator shift:',operator.riders,'riders; exit gate, seat faults, dispatch hold and restore passed');

const stealth=g.forRide('stealth'), stealthView=require('./app/src/main/assets/stealth');
assert(stealthView.data.length>397&&stealthView.data.length<400);
assert(stealthView.data.travel.every((x,i,a)=>i===0||x>=a[i-1]));
for(let b=1;b<stealth.blocks.length;b++){
 const p=stealthView.pose({b,p:stealth.times[b]},stealth.times).p;
 const after=stealthView.pose({b:(b+1)%stealth.blocks.length,p:0},stealth.times).p;
 assert(Math.hypot(...p.map((x,i)=>x-after[i]))<.01); // physical phase boundaries, including start/finish
}
for(const mode of ['practice','peak','operator']){
 const s=stealth.create(mode);let reseat=false,unload=false,blocked=false,stopChecked=false,guardChecked=false;
 for(let i=0;i<9500&&s.riders<stealth.goal&&!s.ended;i++){
  const t=stealth.station(s),a=stealth.next(s)[0];
  if(i===0){assert(!stealth.act(s,'dispatch'));blocked=true}
  if(!stopChecked&&s.trains[0].b===2){
   const {p,b}=s.trains[0];assert(stealth.act(s,'emergency'));stealth.tick(s,.1);assert.equal(s.trains[0].p,p);assert.equal(s.trains[0].b,b);assert(stealth.act(s,'emergency'));stopChecked=true;
  }
  if(mode==='operator'&&t?.returning&&!s.locked&&s.exitOpen&&!guardChecked){
   assert(!stealth.act(s,'restraints'));assert.deepEqual(stealth.restore(JSON.stringify(s)),s);guardChecked=true;
  }
  if(a){if(a==='exit'&&t?.returning)unload=true;assert(stealth.act(s,a),JSON.stringify([a,s]));}
  else if(mode==='operator'&&t?.load&&!t.returning&&s.locked&&!s.gate){
   if(s.issue>=0)reseat=true;
   for(let n=0;n<t.load;n++)if(!(s.checked&(1<<n)))stealth.act(s,'seat:'+n);
  }
  stealth.tick(s,.025);
  if(i%80===0)assert.deepEqual(stealth.restore(JSON.stringify(s)),s);
 }
 assert(s.riders>=60,mode);assert(blocked&&stopChecked);if(mode==='operator')assert(reseat&&unload&&guardChecked);
 console.log('Stealth '+mode+': '+s.riders+' riders; dispatch/stop/restore checks passed.');
}

const lightTest=stealth.create('practice');
const lightTrain=lightTest.trains[0];
assert.equal(stealthView.detail.heads.length,10);
assert.equal(stealthView.signal(lightTest).phase,'idle');
lightTrain.b=1;lightTrain.p=0;
assert.equal(stealthView.signal(lightTest).red,1);
const idlePose=stealthView.pose(lightTrain,stealth.times).p;
lightTrain.p=.82;
assert.equal(stealthView.signal(lightTest).red,5);
assert.deepEqual(stealthView.pose(lightTrain,stealth.times).p,idlePose);
lightTrain.p=1.3;
assert.equal(stealthView.signal(lightTest).green,true);
assert.notDeepEqual(stealthView.pose(lightTrain,stealth.times).p,idlePose);
assert(stealth.act(lightTest,'emergency'));
stealth.tick(lightTest,.1);
assert.equal(lightTrain.p,1.3);
assert.equal(stealthView.signal(lightTest).phase,'held');
assert(stealth.act(lightTest,'emergency'));
assert.equal(stealthView.signal(lightTest).green,true);
console.log('Stealth race lights and stationary countdown passed');

// The locked, opt-in front row uses exactly the route samples used by the train.
let prev=null, maxHeading=0, crest=0, minForward=1;
const dot3=(a,b)=>a.reduce((n,v,i)=>n+v*b[i],0);
for(let b=1;b<stealth.blocks.length;b++){
 for(let k=0;k<=Math.ceil(stealth.times[b]*30);k++){
  const p=Math.min(stealth.times[b],k/30), t={b,p};
  const r=stealthView.frontSeat(t,stealth.times,1), l=stealthView.frontSeat(t,stealth.times,-1), model=stealthView.pose(t,stealth.times);
  assert([...r.eye,...r.f,...r.u].every(Number.isFinite));
  assert(Math.abs(Math.hypot(...r.f)-1)<1e-8&&Math.abs(Math.hypot(...r.u)-1)<1e-8);
  assert(Math.abs(dot3(r.f,r.u))<1e-8);
  assert(Math.abs(Math.hypot(...r.eye.map((x,i)=>x-l.eye[i]))-.68)<.008);
  crest=Math.max(crest,r.eye[2]);minForward=Math.min(minForward,dot3(r.f,model.f));
  if(prev)maxHeading=Math.max(maxHeading,Math.acos(Math.max(-1,Math.min(1,dot3(prev,r.f))))*180/Math.PI);
  prev=r.f;
 }
}
assert(crest>63&&crest<65);assert(minForward>.96);assert(maxHeading<8);
const dock=stealthView.frontSeat({b:0,p:0},stealth.times);
const returnEnd=stealthView.frontSeat({b:stealth.blocks.length-1,p:stealth.times.at(-1)},stealth.times);
assert(Math.hypot(...dock.eye.map((v,i)=>v-returnEnd.eye[i]))<.002);
console.log('Front-row view checked across the full lap:',maxHeading.toFixed(2),'° peak heading change per 30 Hz sample,',crest.toFixed(2),'m eye crest');

const nav=g.forRide('navigator'),nview=require('./app/src/main/assets/navigator');
assert(nav.hasSeat(2**39,39)&&!nav.hasSeat(2**39,7));
let phaseMin=Infinity,phaseMax=-Infinity;
for(let b=1;b<nav.times.length;b++){
 for(let i=0;i<=100;i++){
  const q=nview.pose({b,p:nav.times[b]*i/100},nav.times);
  assert(Object.values(q).every(Number.isFinite));assert(Math.hypot(q.x,q.y-(1.03+nview.radius))-nview.radius<1e-9);
  phaseMin=Math.min(phaseMin,q.x);phaseMax=Math.max(phaseMax,q.x);
 }
 if(b<nav.times.length-1)assert.deepEqual(nview.pose({b,p:nav.times[b]},nav.times),nview.pose({b:b+1,p:0},nav.times));
}
const navDock=nview.pose({b:3,p:24},nav.times);assert(navDock.x===0&&navDock.tilt===0&&Math.abs(navDock.spin/(2*Math.PI)-16)<1e-10);
assert(phaseMin<-15&&phaseMax>15);
for(const mode of ['operator','peak','practice']){
 const s=nav.create(mode),t=s.trains[0];
 const wait=n=>{for(let i=0;i<n*10;i++)nav.tick(s,.1)};
 assert(!nav.act(s,'dispatch'));assert(nav.act(s,'restraints'));assert(nav.act(s,'gates'));wait(10);assert.equal(t.load,40);
 assert(nav.act(s,'gates'));assert(nav.act(s,'restraints'));
 if(mode==='operator'){
  for(let i=0;i<39;i++)assert(nav.act(s,'seat:'+i));
  assert.equal(s.checked,2**39-1);assert.equal(nav.permit(s),'Seat checks incomplete');assert.deepEqual(nav.restore(JSON.stringify(s)),s);
  assert(nav.act(s,'seat:39'));assert.equal(s.checked,2**40-1);assert.deepEqual(nav.restore(JSON.stringify(s)),s);
 }
 assert(nav.act(s,'dispatch'));wait(28);assert.equal(t.b,2);assert(!nav.act(s,'gates'));
 assert(nav.act(s,'emergency'));const held=nview.pose(t,nav.times);wait(5);assert.deepEqual(nview.pose(t,nav.times),held);
 assert.deepEqual(nav.restore(JSON.stringify(s)),s);assert(nav.act(s,'emergency'));
 wait(94);assert(t.returning&&t.b===0);assert(!nav.act(s,'gates'));assert(nav.act(s,'restraints'));
 if(mode==='operator'){wait(2);assert.equal(s.riders,0);assert(nav.act(s,'exit'));}
 wait(2);assert.equal(s.riders,40);assert.deepEqual(nav.restore(JSON.stringify(s)),s);
 console.log('Navigator',mode+': all 40 riders, docking, interlocks, pause and save passed');
}
