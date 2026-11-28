import test from 'node:test';import assert from 'node:assert/strict';import {readFile} from 'node:fs/promises';import vm from 'node:vm';
import {SosController,catalog} from '../src/sos.mjs';import {normalizePosition,pushPrerequisite} from '../src/core.mjs';
import {PollGate} from '../src/polling.mjs';
import {incidentRoute} from '../src/notification.mjs';
import {NearbyController,directionsUrl} from '../src/nearby.mjs';
async function fixture({holdDelete=false,holdIncident=false,failIncident=false,registered=false,search='',nearbyOptions={}}={}){const source=(await readFile(new URL('../src/family.mjs',import.meta.url),'utf8')).replace(/^import .*;\s*$/gm,'');let authChange,workerMessage;let deletes=0,uuid=0;let releaseDelete,releaseIncident;const requests=[],sessions=[];class Speech{constructor(){sessions.push(this);}start(){}abort(){}stop(){}}const auth={currentUser:{uid:'alice',email:'alice@test.invalid',getIdToken:async()=> 'id-token'}};
 const sandbox={NearbyController:class extends NearbyController{constructor(){super(nearbyOptions);}},directionsUrl,SosController,catalog,PollGate,incidentRoute,normalizePosition,pushPrerequisite,console,JSON,Date,Math,URL,URLSearchParams,Error,AbortSignal,structuredClone,Promise,Map,Set,SpeechRecognition:Speech,
 KINALERT_CONFIG:{firebase:{projectId:'resq-test',apiKey:'public',appId:'app'},vapidKey:'vapid',apiBaseUrl:'https://api.test'},
 navigator:{clipboard:{writeText:async()=>{}},userAgent:'iPhone',platform:'iPhone',maxTouchPoints:1,standalone:true,onLine:true,serviceWorker:{register:async()=>({}),ready:Promise.resolve(),addEventListener:(kind,callback)=>{if(kind==='message')workerMessage=callback;},controller:{postMessage(){}}}},
 location:{search,origin:'https://resq.test',assign:()=>{}},history:{replaceState(){}},isSecureContext:true,matchMedia:()=>({matches:true}),document:{visibilityState:'visible',addEventListener(){}},addEventListener(){},
 localStorage:{values:new Map([['resq-family-installation','installation-123']]),getItem(k){return this.values.get(k)??null;},setItem(k,v){this.values.set(k,v);}},crypto:{randomUUID:()=> 'random-id-'+ ++uuid},setInterval:()=>1,clearInterval(){},setTimeout,clearTimeout,
 Notification:{permission:'granted',requestPermission:async()=> 'granted'},PushManager:class{},
 initializeApp:()=>({}),getAuth:()=>auth,setPersistence:async()=>{},browserLocalPersistence:{},onAuthStateChanged:(_a,cb)=>{authChange=cb;cb(auth.currentUser);},
 signInWithEmailAndPassword:async()=>{},createUserWithEmailAndPassword:async()=>{},sendPasswordResetEmail:async()=>{},signOut:async()=>{auth.currentUser=null;authChange(null);},
 getMessaging:()=>({}),isSupported:async()=>true,onMessage(){},getToken:async()=> 'secret-fcm',deleteToken:async()=>{deletes++;},
 fetch:async(url,opt)=>{requests.push({url,opt});if(holdDelete&&opt.method==='DELETE')await new Promise(r=>releaseDelete=r);if(holdIncident&&opt.method==='GET'&&url.includes('/incidents/'))await new Promise(r=>releaseIncident=r);if(failIncident&&opt.method==='POST'&&url.endsWith('/incidents'))throw Error('response_lost');const payload=url.endsWith('/bootstrap')?{uid:auth.currentUser?.uid,aiEnabled:true,family:{id:'family-id',name:'บ้าน',ownerUid:'alice',members:[]},devices:registered?[{installationId:'installation-123',updatedAt:1000}]:[]}:url.endsWith('/incidents')?(opt.method==='POST'?{incidentId:'created',aiState:'pending'}:{incidents:[]}):url.endsWith('/invites')?{token:'test-invite',expiresAt:12345}:url.endsWith('/incidents/created')?{id:'created',ai:{state:'ready',summary:'สรุปตัวอย่าง',suggestedAgencyIds:[]}}:{};return {ok:true,json:async()=>payload};},
 };vm.runInNewContext(source,sandbox);await new Promise(setImmediate);return {api:sandbox.kinAlert,sandbox,requests,auth,sessions,switchUser:async uid=>{auth.currentUser=uid?{uid,email:uid+'@test.invalid',getIdToken:async()=> 'id-token'}:null;authChange(auth.currentUser);await new Promise(setImmediate);},deletes:()=>deletes,release:()=>releaseDelete?.(),releaseIncident:()=>releaseIncident?.(),message:async data=>{workerMessage({data,source:{postMessage(){}}});await new Promise(setImmediate);}};}

