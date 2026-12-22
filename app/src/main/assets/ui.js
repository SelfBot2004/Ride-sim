'use strict';
const $=id=>document.getElementById(id);
const rideInfo={
 navigator:{name:'Navigator',facts:'Zamperla Mega Disk’O · 40 seats · spinning half-pipe ride',note:'Flamingo 1 · visual reconstruction · simplified operator controls'},
 sik:{name:'Sik',facts:'875 m track · 33 m high · 87 km/h · 10 inversions',note:'Schematic · not to scale'},
 stealth:{name:'Stealth',facts:'398 m track · 62.5 m top hat · 80 mph launch · 20 seats',note:'Plan-based preview · one train; simplified operator controls'},
 mumbo:{name:'Mumbo Jumbo',facts:'112° beyond-vertical drop · 2 inversions · 4 seats per car',note:'3D reconstruction · dimensions and timings not surveyed'}
};
const model=MumboView.attach($('ride3d'));
const stealth=StealthView.attach($('stealth3d'));
const navFallback=NavigatorRide.diagram($('navigator2d'));
let navView=null;
function initNav(){
 if(navView!==null)return;
 navView=window.NavigatorWorld?.attach($('navigator3d'),()=>{navView=false;navMode();if(ride==='navigator')visual()})??false;
 navMode();
}
function navMode(){
 $('navigator3d').hidden=!navView;$('navigator2d').hidden=!!navView;$('navReset').disabled=!navView;$('navPlatform').disabled=!navView;
 if(!navView)$('navPlatform').setAttribute('aria-pressed','false');
 $('navGraphics').textContent=navView?'Drag to orbit':'Compatibility view';
}

let world=null,gfx='classic',worldFailed=false,worldWanted=true,cameraMode='reset',rideSeat=1,queueAngle=0;
const queueLabels=['Overview','Tyre entrance','Launch-side corridor','Wooded queue bank','Station-side queue bank','Station approach'];
try{worldWanted=localStorage.getItem('stealth-renderer-v1')!=='classic'}catch{}
function dataMode(){
 $('stealthScene').toggleAttribute('hidden',gfx!=='3d');
 $('stealth3d').toggleAttribute('hidden',gfx==='3d');
 $('stealthQuality').disabled=worldFailed||gfx==='loading';
 $('stealthQuality').textContent=gfx==='3d'?'Use compatibility view':'Enable 3D';
 const seated=gfx==='3d'&&cameraMode==='ride';
 $('stealthQueueCam').disabled=gfx!=='3d';
 $('stealthQueueCam').setAttribute('aria-pressed',gfx==='3d'&&cameraMode==='queue');
 $('stealthQueueCue').hidden=!(gfx==='3d'&&cameraMode==='queue');
 $('stealthQueueLabel').textContent=queueLabels[queueAngle];
 $('stealthRideCam').disabled=gfx!=='3d';
 $('stealthRideCam').setAttribute('aria-pressed',seated);
 $('stealthRideCam').textContent=seated?'Exit front seat':'Front seat';
 $('stealthRideCam').title=gfx==='3d'?'':'Front seat requires Enhanced 3D';
 $('stealthRideCue').hidden=!seated;

 $('stealthGraphicsStatus').textContent=worldFailed?'3D unavailable · compatibility view':gfx==='3d'?'Enhanced 3D':gfx==='loading'?'Loading 3D scene…':'Compatibility view';
}
function enableWorld(){
 if(worldFailed||gfx==='loading'||gfx==='3d'||!worldWanted)return;
 if(!window.StealthWorld){worldFailed=true;dataMode();return}
 gfx='loading';dataMode();
 world??=window.StealthWorld.attach($('stealthScene'),()=>{worldFailed=true;gfx='classic';dataMode();});
 world.loaded.then(ok=>{if(ok&&worldWanted&&!worldFailed){gfx='3d';(world[cameraMode]||world.reset)();dataMode();if(ride==='stealth')visual()}});
}
$('stealthQuality').onclick=()=>{
 worldWanted=gfx!=='3d';
 try{localStorage.setItem('stealth-renderer-v1',worldWanted?'3d':'classic')}catch{}
 if(worldWanted)enableWorld();else{gfx='classic';if(['queue','ride'].includes(cameraMode))stealthCamera('reset');else{dataMode();visual()}}
};

