import type {FamilyService} from './domain.ts';
export interface DispatchEnv {DISPATCH_ORIGIN:string;DISPATCH_SECRET:string}
export async function dispatchBatch(app:FamilyService,send:(token:string,data:Record<string,string>)=>Promise<void>,env:DispatchEnv,depth=0,fetcher:typeof fetch=fetch):Promise<void>{
  const more=await app.dispatch(send);
  if(!more||depth>=4)return;
  // New invocation, fresh bounded budget. Cron remains the durable recovery path.
  try{const r=await fetcher(env.DISPATCH_ORIGIN+'/internal/dispatch',{method:'POST',headers:{'X-Resq-Dispatch':env.DISPATCH_SECRET,'Content-Type':'application/json'},body:JSON.stringify({depth:depth+1}),signal:AbortSignal.timeout(10000)});await r.arrayBuffer();}catch{}
}
export function validDispatchSecret(actual:string|null,expected:string|undefined):boolean{
  if(!actual||!expected||expected.length<32||actual.length!==expected.length)return false;let difference=0;for(let n=0;n<expected.length;n++)difference|=actual.charCodeAt(n)^expected.charCodeAt(n);return difference===0;
}