test('agency IDs open their own registered phone numbers for fire, medical and police',async()=>{
 const f=await fixture();const opened=[];f.sandbox.location.assign=url=>opened.push(url);
 for(const id of ['fire','medical','police'])await f.api.run('call',JSON.stringify({id}));
 assert.deepEqual(opened,['tel:199','tel:1669','tel:191']);
 await f.api.run('call',JSON.stringify({id:'not-in-catalog'}));assert.equal(opened.length,3);
});
test('personal profile is cleared as soon as logout starts even while device revocation waits',async()=>{
 const f=await fixture({holdDelete:true});const original=f.sandbox.fetch;
 f.sandbox.fetch=async(url,opt)=>url.endsWith('/profile')?{ok:true,json:async()=>({uid:'alice',profile:{drugAllergies:'synthetic-health'}})}:original(url,opt);
 await f.api.run('openProfile');assert.equal(JSON.parse(f.api.snapshot()).profile.profile.drugAllergies,'synthetic-health');
 const logout=f.api.run('logout');await new Promise(setImmediate);
 try{assert.equal(JSON.parse(f.api.snapshot()).profile,null);}finally{f.release();await logout;}
});
test('a late personal-profile save cannot restore private health data during logout',async()=>{
 const f=await fixture({holdDelete:true});const original=f.sandbox.fetch;let finishSave;
 f.sandbox.fetch=async(url,opt)=>{if(url.endsWith('/profile'))return new Promise(resolve=>{finishSave=()=>resolve({ok:true,json:async()=>({uid:'alice',profile:{medicalConditions:'synthetic-private'}})});});return original(url,opt);};
 const save=f.api.run('saveProfile',JSON.stringify({profile:JSON.stringify({medicalConditions:'synthetic-private'})}));await new Promise(setImmediate);
 const logout=f.api.run('logout');await new Promise(setImmediate);finishSave();await save;
 try{assert.equal(JSON.parse(f.api.snapshot()).profile,null);}finally{f.release();await logout;}
});
test('nearby bridge keeps GPS out of SOS, routes only known places and clears before logout revocation',async()=>{
 const f=await fixture({holdDelete:true,nearbyOptions:{locate:async()=>({latitude:13.75,longitude:100.5,accuracyMeters:10}),fetcher:async()=>Response.json({elements:[{type:'node',id:1,lat:13.751,lon:100.5,tags:{amenity:'hospital',name:'Hospital'}}]})}});
 const opened=[];f.sandbox.open=(...args)=>opened.push(args);
 await f.api.run('nearbyLoad');let s=JSON.parse(f.api.snapshot());assert.equal(s.nearby.status,'ready');assert.equal(s.sos.location,undefined);assert.equal(s.gpsTestPassed,false);
 await f.api.run('nearbyDirections',JSON.stringify({id:'node/1'}));assert.equal(opened.length,1);assert.equal(new URL(opened[0][0]).searchParams.get('destination'),'13.751,100.5');
 await f.api.run('nearbyDirections',JSON.stringify({id:'unknown'}));assert.equal(opened.length,1);
 const logout=f.api.run('logout');await new Promise(setImmediate);s=JSON.parse(f.api.snapshot());assert.equal(s.nearby.location,null);assert.equal(s.nearby.status,'idle');f.release();await logout;
 await f.api.run('nearbyLoad');assert.equal(JSON.parse(f.api.snapshot()).nearby.status,'idle');
});

test('AI consent is frozen at send only, result comes from server detail and opt-out is per account',async()=>{
 const f=await fixture();assert.equal(JSON.parse(f.api.snapshot()).realAiEnabled,true);await f.api.run('start',JSON.stringify({role:'witness',textOnly:'true'}));await f.api.run('finish',JSON.stringify({text:'พบคนล้ม'}));assert.equal(f.requests.filter(r=>r.opt.method==='POST').length,0);
 await f.api.run('sendNow');const post=f.requests.find(r=>r.opt.method==='POST'&&r.url.endsWith('/incidents'));assert.equal(JSON.parse(post.opt.body).aiConsentVersion,'2026-11-01-v1');assert.ok(!f.requests.some(r=>r.url.includes('/ai/')));await f.api.run('refresh');assert.equal(JSON.parse(f.api.snapshot()).sentAi.summary,'สรุปตัวอย่าง');
 await f.api.run('resetSos');await f.api.run('setRealAi',JSON.stringify({enabled:'false'}));assert.equal(JSON.parse(f.api.snapshot()).realAiEnabled,false);await f.switchUser('bob');assert.equal(JSON.parse(f.api.snapshot()).realAiEnabled,true);assert.equal(JSON.parse(f.api.snapshot()).sentAi,null);await f.switchUser('alice');assert.equal(JSON.parse(f.api.snapshot()).realAiEnabled,false);
});

