import {FamilyService,DomainError,id,fail} from './domain.ts';
import type {Doc} from './domain.ts';
import {demoCases} from './ai.ts';
interface Services {app:FamilyService;verify:(token:string)=>Promise<string>;waitUntil:(p:Promise<unknown>)=>void;dispatch:()=>Promise<void>;analyze:(input:Doc)=>Promise<Doc|null>;analyzeIncident?:(jobId:string)=>Promise<void>}
export async function familyHandle(request:Request,env:{ALLOWED_ORIGIN:string;REAL_AI_ENABLED?:string},s:Services):Promise<Response>{
  const headers:Record<string,string>={'Cache-Control':'no-store','Vary':'Origin'};const respond=(body:any,status=200)=>Response.json(body,{status,headers});
  const origin=request.headers.get('Origin');if(origin&&origin!==env.ALLOWED_ORIGIN)return respond({error:'origin_denied'},403);if(origin)headers['Access-Control-Allow-Origin']=origin;
  if(request.method==='OPTIONS'){headers['Access-Control-Allow-Methods']='GET, POST, PATCH, DELETE, OPTIONS';headers['Access-Control-Allow-Headers']='Authorization, Content-Type';return new Response(null,{status:204,headers});}
  const bearer=request.headers.get('Authorization')?.match(/^Bearer (\S+)$/)?.[1];let uid:string;
  try{uid=id(await s.verify(bearer??''));if(!bearer)throw Error();}catch{return respond({error:'unauthenticated'},401);}
  try{
    let b:Doc={};if(['POST','PATCH'].includes(request.method)){const length=Number(request.headers.get('Content-Length')??0);if(length>16000)return respond({error:'payload_too_large'},413);
      const raw=await request.text();if(raw.length>16000)return respond({error:'payload_too_large'},413);try{b=JSON.parse(raw);}catch{fail('invalid_json');}if(!b||typeof b!=='object'||Array.isArray(b))throw new DomainError('invalid_body');}
    const path=new URL(request.url).pathname;const method=request.method;
    if(method!=='GET')await s.app.db.transaction(async tx=>{const p='rateLimits/'+uid;const old=await tx.get(p);const bucket=Math.floor(s.app.now()/60000);const count=old?.bucket===bucket?old.count+1:1;if(count>90)fail('rate_limited',429);tx.set(p,{bucket,count});});
    if(path==='/bootstrap'&&method==='GET')return respond({...await s.app.bootstrap(uid),aiEnabled:env.REAL_AI_ENABLED==='true'&&Boolean(s.analyzeIncident)});
    if(path==='/profile'&&method==='GET')return respond(await s.app.profile(uid));
    if(path==='/profile'&&method==='PATCH')return respond(await s.app.saveProfile(uid,b));
    if(path==='/families'&&method==='POST')return respond(await s.app.createFamily(uid,b.name,b.displayName));
    if(path==='/invites/accept'&&method==='POST')return respond(await s.app.accept(uid,b.token,b.displayName));
    if(path==='/devices'&&method==='POST')return respond(await s.app.device(uid,b.installationId,b.registrationValue));
    let match=path.match(/^\/devices\/([^/]+)$/);if(match&&method==='DELETE')return respond(await s.app.removeDevice(uid,match[1]));
    if(path==='/ai/cases'&&method==='GET')return respond({cases:demoCases.filter(c=>c.split==='dev').filter((c,n,all)=>all.findIndex(v=>v.category===c.category&&v.reporterRole===c.reporterRole)===n).map(({id,text,reporterRole})=>({id,text,reporterRole}))});
    if(path==='/ai/analyze'&&method==='POST'){
      await s.app.db.transaction(async tx=>{const day=Math.floor(s.app.now()/86400000);const p='aiBudgets/'+uid;const v=await tx.get(p);const count=v?.day===day?v.count+1:1;if(count>20)fail('ai_daily_limit',429);tx.set(p,{day,count});});
      const analysis=await s.analyze(b);return respond({analysis,source:analysis?'ai':'unavailable',demoOnly:true});
    }
    match=path.match(/^\/families\/([^/]+)\/(invites|incidents)$/);
    if(match){const fid=id(match[1]);if(match[2]==='invites'&&method==='POST')return respond(await s.app.invite(uid,fid));
      if(match[2]==='incidents'&&method==='GET')return respond({incidents:await s.app.history(uid,fid)});
      if(match[2]==='incidents'&&method==='POST'){if(b.analysisSource==='ai')fail('real_ai_not_enabled',403);const r=await s.app.createIncident(uid,fid,b,{aiEnabled:env.REAL_AI_ENABLED==='true'&&Boolean(s.analyzeIncident)});s.waitUntil(s.dispatch());if(r.aiState==='pending'&&s.analyzeIncident)s.waitUntil(s.analyzeIncident(r.incidentId));return respond(r);}}
    match=path.match(/^\/families\/([^/]+)\/members\/([^/]+)\/profile$/);if(match&&method==='GET')return respond(await s.app.memberProfile(uid,id(match[1]),id(match[2])));
    match=path.match(/^\/families\/([^/]+)\/members\/([^/]+)$/);
    if(match&&method==='DELETE')return respond(await s.app.removeMember(uid,id(match[1]),id(match[2])));
    if(match&&method==='PATCH'){if(Object.keys(b).some(k=>k!=='relationship'))fail('invalid_relationship');return respond(await s.app.relationship(uid,id(match[1]),id(match[2]),b.relationship));}
    match=path.match(/^\/families\/([^/]+)\/incidents\/([^/]+)(?:\/(opened|ack))?$/);
    if(match){const fid=id(match[1]),iid=id(match[2]);if(!match[3]&&method==='GET')return respond(await s.app.detail(uid,fid,iid));
      if(match[3]&&method==='POST')return respond(await s.app.mark(uid,fid,iid,match[3] as 'opened'|'ack'));
      if(!match[3]&&method==='PATCH'){const r=await s.app.status(uid,fid,iid,b.status);s.waitUntil(s.dispatch());return respond(r);}}
    return respond({error:'not_found'},404);
  }catch(e){return respond({error:e instanceof DomainError?e.message:'temporarily_unavailable'},e instanceof DomainError?e.status:503);}
}
