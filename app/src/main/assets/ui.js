'use strict';
const $=id=>document.getElementById(id);
const rideInfo={
 sik:{name:'Sik',facts:'875 m track · 33 m high · 87 km/h · 10 inversions',note:'Schematic · not to scale'},
 mumbo:{name:'Mumbo Jumbo',facts:'112° beyond-vertical drop · 2 inversions · 4 seats per car',note:'3D reconstruction · dimensions and timings not surveyed'}
};
const model=MumboView.attach($('ride3d'));
let ride,game,state,best=0,prior=0,refresh=0,action=null,deltas=[],routes=[];
function useRide(next){
 if(!Object.hasOwn(rideInfo,next))next='sik';
 if(ride)saveShift();
 ride=next;const info=rideInfo[ride];
 game=DispatchGame.forRide(ride);state=game.create();best=0;prior=0;deltas=[];
 try{state=game.restore(localStorage.getItem(ride+'-shift-v1'))??state;best=Math.max(0,Number(localStorage.getItem(ride+'-best-v1'))||0);localStorage.setItem('ride-selected-v1',ride)}catch{}
 $('rideTitle').textContent=info.name;$('rideLabel').textContent=info.name+' circuit';$('rideFacts').textContent=info.facts;$('mapNote').textContent=info.note;
 $('sikView').toggleAttribute('hidden',ride!=='sik');$('mumboView').toggleAttribute('hidden',ride!=='mumbo');
 $('goal').max=game.goal;$('blocks').replaceChildren();routes=makeRoutes();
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
 if(ride==='mumbo'){model.draw(state,game.times,now);return}
 for(const t of state.trains){
  const {path,len}=routes[t.b], u=t.b===0?.54:Math.min(.985,t.p/game.times[t.b]),d=u*len;
  const {x,y}=path.getPointAtLength(d),next=path.getPointAtLength(Math.min(len,d+2));
  $('train'+t.id).setAttribute('transform','translate('+x.toFixed(1)+' '+y.toFixed(1)+') rotate('+Math.atan2(next.y-y,next.x-x)*180/Math.PI+')')
 }
}
function paint(){
 const [id,label,hint]=game.next(state);action=id;
 const btn=$('mainAction');btn.disabled=!id;btn.textContent=label;
 $('hint').textContent=hint;$('served').textContent=state.riders+' / '+game.goal;$('queue').textContent=state.queue;$('seats').textContent=(game.station(state)?.load??0)+' / '+game.capacity;
 $('rideStatus').textContent=state.ended?'Shift ended':state.stop?'Stopped':state.mode==='peak'?'Peak shift':'Practice';$('rideStatus').classList.toggle('stopped',state.stop);
 $('gates').lastElementChild.textContent=state.gate?'Open':'Closed';$('gates').setAttribute('aria-pressed',state.gate);
 $('bars').lastElementChild.textContent=state.locked?'Locked':'Released';$('bars').setAttribute('aria-pressed',state.locked);
 $('emergency').textContent=state.stop?'Resume ride':'Stop ride';$('emergency').setAttribute('aria-pressed',state.stop);
 $('goal').value=Math.min(state.riders,game.goal);$('goalLabel').textContent=state.riders>=game.goal?'Shift goal reached. Keep riding!':'Shift goal: serve '+game.goal+' riders';
 const secs=state.mode==='peak'?Math.max(0,Math.ceil(game.shiftLimit-state.time)):Math.floor(state.time);$('clock').textContent=String(Math.floor(secs/60)).padStart(2,'0')+':'+String(secs%60).padStart(2,'0');
 if(state.riders>best){best=state.riders;try{localStorage.setItem(ride+'-best-v1',String(best))}catch{}}
 $('best').textContent='Best shift: '+best+' riders';
 for(const [i,r] of routes.entries()){const t=state.trains.find(t=>t.b===i);r.value.textContent=t?'Train 0'+(t.id+1):'Clear';r.el.classList.toggle('live',!!t);r.path?.classList.toggle('occupied',!!t)}
 if(state.log.join('|')!==(deltas.join('|'))){
  deltas=[...state.log];$('log').replaceChildren(...deltas.map(line=>{const li=document.createElement('li');li.textContent=line;return li}))
 }
}
function press(a){if(!a)return;if(!game.act(state,a)&&!state.stop){state.log.unshift('Control locked. Follow the highlighted next action.');state.log.length=Math.min(5,state.log.length)}paint();visual();saveShift()}
$('mainAction').onclick=()=>press(action);$('gates').onclick=()=>press('gates');$('bars').onclick=()=>press('restraints');$('emergency').onclick=()=>press('emergency');
$('help').onclick=()=>{$('guide').showModal()};
$('rides').onclick=()=>{$('ridePicker').showModal()};
$('selectSik').onclick=()=>{$('ridePicker').close();useRide('sik')};
$('selectMumbo').onclick=()=>{$('ridePicker').close();useRide('mumbo')};
$('cameraReset').onclick=()=>{model.reset();visual()};
$('restart').onclick=()=>{$('modePicker').showModal()};
function frame(now){
 if(prior&&!document.hidden&&!$('guide').open&&!$('modePicker').open&&!$('ridePicker').open)game.tick(state,(now-prior)/1000);
 prior=now;if(!document.hidden&&now>=saveAt){saveAt=now+2000;saveShift()}if(!document.hidden){visual(now);if(now>=refresh){paint();refresh=now+160}}requestAnimationFrame(frame)
}
for(const mode of ['practice','peak'])$(mode).onclick=()=>{state=game.create(mode);prior=0;$('modePicker').close();saveShift();paint();visual()};
document.addEventListener('visibilitychange',()=>{prior=0;if(document.hidden)saveShift()});
function androidBack(){if($('ridePicker').open){$('ridePicker').close();return true}if($('guide').open){$('guide').close();return true}if($('modePicker').open){$('modePicker').close();return true}saveShift();return false}
let initially='sik';try{initially=localStorage.getItem('ride-selected-v1')||initially}catch{}
useRide(initially);requestAnimationFrame(frame);
