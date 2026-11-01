import test from 'node:test';import assert from 'node:assert/strict';
import {SosController,fallbackAnalysis,freshLocation} from '../src/sos.mjs';
function fixture(){let now=1000000;let sent=[];const c=new SosController({now:()=>now,uuid:()=> 'request-1234',submit:async p=>{sent.push(structuredClone(p));return {incidentId:'incident-1',aiState:'pending'};}});return {c,sent,advance:ms=>{now+=ms;c.tick();}};}
test('4999ms does not send, 5000 sends once; server AI pending does not hold family receipt',async()=>{
 const f=fixture();f.c.start('witness',{aiConsentVersion:'2026-11-01-v1'});f.c.finishSpeech('พบคนล้ม');f.advance(4999);assert.equal(f.sent.length,0);f.advance(1);f.c.sendNow();await new Promise(setImmediate);assert.equal(f.sent.length,1);assert.equal(f.sent[0].reporterRole,'witness');assert.equal(f.sent[0].aiConsentVersion,'2026-11-01-v1');assert.equal(f.c.state.phase,'active');assert.equal(f.sent[0].summary,'พบคนล้ม');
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
test('pre-countdown cloud analysis hook is not used; consent is absent from legacy/off requests',async()=>{
 let calls=0;const c=new SosController({analyze:()=>{calls++;return Promise.resolve(null);},submit:async()=>({incidentId:'i'})});c.start('self');c.finishSpeech('รถเสีย');await new Promise(setImmediate);assert.equal(calls,0);await c.sendNow();assert.equal(c.frozen.aiConsentVersion,undefined);assert.equal(c.frozen.analysisSource,'rules');
});
test('unknown submission cannot be discarded with countdown cancel or become a second incident',async()=>{
 let attempts=[];const c=new SosController({uuid:()=> 'unresolved-request',submit:async p=>{attempts.push(p);throw Error('response_lost');}});c.start('self');c.finishSpeech('รถเสีย');await c.sendNow();c.cancel();assert.equal(c.state.phase,'retry');assert.throws(()=>c.start('self'));await c.retry();assert.equal(attempts[0].requestId,attempts[1].requestId);
});
test('reset invalidates old submit success/failure without modifying the next session',async()=>{
 for(const success of [true,false]){let settle;const c=new SosController({submit:()=>new Promise((resolve,reject)=>{settle=()=>success?resolve({incidentId:'old'}):reject(Error('session_changed'));})});c.start('self');c.finishSpeech('รถเสีย');const pending=c.sendNow();c.reset();c.start('witness');settle();await pending;assert.equal(c.state.phase,'listening');assert.equal(c.state.reporterRole,'witness');}
});
