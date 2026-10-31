// Synthetic accounts/documents only. No passwords, tokens or private keys are printed.
import {readFile,writeFile,unlink,mkdir} from 'node:fs/promises';
import vm from 'node:vm';import assert from 'node:assert/strict';
import {FirestoreDatabase} from '../services/api/src/family/store.ts';
import {digest} from '../services/api/src/family/domain.ts';
const root=new URL('../',import.meta.url);const manifestUrl=new URL('.tools/secrets/v1-live-fixtures.json',root);
const sandbox={self:{}};vm.runInNewContext(await readFile(new URL('apps/kinalert/web/app-config.js',root),'utf8'),sandbox);
const firebase=sandbox.self.KINALERT_CONFIG?.firebase??sandbox.KINALERT_CONFIG?.firebase;
if(firebase?.projectId!=='resq-family-dev')throw Error('unexpected_project');
const credentials=JSON.parse(await readFile(new URL('.tools/secrets/firebase-service-account.json',root),'utf8'));
if(credentials.project_id!==firebase.projectId)throw Error('wrong_identity');
const env={FIREBASE_PROJECT_ID:firebase.projectId,FIREBASE_CLIENT_EMAIL:credentials.client_email,FIREBASE_PRIVATE_KEY:credentials.private_key};const db=new FirestoreDatabase(env);
const base='https://resq-family-api.resq-family-2b2c333a.workers.dev',origin='https://resq-family-pilot.resq-family-2b2c333a.workers.dev';
let manifest={accounts:[],paths:[],createdAt:new Date().toISOString()};
async function save(){await mkdir(new URL('.tools/secrets/',root),{recursive:true});await writeFile(manifestUrl,JSON.stringify(manifest));}
async function identity(method,body){const r=await fetch('https://identitytoolkit.googleapis.com/v1/accounts:'+method+'?key='+firebase.apiKey,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});const result=await r.json();if(!r.ok)throw Error('identity_'+r.status+'_'+(result.error?.message??'failed'));return result;}
async function cleanup(){for(const p of [...new Set(manifest.paths)].reverse()){const r=await db.transport('/'+p,undefined,'DELETE');void r;}
 for(const account of manifest.accounts){const login=await identity('signInWithPassword',{email:account.email,password:account.password,returnSecureToken:true});await identity('delete',{idToken:login.idToken});}
 await unlink(manifestUrl);}
