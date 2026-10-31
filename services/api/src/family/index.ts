import {createTokenVerifier} from '../auth.ts';
import type {ApiEnv} from '../env.ts';
import {FamilyService} from './domain.ts';
import {FirestoreDatabase} from './store.ts';
import {familyHandle} from './http.ts';
import {analyzeDemo} from './ai.ts';
import {sendFamilyPush} from './provider.ts';
import {dispatchBatch,validDispatchSecret} from './continuation.ts';
type Env=ApiEnv&{GROQ_API_KEY?:string;DISPATCH_SECRET:string;DISPATCH_ORIGIN:string};
const verifiers=new Map<string,ReturnType<typeof createTokenVerifier>>();
export default {
  async fetch(request:Request,env:Env,ctx:{waitUntil:(p:Promise<unknown>)=>void}){
    if(!env.FIREBASE_PRIVATE_KEY||!env.FIREBASE_CLIENT_EMAIL||!env.DISPATCH_SECRET)return Response.json({error:'server_not_configured'},{status:503});
    const app=new FamilyService(new FirestoreDatabase(env));
    if(new URL(request.url).pathname==='/internal/dispatch'){
      if(request.method!=='POST'||request.headers.has('Origin')||!validDispatchSecret(request.headers.get('X-Resq-Dispatch'),env.DISPATCH_SECRET))return new Response(null,{status:401});
      const raw=await request.text();if(raw.length>100)return new Response(null,{status:400});let depth;try{depth=JSON.parse(raw).depth;}catch{return new Response(null,{status:400});}
      if(!Number.isInteger(depth)||depth<1||depth>4)return new Response(null,{status:400});
      ctx.waitUntil(dispatchBatch(app,(t,d)=>sendFamilyPush(env,t,d),env,depth));return new Response(null,{status:202});
    }
    if(!verifiers.has(env.FIREBASE_PROJECT_ID))verifiers.set(env.FIREBASE_PROJECT_ID,createTokenVerifier(env.FIREBASE_PROJECT_ID));
    return familyHandle(request,env,{app,verify:verifiers.get(env.FIREBASE_PROJECT_ID)!,waitUntil:p=>ctx.waitUntil(p),dispatch:()=>dispatchBatch(app,(t,d)=>sendFamilyPush(env,t,d),env),analyze:b=>analyzeDemo(b,env.GROQ_API_KEY)});
  },
  async scheduled(_e:unknown,env:Env){if(!env.DISPATCH_SECRET)return;const app=new FamilyService(new FirestoreDatabase(env));await dispatchBatch(app,(t,d)=>sendFamilyPush(env,t,d),env);},
};
