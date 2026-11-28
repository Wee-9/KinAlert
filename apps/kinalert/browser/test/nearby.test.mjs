import test from 'node:test';
import assert from 'node:assert/strict';
import * as nearby from '../src/nearby.mjs';

const origin={latitude:13.75,longitude:100.5,accuracyMeters:20,capturedAt:'2026-11-02T00:00:00.000Z'};
const hospital=(id,lat=13.751,tags={})=>({type:'node',id,lat,lon:100.5,tags:{amenity:'hospital','name:th':'โรงพยาบาลทดสอบ',...tags}});
const payload={elements:[hospital(1),{type:'way',id:2,center:{lat:13.752,lon:100.5},tags:{amenity:'police',name:'สถานีตำรวจทดสอบ'}}]};
const setup=(options={})=>new nearby.NearbyController({catalogLoader:null,locate:async()=>origin,fetcher:async()=>Response.json(payload),...options});
const catalogFixture=()=>({version:1,publishedAt:'2026-11-01T02:46:19Z',license:'ODbL-1.0',attribution:'© OpenStreetMap contributors; extract by Geofabrik',coverage:{type:'MultiPolygon',coordinates:[[[[97,5],[106,5],[106,21],[97,21],[97,5]],[[99,6],[100,6],[100,7],[99,7],[99,6]]]]},places:[{id:'gf:point:1',type:'hospital',name:'โรงพยาบาลจากชุดข้อมูล',latitude:13.751,longitude:100.5},{id:'gf:area:2',type:'police',name:'สถานีตำรวจจากชุดข้อมูล',latitude:13.752,longitude:100.5}]});

test('explicit AED tag normalizes recorded details and does not infer a device from a hospital',async()=>{
  const raw={elements:[{type:'node',id:90,lat:13.751,lon:100.5,tags:{emergency:'defibrillator',access:'customers',opening_hours:'24/7','defibrillator:location':'Behind gate'}},{type:'node',id:91,lat:13.752,lon:100.5,tags:{amenity:'hospital',defibrillator:'yes'}},{type:'node',id:92,lat:13.753,lon:100.5,tags:{emergency:'defibrillator','disused:emergency':'defibrillator'}}]};
  const rows=nearby.normalizePlaces(raw,origin);assert.equal(rows.length,2);assert.equal(rows[0].type,'aed');assert.equal(rows[0].name,'จุด AED (ไม่ระบุชื่อ)');assert.equal(rows[0].access,'customers');assert.equal(rows[0].openingHours,'24/7');assert.equal(rows[0].locationDescription,'Behind gate');assert.equal(rows[1].type,'hospital');assert.equal('available' in rows[0],false);
  const c=setup({fetcher:async(_,init)=>{assert.match(new URLSearchParams(init.body).get('data'),/emergency=defibrillator/);return Response.json(raw);}});await c.load();assert.equal(c.state.places[0].type,'aed');
});

test('v3 catalog preserves distinct AEDs on different floors and reports retrieval date separately',async()=>{
  const devices=[1,2].map(i=>({id:'osm:node:'+i,type:'aed',name:'AED',latitude:13.751,longitude:100.5,locationDescription:'Floor '+i}));
  const catalog={...catalogFixture(),version:3,source:{aed:{url:'https://openaedmap.org/api/v1/countries/TH.geojson',retrievedAt:'2026-11-02T03:00:00Z',sha256:'0'.repeat(64),recordCount:2}},places:[...catalogFixture().places,...devices]};
  const c=setup({catalogLoader:async()=>catalog});await c.load();assert.equal(c.state.status,'ready');assert.equal(c.state.aedDataDate,'2026-11-02');assert.equal(c.state.dataDate,'2026-11-01');assert.equal(c.state.places.filter(p=>p.type==='aed').length,2);
  assert.throws(()=>nearby.normalizeCatalog({...catalog,source:{}},origin),/invalid_catalog/);
  assert.throws(()=>nearby.normalizeCatalog({...catalog,places:[...catalog.places,{...devices[0],id:'osm:node:3',access:123}]},origin),/invalid_catalog/);
});

