import {initializeApp} from 'firebase/app';
import {getAuth,signInWithEmailAndPassword,createUserWithEmailAndPassword,sendPasswordResetEmail,signOut,onAuthStateChanged,setPersistence,browserLocalPersistence} from 'firebase/auth';
import {getMessaging,getToken,deleteToken,onMessage,isSupported} from 'firebase/messaging';
import {normalizePosition,pushPrerequisite} from './core.mjs';
import {SosController,catalog} from './sos.mjs';
import {PollGate} from './polling.mjs';
import {incidentRoute} from './notification.mjs';
import {NearbyController,directionsUrl} from './nearby.mjs';
const nearby=new NearbyController();
const config=globalThis.KINALERT_CONFIG??globalThis.RESQ_PILOT_CONFIG??{};
const standalone=matchMedia('(display-mode: standalone)').matches||navigator.standalone===true;
const ios=/iPad|iPhone|iPod/.test(navigator.userAgent)||(navigator.platform==='MacIntel'&&navigator.maxTouchPoints>1);
const Speech=globalThis.SpeechRecognition??globalThis.webkitSpeechRecognition;
const state={version:'1.3.0',configured:false,secure:isSecureContext,standalone,signedIn:false,registered:false,home:null,detail:null,incidents:[],invite:null,error:'',notice:'',speechText:'',speechStatus:'',speechTestPassed:false,gpsTestPassed:false,lastSyncedAt:0,gpsStatus:'ยังไม่มีตำแหน่ง',pushStatus:'ยังไม่ได้เปิดรับแจ้งเตือน',foregroundMessageSequence:0,notification:null,online:navigator.onLine,catalog,demo:null,demoCases:[],realAiEnabled:false,sentAi:null,sentIncident:null};
let auth,messaging,recognition,speechTimer,generation=0,detailGeneration=0,refreshing=false,lastHomeRefresh=0,currentUid=null,loggingOut=false;
const poll=new PollGate();
state.profile=null;
let profileGeneration=0;
let installationId;try{installationId=localStorage.getItem('resq-family-installation')||crypto.randomUUID();localStorage.setItem('resq-family-installation',installationId);}catch{installationId=crypto.randomUUID();}
let pendingLink=new URLSearchParams(location.search);let pendingIncident=pendingLink.get('incident');let pendingFamily=pendingLink.get('family');state.inviteCode=pendingLink.get('invite')??'';
async function api(path,body,method=body?'POST':'GET'){
 const user=auth?.currentUser;const gen=generation;if(!user||!config.apiBaseUrl)throw Error('not_signed_in');
 const token=await user.getIdToken();const r=await fetch(config.apiBaseUrl.replace(/\/$/,'')+path,{method,headers:{Authorization:'Bearer '+token,'Content-Type':'application/json'},...(body?{body:JSON.stringify(body)}:{}),signal:AbortSignal.timeout(15000)});
 const result=await r.json();if(gen!==generation||auth?.currentUser?.uid!==user.uid)throw Error('session_changed');if(!r.ok)throw Error(result.error||'api_failed');return result;
}
const sos=new SosController({submit:async payload=>{const fid=state.home?.family?.id;if(!fid)throw Error('family_required');const gen=generation;const receipt=await api('/families/'+fid+'/incidents',payload);if(gen===generation&&sos.frozen?.requestId===payload.requestId){state.sentIncident={familyId:fid,id:receipt.incidentId,requestId:payload.requestId};state.sentAi=receipt.aiState?{state:receipt.aiState}:null;poll.success(Date.now(),0);}return receipt;}});
function aiPreference(uid){try{const value=localStorage.getItem('kinalert-ai-summary:'+uid);return value===null||value==='1';}catch{return false;}}
function stopSpeech(abort=true){const previous=recognition;recognition=null;clearTimeout(speechTimer);if(abort)previous?.abort();else previous?.stop();}
function gps(){const gen=generation;const currentSos=sos.state;state.gpsStatus='กำลังอ่านตำแหน่ง';if(!navigator.geolocation){state.gpsStatus='อุปกรณ์ไม่รองรับตำแหน่ง';return;}
 state.gpsTestPassed=false;navigator.geolocation.getCurrentPosition(p=>{if(gen!==generation||currentSos!==sos.state)return;try{sos.location(normalizePosition(p));state.gpsTestPassed=true;state.gpsStatus='อ่านตำแหน่งแล้ว';}catch{state.gpsStatus='ค่าตำแหน่งไม่ถูกต้อง';}},e=>{if(gen===generation&&currentSos===sos.state)state.gpsStatus='อ่านตำแหน่งไม่ได้ ('+e.code+') จะส่งโดยไม่มีพิกัด';},{enableHighAccuracy:true,maximumAge:0,timeout:8000});}