if(process.argv.includes('--cleanup')){manifest=JSON.parse(await readFile(manifestUrl,'utf8'));await cleanup();console.log('Synthetic fixture cleanup complete');process.exit();}
try{await readFile(manifestUrl);throw Error('prior_fixture_manifest_exists_use_cleanup');}catch(e){if(e.code!=='ENOENT')throw e;}
async function api(who,path,body,method=body?'POST':'GET',expected=200){const r=await fetch(base+path,{method,headers:{Origin:origin,Authorization:'Bearer '+who.idToken,'Content-Type':'application/json'},...(body?{body:JSON.stringify(body)}:{})});let result;try{result=await r.json();}catch{throw Error('api_non_json_'+r.status);}if(r.status!==expected)throw Error('api_'+method+'_'+path.replace(/[a-f0-9]{32,}/g,'fixture')+'_'+r.status+'_'+(result.error??'unexpected'));return result;}
const proof=[];
try{
 const users=[];for(let n=0;n<3;n++){const email='resq-v1-'+crypto.randomUUID()+'@example.invalid',password=crypto.randomUUID()+crypto.randomUUID();const u=await identity('signUp',{email,password,returnSecureToken:true});manifest.accounts.push({email,password,uid:u.localId});manifest.paths.push('users/'+u.localId,'rateLimits/'+u.localId,'aiBudgets/'+u.localId);await save();users.push(u);}
 const [a,b,c]=users;assert.equal((await api(a,'/bootstrap')).uid,a.localId);proof.push('real_firebase_token_verification');
 const picker=await api(a,'/ai/cases');assert.equal(picker.cases.length,12);assert.equal(new Set(picker.cases.map(v=>v.reporterRole)).size,2);proof.push('balanced_synthetic_picker_live');
 const family=await api(a,'/families',{name:'V1 synthetic check',displayName:'Synthetic A'});const fid=family.familyId;manifest.paths.push('families/'+fid);await save();
 const inv=await api(a,'/families/'+fid+'/invites',{});manifest.paths.push('familyInvites/'+await digest(inv.token));await save();await api(b,'/invites/accept',{token:inv.token,displayName:'Synthetic B'});await api(c,'/invites/accept',{token:inv.token,displayName:'Synthetic C'},'POST',410);proof.push('family_invite_transaction_single_use');
 await api(c,'/families/'+fid+'/incidents',undefined,'GET',403);proof.push('outside_member_denied');
 const device='v1-synthetic-device';await api(b,'/devices',{installationId:device,registrationValue:'not-a-real-fcm-registration-v1'});
 const requestId=crypto.randomUUID();const iid=await digest(a.localId+':'+requestId);const incidentPath='families/'+fid+'/incidents/'+iid;manifest.paths.push(incidentPath,'incidentRequests/'+iid);for(const revision of [1,2])manifest.paths.push('pushOutbox/'+await digest([fid,iid,b.localId,device,revision].join(':')));await save();
 const event={requestId,reporterRole:'witness',originalText:'พบคนล้ม นี่คือข้อมูลสมมติทดสอบระบบ',summary:'พบคนล้ม นี่คือข้อมูลสมมติทดสอบระบบ',category:'injury_report',requestedHelp:'',agencyIds:['medical'],analysisSource:'rules',location:null};
 const receipt=await api(a,'/families/'+fid+'/incidents',event);assert.equal(receipt.incidentId,iid);assert.equal((await api(a,'/families/'+fid+'/incidents',event)).incidentId,iid);
 await api(a,'/families/'+fid+'/incidents',{...event,summary:'เปลี่ยน'},'POST',409);proof.push('durable_idempotent_incident_outbox');
 await api(b,'/families/'+fid+'/incidents/'+iid+'/opened',{});await api(b,'/families/'+fid+'/incidents/'+iid+'/ack',{});const detail=await api(a,'/families/'+fid+'/incidents/'+iid);assert.ok(detail.acks[b.localId].acknowledgedAt);proof.push('opened_ack_visible_to_sender');
 const direct=await fetch('https://firestore.googleapis.com/v1/projects/'+firebase.projectId+'/databases/(default)/documents/'+incidentPath,{headers:{Authorization:'Bearer '+c.idToken}});assert.equal(direct.status,403);proof.push('authenticated_direct_firestore_read_denied');
 await api(b,'/families/'+fid+'/incidents/'+iid,{status:'resolved'},'PATCH',403);await api(a,'/families/'+fid+'/incidents/'+iid,{status:'cancelled'},'PATCH');assert.equal((await api(b,'/families/'+fid+'/incidents/'+iid)).status,'cancelled');
 await api(a,'/families/'+fid+'/members/'+b.localId,undefined,'DELETE');await api(b,'/families/'+fid+'/incidents/'+iid,undefined,'GET',403);proof.push('sender_status_and_removed_member_boundary');
 await api(a,'/ai/analyze',{mode:'cloud_demo',caseId:'demo-001',text:'private'},'POST',403);proof.push('cloud_demo_raw_input_rejected');
 if(process.argv.includes('--ai')){const ai=await api(a,'/ai/analyze',{mode:'cloud_demo',caseId:'demo-001'});assert.equal(ai.source,'ai');assert.equal(ai.demoOnly,true);assert.ok(ai.analysis?.summary);proof.push('real_groq_synthetic_api_response');}
 const outbox=await db.get(manifest.paths.find(p=>p.startsWith('pushOutbox/')));assert.ok(outbox);proof.push('real_firestore_transaction_commit_verified');
 await writeFile(new URL('.tools/v1-live-result.json',root),JSON.stringify({checkedAt:new Date().toISOString(),base,proof,syntheticOnly:true,realDevicePush:false},null,2));
 console.log(JSON.stringify({passed:proof.length,proof}));
}finally{await cleanup();console.log('Synthetic accounts and scoped documents removed');}