let ride,game,state,best=0,prior=0,refresh=0,action=null,deltas=[],routes=[],seatBtns=[];
function useRide(next){
 if(!Object.hasOwn(rideInfo,next))next='sik';
 if(ride)saveShift();
 ride=next;const info=rideInfo[ride];
 game=DispatchGame.forRide(ride);state=game.create();best=0;prior=0;deltas=[];
 $('peak').textContent=ride==='navigator'?'Peak shift · 3 minutes':'Peak shift · 2½ minutes';
 $('operator').textContent=ride==='navigator'?'Operator shift · 3m 40s':'Operator shift · 3½ minutes';
 $('operator').hidden=ride==='sik';$('parkLabel').textContent=ride==='stealth'?'THORPE PARK • SURREY':'FLAMINGO LAND • MALTON';
 try{state=game.restore(localStorage.getItem(ride+'-shift-v1'))??state;best=Math.max(0,Number(localStorage.getItem(ride+'-best-v1'))||0);localStorage.setItem('ride-selected-v1',ride)}catch{}
 $('rideTitle').textContent=info.name;$('rideLabel').textContent=info.name+(ride==='navigator'?' cycle':' circuit');$('rideFacts').textContent=info.facts;$('mapNote').textContent=info.note;
 $('sikView').toggleAttribute('hidden',ride!=='sik');$('mumboView').toggleAttribute('hidden',ride!=='mumbo');$('stealthView').toggleAttribute('hidden',ride!=='stealth');$('navigatorView').hidden=ride!=='navigator';
 $('goal').max=game.goal;$('blocks').replaceChildren();routes=makeRoutes();
 $('seatChecks').replaceChildren();seatBtns=[];
 if(ride!=='sik')for(let i=0;i<game.capacity;i++){
  const b=document.createElement('button');b.className='quiet';b.type='button';b.onclick=()=>press('seat:'+i);
  seatBtns.push(b);$('seatChecks').append(b);
 }
 if(ride==='stealth'){dataMode();enableWorld()}
 if(ride==='navigator')initNav();
 paint();visual();
}
let saveAt=0;
function saveShift(){try{localStorage.setItem(ride+'-shift-v1',JSON.stringify(state))}catch{}}