function speech(testOnly=false){if(!Speech){state.speechStatus='เบราว์เซอร์ไม่รองรับเสียง ใช้ช่องพิมพ์';return;}
 stopSpeech();const session=new Speech();recognition=session;const gen=generation;session.lang='th-TH';session.interimResults=true;session.continuous=false;state.speechText='';state.speechTestPassed=false;state.speechStatus='กำลังฟัง สูงสุด 10 วินาที';
 const valid=()=>recognition===session&&generation===gen&&(testOnly||sos.state.phase==='listening');
 session.onresult=e=>{if(valid())state.speechText=Array.from(e.results).map(r=>r[0].transcript).join(' ');};
 session.onerror=e=>{if(!valid())return;recognition=null;clearTimeout(speechTimer);state.speechStatus='รับเสียงไม่ได้ ('+e.error+') ใช้ช่องพิมพ์หรือพูดใหม่';};
 session.onend=()=>{if(!valid())return;recognition=null;clearTimeout(speechTimer);state.speechTestPassed=Boolean(state.speechText.trim());state.speechStatus=state.speechText?'รับข้อความแล้ว':'ยังไม่มีข้อความ ใช้ช่องพิมพ์หรือพูดใหม่';if(!testOnly)sos.finishSpeech(state.speechText);};
 session.start();speechTimer=setTimeout(()=>{if(valid())session.stop();},10000);
}
async function refresh(force=false){if(!auth?.currentUser||refreshing||loggingOut||!poll.begin(Date.now(),state.online!==false,force))return;refreshing=true;const gen=generation;
 try{let home=state.home;if(force||!home||Date.now()-lastHomeRefresh>=30000){home=await api('/bootstrap');if(gen!==generation)return;state.home=home;state.registered=home.devices.some(d=>d.installationId===installationId);lastHomeRefresh=Date.now();state.lastSyncedAt=lastHomeRefresh;}
  if(state.profile&&state.profile.uid!==home.uid&&!home.family?.members?.some(m=>m.uid===state.profile.uid)){profileGeneration++;state.profile=null;}
  poll.success(Date.now(),state.detail?5000:30000);
  if(!home.family){state.incidents=[];state.detail=null;state.sentAi=null;state.sentIncident=null;return;}
  const sent=state.sentIncident;
  if(sent&&sos.state.phase==='active'&&sent.requestId===sos.frozen?.requestId&&!state.detail&&!pendingIncident&&state.sentAi?.state==='pending'){
   const detail=await api('/families/'+sent.familyId+'/incidents/'+sent.id);if(gen!==generation||state.sentIncident!==sent||sent.requestId!==sos.frozen?.requestId)return;sent.status=detail.status??'unknown';state.sentAi=detail.ai??{state:'unavailable'};poll.success(Date.now(),state.sentAi.state==='pending'?2000:30000);return;
  }
  if(pendingIncident&&pendingFamily){const iid=pendingIncident,fid=pendingFamily;pendingIncident=null;pendingFamily=null;await openIncident(fid,iid);}
  else if(state.detail){const routeGen=detailGeneration;const iid=state.detail.id;try{const detail=await api('/families/'+home.family.id+'/incidents/'+iid);if(routeGen===detailGeneration&&state.detail?.id===iid)state.detail=detail;}catch(e){if(gen===generation&&routeGen===detailGeneration)state.detail=null;throw e;}}
  else{const r=await api('/families/'+home.family.id+'/incidents');if(gen===generation)state.incidents=r.incidents;}
 }catch(e){if(gen===generation){state.error=String(e.message);poll.failure(Date.now());}}finally{if(gen===generation)refreshing=false;}}
