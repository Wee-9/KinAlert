import test from 'node:test';import assert from 'node:assert/strict';
import {FamilyService,MemoryDatabase} from '../src/family/domain.ts';
import {familyHandle} from '../src/family/http.ts';
import worker from '../src/family/index.ts';
import {triggerAnalysis} from '../src/family/analysis-trigger.ts';
test('HTTP receipt and durable Push return while independent AI trigger is held',async()=>{
 const app=new FamilyService(new MemoryDatabase(),()=>1000);const {familyId}=await app.createFamily('a','บ้าน','A');let release!:()=>void;const work:Promise<unknown>[]=[],jobs:string[]=[];
 const b={requestId:'parallel-request',reporterRole:'self',originalText:'รถเสีย',summary:'รถเสีย',category:'vehicle_issue',requestedHelp:'',agencyIds:[],analysisSource:'rules',location:null,aiConsentVersion:'2026-11-01-v1'};
 const response=await familyHandle(new Request('https://api.test/families/'+familyId+'/incidents',{method:'POST',headers:{Authorization:'Bearer a','Content-Type':'application/json'},body:JSON.stringify(b)}),{ALLOWED_ORIGIN:'https://app.test',REAL_AI_ENABLED:'true'},{app,verify:async()=> 'a',waitUntil:p=>work.push(p),dispatch:async()=>{},analyze:async()=>null,analyzeIncident:async id=>{jobs.push(id);await new Promise<void>(r=>release=r);}});
 assert.equal(response.status,200);const receipt=await response.json();assert.equal(receipt.aiState,'pending');assert.equal(jobs[0],receipt.incidentId);assert.equal((await app.detail('a',familyId,receipt.incidentId)).ai.state,'pending');release();await Promise.all(work);
});
test('private analysis trigger is authenticated and contains no incident text or coordinates',async()=>{
 const env={FIREBASE_PRIVATE_KEY:'fake',FIREBASE_CLIENT_EMAIL:'fake',DISPATCH_SECRET:'secret'.repeat(8),DISPATCH_ORIGIN:'https://api.test'} as any;
 const denied=await worker.fetch(new Request('https://api.test/internal/analyze',{method:'POST',body:'{}'}),env,{waitUntil(){}});assert.equal(denied.status,401);
 const malformed=await worker.fetch(new Request('https://api.test/internal/analyze',{method:'POST',headers:{'X-Resq-Dispatch':env.DISPATCH_SECRET},body:JSON.stringify({jobId:'i',text:'not-allowed'})}),env,{waitUntil(){}});assert.equal(malformed.status,400);
 const browser=await worker.fetch(new Request('https://api.test/internal/analyze',{method:'POST',headers:{Origin:'https://app.test','X-Resq-Dispatch':env.DISPATCH_SECRET},body:'{}'}),env,{waitUntil(){}});assert.equal(browser.status,401);
 let count=0;await triggerAnalysis(env,'job-id',async(url,options)=>{count++;assert.equal(url,'https://api.test/internal/analyze');assert.deepEqual(JSON.parse(options!.body as string),{jobId:'job-id'});assert.equal(new Headers(options!.headers).get('X-Resq-Dispatch'),env.DISPATCH_SECRET);return new Response(null,{status:202});});assert.equal(count,1);
});