test('fire stations normalize from OSM and v2 catalog, stay sorted and appear in external query',async()=>{
  const raw={elements:[{type:'way',id:9,center:{lat:13.751,lon:100.5},tags:{amenity:'fire_station','name:th':'สถานีดับเพลิงทดสอบ'}},{type:'node',id:10,lat:13.752,lon:100.5,tags:{amenity:'fire_station'}}]};
  const rows=nearby.normalizePlaces(raw,origin);
  assert.equal(rows.length,2);assert.equal(rows[0].type,'fire_station');assert.equal(rows[1].name,'สถานีดับเพลิง (ไม่ระบุชื่อ)');
  const catalog={...catalogFixture(),version:2,places:[...catalogFixture().places,{id:'gf:point:9',type:'fire_station',name:'สถานีดับเพลิงจริง',latitude:13.7505,longitude:100.5}]};
  assert.equal(nearby.normalizeCatalog(catalog,origin)[0].type,'fire_station');
  const c=setup({fetcher:async(_,init)=>{assert.match(new URLSearchParams(init.body).get('data'),/amenity=fire_station/);return Response.json(raw);}});
  await c.load();assert.equal(c.state.status,'ready');assert.equal(c.state.places[0].type,'fire_station');
});

test('a fire station remains available to its filter even when other facility types fill the all-results cap',async()=>{
  const hospitals=Array.from({length:105},(_,i)=>({id:'gf:point:'+String(1000+i),type:'hospital',name:'Hospital '+i,latitude:13.75001+i*0.000001,longitude:100.5}));
  const catalog={...catalogFixture(),version:2,places:[...hospitals,{id:'gf:point:9',type:'fire_station',name:'สถานีดับเพลิงใกล้เคียง',latitude:13.76,longitude:100.5}]};
  const c=setup({catalogLoader:async()=>catalog});await c.load();
  assert.equal(c.state.places.filter(p=>p.type==='hospital').length,100);
  assert.equal(c.state.places.filter(p=>p.type==='fire_station').length,1);
});

test('covered location uses genuine dated catalog without contacting failing Overpass, and caches only public data',async()=>{
  let loads=0,queries=0,time=100000;
  const c=setup({now:()=>time,catalogLoader:async()=>{loads++;return catalogFixture();},fetcher:async()=>{queries++;throw Error('upstream unavailable');}});
  await c.load();assert.equal(c.state.status,'ready');assert.equal(c.state.source,'thailand_catalog');assert.equal(c.state.dataDate,'2026-11-01');assert.equal(c.state.places[0].name,'โรงพยาบาลจากชุดข้อมูล');assert.equal(c.state.places[0].distanceMeters,111);assert.equal(queries,0);
  c.reset();assert.equal(c.state.location,null);time+=60001;await c.load();assert.equal(loads,1);assert.equal(c.state.status,'ready');assert.equal(queries,0);
});

test('catalog coverage respects holes, avoids claiming overseas coverage and refuses malformed catalog',()=>{
  assert.equal(typeof nearby.normalizeCatalog,'function');
  assert.equal(nearby.normalizeCatalog(catalogFixture(),{latitude:0,longitude:0}),null);
  assert.equal(nearby.normalizeCatalog(catalogFixture(),{latitude:6.5,longitude:99.5}),null);
  assert.throws(()=>nearby.normalizeCatalog({...catalogFixture(),publishedAt:''},origin),/invalid_catalog/);
  assert.throws(()=>nearby.normalizeCatalog({...catalogFixture(),coverage:{type:'MultiPolygon',coordinates:[]}},origin),/invalid_catalog/);
  assert.throws(()=>nearby.normalizeCatalog({...catalogFixture(),places:[{...catalogFixture().places[0],latitude:999}]},origin),/invalid_catalog/);
});

