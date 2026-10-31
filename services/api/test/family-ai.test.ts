import test from 'node:test';import assert from 'node:assert/strict';
import {analyzeDemo,validateAnalysis,demoCases} from '../src/family/ai.ts';
test('cloud endpoint rejects real text and accepts only server-owned synthetic case IDs',async()=>{
  let calls=0;const fake=async(_url:any,options:any)=>{calls++;const body=JSON.parse(options.body);assert.ok(!JSON.stringify(body).includes('private-location'));return Response.json({choices:[{message:{content:JSON.stringify({category:'lost',summary:'หลงทาง',requestedHelp:'',suggestedAgencyIds:[],uncertainty:true})}}]});};
  await assert.rejects(analyzeDemo({mode:'real',text:'private-location'},'key',fake),/demo_only/);
  await assert.rejects(analyzeDemo({mode:'cloud_demo',caseId:'bad'},'key',fake),/invalid_case/);
  await assert.rejects(analyzeDemo({mode:'cloud_demo',caseId:demoCases[0].id,text:'private-location'},'key',fake),/demo_payload_forbidden/);
  const r=await analyzeDemo({mode:'cloud_demo',caseId:demoCases[0].id},'key',fake);assert.equal(r?.category,'lost');assert.equal(calls,1);
});
test('AI rejects unexpected fields, invented phone numbers and unknown categories/agencies',()=>{
  const valid={category:'lost',summary:'หลงทาง',requestedHelp:'',suggestedAgencyIds:[],uncertainty:true};
  assert.ok(validateAnalysis(valid));assert.equal(validateAnalysis({...valid,phone:'123'}),null);
  assert.equal(validateAnalysis({...valid,category:'diagnosis'}),null);assert.equal(validateAnalysis({...valid,suggestedAgencyIds:['ambulance42']}),null);
  assert.equal(validateAnalysis({...valid,summary:'โทร 9999999999'}),null);assert.equal(demoCases.length,80);
});
test('429 and provider outages return unavailable; real abort deadline releases the fallback path',async()=>{
  for(const status of [429,503])assert.equal(await analyzeDemo({mode:'cloud_demo',caseId:demoCases[0].id},'test-key',async()=>new Response(null,{status})),null);
  const start=performance.now();const result=await analyzeDemo({mode:'cloud_demo',caseId:demoCases[0].id},'test-key',async(_url,options)=>new Promise((_resolve,reject)=>{options!.signal!.addEventListener('abort',()=>reject(options!.signal!.reason),{once:true});}));
  assert.equal(result,null);assert.ok(performance.now()-start>=3700);assert.ok(performance.now()-start<4500);
});
