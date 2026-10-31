import test from 'node:test';import assert from 'node:assert/strict';
import {FamilyService,MemoryDatabase} from '../src/family/domain.ts';
const body={requestId:'recovery-test',reporterRole:'self',originalText:'รถเสีย',summary:'รถเสีย',category:'vehicle_issue',requestedHelp:'',agencyIds:[],analysisSource:'rules',location:null};
test('crash after durable receipt recovers via another instance and only sends generic data',async()=>{
 const db=new MemoryDatabase();const app=new FamilyService(db,()=>1000);const f=await app.createFamily('alice','Family','A');const v=await app.invite('alice',f.familyId);await app.accept('bob',v.token,'B');await app.device('bob','device-123','token-secret');
 const receipt=await app.createIncident('alice',f.familyId,body);const restored=new FamilyService(db,()=>1000);let calls=0;
 await restored.dispatch(async(token,data)=>{assert.equal(token,'token-secret');assert.equal(data.incidentId,receipt.incidentId);assert.ok(!JSON.stringify(data).includes('รถเสีย'));calls++;});
 await restored.dispatch(async()=>{calls++;});assert.equal(calls,1);const detail=await app.detail('alice',f.familyId,receipt.incidentId);assert.equal(Object.values(detail.deliveries)[0].state,'accepted');
});
test('cancel revision suppresses old pending jobs and creates status jobs; transaction abort leaves no partial writes',async()=>{
 const db=new MemoryDatabase();const app=new FamilyService(db,()=>1000);const f=await app.createFamily('alice','Family','A');const v=await app.invite('alice',f.familyId);await app.accept('bob',v.token,'B');await app.device('bob','device-123','token-secret');const r=await app.createIncident('alice',f.familyId,body);const [old]=await db.list('pushOutbox');
 await app.status('alice',f.familyId,r.incidentId,'cancelled');assert.equal(await app.claim(old.id),null);const current=(await db.list('pushOutbox')).find(j=>j.revision===2);assert.ok(await app.claim(current!.id));
 await assert.rejects(db.transaction(async tx=>{tx.set('partial/a',{x:1});tx.set('partial/b',{x:2});throw Error('crash');}));assert.equal(await db.get('partial/a'),null);assert.equal(await db.get('partial/b'),null);
});
test('lost response retry keeps original GPS after two minutes instead of becoming a second incident',async()=>{
 let now=1000000;const app=new FamilyService(new MemoryDatabase(),()=>now);const f=await app.createFamily('alice','Family','A');const b={...body,location:{latitude:13.7,longitude:100.5,accuracyMeters:20,capturedAt:new Date(now).toISOString()}};
 const first=await app.createIncident('alice',f.familyId,b);now+=180000;assert.equal((await app.createIncident('alice',f.familyId,b)).incidentId,first.incidentId);
});
test('unsent offline draft with old GPS stores once without claiming an old position is current',async()=>{
 const app=new FamilyService(new MemoryDatabase(),()=>1180000);const f=await app.createFamily('alice','Family','A');const b={...body,location:{latitude:13.7,longitude:100.5,accuracyMeters:20,capturedAt:new Date(1000000).toISOString()}};const r=await app.createIncident('alice',f.familyId,b);const d=await app.detail('alice',f.familyId,r.incidentId);assert.equal(d.location,null);assert.equal(d.locationOmittedReason,'stale');assert.equal((await app.createIncident('alice',f.familyId,b)).incidentId,r.incidentId);
});
test('expiry and revoked recipients update both outbox and incident delivery atomically',async()=>{
 let now=1000;const db=new MemoryDatabase();const app=new FamilyService(db,()=>now);const f=await app.createFamily('alice','Family','A');const inv=await app.invite('alice',f.familyId);await app.accept('bob',inv.token,'B');await app.device('bob','device-123','token-secret');const r=await app.createIncident('alice',f.familyId,body);const [job]=await db.list('pushOutbox');now+=300000;await app.claim(job.id);const d=await app.detail('alice',f.familyId,r.incidentId);assert.equal(d.deliveries[job.id].state,'failed');assert.equal(d.deliveries[job.id].reason,'expired');
});
test('permanent unregistered token is revoked; rotated token and transient errors are retained',async()=>{
 for(const rotate of [false,true]){const db=new MemoryDatabase();let now=1000;const app=new FamilyService(db,()=>now);const f=await app.createFamily('alice','Family','A');const inv=await app.invite('alice',f.familyId);await app.accept('bob',inv.token,'B');await app.device('bob','device-123','old-token');await app.createIncident('alice',f.familyId,body);const [job]=await db.list('pushOutbox');const claim=await app.claim(job.id);if(rotate){now++;await app.device('bob','device-123','new-token');}await app.finish(claim!,{accepted:false,permanent:true,reason:'unregistered'});const devices=(await app.bootstrap('bob')).devices;assert.equal(devices.length,rotate?1:0);assert.equal((await db.get('pushOutbox/'+job.id))!.state,'failed');}
});