test('outside catalog coverage or missing asset retains live search, and reset discards a late catalog response',async()=>{
  const foreign={...origin,latitude:51.5,longitude:-0.1};let queries=0;
  const c=setup({locate:async()=>foreign,catalogLoader:async()=>catalogFixture(),fetcher:async()=>{queries++;return Response.json({elements:[]});}});
  await c.load();assert.equal(c.state.status,'ready');assert.equal(c.state.source,'overpass');assert.equal(queries,1);
  const missing=setup({catalogLoader:async()=>{throw Error('asset missing');}});await missing.load();assert.equal(missing.state.places.length,2);
  let release,signal;const pending=setup({catalogLoader:async s=>{signal=s;return new Promise(r=>{release=r;});}});
  const promise=pending.load();await Promise.resolve();assert.equal(pending.state.status,'loading');pending.reset();assert.equal(signal.aborted,true);release(catalogFixture());await promise;assert.equal(pending.state.status,'idle');assert.equal(pending.state.location,null);
});

test('failed live request cooldown starts after response, so slow busy responses cannot retry immediately',async()=>{
  let time=100000,calls=0;
  const c=setup({now:()=>time,fetcher:async()=>{calls++;time+=35000;return new Response('',{status:502});}});
  await c.load();await c.load();assert.equal(calls,1);assert.equal(c.state.error,'service_busy');
  time+=30001;await c.load();assert.equal(calls,2);
});

test('normalizes node/way/relation hospitals and police; sorts by straight-line distance',()=>{
  assert.equal(typeof nearby.normalizePlaces,'function');
  const rows=nearby.normalizePlaces({elements:[...payload.elements,{type:'relation',id:3,center:{lat:13.753,lon:100.5},tags:{healthcare:'hospital',name:'Hospital'}}]},origin);
  assert.deepEqual(rows.map(p=>p.id),['node/1','way/2','relation/3']);
  assert.deepEqual(rows.map(p=>p.type),['hospital','police','hospital']);
  assert.equal(rows[0].name,'โรงพยาบาลทดสอบ');
  assert.ok(rows[0].distanceMeters>110&&rows[0].distanceMeters<112);
  assert.equal(nearby.distanceMeters(origin,origin),0);
});

test('rejects invalid/irrelevant/closed/far points and deduplicates same named facility nearby',()=>{
  assert.equal(typeof nearby.normalizePlaces,'function');
  const rows=nearby.normalizePlaces({elements:[hospital(1),hospital(1),hospital(2,13.7511),hospital(3,13.76),hospital(4,91),hospital(5,14.75),hospital(6,13.75,{amenity:'clinic'}),hospital(7,13.75,{disused:'yes'}),hospital(8,'13.75'),{...hospital(9),lon:Infinity},hospital(10,13.75,{abandoned:'yes'}),hospital(11,13.75,{healthcare:'hospital',amenity:'hospital','disused:amenity':'hospital'})]},origin);
  assert.deepEqual(rows.map(p=>p.id),['node/1','node/3']);
});

test('does not present partial, malformed Overpass responses as empty or complete results',()=>{
  assert.equal(typeof nearby.normalizePlaces,'function');
  for(const value of [{},{elements:null},{remark:'runtime error: timed out',...payload}])assert.throws(()=>nearby.normalizePlaces(value,origin),/invalid_response/);
});

test('directions encode the selected destination and leave origin to Maps',()=>{
  assert.equal(typeof nearby.directionsUrl,'function');
  const u=new URL(nearby.directionsUrl({latitude:13.751,longitude:100.5}));
  assert.equal(u.origin,'https://www.google.com');
  assert.equal(u.pathname,'/maps/dir/');
  assert.equal(u.searchParams.get('api'),'1');
  assert.equal(u.searchParams.get('destination'),'13.751,100.5');
  assert.equal(u.searchParams.has('origin'),false);
  assert.throws(()=>nearby.directionsUrl({latitude:NaN,longitude:0}),/invalid_location/);
});

