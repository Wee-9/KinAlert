import test from 'node:test';import assert from 'node:assert/strict';
import {SosController,fallbackAnalysis,freshLocation} from '../src/sos.mjs';
function fixture(){let now=1000000;let sent=[];let resolveAi;const c=new SosController({now:()=>now,uuid:()=> 'request-1234',submit:async p=>{sent.push(structuredClone(p));return {incidentId:'incident-1'};},analyze:()=>new Promise(r=>resolveAi=r)});return {c,sent,advance:ms=>{now+=ms;c.tick();},ai:v=>resolveAi(v)};}
test('4999ms does not send, 5000 sends once; sendNow race and late AI cannot mutate payload',async()=>{
 const f=fixture();f.c.start('witness');f.c.finishSpeech('พบคนล้ม');f.advance(4999);assert.equal(f.sent.length,0);f.advance(1);f.c.sendNow();await new Promise(setImmediate);assert.equal(f.sent.length,1);assert.equal(f.sent[0].reporterRole,'witness');f.ai({summary:'late',category:'unsafe'});await new Promise(setImmediate);assert.notEqual(f.sent[0].summary,'late');
});
test('cancel and hidden disarm pending work; resuming requires explicit new countdown',async()=>{
 const f=fixture();f.c.start('self');f.c.finishSpeech('รถเสีย');f.c.cancel();f.advance(6000);assert.equal(f.sent.length,0);
 f.c.start('self');f.c.finishSpeech('รถเสีย');f.c.visibility(false);f.advance(6000);f.c.visibility(true);assert.equal(f.sent.length,0);assert.equal(f.c.state.phase,'paused');f.c.resume();f.advance(5000);await new Promise(setImmediate);assert.equal(f.sent.length,1);
});
test('failed send retries same immutable request only on user action, offline never auto sends',async()=>{
 let attempts=[];const c=new SosController({now:()=>1000,uuid:()=> 'same-request',submit:async p=>{attempts.push(p);throw Error('offline');}});c.start('self');c.finishSpeech('หลงทาง');await c.sendNow();assert.equal(c.state.phase,'retry');await c.retry();assert.equal(attempts.length,2);assert.deepEqual(attempts[0],attempts[1]);
});
test('empty speech never arms and stale GPS stays unavailable; role remains caller selected',()=>{
 const f=fixture();f.c.start('self');f.c.finishSpeech('  ');f.advance(6000);assert.equal(f.sent.length,0);
 assert.equal(freshLocation({latitude:1,longitude:2,accuracyMeters:1,capturedAt:0},121000),null);
 assert.equal(fallbackAnalysis('ไม่แน่ใจ').category,'unknown');
});
test('schema-invalid or invented AI result cannot replace original fallback before deadline',async()=>{
 const f=fixture();f.c.start('witness');f.c.finishSpeech('พบคนล้ม');f.ai({category:'diagnosis',summary:'โทร 9999999999',suggestedAgencyIds:['fake']});await new Promise(setImmediate);assert.equal(f.c.state.analysisSource,'rules');assert.equal(f.c.state.analysis.summary,'พบคนล้ม');
});
test('unknown submission cannot be discarded with countdown cancel or become a second incident',async()=>{
 let attempts=[];const c=new SosController({uuid:()=> 'unresolved-request',submit:async p=>{attempts.push(p);throw Error('response_lost');}});c.start('self');c.finishSpeech('รถเสีย');await c.sendNow();c.cancel();assert.equal(c.state.phase,'retry');assert.throws(()=>c.start('self'));await c.retry();assert.equal(attempts[0].requestId,attempts[1].requestId);
});
test('reset invalidates old submit success/failure without modifying the next session',async()=>{
 for(const success of [true,false]){let settle;const c=new SosController({submit:()=>new Promise((resolve,reject)=>{settle=()=>success?resolve({incidentId:'old'}):reject(Error('session_changed'));})});c.start('self');c.finishSpeech('รถเสีย');const pending=c.sendNow();c.reset();c.start('witness');settle();await pending;assert.equal(c.state.phase,'listening');assert.equal(c.state.reporterRole,'witness');}
});
