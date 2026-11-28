import {id} from './domain.ts';
import type {FamilyService,Doc,Transaction} from './domain.ts';
import {validateAnalysis} from './ai.ts';

function unavailable(tx:Transaction,jobId:string,job:Doc,incident:Doc|null,reason:string,now:number){
 job.state='unavailable';job.reason=reason;job.leaseUntil=0;delete job.nextAttemptAt;tx.set('analysisJobs/'+jobId,job);
 if(incident?.ai?.state==='pending'){incident.ai={state:'unavailable',reason,completedAt:now};tx.set('families/'+job.familyId+'/incidents/'+job.incidentId,incident);}
}
export async function claimAnalysis(app:FamilyService,jobId:string):Promise<Doc|null>{return app.db.transaction(async tx=>{
 const job=await tx.get('analysisJobs/'+id(jobId));const now=app.now();if(!job||job.state!=='pending'||job.leaseUntil>now||job.nextAttemptAt>now)return null;
 const incident=await tx.get('families/'+job.familyId+'/incidents/'+job.incidentId);const family=await tx.get('families/'+job.familyId);
 const reason=job.expiresAt<=now?'expired':job.attempts>=2?'exhausted':!family?.members?.[job.senderUid]?'membership_changed':!incident||incident.status!=='active'||incident.revision!==job.revision?'incident_closed':incident.aiConsentVersion!=='2026-11-01-v1'?'consent_missing':null;
 if(reason){unavailable(tx,jobId,job,incident,reason,now);return null;}
 const day=Math.floor(now/86400000),userPath='aiUsage/user_'+job.senderUid,globalPath='aiUsage/global';
 const user=await tx.get(userPath),global=await tx.get(globalPath);const userCount=user?.day===day?user.count:0,globalCount=global?.day===day?global.count:0;
 if(userCount>=20||globalCount>=200){unavailable(tx,jobId,job,incident,'quota',now);return null;}
 tx.set(userPath,{day,count:userCount+1});tx.set(globalPath,{day,count:globalCount+1});job.attempts++;job.leaseUntil=now+30000;job.nextAttemptAt=job.leaseUntil;tx.set('analysisJobs/'+jobId,job);
 return {...job,id:jobId,input:{text:incident!.originalText,reporterRole:incident!.reporterRole}};
});}
export async function finishAnalysis(app:FamilyService,claim:Doc,result:Doc|null){await app.db.transaction(async tx=>{
 const job=await tx.get('analysisJobs/'+claim.id);if(!job||job.state!=='pending'||job.attempts!==claim.attempts||job.leaseUntil!==claim.leaseUntil)return;
 const incident=await tx.get('families/'+job.familyId+'/incidents/'+job.incidentId);const family=await tx.get('families/'+job.familyId);
 if(!incident||incident.status!=='active'||incident.revision!==job.revision||!family?.members?.[job.senderUid]){unavailable(tx,claim.id,job,incident,'incident_changed',app.now());return;}
 const valid=validateAnalysis(result,incident.originalText);if(!valid){unavailable(tx,claim.id,job,incident,'provider_unavailable',app.now());return;}
 incident.ai={state:'ready',...valid,model:'openai/gpt-oss-20b',version:valid.facts?'family-summary-v4':'family-summary-v3',completedAt:app.now()};job.state='ready';job.leaseUntil=0;delete job.nextAttemptAt;
 tx.set('families/'+job.familyId+'/incidents/'+job.incidentId,incident);tx.set('analysisJobs/'+claim.id,job);
});}
export async function processAnalysis(app:FamilyService,analyze:(input:Doc)=>Promise<Doc|null>,jobId?:string){
 if((app.db.remainingBudget?.()??40)<18)return;
 const chosen=jobId??(await app.db.dueAnalysis?.(app.now()))?.[0]?.id;if(!chosen)return;
 const claim=await claimAnalysis(app,chosen);if(!claim)return;
 let result:Doc|null=null;try{result=await analyze(claim.input);}catch{}
 await finishAnalysis(app,claim,result);
}
