'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const api = require('../src/lost-kingdom-water-slot.js');
const cfg = require('../data/lost-kingdom-water-slot.json');
const clone = () => structuredClone(cfg);
const epoch = '2027-05-01';
function fixture() {
  // Synthetic only, deliberately not production evidence.
  const c = clone();
  c.footprint_status = 'independently_verified';
  for (const v of c.variants) {
    v.geometry = {asset_id: 'test_' + v.id, asset_sha256:'b'.repeat(64)};
    Object.keys(v.evidence).filter(k=>k.endsWith('_review')).forEach((k,i)=> {
      v.evidence[k] = {result:'passed',reviewer:'TEST REVIEWER',evidence_sha256:String(i).repeat(64),reviewed_date:'2026-12-28'};
    });
    v.installation_date = v.id === 'maji' ? '2027-01-01' : '2005-01-01';
    v.removal_date = v.id === 'maji' ? null : '2024-01-01';
  }
  return c;
}
function empty(r) { assert.equal(r.selected,'none'); assert.equal(r.assets.length,0); }
test('checked-in config validates and neither variant spawns',()=> {
  assert.ok(api.validate(cfg)); empty(api.select(cfg)); empty(api.select(cfg,'lost-river-ride','2015-01-01')); empty(api.select(cfg,'maji',epoch));
});
test('array, combined, unknown and null selections rejected, no accidental fallback',()=>{
  for(const request of [['lost-river-ride','maji'],'lost-river-ride+maji','other',null]) empty(api.select(fixture(),request,epoch));
});
test('invalid or incomplete config fails closed',()=>{
  for(const c of [null,{}, {...clone(),variants:[]}, {...clone(), variants:[cfg.variants[0],cfg.variants[0]]}]) empty(api.select(c,'maji',epoch));
});
test('holds cannot be bypassed merely by supplying an asset',()=>{
 const c=clone(); c.footprint_status='independently_verified'; c.variants[1].geometry={asset_id:'test_maji',asset_sha256:'a'.repeat(64)};
 empty(api.select(c,'maji',epoch));
});
test('all reviews must exist and have passing result, evidence digest, reviewer and review date',()=>{
  for(const key of ['geometry_review','epoch_review','footprint_review','quality_review']){
    const c=fixture(); c.variants[1].evidence[key]=null; empty(api.select(c,'maji',epoch));
  }
  const c=fixture(); c.variants[1].evidence.geometry_review.evidence_sha256='invalid'; empty(api.select(c,'maji',epoch));
});
test('epoch mandatory and real ISO calendar date required',()=>{
 for(const d of [undefined,'2027-02-31','2027','2027-2-1','now']) empty(api.select(fixture(),'maji',d));
});
test('historical end date required and interval is half-open',()=>{
 const c=fixture(); assert.equal(api.select(c,'lost-river-ride','2023-12-31').selected,'lost-river-ride');
 empty(api.select(c,'lost-river-ride','2024-01-01')); empty(api.select(c,'maji','2026-12-31'));
 c.variants[0].removal_date=null; empty(api.select(c,'lost-river-ride','2023-12-31'));
});
test('switch result replaces site list; asset list at most one, immutable, none clears',()=>{
 const c=fixture(); let active=api.select(c,'lost-river-ride','2019-01-01').assets;
 assert.equal(active.length,1); assert.ok(active[0].id.includes('lost-river'));
 active=api.select(c,'maji',epoch).assets; assert.equal(active.length,1); assert.ok(active[0].id.includes('maji'));
 assert.throws(()=>active.push({}),TypeError); assert.equal(api.select(c,'none',epoch).assets.length,0);
});
test('browser-style script global entry runs the production configuration fail-closed',()=>{
 const context=vm.createContext({}); vm.runInContext(fs.readFileSync(path.join(__dirname,'../src/lost-kingdom-water-slot.js'),'utf8'),context);
 const browserAPI=context.LostKingdomWaterSlot;
 for(const request of ['none','maji','lost-river-ride']) empty(browserAPI.select(cfg,request,epoch));
});