test('sender AI polling exposes terminal incident status so a closed incident cannot auto-open calls',async()=>{
 const f=await fixture();const original=f.sandbox.fetch;
 f.sandbox.fetch=async(url,opt)=>url.endsWith('/incidents/created')?{ok:true,json:async()=>({id:'created',status:'resolved',ai:{state:'ready',summary:'สรุป',suggestedAgencyIds:['medical']}})}:original(url,opt);
 await f.api.run('start',JSON.stringify({role:'witness',textOnly:'true'}));await f.api.run('finish',JSON.stringify({text:'พบคนเจ็บ'}));await f.api.run('sendNow');await f.api.run('refresh');
 const state=JSON.parse(f.api.snapshot());assert.equal(state.sentIncident.status,'resolved');assert.equal(state.sentAi.state,'ready');
});
test('readiness distinguishes server registration from current OS permission without requesting it',async()=>{
 const f=await fixture({registered:true});let prompts=0;f.sandbox.Notification.requestPermission=async()=>{prompts++;return 'denied';};f.sandbox.Notification.permission='denied';
 let s=JSON.parse(f.api.snapshot());assert.equal(s.registered,true);assert.equal(s.notificationPermission,'denied');assert.equal(s.currentInstallationId,'installation-123');assert.equal(s.isIos,true);assert.ok(s.lastSyncedAt>0);
 f.sandbox.Notification.permission='granted';s=JSON.parse(f.api.snapshot());assert.equal(s.notificationPermission,'granted');assert.equal(prompts,0);
});
test('account reset clears microphone test and stale status notices',async()=>{
 const f=await fixture();await f.api.run('testSpeech');f.sessions[0].onresult({results:[[{transcript:'ทดสอบเสียง'}]]});f.sessions[0].onend();assert.equal(JSON.parse(f.api.snapshot()).speechTestPassed,true);
 await f.api.run('resetPassword',JSON.stringify({email:'alice@test.invalid'}));await f.api.run('logout');const s=JSON.parse(f.api.snapshot());assert.equal(s.speechTestPassed,false);assert.equal(s.gpsTestPassed,false);assert.equal(s.speechStatus,'');assert.equal(s.lastSyncedAt,0);
});
test('copy invite gives feedback and a new action clears obsolete notice',async()=>{
 const f=await fixture();await f.api.run('invite');await f.api.run('copyInvite');assert.match(JSON.parse(f.api.snapshot()).notice,/คัดลอก/);await f.api.run('testSpeech');assert.equal(JSON.parse(f.api.snapshot()).notice,'');
});
test('successful device revoke remains unregistered even when local token deletion fails',async()=>{
 const f=await fixture({registered:true});f.sandbox.deleteToken=async()=>{throw Error('local_delete_failed');};await f.api.run('revokeDevice',JSON.stringify({id:'installation-123'}));assert.equal(JSON.parse(f.api.snapshot()).registered,false);
});
test('initial invitation link survives the first authenticated session reset, but not logout',async()=>{
 const f=await fixture({search:'?invite=invitation-from-family'});assert.equal(JSON.parse(f.api.snapshot()).inviteCode,'invitation-from-family');await f.api.run('logout');assert.equal(JSON.parse(f.api.snapshot()).inviteCode,'');
});
test('old GPS callback cannot mark the next report or account as tested',async()=>{
 const f=await fixture();const callbacks=[];f.sandbox.navigator.geolocation={getCurrentPosition:success=>callbacks.push(success)};
 await f.api.run('gps');await f.api.run('start',JSON.stringify({role:'self',textOnly:'true'}));const p={coords:{latitude:13,longitude:100,accuracy:25},timestamp:Date.now()};callbacks[0](p);assert.equal(JSON.parse(f.api.snapshot()).gpsTestPassed,false);
 callbacks[1](p);assert.equal(JSON.parse(f.api.snapshot()).gpsTestPassed,true);await f.api.run('logout');callbacks[1](p);assert.equal(JSON.parse(f.api.snapshot()).gpsTestPassed,false);
});
test('a settings microphone session is retired before a text-only SOS can start',async()=>{
 const f=await fixture();await f.api.run('testSpeech');const old=f.sessions[0];await f.api.run('start',JSON.stringify({role:'self',textOnly:'true'}));old.onresult({results:[[{transcript:'OLD MICROPHONE TEST TEXT'}]]});old.onend();await f.api.run('finish',JSON.stringify({text:''}));const s=JSON.parse(f.api.snapshot());assert.equal(s.speechText,'');assert.equal(s.speechTestPassed,false);assert.equal(s.sos.phase,'listening');
});
test('late incident opening cannot hide a new SOS countdown',async()=>{
 const f=await fixture({holdIncident:true});const old=f.api.run('openIncident',JSON.stringify({id:'incoming'}));await new Promise(setImmediate);await f.api.run('start',JSON.stringify({role:'self',textOnly:'true'}));await f.api.run('finish',JSON.stringify({text:'CURRENT SOS'}));f.releaseIncident();await old;const s=JSON.parse(f.api.snapshot());assert.equal(s.sos.phase,'counting');assert.equal(s.openingIncident,false);assert.equal(s.detail,null);
});
test('family bridge boots authenticated home without exposing tokens, logout revokes even after reload',async()=>{
 const f=await fixture();assert.equal(JSON.parse(f.api.snapshot()).signedIn,true);await f.api.run('push');assert.ok(f.requests.some(r=>r.url.endsWith('/devices')));assert.ok(!f.api.snapshot().includes('secret-fcm'));
 await f.api.run('logout');const state=JSON.parse(f.api.snapshot());assert.equal(state.signedIn,false);assert.equal(state.home,null);assert.equal(state.detail,null);assert.equal(f.deletes(),1);assert.ok(f.requests.some(r=>r.opt.method==='DELETE'));
});
test('self/witness start preserves mode and text fallback arms without cloud inference',async()=>{
 const f=await fixture();await f.api.run('start',JSON.stringify({role:'witness',textOnly:'true'}));await f.api.run('finish',JSON.stringify({text:'พบคนล้ม'}));const s=JSON.parse(f.api.snapshot());assert.equal(s.sos.phase,'counting');assert.equal(s.sos.reporterRole,'witness');assert.ok(!f.requests.some(r=>r.url.includes('/ai/analyze')));
});
test('logout disarms immediately before waiting on remote revocation',async()=>{
 const f=await fixture({holdDelete:true});await f.api.run('start',JSON.stringify({role:'self',textOnly:'true'}));await f.api.run('finish',JSON.stringify({text:'รถเสีย'}));const pending=f.api.run('logout');await new Promise(setImmediate);assert.equal(JSON.parse(f.api.snapshot()).sos.phase,'idle');f.release();await pending;
});
test('opening another incident pauses an armed report before navigation',async()=>{
 const f=await fixture();await f.api.run('start',JSON.stringify({role:'self',textOnly:'true'}));await f.api.run('finish',JSON.stringify({text:'รถเสีย'}));await f.api.run('openIncident',JSON.stringify({id:'incoming'}));assert.equal(JSON.parse(f.api.snapshot()).sos.phase,'paused');
});
test('switching to typing stops old speech callbacks from auto arming',async()=>{
 const f=await fixture();await f.api.run('start',JSON.stringify({role:'self'}));const speech=f.sessions[0];speech.onresult({results:[[{transcript:'ข้อความบางส่วน'}]]});await f.api.run('textMode');speech.onend();assert.equal(JSON.parse(f.api.snapshot()).sos.phase,'listening');await f.api.run('finish',JSON.stringify({text:'ข้อความที่พิมพ์'}));assert.equal(JSON.parse(f.api.snapshot()).sos.text,'ข้อความที่พิมพ์');
});
test('phone navigation explicitly pauses before showing a different flow page',async()=>{
 const f=await fixture();await f.api.run('start',JSON.stringify({role:'self',textOnly:'true'}));await f.api.run('finish',JSON.stringify({text:'รถเสีย'}));await f.api.run('pauseForNavigation');assert.equal(JSON.parse(f.api.snapshot()).sos.phase,'paused');
});
test('worker notification routing pauses a countdown and preserves a frozen same-request retry',async()=>{
 const f=await fixture({failIncident:true});await f.api.run('start',JSON.stringify({role:'self',textOnly:'true'}));await f.api.run('finish',JSON.stringify({text:'รถเสีย'}));await f.message({kind:'kinalert-open-incident',familyId:'family-id',incidentId:'incoming'});assert.equal(JSON.parse(f.api.snapshot()).sos.phase,'paused');
 await f.api.run('resume');await f.api.run('sendNow');assert.equal(JSON.parse(f.api.snapshot()).sos.phase,'retry');
 await f.message({kind:'kinalert-open-incident',familyId:'family-id',incidentId:'other'});await f.api.run('retry');const posts=f.requests.filter(r=>r.url.endsWith('/incidents')&&r.opt.method==='POST').map(r=>JSON.parse(r.opt.body));assert.equal(posts.length,2);assert.equal(posts[0].requestId,posts[1].requestId);
});
