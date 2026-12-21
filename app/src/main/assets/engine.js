'use strict';
const DispatchGame=(()=>{
 const profiles={
  sik:{blocks:['Station','Cable lift','Loop & cobra roll','Corkscrews & rolls','Brake run'],times:[0,9,12,16,5],capacity:24,goal:72,shiftLimit:150},
  mumbo:{blocks:['Station','Chain lift','112° drop','Dive loop','Inline twist','Brake run'],times:[0,14,6,11,10,6],capacity:4,goal:20,shiftLimit:150}
 };
 function forRide(id='sik'){
 const {blocks,times,capacity,goal,shiftLimit}=profiles[id];
 const last=blocks.length-1;
 function create(mode='practice'){return {mode,ended:false,trains:[{id:0,b:0,p:0,load:0},{id:1,b:last-1,p:4,load:0}],gate:false,locked:true,stop:false,queue:36,boardClock:0,queueClock:0,time:0,riders:0,cycles:0,log:['Station ready. Train 01 is empty.']}}
 const station=s=>s.trains.find(t=>t.b===0);
 const free=(s,b)=>!s.trains.some(t=>t.b===b);
 function log(s,line){s.log.unshift(line);s.log.length=Math.min(5,s.log.length)}
 const trainName=t=>'Train 0'+(t.id+1);
 function next(s){
  const t=station(s);
  if(s.ended)return [null,s.riders>=goal?'Shift complete':'Time is up',s.riders+' riders served. Start a new shift to try again.'];
  if(s.stop)return ['emergency','Resume simulation','All trains are stopped.'];
  if(!t)return [null,'Waiting for a train',free(s,last)?'Watch the trains move round the circuit.':'The next train is on the brake run.'];
  if(t.load&&t.returning)return s.locked?['restraints','Release restraints','Let returning riders out.']:[null,'Riders getting off','The train will be ready to load in a moment.'];
  if(s.locked&&!t.load&&!s.gate)return ['restraints','Release restraints','Get the empty train ready for boarding.'];
  if(!s.gate&&!t.load)return ['gates','Open gates','Let the queue board the train.'];
  if(s.gate)return t.load===capacity||t.load>0&&!s.queue?['gates','Close gates','Boarding is done.']:[null,'Boarding riders',t.load+' of '+capacity+' seats filled.'];
  if(!s.locked)return ['restraints','Lock restraints','Secure the filled train before dispatch.'];
  return free(s,1)?['dispatch','Dispatch train','The lift section is clear.']:[null,'Waiting for a clear track','The preceding train is still in the lift section.'];
 }
 function act(s,a){
  const t=station(s);
  if(s.ended)return false;
  if(a==='emergency'){s.stop=!s.stop;log(s,s.stop?'Simulation paused. All trains held.':'Simulation resumed.');return true}
  if(s.stop||!t)return false;
  if(a==='gates'){
   if(!s.gate&&(s.locked||t.returning))return false;
   s.gate=!s.gate;log(s,s.gate?'Platform gates opened.':'Platform gates closed.');return true
  }
  if(a==='restraints'){
   if(s.locked&&!t.returning&&t.load)return false;
   if(!s.locked&&s.gate)return false;
   s.locked=!s.locked;log(s,s.locked?'Restraints locked.':'Restraints released.');return true
  }
  if(a!=='dispatch'||s.gate||!s.locked||!t.load||t.returning||!free(s,1))return false;
  t.b=1;t.p=0;t.returning=false;log(s,trainName(t)+' dispatched with '+t.load+' riders.');return true
 }
 function tick(s,dt){
  if(s.stop||s.ended)return;
  dt=Math.max(0,Math.min(.1,dt));s.time+=dt;if(s.mode==='peak'&&s.time>=shiftLimit){s.time=shiftLimit;s.ended=true;log(s,'Peak shift finished. '+s.riders+' riders served.');return}s.queueClock+=dt;
  const interval=s.mode==='peak'?1.2:2;if(s.queueClock>=interval){s.queueClock-=interval;s.queue=Math.min(90,s.queue+3)}
  for(const t of s.trains){
   if(t.b===0)continue;
   t.p=Math.min(times[t.b],t.p+dt);
   const b=(t.b+1)%blocks.length;
   if(t.p<times[t.b]||!free(s,b))continue;
   t.b=b;t.p=0;
   if(b===0){s.gate=false;s.locked=true;s.boardClock=0;t.returning=t.load>0;log(s,trainName(t)+' entered the station.')}
  }
  const t=station(s);
  if(!t||s.locked){s.boardClock=0;return}
  if(t.returning){s.boardClock+=dt;if(s.boardClock>=1.3){s.riders+=t.load;s.cycles++;log(s,trainName(t)+' completed. '+t.load+' riders served.');t.load=0;t.returning=false;s.boardClock=0}return}
  if(!s.gate){s.boardClock=0;return}
  s.boardClock+=dt;
  if(s.boardClock>=.19&&t.load<capacity&&s.queue){s.boardClock-=.19;t.load++;s.queue--}
 }
 function restore(raw){
  let s;try{s=JSON.parse(raw)}catch{return null}
  const finite=n=>typeof n==='number'&&Number.isFinite(n),int=(n,max)=>Number.isInteger(n)&&n>=0&&n<=max;
  if(!s||!['practice','peak'].includes(s.mode)||!Array.isArray(s.trains)||s.trains.length!==2||
     new Set(s.trains.map(t=>t?.b)).size!==2||!s.trains.every((t,i)=>t&&t.id===i&&int(t.b,last)&&finite(t.p)&&t.p>=0&&t.p<=times[t.b]&&int(t.load,capacity))||
     !finite(s.time)||s.time<0||!int(s.queue,90)||!Number.isSafeInteger(s.riders)||s.riders<0||
     !['gate','locked','stop','ended'].every(k=>typeof s[k]==='boolean')||!['boardClock','queueClock'].every(k=>finite(s[k])&&s[k]>=0)||
     !Array.isArray(s.log)||s.log.length>5||!s.log.every(line=>typeof line==='string'&&line.length<200))return null;
  const t=station(s);
  if((s.gate&&(!t||s.locked||t.returning))||!s.trains.every(t=>t.returning===undefined||typeof t.returning==='boolean'))return null;
  return s
 }
 return {blocks,times,capacity,goal,shiftLimit,create,restore,station,free,next,tick,act}
 }
 return {...forRide(),forRide};
})();
if(typeof module!=='undefined')module.exports=DispatchGame;
