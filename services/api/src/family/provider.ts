import {accessToken} from '../google.ts';
import type {ApiEnv} from '../env.ts';
export function classifyFcmError(value:any):'unregistered'|'provider_unavailable'{return value?.error?.details?.some((d:any)=>d?.['@type']==='type.googleapis.com/google.firebase.fcm.v1.FcmError'&&d.errorCode==='UNREGISTERED')?'unregistered':'provider_unavailable';}
export async function sendFamilyPush(env:ApiEnv,token:string,data:Record<string,string>){const r=await fetch('https://fcm.googleapis.com/v1/projects/'+env.FIREBASE_PROJECT_ID+'/messages:send',{
  method:'POST',headers:{Authorization:'Bearer '+await accessToken(env),'Content-Type':'application/json'},signal:AbortSignal.timeout(10000),
  body:JSON.stringify({message:{token,data,webpush:{headers:{TTL:'300',Urgency:'high'}}}}),
});if(!r.ok){let detail;try{detail=await r.json();}catch{}const code=classifyFcmError(detail);throw Object.assign(new Error(code),{code});}}
