import type {DispatchEnv} from './continuation.ts';
export async function triggerAnalysis(env:DispatchEnv,jobId?:string,fetcher:typeof fetch=fetch):Promise<void>{
 try{const response=await fetcher(env.DISPATCH_ORIGIN+'/internal/analyze',{method:'POST',headers:{'X-Resq-Dispatch':env.DISPATCH_SECRET,'Content-Type':'application/json'},body:JSON.stringify(jobId?{jobId}:{}),signal:AbortSignal.timeout(10000)});await response.arrayBuffer();}catch{}
}
