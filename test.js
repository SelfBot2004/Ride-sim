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