async function openIncident(fid,iid){const routeGen=++detailGeneration;state.openingIncident=true;state.detail=null;if(['listening','counting'].includes(sos.state.phase)){sos.visibility(false);stopSpeech();sos.visibility(true);}try{const incident=await api('/families/'+fid+'/incidents/'+iid);if(routeGen!==detailGeneration)return;state.detail=incident;poll.success(Date.now(),5000);if(incident.senderUid!==auth.currentUser.uid)await api('/families/'+fid+'/incidents/'+iid+'/opened',{});history.replaceState(null,'','/');}finally{if(routeGen===detailGeneration)state.openingIncident=false;}}
function queueNotificationRoute(data){const route=incidentRoute(data);if(!route)return;if(['listening','counting'].includes(sos.state.phase)){sos.visibility(false);stopSpeech();sos.visibility(true);}if(auth?.currentUser&&document.visibilityState==='visible'){pendingFamily=null;pendingIncident=null;void openIncident(route.familyId,route.incidentId).catch(e=>{state.error=String(e.message);});}else{pendingFamily=route.familyId;pendingIncident=route.incidentId;}}
const workerReady=()=>navigator.serviceWorker?.controller?.postMessage({kind:'kinalert-client-ready'});
navigator.serviceWorker?.addEventListener?.('message',event=>{if(event.data?.kind!=='kinalert-open-incident')return;const route=incidentRoute(event.data);if(!route)return;queueNotificationRoute(route);event.source?.postMessage({kind:'kinalert-route-accepted',...route});});
navigator.serviceWorker?.addEventListener?.('controllerchange',workerReady);workerReady();
async function push(){const supported='Notification'in globalThis&&'serviceWorker'in navigator&&'PushManager'in globalThis;
 const ready=pushPrerequisite({secure:isSecureContext,supported,ios,standalone});if(ready!=='ready')throw Error(ready);
 const permission=await Notification.requestPermission();if(permission!=='granted')throw Error('notification_permission_denied');if(!messaging)throw Error('push_unsupported');
 const gen=generation;const serviceWorkerRegistration=await navigator.serviceWorker.register('/firebase-messaging-sw.js',{scope:'/'});await navigator.serviceWorker.ready;
 const token=await getToken(messaging,{vapidKey:config.vapidKey,serviceWorkerRegistration});if(!token||gen!==generation)throw Error('session_changed');
 await api('/devices',{installationId,registrationValue:token});state.registered=true;state.pushStatus='ลงทะเบียนรับแจ้งเตือนกับเซิร์ฟเวอร์แล้ว';await refresh(true);}