test('loads one bounded POST query with no credentials and caches successful searches for a minute',async()=>{
  assert.equal(typeof nearby.NearbyController,'function');
  let calls=0,time=100000;
  const c=setup({now:()=>time,fetcher:async(url,init)=>{
    calls++;assert.equal(url,'https://overpass-api.de/api/interpreter');assert.equal(init.method,'POST');assert.equal(init.credentials,'omit');
    const query=new URLSearchParams(init.body).get('data');
    assert.match(query,/around:10000,13.75,100.5/);assert.match(query,/hospital/);assert.match(query,/police/);assert.match(query,/out center/);assert.ok(init.signal);
    return Response.json(payload);
  }});
  assert.equal(c.state.status,'idle');await c.load();assert.equal(c.state.status,'ready');assert.equal(c.state.places.length,2);await c.load();assert.equal(calls,1);
  time+=60001;await c.load();assert.equal(calls,2);
});

test('permission denial, unsupported GPS, timeout and offline/network/service errors remain retryable',async()=>{
  assert.equal(typeof nearby.NearbyController,'function');
  for(const [code,expected] of [[1,'permission_denied'],[2,'position_unavailable'],[3,'location_timeout']]){
    const c=setup({locate:async()=>{throw {code};}});await c.load();assert.equal(c.state.status,'error');assert.equal(c.state.error,expected);assert.deepEqual(c.state.places,[]);
  }
  for(const [fetcher,expected] of [[async()=>{throw new TypeError('fetch');},'service_unavailable'],[async()=>new Response('',{status:429}),'service_busy'],[async()=>new Response('',{status:406}),'service_busy'],[async()=>new Response('',{status:500}),'service_unavailable'],[async()=>Response.json({}),'invalid_response'],[async()=>{throw new DOMException('timeout','TimeoutError');},'query_timeout']]){
    const c=setup({fetcher});await c.load();assert.equal(c.state.status,'error');assert.equal(c.state.error,expected);
  }
  const c=setup({online:()=>false});await c.load();assert.equal(c.state.error,'offline');
  const unavailable=setup({locate:async()=>{throw Error('unsupported');}});await unavailable.load();assert.equal(unavailable.state.error,'unsupported');
});

test('query failure waits at least 30 seconds before another request but can retry afterwards',async()=>{
  let calls=0,time=100000;
  const c=setup({now:()=>time,fetcher:async()=>{calls++;return new Response('',{status:429});}});
  await c.load();assert.equal(calls,1);assert.equal(c.state.error,'service_busy');
  time+=29000;await c.load();assert.equal(calls,1);
  time+=1001;await c.load();assert.equal(calls,2);
});

test('invalid GPS is rejected before querying; empty successful results are ready',async()=>{
  assert.equal(typeof nearby.NearbyController,'function');
  let queried=false;const c=setup({locate:async()=>({...origin,latitude:100}),fetcher:async()=>{queried=true;return Response.json(payload);}});
  await c.load();assert.equal(c.state.error,'invalid_location');assert.equal(queried,false);
  const empty=setup({fetcher:async()=>Response.json({elements:[]})});await empty.load();assert.equal(empty.state.status,'ready');assert.deepEqual(empty.state.places,[]);
});

test('single flight and reset discard late geolocation and query results',async()=>{
  assert.equal(typeof nearby.NearbyController,'function');
  let release,calls=0;const locating=new Promise(r=>{release=r;});
  const c=setup({locate:()=>{calls++;return locating;}});const first=c.load();await c.load();assert.equal(calls,1);assert.equal(c.state.status,'locating');c.reset();release(origin);await first;assert.equal(c.state.status,'idle');assert.equal(c.state.location,null);
  let resolveFetch,signal;const d=setup({fetcher:async(_,init)=>{signal=init.signal;return new Promise(r=>{resolveFetch=r;});}});
  const second=d.load();await Promise.resolve();assert.equal(d.state.status,'loading');d.reset();assert.equal(signal.aborted,true);resolveFetch(Response.json(payload));await second;assert.equal(d.state.status,'idle');assert.deepEqual(d.state.places,[]);
});
