import test from 'node:test';
import assert from 'node:assert/strict';
import { FamilyService, MemoryDatabase } from '../src/family/domain.ts';

const event = (requestId = 'req-12345678') => ({requestId,reporterRole:'witness',originalText:'พบคนล้ม',summary:'พบคนล้ม',category:'injury_report',requestedHelp:'',agencyIds:['medical'],analysisSource:'rules',location:null});
async function setup() {
  const db = new MemoryDatabase(); let now = 1000000;
  const app = new FamilyService(db, () => now);
  const family = await app.createFamily('alice', 'บ้านเรา', 'Alice');
  const invite = await app.invite('alice', family.familyId);
  await app.accept('bob', invite.token, 'Bob');
  return {db,app,id:family.familyId,advance:(ms:number)=>{now+=ms;}};
}
test('single-use invite, one family, five-member limit and owner boundary',async()=>{
  const {app,id}=await setup(); const invite=await app.invite('alice',id);
  await app.accept('carol',invite.token,'Carol');
  await assert.rejects(app.accept('dave',invite.token,'Dave'),/invite_used/);
  await assert.rejects(app.createFamily('bob','other','Bob'),/already_in_family/);
  await assert.rejects(app.invite('bob',id),/owner_required/);
  for(const uid of ['dave','eve']) {const i=await app.invite('alice',id);await app.accept(uid,i.token,uid);}
  const full=await app.invite('alice',id);
  await assert.rejects(app.accept('frank',full.token,'Frank'),/family_full/);
});
test('invite expires at exactly 24 hours and concurrent accepts have one winner',async()=>{
  const {app,id,advance}=await setup();const old=await app.invite('alice',id);advance(86400000);
  await assert.rejects(app.accept('carol',old.token,'Carol'),/invite_expired/);
  const fresh=await app.invite('alice',id);
  const results=await Promise.allSettled(['carol','dave'].map(u=>app.accept(u,fresh.token,u)));
  assert.equal(results.filter(r=>r.status==='fulfilled').length,1);
});
test('devices rotate idempotently, enforce two registrations and never leak tokens',async()=>{
  const {app}=await setup();
  await app.device('bob','device-111','token-one');await app.device('bob','device-111','rotated');
  await app.device('bob','device-222','token-two');
  await assert.rejects(app.device('bob','device-333','token-three'),/device_limit/);
  const home=await app.bootstrap('alice');assert.ok(!JSON.stringify(home).includes('rotated'));
  await app.removeDevice('bob','device-111');await app.device('bob','device-333','token-three');
});
test('incident/outbox atomic, idempotent frozen payload and recipient membership boundaries',async()=>{
  const {app,db,id}=await setup();await app.device('bob','device-111','secret-token');
  const receipt=await app.createIncident('alice',id,event());
  const again=await app.createIncident('alice',id,event());assert.equal(receipt.incidentId,again.incidentId);
  assert.equal((await db.list('pushOutbox')).length,1);
  await assert.rejects(app.createIncident('alice',id,{...event(),originalText:'changed'}),/idempotency_conflict/);
  await assert.rejects(app.detail('outsider',id,receipt.incidentId),/forbidden/);
  const invite=await app.invite('alice',id);await app.accept('carol',invite.token,'Carol');
  await assert.rejects(app.detail('carol',id,receipt.incidentId),/forbidden/);
  await app.removeMember('alice',id,'bob');
  await assert.rejects(app.detail('bob',id,receipt.incidentId),/forbidden/);
});
test('ack is recipient-only, first timestamp stable; only sender may resolve',async()=>{
  const {app,id,advance}=await setup();const r=await app.createIncident('alice',id,event());
  await assert.rejects(app.mark('alice',id,r.incidentId,'ack'),/recipient_required/);
  await app.mark('bob',id,r.incidentId,'opened');await app.mark('bob',id,r.incidentId,'ack');
  const before=await app.detail('bob',id,r.incidentId);advance(1000);await app.mark('bob',id,r.incidentId,'ack');
  assert.deepEqual((await app.detail('bob',id,r.incidentId)).acks,before.acks);
  await assert.rejects(app.status('bob',id,r.incidentId,'resolved'),/sender_required/);
  await app.status('alice',id,r.incidentId,'resolved');assert.equal((await app.detail('bob',id,r.incidentId)).status,'resolved');
});
test('no recipients is explicit; stale/invalid GPS and arbitrary agencies are rejected',async()=>{
  const db=new MemoryDatabase();const app=new FamilyService(db,()=>1000000);const f=await app.createFamily('solo','บ้าน','Solo');
  assert.equal((await app.createIncident('solo',f.familyId,event())).pushState,'no_recipients');
  await assert.rejects(app.createIncident('solo',f.familyId,{...event('req-other123'),agencyIds:['made-up']}),/invalid_agency/);
  await assert.rejects(app.createIncident('solo',f.familyId,{...event('req-other456'),location:{latitude:95,longitude:0,accuracyMeters:2,capturedAt:new Date(0).toISOString()}}),/invalid_location/);
});
test('outbox lease excludes concurrent workers, retries three times and drops removed recipients',async()=>{
  const {app,db,id,advance}=await setup();await app.device('bob','device-111','secret-token');await app.createIncident('alice',id,event());
  const [job]=await db.list('pushOutbox');const claims=await Promise.all([app.claim(job.id),app.claim(job.id)]);
  assert.equal(claims.filter(Boolean).length,1);const c=claims.find(Boolean)!;await app.finish(c,false);
  assert.equal(await app.claim(job.id),null);advance(60000);const c2=await app.claim(job.id);assert.ok(c2);await app.finish(c2,false);
  advance(60000);const c3=await app.claim(job.id);assert.ok(c3);await app.finish(c3,false);advance(60000);assert.equal(await app.claim(job.id),null);
  await app.createIncident('alice',id,event('req-second12'));const due=(await db.list('pushOutbox')).find(j=>j.state==='pending')!;
  await app.removeMember('alice',id,'bob');assert.equal(await app.claim(due.id),null);
});