function clearPrivate(){state.profile=null;profileGeneration++;nearby.reset();stopSpeech();sos.reset();detailGeneration++;state.openingIncident=false;state.home=null;state.detail=null;state.incidents=[];state.invite=null;state.inviteCode='';state.demo=null;state.demoCases=[];state.realAiEnabled=false;state.sentAi=null;state.sentIncident=null;state.notification=null;state.foregroundMessageSequence=0;state.speechText='';state.speechStatus='';state.speechTestPassed=false;state.gpsTestPassed=false;state.lastSyncedAt=0;state.gpsStatus='ยังไม่มีตำแหน่ง';state.pushStatus='ยังไม่ได้เปิดรับแจ้งเตือน';state.registered=false;state.error='';state.notice='';refreshing=false;lastHomeRefresh=0;poll.reset();}
async function openProfile(target){
 if(loggingOut)throw Error('session_changed');
 const request=++profileGeneration;state.profile=null;
 const own=!target||target===auth?.currentUser?.uid;
 const familyId=state.home?.family?.id;
 if(!own&&!familyId)throw Error('family_required');
 const result=await api(own?'/profile':'/families/'+familyId+'/members/'+encodeURIComponent(target)+'/profile');
 if(!loggingOut&&request===profileGeneration&&(own||state.home?.family?.id===familyId))state.profile=result;
}
globalThis.kinAlert={snapshot:()=>JSON.stringify({...state,nearby:nearby.state,notificationPermission:globalThis.Notification?.permission??'unsupported',pushSupported:'Notification'in globalThis&&'serviceWorker'in navigator&&'PushManager'in globalThis,isIos:ios,speechSupported:Boolean(Speech),currentInstallationId:installationId,sos:sos.state}),run:async(action,json='{}')=>{
 try{const d=JSON.parse(json);state.error='';state.notice='';
  if(action==='dismissFeedback')return;
  if(action==='openProfile'){await openProfile();return;}
  if(action==='openMemberProfile'){await openProfile(d.uid);return;}
  if(action==='closeProfile'){profileGeneration++;state.profile=null;return;}
  if(action==='saveProfile'){if(loggingOut)throw Error('session_changed');const request=++profileGeneration;const result=await api('/profile',JSON.parse(d.profile),'PATCH');if(!loggingOut&&request===profileGeneration){state.profile=result;state.notice='บันทึกข้อมูลส่วนตัวแล้ว';}return;}
  if(action==='setRelationship'){await api('/families/'+state.home.family.id+'/members/'+encodeURIComponent(d.uid),{relationship:d.relationship},'PATCH');await refresh(true);state.notice='บันทึกความสัมพันธ์แล้ว';return;}
  if(action==='login')await signInWithEmailAndPassword(auth,d.email,d.password);
  else if(action==='register')await createUserWithEmailAndPassword(auth,d.email,d.password);
  else if(action==='resetPassword'){await sendPasswordResetEmail(auth,d.email);state.notice='หากมีบัญชี ระบบจะส่งอีเมลสำหรับตั้งรหัสผ่านใหม่';}
  else if(action==='logout'){
   loggingOut=true;state.profile=null;profileGeneration++;nearby.reset();stopSpeech();sos.reset();let pending=false;try{await api('/devices/'+installationId,null,'DELETE');}catch{pending=true;}try{if(messaging)await deleteToken(messaging);}catch{pending=true;}
   generation++;clearPrivate();await signOut(auth);loggingOut=false;state.notice=pending?'ออกจากระบบแล้ว แต่เพิกถอนอุปกรณ์ไม่ครบ ตรวจเครือข่ายก่อนเปลี่ยนผู้ใช้':'ออกจากระบบและเพิกถอนอุปกรณ์แล้ว';
  }
  else if(action==='createFamily'){await api('/families',{name:d.name,displayName:d.displayName});await refresh(true);}
  else if(action==='acceptInvite'){let token=d.token.trim();try{token=new URL(token).searchParams.get('invite')||token;}catch{}await api('/invites/accept',{token,displayName:d.displayName});state.inviteCode='';history.replaceState(null,'','/');await refresh(true);}
  else if(action==='invite'){const i=await api('/families/'+state.home.family.id+'/invites',{});state.invite={...i,url:location.origin+'/?invite='+encodeURIComponent(i.token)};}
  else if(action==='copyInvite'){try{await navigator.clipboard.writeText(state.invite.url);}catch{throw Error('clipboard_unavailable');}state.notice='คัดลอกคำเชิญแล้ว ส่งให้สมาชิกที่คุณไว้ใจได้';}
  else if(action==='removeMember'){await api('/families/'+state.home.family.id+'/members/'+d.uid,null,'DELETE');await refresh(true);}
  else if(action==='push')await push();
  else if(action==='revokeDevice'){await api('/devices/'+d.id,null,'DELETE');if(d.id===installationId){state.registered=false;if(state.home)state.home.devices=state.home.devices.filter(device=>device.installationId!==installationId);if(messaging)try{await deleteToken(messaging);}catch{throw Error('device_revoked_local_cleanup_pending');}}await refresh(true);state.notice='ถอนการรับแจ้งเตือนของอุปกรณ์แล้ว';}
  else if(action==='refresh')await refresh(true);
  else if(action==='setRealAi'){if(!auth?.currentUser)throw Error('not_signed_in');if(!['idle','cancelled','active'].includes(sos.state.phase))throw Error('finish_or_cancel_current');state.realAiEnabled=d.enabled==='true';try{localStorage.setItem('kinalert-ai-summary:'+auth.currentUser.uid,state.realAiEnabled?'1':'0');}catch{state.notice='บันทึกค่าในเครื่องไม่ได้ การตั้งค่านี้ใช้เฉพาะครั้งนี้';}}
  else if(action==='start'){if(loggingOut)throw Error('session_changed');if(!state.home?.family)throw Error('family_required');sos.start(d.role,state.realAiEnabled&&state.home.aiEnabled?{aiConsentVersion:'2026-11-01-v1'}:{});stopSpeech();detailGeneration++;state.openingIncident=false;state.detail=null;state.sentAi=null;state.sentIncident=null;state.speechText='';state.speechTestPassed=false;state.speechStatus=d.textOnly==='true'?'พิมพ์เหตุการณ์แทนเสียง':'';gps();if(d.textOnly!=='true')speech();}
  else if(action==='speech'){if(sos.state.phase!=='listening')throw Error('not_listening');speech();}
  else if(action==='testSpeech')speech(true);
  else if(action==='textMode'){stopSpeech();state.speechText='';state.speechStatus='พิมพ์เหตุการณ์แทนเสียง';}
  else if(action==='pauseForNavigation'){if(['listening','counting'].includes(sos.state.phase)){sos.visibility(false);stopSpeech();sos.visibility(true);}}
  else if(action==='finish'){const text=d.text||state.speechText;stopSpeech();sos.finishSpeech(text);}
  else if(action==='cancel'){stopSpeech();sos.cancel();}
  else if(action==='resume')sos.resume();
  else if(action==='sendNow')await sos.sendNow();
  else if(action==='retry')await sos.retry();
  else if(action==='resetSos'){sos.reset();state.sentAi=null;state.sentIncident=null;}
  else if(action==='gps')gps();
  else if(action==='openIncident')await openIncident(d.familyId||state.home.family.id,d.id);
  else if(action==='closeIncident'){detailGeneration++;state.openingIncident=false;state.detail=null;await refresh(true);}
  else if(action==='openNotification'){if(state.notification)await openIncident(state.notification.familyId,state.notification.incidentId);state.notification=null;}
  else if(action==='ack'){await api('/families/'+state.home.family.id+'/incidents/'+state.detail.id+'/ack',{});await refresh(true);}
  else if(action==='status'){await api('/families/'+state.home.family.id+'/incidents/'+state.detail.id,{status:d.status},'PATCH');await refresh(true);}
  else if(action==='call'){const agency=catalog.find(a=>a.id===d.id);if(!agency)throw Error('invalid_agency');location.assign('tel:'+agency.number);}
  else if(action==='map'){const l=state.detail?.location;if(l)location.assign('https://maps.apple.com/?ll='+l.latitude+','+l.longitude+'&q='+encodeURIComponent('ตำแหน่งที่แจ้งเหตุ'));}
  else if(action==='nearbyLoad'){if(!auth?.currentUser||loggingOut)throw Error('not_signed_in');await nearby.load();}
  else if(action==='nearbyDirections'){if(!auth?.currentUser||loggingOut)throw Error('not_signed_in');const place=nearby.state.places.find(p=>p.id===d.id);if(!place)throw Error('invalid_nearby_place');globalThis.open(directionsUrl(place),'_blank','noopener');}
  else if(action==='demoCases'){const r=await api('/ai/cases');state.demoCases=r.cases;}
  else if(action==='demoAnalyze'){state.demo=null;state.demo=await api('/ai/analyze',{mode:'cloud_demo',caseId:d.id});}
 }catch(e){state.error=String(e.code||e.message||'failed').slice(0,120);}
}};
document.addEventListener('visibilitychange',()=>{const visible=document.visibilityState==='visible';sos.visibility(visible);if(!visible)stopSpeech();else void refresh();});
addEventListener('online',()=>{state.online=true;poll.reset();void refresh();});addEventListener('offline',()=>{state.online=false;});
setInterval(()=>{sos.tick();if(document.visibilityState==='visible'&&auth?.currentUser)void refresh();},100);
async function initialize(){if(!config.firebase?.projectId||!config.firebase.apiKey||!config.firebase.appId||!config.apiBaseUrl){state.error='ยังไม่ได้ตั้งค่า Firebase/API สำหรับ V1';return;}
 try{auth=getAuth(initializeApp(config.firebase));await setPersistence(auth,browserLocalPersistence);state.configured=true;
  onAuthStateChanged(auth,user=>{if(currentUid!==user?.uid){generation++;clearPrivate();currentUid=user?.uid??null;if(user){state.realAiEnabled=aiPreference(user.uid);if(pendingLink.has('invite')){state.inviteCode=pendingLink.get('invite');pendingLink.delete('invite');}}}state.signedIn=Boolean(user);state.email=user?.email??'';if(user)void refresh();});
  if(await isSupported()){messaging=getMessaging();onMessage(messaging,p=>{if(!state.signedIn)return;state.foregroundMessageSequence++;const d=p.data;if(d?.kind==='family_incident'&&/^[a-zA-Z0-9_-]+$/.test(d.incidentId??'')&&/^[a-zA-Z0-9_-]+$/.test(d.familyId??''))state.notification={familyId:d.familyId,incidentId:d.incidentId};void refresh(true);});}
 }catch{state.error='เชื่อม Firebase ไม่สำเร็จ';}}
initialize();