function makeRoutes(){return game.blocks.map((name,i)=>{
 const path=ride==='sik'?$('route'+i):null,el=document.createElement('div'),label=document.createElement('span'),value=document.createElement('b');
 el.className='block';label.textContent=name;el.append(label,value);$('blocks').append(el);
 return {path,len:path?.getTotalLength(),el,value}
})}
function visual(now){
 if(ride==='navigator'){const t=state.trains[0];(navView||navFallback).draw(state,game.times,now);const el=$('navPhase'),label=state.stop?'Ride paused':t.returning?'Ready to unload':game.blocks[t.b];if(el.textContent!==label)el.textContent=label;return}
 if(ride==='stealth'){(gfx==='3d'?world:stealth).draw(state,game.times,now);return}
 if(ride==='mumbo'){model.draw(state,game.times,now);return}
 for(const t of state.trains){
  const {path,len}=routes[t.b], u=t.b===0?.54:Math.min(.985,t.p/game.times[t.b]),d=u*len;
  const {x,y}=path.getPointAtLength(d),next=path.getPointAtLength(Math.min(len,d+2));
  $('train'+t.id).setAttribute('transform','translate('+x.toFixed(1)+' '+y.toFixed(1)+') rotate('+Math.atan2(next.y-y,next.x-x)*180/Math.PI+')')
 }
}
function paint(){
 const [id,label,hint]=game.next(state);action=id;
 const launchStatus=$('stealthLaunchStatus');if(ride==='stealth'){const lamp=StealthView.signal(state);if(launchStatus.textContent!==lamp.label)launchStatus.textContent=lamp.label;launchStatus.dataset.phase=lamp.phase;}
 if(ride==='stealth'&&gfx==='3d'&&cameraMode==='ride'){const b=state.trains[0].b,label=state.stop?'Ride paused':game.blocks[b];const cue=$('stealthRideSection');if(cue.textContent!==label)cue.textContent=label}
 const manual=game.manual(state), t=game.station(state), blocked=game.permit(state),btn=$('mainAction');
 if(manual){action='dispatch';btn.disabled=state.ended;btn.textContent=ride==='navigator'?'Start cycle':ride==='stealth'?'Dispatch train':'Dispatch car';btn.classList.toggle('notReady',!!blocked)}
 else{btn.disabled=!id;btn.textContent=label;btn.classList.remove('notReady')}
 $('deskLabel').textContent=manual?(blocked?'DISPATCH HELD':'DISPATCH READY'):'OPERATOR DESK';
 $('exit').hidden=!manual;$('exit').lastElementChild.textContent=state.exitOpen?'Open':'Closed';$('exit').setAttribute('aria-pressed',!!state.exitOpen);
 $('seatPanel').hidden=!manual||!t||!t.load||t.returning||!state.locked||state.gate;
 if(manual){
  let count=0;
  for(let i=0;i<seatBtns.length;i++){
   const b=seatBtns[i], checked=game.hasSeat(state.checked,i), occupied=i<(t?.load??0)&&!t.returning;
   const retry=!checked&&state.log.some(line=>line.startsWith('Seat '+(i+1)+' needed'))&&occupied&&state.issue!==i;
   if(checked)count++;
   const msg='Seat '+(i+1)+' · '+(checked?'Checked':retry?'Recheck':occupied?'Inspect':'Empty');
   if(b.textContent!==msg)b.textContent=msg;
   b.disabled=state.ended||state.stop||!occupied||checked||!state.locked||state.gate;
   b.dataset.result=checked?'checked':retry?'retry':'';
  }
  $('seatHint').textContent=!t?'Waiting for a car at the platform.':t.returning?'Returning riders: release restraints, then open the exit.':count+' / '+t.load+' occupied seats checked.';
 }
 const cue=manual?(state.stop?'Ride paused. Resume at the desk.':blocked||'All checks complete. Dispatch when ready.'):hint; if($('hint').textContent!==cue)$('hint').textContent=cue;$('served').textContent=state.riders+' / '+game.goal;$('queue').textContent=state.queue;$('seats').textContent=(game.station(state)?.load??0)+' / '+game.capacity;
 $('rideStatus').textContent=state.ended?'Shift ended':state.stop?'Stopped':state.mode==='operator'?'Operator shift':state.mode==='peak'?'Peak shift':'Practice';$('rideStatus').classList.toggle('stopped',state.stop);
 $('gates').lastElementChild.textContent=state.gate?'Open':'Closed';$('gates').setAttribute('aria-pressed',state.gate);
 $('bars').lastElementChild.textContent=state.locked?'Locked':'Released';$('bars').setAttribute('aria-pressed',state.locked);
 $('emergency').textContent=state.stop?'Resume ride':'Stop ride';$('emergency').setAttribute('aria-pressed',state.stop);
 $('goal').value=Math.min(state.riders,game.goal);$('goalLabel').textContent=state.riders>=game.goal?'Shift goal reached. Keep riding!':'Shift goal: serve '+game.goal+' riders';
 const secs=state.mode!=='practice'?Math.max(0,Math.ceil(game.duration(state)-state.time)):Math.floor(state.time);$('clock').textContent=String(Math.floor(secs/60)).padStart(2,'0')+':'+String(secs%60).padStart(2,'0');
 if(state.riders>best){best=state.riders;try{localStorage.setItem(ride+'-best-v1',String(best))}catch{}}
 $('best').textContent='Best shift: '+best+' riders';
 for(const [i,r] of routes.entries()){const t=state.trains.find(t=>t.b===i);r.value.textContent=t?(ride==='navigator'?'Disc':'Train 0'+(t.id+1)):'Clear';r.el.classList.toggle('live',!!t);r.path?.classList.toggle('occupied',!!t)}
 if(state.log.join('|')!==(deltas.join('|'))){
  deltas=[...state.log];$('log').replaceChildren(...deltas.map(line=>{const li=document.createElement('li');li.textContent=line;return li}))
 }
}
function press(a){if(!a)return;if(!game.act(state,a)&&!state.stop){state.log.unshift(a==='dispatch'?'Dispatch held: '+game.permit(state)+'.':'Control held. Check the operator desk.');state.log.length=Math.min(5,state.log.length)}paint();visual();saveShift()}
$('exit').onclick=()=>press('exit');
$('mainAction').onclick=()=>press(action);$('gates').onclick=()=>press('gates');$('bars').onclick=()=>press('restraints');$('emergency').onclick=()=>press('emergency');
$('help').onclick=()=>{$('guide').showModal()};
$('rides').onclick=()=>{$('ridePicker').showModal()};
$('selectNavigator').onclick=()=>{$('ridePicker').close();useRide('navigator')};
$('navReset').onclick=()=>{navView?.reset?.();$('navPlatform').setAttribute('aria-pressed','false');visual()};
$('navPlatform').onclick=()=>{const on=$('navPlatform').getAttribute('aria-pressed')!=='true';$('navPlatform').setAttribute('aria-pressed',on);navView?.platform?.(on);visual()};
$('selectSik').onclick=()=>{$('ridePicker').close();useRide('sik')};
$('selectStealth').onclick=()=>{$('ridePicker').close();useRide('stealth')};
function stealthCamera(n){
 if(['queue','ride'].includes(n)&&gfx!=='3d')return;
 if(n==='queue'){queueAngle=0;world.queueAngle(0)}
 cameraMode=n;$('stealthStationCam').setAttribute('aria-pressed',n==='station');$('stealthLaunchCam').setAttribute('aria-pressed',n==='launch');
 (stealth[n]||stealth.reset)();if(gfx==='3d')world[n]();dataMode();paint();visual()
}
$('stealthQueueNext').onclick=()=>{if(gfx!=='3d'||cameraMode!=='queue')return;queueAngle=(queueAngle+1)%queueLabels.length;world.queueAngle(queueAngle);dataMode();visual()};
$('stealthQueueCam').onclick=()=>stealthCamera(cameraMode==='queue'?'reset':'queue');
$('stealthRideCam').onclick=()=>stealthCamera(cameraMode==='ride'?'reset':'ride');
$('stealthSwapSeat').onclick=()=>{if(gfx!=='3d'||cameraMode!=='ride')return;rideSeat*=-1;world.seat(rideSeat);$('stealthSwapSeat').textContent=rideSeat<0?'Left seat':'Right seat';$('stealthSwapSeat').setAttribute('aria-pressed',rideSeat<0);visual()};
$('stealthReset').onclick=()=>stealthCamera('reset');
$('stealthStationCam').onclick=()=>stealthCamera($('stealthStationCam').getAttribute('aria-pressed')==='true'?'reset':'station');
$('stealthLaunchCam').onclick=()=>stealthCamera($('stealthLaunchCam').getAttribute('aria-pressed')==='true'?'reset':'launch');
$('selectMumbo').onclick=()=>{$('ridePicker').close();useRide('mumbo')};
$('cameraReset').onclick=()=>{model.reset();$('stationCam').setAttribute('aria-pressed','false');visual()};
$('stationCam').onclick=()=>{const on=$('stationCam').getAttribute('aria-pressed')!=='true';$('stationCam').setAttribute('aria-pressed',on);if(on)model.station();else model.reset();visual()};
$('restart').onclick=()=>{$('modePicker').showModal()};
function frame(now){
 if(prior&&!document.hidden&&!$('guide').open&&!$('modePicker').open&&!$('ridePicker').open)game.tick(state,(now-prior)/1000);
 prior=now;if(!document.hidden&&now>=saveAt){saveAt=now+2000;saveShift()}if(!document.hidden){visual(now);if(now>=refresh){paint();refresh=now+160}}requestAnimationFrame(frame)
}
for(const mode of ['practice','peak','operator'])$(mode).onclick=()=>{state=game.create(mode);prior=0;$('modePicker').close();saveShift();paint();visual()};
document.addEventListener('visibilitychange',()=>{prior=0;if(document.hidden)saveShift()});
function androidBack(){if($('ridePicker').open){$('ridePicker').close();return true}if($('guide').open){$('guide').close();return true}if($('modePicker').open){$('modePicker').close();return true}saveShift();return false}
let initially='sik';try{initially=localStorage.getItem('ride-selected-v1')||initially}catch{}
useRide(initially);requestAnimationFrame(frame);
