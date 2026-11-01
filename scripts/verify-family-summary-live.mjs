// Disposable synthetic accounts only; no FCM registration, real location or real device Push.
import {readFile,writeFile,unlink,mkdir} from 'node:fs/promises';
import vm from 'node:vm';import assert from 'node:assert/strict';
import {FirestoreDatabase} from '../services/api/src/family/store.ts';
import {digest} from '../services/api/src/family/domain.ts';
import {noDeviceDeliveries,cleanupSyntheticAccounts} from './lib/family-summary-live.mjs';
const root=new URL('../',import.meta.url),manifestUrl=new URL('.tools/secrets/family-ai-live-fixtures.json',root);
const context={self:{}};vm.runInNewContext(await readFile(new URL('apps/kinalert/web/app-config.js',root),'utf8'),context);
const firebase=context.self.KINALERT_CONFIG.firebase;
const account=JSON.parse(await readFile(new URL('.tools/secrets/firebase-service-account.json',root),'utf8'));
assert.equal(firebase.projectId,'resq-family-dev');assert.equal(account.project_id,firebase.projectId);
const db=new FirestoreDatabase({FIREBASE_PROJECT_ID:firebase.projectId,FIREBASE_CLIENT_EMAIL:account.client_email,FIREBASE_PRIVATE_KEY:account.private_key});
const base='https://resq-family-api.resq-family-2b2c333a.workers.dev',origin='https://resq-family-pilot.resq-family-2b2c333a.workers.dev';
let manifest={accounts:[],paths:[],createdAt:new Date().toISOString()};
async function save(){await mkdir(new URL('.tools/secrets/',root),{recursive:true});await writeFile(manifestUrl,JSON.stringify(manifest));}
async function identity(method,body){
 const refresh=method==='refresh';const url=refresh?'https://securetoken.googleapis.com/v1/token?key='+firebase.apiKey:'https://identitytoolkit.googleapis.com/v1/accounts:'+method+'?key='+firebase.apiKey;
 const r=await fetch(url,{method:'POST',headers:{'Content-Type':refresh?'application/x-www-form-urlencoded':'application/json'},body:refresh?new URLSearchParams({grant_type:'refresh_token',refresh_token:body.refreshToken}):JSON.stringify(body),signal:AbortSignal.timeout(15000)});const data=await r.json();if(!r.ok)throw Object.assign(Error('identity_'+r.status),{code:data.error?.message});return refresh?{idToken:data.id_token}:data;
}
async function cleanup(){
 for(const p of [...new Set(manifest.paths)].reverse())await db.transport('/'+p,undefined,'DELETE');
 await cleanupSyntheticAccounts(manifest,identity,save);
 await unlink(manifestUrl);
}
if(process.argv.includes('--cleanup')){manifest=JSON.parse(await readFile(manifestUrl,'utf8'));await cleanup();console.log('Scoped synthetic fixture cleanup complete');process.exit();}
try{await readFile(manifestUrl);throw Error('prior_fixture_manifest_exists_use_cleanup');}catch(e){if(e.code!=='ENOENT')throw e;}
async function api(user,path,body,method=body?'POST':'GET',expected=200){const r=await fetch(base+path,{method,headers:{Origin:origin,Authorization:'Bearer '+user.idToken,'Content-Type':'application/json'},...(body?{body:JSON.stringify(body)}:{}),signal:AbortSignal.timeout(15000)});const data=await r.json();assert.equal(r.status,expected,'API '+method+' '+r.status);return data;}
const proof=[];let receiptMs;
try{
 const users=[];
 for(let n=0;n<3;n++){const email='kinalert-ai-test-'+crypto.randomUUID()+'@example.invalid',password=crypto.randomUUID()+crypto.randomUUID(),user=await identity('signUp',{email,password,returnSecureToken:true});users.push(user);manifest.accounts.push({email,refreshToken:user.refreshToken});for(const c of ['users','rateLimits','aiBudgets'])manifest.paths.push(c+'/'+user.localId);manifest.paths.push('aiUsage/user_'+user.localId);await save();}
 const [a,b,c]=users;assert.equal((await api(a,'/bootstrap')).aiEnabled,true);
 const {familyId:fid}=await api(a,'/families',{name:'Synthetic AI summary test',displayName:'Synthetic A'});manifest.paths.push('families/'+fid);await save();
 const invite=await api(a,'/families/'+fid+'/invites',{});manifest.paths.push('familyInvites/'+await digest(invite.token));await save();await api(b,'/invites/accept',{token:invite.token,displayName:'Synthetic B'});
 const requestId=crypto.randomUUID(),iid=await digest(a.localId+':'+requestId),path='/families/'+fid+'/incidents/'+iid;
 // Delete the job first during cleanup so an outstanding worker cannot recreate fixture results.
 manifest.paths.push('families/'+fid+'/incidents/'+iid,'incidentRequests/'+iid,'analysisJobs/'+iid);await save();
 const event={requestId,reporterRole:'witness',originalText:'พบเพื่อนรถเสีย ช่วยโทรกลับหน่อย',summary:'พบเพื่อนรถเสีย ช่วยโทรกลับหน่อย',category:'vehicle_issue',requestedHelp:'',agencyIds:[],analysisSource:'rules',location:null,aiConsentVersion:'2026-11-01-v1'};
 const start=performance.now(),receipt=await api(a,'/families/'+fid+'/incidents',event);receiptMs=Math.round(performance.now()-start);assert.equal(receipt.incidentId,iid);assert.equal(receipt.aiState,'pending');proof.push('durable_pending_receipt');
 await api(b,path+'/ack',{});await api(c,path,undefined,'GET',403);proof.push('recipient_ack_and_outsider_denied');
 let detail;const deadline=Date.now()+90000;
 do{detail=await api(b,path);if(detail.ai?.state!=='pending')break;await new Promise(r=>setTimeout(r,5000));}while(Date.now()<deadline);
 assert.equal(detail.ai?.state,'ready','Synthetic AI job did not complete');assert.ok(event.originalText.includes(detail.ai.summary));assert.equal(detail.originalText,event.originalText);assert.equal(detail.summary,event.summary);assert.equal(detail.reporterRole,'witness');assert.ok(detail.acks[b.localId].acknowledgedAt);assert.equal(detail.revision,1);assert.ok(noDeviceDeliveries(detail));proof.push('durable_real_groq_summary_preserves_original_role_ack');
 assert.equal((await api(a,'/families/'+fid+'/incidents',event)).incidentId,iid);const job=await db.get('analysisJobs/'+iid);assert.equal(job.state,'ready');assert.equal(job.attempts,1);proof.push('retry_reuses_one_analysis_job');
 await api(a,'/families/'+fid+'/members/'+b.localId,undefined,'DELETE');await api(b,path,undefined,'GET',403);proof.push('revoked_family_cannot_read_summary');
 const result={checkedAt:new Date().toISOString(),base,proof,receiptMs,syntheticOnly:true,realDevicePush:false,sharedGlobalQuota:'one inference attempt retained; global quota never reset by test'};
 await mkdir(new URL('.tools/qa/',root),{recursive:true});await writeFile(new URL('.tools/qa/family-ai-live-result.json',root),JSON.stringify(result,null,2));console.log(JSON.stringify(result));
}finally{await cleanup();console.log('Synthetic accounts and scoped documents removed; shared global AI quota preserved');}
