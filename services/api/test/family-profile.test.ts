import test from 'node:test';
import assert from 'node:assert/strict';
import {FamilyService,MemoryDatabase} from '../src/family/domain.ts';
import {familyHandle} from '../src/family/http.ts';

const sample={fullName:'สมมติ ทดสอบ',nickname:'มิน',phone:'0812345678',contactEmail:'sample@example.test',bloodGroup:'O+',medicalConditions:'ข้อมูลสมมติโรคประจำตัว',drugAllergies:'ข้อมูลสมมติแพ้ยา',otherAllergies:'',emergencyContacts:[{name:'ญาติทดสอบ',phone:'0891234567',relationship:'แม่'}]};
async function setup(){const db=new MemoryDatabase();const app=new FamilyService(db,()=>1000);const {familyId:fid}=await app.createFamily('alice','บ้านทดสอบ','Alice');const invite=await app.invite('alice',fid);await app.accept('bob',invite.token,'Bob');return {app,db,fid};}
test('profile saves and clears health fields without changing membership or device registrations',async()=>{
 const {app,db,fid}=await setup();await app.device('alice','phone-one','private-token');
 await app.saveProfile('alice',sample);
 assert.equal((await app.profile('alice')).profile.bloodGroup,'O+');
 const user=await db.get('users/alice');assert.equal(user!.familyId,fid);assert.equal(user!.devices['phone-one'].registrationValue,'private-token');
 await app.saveProfile('alice',{...sample,drugAllergies:'',emergencyContacts:[]});
 assert.equal((await app.profile('alice')).profile.drugAllergies,'');
 assert.deepEqual((await app.profile('alice')).profile.emergencyContacts,[]);
 assert.ok(!JSON.stringify(await app.bootstrap('bob')).includes('ข้อมูลสมมติโรคประจำตัว'));
});
test('family can read profiles but outsiders and removed members cannot read either direction',async()=>{
 const {app,fid}=await setup();await app.saveProfile('alice',sample);await app.saveProfile('bob',{...sample,fullName:'สมาชิกสมมติ'});
 const view=await app.memberProfile('bob',fid,'alice');assert.equal(view.profile.drugAllergies,'ข้อมูลสมมติแพ้ยา');assert.ok(!JSON.stringify(view).includes('devices'));
 await assert.rejects(app.memberProfile('outsider',fid,'alice'),/forbidden/);
 await app.removeMember('alice',fid,'bob');
 await assert.rejects(app.memberProfile('bob',fid,'alice'),/forbidden/);
 await assert.rejects(app.memberProfile('alice',fid,'bob'),/forbidden/);
 assert.equal((await app.profile('bob')).profile.fullName,'สมาชิกสมมติ');
});
test('only owner labels relationships and relationship changes never grant owner rights',async()=>{
 const {app,fid}=await setup();await app.relationship('alice',fid,'bob','แม่');
 let home=await app.bootstrap('bob');assert.equal(home.family!.members.find(m=>m.uid==='bob')!.relationship,'แม่');assert.equal(home.family!.ownerUid,'alice');
 await assert.rejects(app.relationship('bob',fid,'alice','owner'),/owner_required/);
 await assert.rejects(app.relationship('alice',fid,'outsider','ญาติ'),/forbidden/);
 await app.relationship('alice',fid,'bob','');home=await app.bootstrap('bob');assert.equal(home.family!.members.find(m=>m.uid==='bob')!.relationship,'');
 await assert.rejects(app.invite('bob',fid),/owner_required/);
});
test('saved health information is not copied into incident details or notification dispatch',async()=>{
 const {app,fid}=await setup();await app.saveProfile('alice',sample);await app.device('bob','test-device','test-token');
 const receipt=await app.createIncident('alice',fid,{requestId:'profile-leak-test',reporterRole:'self',originalText:'เหตุทดสอบ',summary:'เหตุทดสอบ',category:'other',requestedHelp:'',agencyIds:[],analysisSource:'rules',location:null});
 const pushed:unknown[]=[];await app.dispatch(async(_token,data)=>{pushed.push(data);});
 const detail=await app.detail('bob',fid,receipt.incidentId);
 assert.equal(JSON.stringify({detail,pushed}).includes('ข้อมูลสมมติแพ้ยา'),false);
 assert.equal(pushed.length,1);
});
test('profile rejects invented blood groups, malformed contact data and privilege-field injection atomically',async()=>{
 const {app}=await setup();await app.saveProfile('alice',sample);
 for(const invalid of [{...sample,bloodGroup:'Z+'},{...sample,phone:'javascript:alert(1)'},{...sample,emergencyContacts:[{name:'แม่',phone:'invalid',relationship:'แม่'}]},{...sample,role:'owner'},{...sample,medicalConditions:'x'.repeat(1201)}]){
  await assert.rejects(app.saveProfile('alice',invalid),/invalid_profile/);
 }
 assert.equal((await app.profile('alice')).profile.bloodGroup,'O+');
});
test('authenticated profile routes share only current-family reads, use no-store, and reject cross-user writes',async()=>{
 const {app,fid}=await setup();const env={ALLOWED_ORIGIN:'https://app.example'};const services={app,verify:async(t:string)=>t,waitUntil:()=>{},dispatch:async()=>{},analyze:async()=>null};
 const call=(uid:string,path:string,method='GET',body?:unknown)=>familyHandle(new Request('https://api.example'+path,{method,headers:{Authorization:'Bearer '+uid,Origin:env.ALLOWED_ORIGIN,...(body?{'Content-Type':'application/json'}:{})},...(body?{body:JSON.stringify(body)}:{})}),env,services);
 assert.equal((await call('alice','/profile','PATCH',sample)).status,200);
 const own=await call('alice','/profile');assert.equal(own.headers.get('cache-control'),'no-store');assert.equal((await own.json() as any).profile.bloodGroup,'O+');
 assert.equal((await call('bob',`/families/${fid}/members/alice/profile`)).status,200);
 assert.equal((await call('bob',`/families/${fid}/members/alice/profile`,'PATCH',sample)).status,404);
 assert.equal((await call('bob',`/families/${fid}/members/alice`,'PATCH',{relationship:'แม่'})).status,403);
 assert.equal((await call('alice',`/families/${fid}/members/bob`,'PATCH',{relationship:'แม่',role:'owner'})).status,400);
 assert.equal((await call('alice',`/families/${fid}/members/bob`,'PATCH',{relationship:'แม่'})).status,200);
});
