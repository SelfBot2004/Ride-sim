'use strict';
const DispatchGame=(()=>{
 const profiles={
  sik:{blocks:['Station','Cable lift','Loop & cobra roll','Corkscrews & rolls','Brake run'],times:[0,9,12,16,5],capacity:24,goal:72,shiftLimit:150},
  stealth:{blocks:['Station','Hydraulic launch','Top hat','Vertical drop','Airtime hill & brakes','Station return'],times:[0,4.1,4.5,4.0,8.0,11.2],capacity:20,goal:60,shiftLimit:150,oneTrain:true},
  navigator:{blocks:['Loading platform','Spin-up','Full swing','Settle & park'],times:[0,24,72,24],capacity:40,goal:40,shiftLimit:180,oneTrain:true,manualLimit:220},
  mumbo:{blocks:['Station','Chain lift','112° drop','Dive loop','Inline twist','Brake run'],times:[0,14,6,11,10,6],capacity:4,goal:20,shiftLimit:150}
 };
 function forRide(id='sik'){
 const {blocks,times,capacity,goal,shiftLimit,oneTrain,manualLimit}=profiles[id];
 const last=blocks.length-1;
 function create(mode='practice'){const s={mode,ended:false,trains:[{id:0,b:0,p:0,load:0},...(!oneTrain?[{id:1,b:last-1,p:4,load:0}]:[])],gate:false,locked:true,stop:false,queue:36,boardClock:0,queueClock:0,time:0,riders:0,cycles:0,log:[id==='navigator'?'Platform ready. Disc is parked and empty.':'Station ready. Train 01 is empty.']};if(mode==='operator')Object.assign(s,{exitOpen:false,checked:0,issue:-1,dispatches:0,prevented:0});return s}
 const manual=s=>s.mode==='operator';
 const fullMask=2**capacity-1;
 const occupiedMask=t=>2**t.load-1;
 const hasSeat=(mask,i)=>Math.floor(mask/2**i)%2===1;
 function permit(s){
  const t=station(s);
  if(s.ended)return 'Shift finished';
  if(s.stop)return 'Ride paused';
  if(!t)return 'Station empty';
  if(t.returning)return 'Unload returning riders';
  if(s.exitOpen)return 'Close exit gate';
  if(s.gate)return 'Close entry gates';
  if(!t.load)return 'No riders aboard';
  if(!s.locked)return 'Lock restraints';
  if(manual(s)&&s.checked!==occupiedMask(t))return 'Seat checks incomplete';
  if(!free(s,1))return 'Departure section occupied';
  return ''
 }
 const station=s=>s.trains.find(t=>t.b===0);
 const free=(s,b)=>!s.trains.some(t=>t.b===b);
 function log(s,line){s.log.unshift(line);s.log.length=Math.min(5,s.log.length)}
 const trainName=t=>id==='navigator'?'Disc':'Train 0'+(t.id+1);
 function next(s){
  const t=station(s);
  if(s.ended)return [null,s.riders>=goal?'Shift complete':'Time is up',s.riders+' riders served. Start a new shift to try again.'];
  if(s.stop)return ['emergency','Resume simulation','All trains are stopped.'];
  if(!t&&id==='navigator')return [null,'Cycle running','The disc must park before you can unload.'];
  if(!t)return [null,'Waiting for a train',free(s,last)?'Watch the trains move round the circuit.':'The next train is on the brake run.'];
  if(manual(s)&&s.exitOpen&&!t.returning)return ['exit','Close exit gate','The platform is empty. Close the exit before boarding.'];
  if(manual(s)&&t.returning&&!s.exitOpen&&!s.locked)return ['exit','Open exit gate','Release the returning group.'];
  if(t.load&&t.returning)return s.locked?['restraints','Release restraints','Let returning riders out.']:[null,'Riders getting off','The train will be ready to load in a moment.'];
  if(s.locked&&!t.load&&!s.gate)return ['restraints','Release restraints','Get the empty train ready for boarding.'];
  if(!s.gate&&!t.load)return ['gates','Open gates','Let the queue board the train.'];
  if(s.gate)return t.load===capacity||t.load>0&&!s.queue?['gates','Close gates','Boarding is done.']:[null,'Boarding riders',t.load+' of '+capacity+' seats filled.'];
  if(!s.locked)return ['restraints','Lock restraints','Secure the filled train before dispatch.'];
  if(manual(s)&&s.checked!==occupiedMask(t))return [null,'Inspect the occupied seats',s.issue>=0?'Check each occupied seat. Reseat any rider flagged by a check.':'Check each occupied seat at the panel.'];
  return free(s,1)?['dispatch',id==='navigator'?'Start cycle':'Dispatch train',id==='navigator'?'The platform is clear.':'The departure section is clear.']:[null,'Waiting for a clear track','The preceding train occupies the departure section.'];
 }
 function act(s,a){
  const t=station(s);
  if(s.ended)return false;
  if(a==='emergency'){s.stop=!s.stop;log(s,s.stop?'Simulation paused. All trains held.':'Simulation resumed.');return true}
  if(s.stop||!t)return false;
  if(a==='exit'&&manual(s)){
   if(s.gate||s.locked||(!s.exitOpen&&!t.returning))return false;
   s.exitOpen=!s.exitOpen;log(s,s.exitOpen?'Platform exit opened.':'Platform exit closed.');return true
  }
  if(typeof a==='string'&&a.startsWith('seat:')&&manual(s)){
   const i=Number(a.slice(5));if(!Number.isInteger(i)||i<0||i>=t.load||t.returning||s.gate||!s.locked)return false;
   if(hasSeat(s.checked,i))return false;
   if(s.issue===i){s.issue=-1;log(s,'Seat '+(i+1)+' needed reseating. Rider adjusted; recheck the seat.');return true}
   s.checked+=2**i;log(s,'Seat '+(i+1)+' verified.');return true
  }
  if(a==='gates'){
   if(!s.gate&&(s.locked||t.returning||s.exitOpen))return false;
   s.gate=!s.gate;log(s,s.gate?'Platform gates opened.':'Platform gates closed.');return true
  }
  if(a==='restraints'){
   if(s.locked&&!t.returning&&t.load)return false;
   if(!s.locked&&(s.gate||s.exitOpen))return false;
   s.locked=!s.locked;
   if(manual(s)){s.checked=0;s.issue=s.locked&&t.load>=2&&!t.returning&&s.dispatches%3===1?(s.dispatches%t.load):-1}
   log(s,s.locked?'Restraints locked.':'Restraints released.');return true
  }
  if(a!=='dispatch')return false;
  const blocked=permit(s);if(blocked){if(manual(s))s.prevented++;return false}
  if(manual(s)){s.checked=0;s.issue=-1;s.dispatches++}
  t.b=1;t.p=0;t.returning=false;log(s,trainName(t)+' dispatched with '+t.load+' riders.');return true
 }
 function tick(s,dt){
  if(s.stop||s.ended)return;
  dt=Math.max(0,Math.min(.1,dt));s.time+=dt;if(s.mode!=='practice'&&s.time>=duration(s)){s.time=duration(s);s.ended=true;log(s,'Shift finished. '+s.riders+' riders served.');return}s.queueClock+=dt;
  const interval=s.mode==='practice'?2:1.2;if(s.queueClock>=interval){s.queueClock-=interval;s.queue=Math.min(90,s.queue+3)}
  for(const t of s.trains){
   if(t.b===0)continue;
   t.p=Math.min(times[t.b],t.p+dt);
   const b=(t.b+1)%blocks.length;
   if(t.p<times[t.b]||!free(s,b))continue;
   t.b=b;t.p=0;
   if(b===0){s.gate=false;s.locked=true;if(manual(s)){s.exitOpen=false;s.checked=0;s.issue=-1}s.boardClock=0;t.returning=t.load>0;log(s,trainName(t)+' entered the station.')}
  }
  const t=station(s);
  if(!t||s.locked){s.boardClock=0;return}
  if(t.returning){if(manual(s)&&!s.exitOpen)return;s.boardClock+=dt;if(s.boardClock>=1.3){s.riders+=t.load;s.cycles++;log(s,trainName(t)+' completed. '+t.load+' riders served.');t.load=0;t.returning=false;s.boardClock=0}return}
  if(!s.gate){s.boardClock=0;return}
  s.boardClock+=dt;
  if(s.boardClock>=.19&&t.load<capacity&&s.queue){s.boardClock-=.19;t.load++;s.queue--}
 }
 const duration=s=>manual(s)?(manualLimit??210):shiftLimit;
 function restore(raw){
  let s;try{s=JSON.parse(raw)}catch{return null}
  const finite=n=>typeof n==='number'&&Number.isFinite(n),int=(n,max)=>Number.isInteger(n)&&n>=0&&n<=max;
  if(!s||!['practice','peak','operator'].includes(s.mode)||!Array.isArray(s.trains)||s.trains.length!==(oneTrain?1:2)||
     new Set(s.trains.map(t=>t?.b)).size!==s.trains.length||!s.trains.every((t,i)=>t&&t.id===i&&int(t.b,last)&&finite(t.p)&&t.p>=0&&t.p<=times[t.b]&&int(t.load,capacity))||
     !finite(s.time)||s.time<0||!int(s.queue,90)||!Number.isSafeInteger(s.riders)||s.riders<0||
     !['gate','locked','stop','ended'].every(k=>typeof s[k]==='boolean')||!['boardClock','queueClock'].every(k=>finite(s[k])&&s[k]>=0)||
     !Array.isArray(s.log)||s.log.length>5||!s.log.every(line=>typeof line==='string'&&line.length<200))return null;
  const t=station(s);
  if((s.gate&&(!t||s.locked||t.returning||s.exitOpen))||!s.trains.every(t=>t.returning===undefined||typeof t.returning==='boolean'))return null;
  if(manual(s)){
   if(typeof s.exitOpen!=='boolean'||!int(s.checked,fullMask)||!Number.isInteger(s.issue)||s.issue< -1||s.issue>=capacity||
      !int(s.dispatches,10000)||!int(s.prevented,10000)||!int(s.cycles,10000)||
      (s.exitOpen&&(!t||s.gate||s.locked))||
      ((!t||s.gate||!s.locked||t.returning)&&(s.checked!==0||s.issue!==-1))||
      (t&&(s.checked>occupiedMask(t)||s.issue>=t.load)))return null;
  }
  return s
 }
 return {blocks,times,capacity,goal,shiftLimit,hasSeat,create,restore,station,free,next,tick,act,manual,permit,duration}
 }
 return {...forRide(),forRide};
})();
if(typeof module!=='undefined')module.exports=DispatchGame;
