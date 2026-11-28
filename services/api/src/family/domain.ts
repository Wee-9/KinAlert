export type Doc = Record<string, any>;
export interface Transaction { get(path:string):Promise<Doc|null>; set(path:string,value:Doc):void; delete(path:string):void }
export interface Database { transaction<T>(work:(tx:Transaction)=>Promise<T>):Promise<T>; get(path:string):Promise<Doc|null>; list(collection:string):Promise<Doc[]>; due(now:number):Promise<Doc[]>;dueAnalysis?(now:number):Promise<Doc[]>;remainingBudget?():number }
export class DomainError extends Error { status:number; constructor(message:string,status=400){super(message);this.status=status;} }
export const fail=(message:string,status=400):never=>{throw new DomainError(message,status);};
export const id=(value:unknown):string=>typeof value==='string'&&/^[A-Za-z0-9_-]{1,128}$/.test(value)?value:fail('invalid_id');
const text=(v:unknown,max:number,required=true):string=>typeof v==='string'&&v.length<=max&&(!required||v.trim().length>0)?v.trim():fail('invalid_text');
export const categories=['vehicle_issue','lost','unsafe','injury_report','other','unknown'];
export const agencies=['medical','police','fire'];
export async function digest(value:string):Promise<string>{return Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(value))),x=>x.toString(16).padStart(2,'0')).join('');}
const clone=<T>(v:T):T=>structuredClone(v);
export function validateProfile(raw:unknown):Doc {
  const invalid=():never=>fail('invalid_profile');
  if(!raw||typeof raw!=='object'||Array.isArray(raw))invalid();
  const input=raw as Doc;
  const fields:Record<string,number>={fullName:120,nickname:60,phone:30,contactEmail:160,bloodGroup:12,medicalConditions:1200,drugAllergies:1200,otherAllergies:1200};
  if(Object.keys(input).some(k=>!(k in fields)&&k!=='emergencyContacts'))invalid();
  const value:Doc={};
  for(const [key,max] of Object.entries(fields)){
    const field=input[key]??'';if(typeof field!=='string'||field.length>max||/[\u0000-\u0008\u000b\u000c\u000e-\u001f]/.test(field))invalid();value[key]=field.trim();
  }
  if(!['','unknown','A+','A-','B+','B-','AB+','AB-','O+','O-'].includes(value.bloodGroup))invalid();
  const phone=(v:string)=>!v||(/^[+\d\s().-]{3,30}$/.test(v)&&/\d{3}/.test(v.replace(/\D/g,'')));
  if(!phone(value.phone)||value.contactEmail&&!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value.contactEmail))invalid();
  const contacts=input.emergencyContacts??[];if(!Array.isArray(contacts)||contacts.length>3)invalid();
  value.emergencyContacts=contacts.map((contact:unknown)=>{
    if(!contact||typeof contact!=='object'||Array.isArray(contact))invalid();const c=contact as Doc;
    if(Object.keys(c).some(k=>!['name','phone','relationship'].includes(k)))invalid();
    const name=c.name,number=c.phone,relationship=c.relationship??'';
    if(typeof name!=='string'||!name.trim()||name.length>60||typeof number!=='string'||!number.trim()||!phone(number)||typeof relationship!=='string'||relationship.length>40||/[\r\n\u0000-\u001f]/.test(name+relationship))invalid();
    return {name:name.trim(),phone:number.trim(),relationship:relationship.trim()};
  });
  return value;
}
export class MemoryDatabase implements Database {
  docs=new Map<string,Doc>();private lock:Promise<unknown>=Promise.resolve();
  async get(p:string){return clone(this.docs.get(p)??null);}
  async list(c:string):Promise<Doc[]>{return [...this.docs].filter(([p])=>p.startsWith(c+'/')&&p.split('/').length===c.split('/').length+1).map(([p,d])=>({...clone(d),id:p.split('/').at(-1)}));}
  async due(now:number){return (await this.list('pushOutbox')).filter(d=>d.nextAttemptAt<=now).slice(0,10);}
  async dueAnalysis(now:number){return (await this.list('analysisJobs')).filter(d=>d.nextAttemptAt<=now).sort((a,b)=>a.nextAttemptAt-b.nextAttemptAt).slice(0,1);}
  transaction<T>(work:(tx:Transaction)=>Promise<T>):Promise<T>{
    const result=this.lock.then(async()=>{const next=new Map(this.docs);const value=await work({get:async p=>clone(next.get(p)??null),set:(p,v)=>next.set(p,clone(v)),delete:p=>{next.delete(p);}});this.docs=next;return value;});
    this.lock=result.catch(()=>{});return result;
  }
}
export function validateIncident(b:Doc,now:number):Doc {
  if(!['self','witness'].includes(b.reporterRole))fail('invalid_role');
  if(!categories.includes(b.category))fail('invalid_category');
  if(!['ai','rules','original'].includes(b.analysisSource))fail('invalid_analysis');
  if(b.aiConsentVersion!==undefined&&b.aiConsentVersion!=='2026-11-01-v1')fail('invalid_ai_consent');
  if(!Array.isArray(b.agencyIds)||b.agencyIds.length>3||b.agencyIds.some((a:unknown)=>!agencies.includes(a as string)))fail('invalid_agency');
  let location=null;
  if(b.location!==null){const l=b.location;const at=Date.parse(l?.capturedAt);
    if(!l||!Number.isFinite(l.latitude)||Math.abs(l.latitude)>90||!Number.isFinite(l.longitude)||Math.abs(l.longitude)>180||!Number.isFinite(l.accuracyMeters)||l.accuracyMeters<0||!Number.isFinite(at)||at-now>10000)fail('invalid_location');
    location={latitude:l.latitude,longitude:l.longitude,accuracyMeters:l.accuracyMeters,capturedAt:new Date(at).toISOString()};
  }
  return {requestId:id(b.requestId),reporterRole:b.reporterRole,originalText:text(b.originalText,1500),summary:text(b.summary,1500),category:b.category,requestedHelp:text(b.requestedHelp,300,false),agencyIds:[...new Set(b.agencyIds)],analysisSource:b.analysisSource,location,...(b.aiConsentVersion?{aiConsentVersion:b.aiConsentVersion}:{})};
}
export class FamilyService {
  db:Database;now:()=>number;
  constructor(db:Database,now=Date.now){this.db=db;this.now=now;}
  async member(tx:Transaction,uid:string,fid:string){const f=await tx.get('families/'+id(fid));if(!f?.members?.[uid])fail('forbidden',403);return f!;}
  async createFamily(uid:string,name:string,displayName:string){const fid=crypto.randomUUID();return this.db.transaction(async tx=>{
    const u=await tx.get('users/'+uid);if(u?.familyId)fail('already_in_family',409);
    const member={displayName:text(displayName,60),role:'owner',joinedAt:this.now()};
    tx.set('users/'+uid,{...u,displayName:member.displayName,familyId:fid,devices:u?.devices??{}});
    tx.set('families/'+fid,{name:text(name,80),ownerUid:uid,members:{[uid]:member},createdAt:this.now()});return {familyId:fid};
  });}
  async bootstrap(uid:string){return this.db.transaction(async tx=>{
    const u=await tx.get('users/'+uid);const f=u?.familyId?await tx.get('families/'+u.familyId):null;
    const members:Doc[]=[];if(f)for(const [memberUid,m] of Object.entries(f.members) as [string,Doc][]){const memberUser=memberUid===uid?u:await tx.get('users/'+memberUid);members.push({uid:memberUid,...m,deviceCount:Object.keys(memberUser?.devices??{}).length});}
    const devices=Object.entries(u?.devices??{}).map(([installationId,d]:[string,any])=>({installationId,updatedAt:d.updatedAt}));
    return {uid,displayName:u?.displayName??'',family:f?{id:u!.familyId,name:f.name,ownerUid:f.ownerUid,members}:null,devices};
  });}
  async profile(uid:string){id(uid);const u=await this.db.get('users/'+uid);return {uid,displayName:u?.displayName??'',profile:u?.profile??{}};}
  async saveProfile(uid:string,raw:unknown){id(uid);const profile={...validateProfile(raw),updatedAt:this.now()};return this.db.transaction(async tx=>{
    const u=await tx.get('users/'+uid);tx.set('users/'+uid,{...u,profile});return {uid,displayName:u?.displayName??'',profile};
  });}
  async memberProfile(uid:string,fid:string,target:string){id(target);return this.db.transaction(async tx=>{
    const f=await this.member(tx,uid,fid);if(!f.members[target])fail('forbidden',403);
    const u=await tx.get('users/'+target);if(u?.familyId!==fid)fail('forbidden',403);
    return {uid:target,displayName:f.members[target].displayName,relationship:f.members[target].relationship??'',profile:u?.profile??{}};
  });}
  async relationship(uid:string,fid:string,target:string,value:unknown){id(target);if(typeof value!=='string'||value.length>40||/[\r\n\u0000-\u001f]/.test(value))fail('invalid_relationship');const relationship=(value as string).trim();return this.db.transaction(async tx=>{
    const f=await this.member(tx,uid,fid);if(f.ownerUid!==uid)fail('owner_required',403);if(!f.members[target])fail('forbidden',403);
    f.members[target].relationship=relationship;tx.set('families/'+fid,f);return {updated:true};
  });}
  async invite(uid:string,fid:string){const token=crypto.randomUUID()+crypto.randomUUID();const hash=await digest(token);return this.db.transaction(async tx=>{
    const f=await this.member(tx,uid,fid);if(f.ownerUid!==uid)fail('owner_required',403);
    const expiresAt=this.now()+86400000;tx.set('familyInvites/'+hash,{familyId:fid,ownerUid:uid,expiresAt,usedBy:null});return {token,expiresAt};
  });}
  async accept(uid:string,token:string,displayName:string){const hash=await digest(text(token,100));return this.db.transaction(async tx=>{
    const invite=await tx.get('familyInvites/'+hash);if(!invite)fail('invite_invalid',410);if(invite!.usedBy)fail('invite_used',410);if(invite!.expiresAt<=this.now())fail('invite_expired',410);
    const u=await tx.get('users/'+uid);if(u?.familyId)fail('already_in_family',409);
    const f=await tx.get('families/'+invite!.familyId);if(!f||f.ownerUid!==invite!.ownerUid)fail('invite_invalid',410);if(Object.keys(f!.members).length>=5)fail('family_full',409);
    const name=text(displayName,60);f!.members[uid]={displayName:name,role:'member',joinedAt:this.now()};
    tx.set('families/'+invite!.familyId,f!);tx.set('users/'+uid,{...u,displayName:name,familyId:invite!.familyId,devices:u?.devices??{}});tx.set('familyInvites/'+hash,{...invite,usedBy:uid});return {familyId:invite!.familyId};
  });}
  async removeMember(uid:string,fid:string,target:string){id(target);return this.db.transaction(async tx=>{
    const f=await this.member(tx,uid,fid);if(f.ownerUid!==uid)fail('owner_required',403);if(target===uid)fail('cannot_remove_owner');
    const u=await tx.get('users/'+target);delete f.members[target];tx.set('families/'+fid,f);
    if(u?.familyId===fid)tx.set('users/'+target,{...u,familyId:null});return {removed:true};
  });}
  async device(uid:string,installationId:string,registrationValue:string){id(installationId);text(registrationValue,4096);return this.db.transaction(async tx=>{
    const u=await tx.get('users/'+uid)??{familyId:null,devices:{}};u.devices??={};
    if(!u.devices[installationId]&&Object.keys(u.devices).length>=2)fail('device_limit',409);
    u.devices[installationId]={registrationValue,updatedAt:this.now()};tx.set('users/'+uid,u);return {registered:true};
  });}
  async removeDevice(uid:string,installationId:string){id(installationId);return this.db.transaction(async tx=>{const u=await tx.get('users/'+uid);if(u){delete u.devices?.[installationId];tx.set('users/'+uid,u);}return {removed:true};});}
  async jobs(tx:Transaction,fid:string,iid:string,incident:Doc,f:Doc){let count=0;for(const recipientUid of incident.recipientUids){
    if(!f.members[recipientUid])continue;const u=await tx.get('users/'+recipientUid);if(u?.familyId!==fid)continue;
    for(const [deviceId,d] of Object.entries(u?.devices??{}) as [string,Doc][]){
      const jobId=await digest([fid,iid,recipientUid,deviceId,incident.revision].join(':'));
      tx.set('pushOutbox/'+jobId,{familyId:fid,incidentId:iid,recipientUid,deviceId,deviceUpdatedAt:d.updatedAt,revision:incident.revision,state:'pending',attempts:0,leaseUntil:0,nextAttemptAt:this.now(),expiresAt:this.now()+300000});incident.deliveries??={};incident.deliveries[jobId]={recipientUid,revision:incident.revision,state:'pending',attempts:0};count++;
    }
  }return count;}
  async createIncident(uid:string,fid:string,raw:Doc,{aiEnabled=false}:{aiEnabled?:boolean}={}){const iid=await digest(uid+':'+id(raw.requestId));
    return this.db.transaction(async tx=>{const f=await this.member(tx,uid,fid);const path='families/'+fid+'/incidents/'+iid;const old=await tx.get(path);const previous=await tx.get('incidentRequests/'+iid);if(previous&&previous.familyId!==fid)fail('idempotency_conflict',409);
      const payload=validateIncident(raw,old?.createdAt??this.now());const hash=await digest(JSON.stringify(payload));
      if(old){if(old.payloadHash!==hash)fail('idempotency_conflict',409);return {incidentId:iid,storedAt:old.createdAt,pushState:old.pushState,aiState:old.ai?.state??'disabled'};}
      const stale=payload.location&&this.now()-Date.parse(payload.location.capturedAt)>120000;
      const incident:Doc={...payload,location:stale?null:payload.location,locationOmittedReason:stale?'stale':null,senderUid:uid,senderName:f.members[uid].displayName,recipientUids:Object.keys(f.members).filter(k=>k!==uid),status:'active',revision:1,createdAt:this.now(),payloadHash:hash,acks:{},pushState:'pending'};
      if(payload.aiConsentVersion){incident.ai={state:aiEnabled?'pending':'disabled',requestedAt:this.now()};if(aiEnabled)tx.set('analysisJobs/'+iid,{familyId:fid,incidentId:iid,senderUid:uid,revision:1,state:'pending',attempts:0,leaseUntil:0,nextAttemptAt:this.now(),expiresAt:this.now()+180000});}
      const jobs=await this.jobs(tx,fid,iid,incident,f);if(jobs===0)incident.pushState='no_recipients';tx.set(path,incident);tx.set('incidentRequests/'+iid,{familyId:fid,createdAt:this.now()});
      return {incidentId:iid,storedAt:incident.createdAt,pushState:incident.pushState,aiState:incident.ai?.state??'disabled'};
    });
  }
  async readable(tx:Transaction,uid:string,fid:string,iid:string){await this.member(tx,uid,fid);const i=await tx.get('families/'+fid+'/incidents/'+id(iid));
    if(!i||(i.senderUid!==uid&&!i.recipientUids.includes(uid)))fail('forbidden',403);return i!;}
  async detail(uid:string,fid:string,iid:string){return this.db.transaction(async tx=>{const i=await this.readable(tx,uid,fid,iid);const {payloadHash,...publicIncident}=i;return {id:iid,...publicIncident};});}
  async history(uid:string,fid:string){await this.db.transaction(tx=>this.member(tx,uid,fid));const rows=await this.db.list('families/'+id(fid)+'/incidents');
    return rows.filter(i=>i.senderUid===uid||i.recipientUids.includes(uid)).sort((a,b)=>b.createdAt-a.createdAt).slice(0,30).map(i=>({id:i.id,senderName:i.senderName,summary:i.summary,reporterRole:i.reporterRole,status:i.status,createdAt:i.createdAt}));}
  async mark(uid:string,fid:string,iid:string,kind:'opened'|'ack'){return this.db.transaction(async tx=>{
    const i=await this.readable(tx,uid,fid,iid);if(i.senderUid===uid||!i.recipientUids.includes(uid))fail('recipient_required',403);
    const a=i.acks[uid]??{};if(kind==='opened')a.openedAt??=this.now();else a.acknowledgedAt??=this.now();i.acks[uid]=a;tx.set('families/'+fid+'/incidents/'+iid,i);return {recorded:true};
  });}
  async status(uid:string,fid:string,iid:string,status:string){if(!['resolved','cancelled'].includes(status))fail('invalid_status');return this.db.transaction(async tx=>{
    const i=await this.readable(tx,uid,fid,iid);const f=await this.member(tx,uid,fid);if(i.senderUid!==uid)fail('sender_required',403);
    if(i.status!==status){if(i.status!=='active')fail('already_closed',409);i.status=status;i.revision++;await this.jobs(tx,fid,iid,i,f);tx.set('families/'+fid+'/incidents/'+iid,i);}return {status:i.status};
  });}
  async claim(jobId:string):Promise<Doc|null>{return this.db.transaction(async tx=>{
    const j=await tx.get('pushOutbox/'+id(jobId));const now=this.now();if(!j||j.state!=='pending'||j.leaseUntil>now||j.nextAttemptAt>now)return null;
    const f=await tx.get('families/'+j.familyId);const i=await tx.get('families/'+j.familyId+'/incidents/'+j.incidentId);const u=await tx.get('users/'+j.recipientUid);const d=u?.devices?.[j.deviceId];
    const reason=j.expiresAt<=now?'expired':j.attempts>=3?'exhausted':!f?.members[j.recipientUid]||u?.familyId!==j.familyId?'membership_changed':!d||d.updatedAt!==j.deviceUpdatedAt?'device_changed':i?.revision!==j.revision?'stale_revision':null;
    if(reason){j.state='failed';j.reason=reason;delete j.nextAttemptAt;tx.set('pushOutbox/'+jobId,j);if(i?.deliveries?.[jobId]){i.deliveries[jobId]={...i.deliveries[jobId],state:'failed',reason,attempts:j.attempts};tx.set('families/'+j.familyId+'/incidents/'+j.incidentId,i);}return null;}
    j.attempts++;j.leaseUntil=now+90000;j.nextAttemptAt=j.leaseUntil;tx.set('pushOutbox/'+jobId,j);return {...j,id:jobId,registrationValue:d.registrationValue};
  });}
  async finish(claim:Doc,result:boolean|{accepted:boolean;permanent?:boolean;reason?:string}){const outcome=typeof result==='boolean'?{accepted:result}:result;await this.db.transaction(async tx=>{const j=await tx.get('pushOutbox/'+claim.id);if(!j||j.state!=='pending'||j.leaseUntil!==claim.leaseUntil||j.attempts!==claim.attempts)return;
    const path='families/'+j.familyId+'/incidents/'+j.incidentId;const incident=await tx.get(path);
    if(outcome.permanent){const user=await tx.get('users/'+j.recipientUid);const device=user?.devices?.[j.deviceId];if(device?.registrationValue===claim.registrationValue&&device.updatedAt===claim.deviceUpdatedAt){delete user!.devices[j.deviceId];tx.set('users/'+j.recipientUid,user!);}}
    j.state=outcome.accepted?'accepted':outcome.permanent||j.attempts>=3||j.expiresAt<=this.now()?'failed':'pending';j.reason=outcome.reason??(outcome.accepted?null:'provider_unavailable');j.leaseUntil=0;
    if(incident?.deliveries?.[claim.id]){incident.deliveries[claim.id]={recipientUid:j.recipientUid,revision:j.revision,state:j.state,reason:j.reason,attempts:j.attempts};tx.set(path,incident);}
    if(j.state==='pending')j.nextAttemptAt=this.now()+60000;else delete j.nextAttemptAt;tx.set('pushOutbox/'+claim.id,j);
  });}
  async dispatch(send:(token:string,data:Record<string,string>)=>Promise<void>):Promise<boolean>{const rows=await this.db.due(this.now());let processed=0;for(const row of rows){if(processed>=2||(this.db.remainingBudget?.()??40)<13)return true;
    try{const job=await this.claim(row.id);processed++;if(!job)continue;let accepted=false;
      let permanent=false;try{await send(job.registrationValue,{kind:'family_incident',familyId:job.familyId,incidentId:job.incidentId,revision:String(job.revision)});accepted=true;}catch(e:any){permanent=e?.code==='unregistered';}await this.finish(job,{accepted,permanent,reason:permanent?'unregistered':undefined});
    }catch(e:any){if(e?.code==='invocation_budget')return true;throw e;}
  }return false;}
}
