import test from 'node:test';
import assert from 'node:assert/strict';
import {FamilyService,MemoryDatabase} from '../src/family/domain.ts';
import {claimAnalysis,finishAnalysis,processAnalysis} from '../src/family/analysis.ts';
const consent='2026-11-01-v1';
const result={category:'vehicle_issue',summary:'รถเสีย ต้องการให้มารับ',requestedHelp:'มารับ',suggestedAgencyIds:[],uncertainty:false};
const event=(requestId='summary-request')=>({requestId,reporterRole:'witness',originalText:'พบรถเสีย ช่วยมารับหน่อย',summary:'พบรถเสีย ช่วยมารับหน่อย',category:'vehicle_issue',requestedHelp:'',agencyIds:[],analysisSource:'rules',location:{latitude:13,longitude:100,accuracyMeters:20,capturedAt:new Date(1000000).toISOString()},aiConsentVersion:consent});
async function setup(){let now=1000000;const db=new MemoryDatabase();const app=new FamilyService(db,()=>now);const {familyId}=await app.createFamily('alice','บ้านสมมติ','Alice');const invite=await app.invite('alice',familyId);await app.accept('bob',invite.token,'Bob');await app.device('alice','test-device','fake-registration');return {db,app,fid:familyId,advance:(ms:number)=>now+=ms};}

test('consented incident creates one durable summary job and Push before analysis, retry stays immutable',async()=>{
 const f=await setup();const receipt=await f.app.createIncident('bob',f.fid,event(),{aiEnabled:true});assert.equal(receipt.aiState,'pending');assert.equal((await f.db.list('analysisJobs')).length,1);assert.equal((await f.db.list('pushOutbox')).length,1);
 const again=await f.app.createIncident('bob',f.fid,event(),{aiEnabled:true});assert.equal(again.incidentId,receipt.incidentId);assert.equal((await f.db.list('analysisJobs')).length,1);
 const legacy={...event('legacy')};delete legacy.aiConsentVersion;await f.app.createIncident('bob',f.fid,legacy,{aiEnabled:true});await f.app.createIncident('bob',f.fid,event('flag-off'),{aiEnabled:false});assert.equal((await f.db.list('analysisJobs')).length,1);
 await assert.rejects(f.app.createIncident('bob',f.fid,{...event('invalid-consent'),aiConsentVersion:'bad'},{aiEnabled:true}),/invalid_ai_consent/);
});
test('held AI does not block receipt and one lease forwards only text and role, finish preserves original and ack',async()=>{
 const f=await setup();const receipt=await f.app.createIncident('bob',f.fid,event(),{aiEnabled:true});let release!:(v:any)=>void;let calls=0;
 const work=processAnalysis(f.app,async input=>{calls++;assert.deepEqual(Object.keys(input).sort(),['reporterRole','text']);assert.equal(input.reporterRole,'witness');return new Promise(resolve=>release=resolve);},receipt.incidentId);
 await new Promise(setImmediate);await processAnalysis(f.app,async()=>{calls++;return result;},receipt.incidentId);assert.equal(calls,1);assert.equal((await f.app.detail('alice',f.fid,receipt.incidentId)).ai.state,'pending');
 await f.app.mark('alice',f.fid,receipt.incidentId,'ack');release(result);await work;const detail=await f.app.detail('alice',f.fid,receipt.incidentId);assert.equal(detail.ai.state,'ready');assert.equal(detail.ai.summary,result.summary);assert.equal(detail.originalText,event().originalText);assert.equal(detail.summary,event().summary);assert.equal(detail.analysisSource,'rules');assert.ok(detail.acks.alice.acknowledgedAt);assert.equal(detail.revision,1);
 await assert.rejects(f.app.detail('outsider',f.fid,receipt.incidentId),/forbidden/);
});
test('AI unavailable, quota, expired or revoked sender never invent a summary or invoke provider unnecessarily',async()=>{
 for(const mode of ['unavailable','quota','expired','revoked']){const f=await setup();const r=await f.app.createIncident('bob',f.fid,event(),{aiEnabled:true});let calls=0;
  if(mode==='quota')f.db.docs.set('aiUsage/user_bob',{day:0,count:20});if(mode==='expired')f.advance(180000);if(mode==='revoked')await f.app.removeMember('alice',f.fid,'bob');
  await processAnalysis(f.app,async()=>{calls++;return null;},r.incidentId);assert.equal(calls,mode==='unavailable'?1:0);const stored=await f.db.get('families/'+f.fid+'/incidents/'+r.incidentId);assert.equal(stored!.ai.state,'unavailable');assert.equal(stored!.ai.summary,undefined);assert.equal(stored!.originalText,event().originalText);
 }
});
test('closed event and stale lease cannot overwrite status or newer summary result',async()=>{
 const f=await setup();const r=await f.app.createIncident('bob',f.fid,event(),{aiEnabled:true});const old=await claimAnalysis(f.app,r.incidentId);assert.ok(old);f.advance(31000);const current=await claimAnalysis(f.app,r.incidentId);assert.ok(current);await finishAnalysis(f.app,old!,result);assert.equal((await f.app.detail('alice',f.fid,r.incidentId)).ai.state,'pending');
 await f.app.status('bob',f.fid,r.incidentId,'resolved');await finishAnalysis(f.app,current!,result);const d=await f.app.detail('alice',f.fid,r.incidentId);assert.equal(d.status,'resolved');assert.equal(d.revision,2);assert.equal(d.ai.state,'unavailable');
});

test('durable analysis rejects invented fact evidence before storing a ready result',async()=>{
 const f=await setup();const r=await f.app.createIncident('bob',f.fid,event(),{aiEnabled:true});
 const claim=await claimAnalysis(f.app,r.incidentId);assert.ok(claim);
 await finishAnalysis(f.app,claim!,{...result,facts:{event:{description:'รถชน',evidence:'รถชน'},injured:{count:1,description:'1 คน',evidence:'มีคนเจ็บ1คน'},urgency:{level:'urgent',reason:'เลือดออก',evidence:'เลือดออก'},observations:[]}});
 const stored=await f.app.detail('alice',f.fid,r.incidentId);assert.equal(stored.ai.state,'unavailable');assert.equal(stored.originalText,event().originalText);
});

test('durable grounded facts are stored as v4 while original and family acknowledgement are preserved',async()=>{
 const f=await setup();const r=await f.app.createIncident('bob',f.fid,event(),{aiEnabled:true});const claim=await claimAnalysis(f.app,r.incidentId);assert.ok(claim);
 await f.app.mark('alice',f.fid,r.incidentId,'ack');
 const facts={event:{description:'พบรถเสีย',evidence:'พบรถเสีย'},injured:{count:null,description:'ยังไม่ทราบจำนวน',evidence:''},urgency:{level:'unknown',reason:'ข้อมูลไม่เพียงพอ',evidence:''},observations:[]};
 await finishAnalysis(f.app,claim!,{...result,facts});
 const stored=await f.app.detail('alice',f.fid,r.incidentId);assert.equal(stored.ai.state,'ready');assert.equal(stored.ai.version,'family-summary-v4');assert.deepEqual(stored.ai.facts,facts);assert.equal(stored.originalText,event().originalText);assert.ok(stored.acks.alice.acknowledgedAt);
});
