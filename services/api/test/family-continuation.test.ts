import test from 'node:test';import assert from 'node:assert/strict';
import {dispatchBatch,validDispatchSecret} from '../src/family/continuation.ts';
import worker from '../src/family/index.ts';
test('remaining jobs request a separate authenticated bounded invocation, stop at depth4',async()=>{
 const secret='s'.repeat(64);let calls=0;const app={dispatch:async()=>true} as any;const fake=async(url:any,options:any)=>{calls++;assert.equal(url,'https://api.example/internal/dispatch');assert.equal(options.headers['X-Resq-Dispatch'],secret);assert.equal(JSON.parse(options.body).depth,1);return new Response(null,{status:202});};
 await dispatchBatch(app,async()=>{},{DISPATCH_SECRET:secret,DISPATCH_ORIGIN:'https://api.example'},0,fake);await dispatchBatch(app,async()=>{},{DISPATCH_SECRET:secret,DISPATCH_ORIGIN:'https://api.example'},4,fake);assert.equal(calls,1);assert.equal(validDispatchSecret('wrong',secret),false);
});
test('internal dispatch rejects public/forged authorization without touching database',async()=>{
 const env={FIREBASE_PROJECT_ID:'test',FIREBASE_CLIENT_EMAIL:'server',FIREBASE_PRIVATE_KEY:'present',DISPATCH_SECRET:'s'.repeat(64)} as any;
 const request=new Request('https://api.example/internal/dispatch',{method:'POST',headers:{Origin:'https://resq.example','X-Resq-Dispatch':env.DISPATCH_SECRET},body:'{"depth":1}'});
 assert.equal((await worker.fetch(request,env,{waitUntil(){throw Error('must_not_dispatch');}})).status,401);
});
