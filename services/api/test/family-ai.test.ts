import test from 'node:test';import assert from 'node:assert/strict';
import {analyzeDemo,analyzeReal,validateAnalysis,demoCases} from '../src/family/ai.ts';

test('real prompt maps explicit event facts to multiple agencies without requiring named agencies',async()=>{
 let prompt='';
 await analyzeReal({text:'ข้อความสมมติ',reporterRole:'witness'},'key',async(_url,options)=>{
  prompt=JSON.parse(options!.body as string).messages[0].content;
  return new Response(null,{status:503});
 });
 for(const policy of ['medical:','police:','fire:','Multiple agencies','need not name','negation','subject'])assert.ok(prompt.includes(policy),policy);
});

test('real summary forwards only original text and authoritative role and requires quoted requested help',async()=>{
 let calls=0;const original='พบรถเสีย ช่วยมารับหน่อย';
 const fake=async(_url:any,options:any)=>{calls++;const b=JSON.parse(options.body);assert.deepEqual(JSON.parse(b.messages[1].content),{reporterRole:'witness',incident:original});return Response.json({choices:[{message:{content:JSON.stringify({category:'vehicle_issue',summary:'พบรถเสีย',requestedHelp:'ช่วยมารับหน่อย',suggestedAgencyIds:[],uncertainty:true,facts:{event:{description:'พบรถเสีย',evidence:'พบรถเสีย'},injured:{count:null,description:'ยังไม่ทราบจำนวน',evidence:''},urgency:{level:'unknown',reason:'ข้อมูลไม่เพียงพอ',evidence:''},observations:[]}})}}]});};
 await assert.rejects(analyzeReal({text:original,reporterRole:'witness',location:'private'},'key',fake),/real_payload_forbidden/);
 await assert.rejects(analyzeReal({text:'',reporterRole:'self'},'key',fake),/invalid_text/);
 const r=await analyzeReal({text:original,reporterRole:'witness'},'key',fake);assert.equal(r?.requestedHelp,'ช่วยมารับหน่อย');assert.equal(calls,1);
 const invented=await analyzeReal({text:original,reporterRole:'self'},'key',async()=>Response.json({choices:[{message:{content:JSON.stringify({category:'vehicle_issue',summary:'รถเสีย',requestedHelp:'พาไปโรงพยาบาล',suggestedAgencyIds:[],uncertainty:false})}}]}));assert.equal(invented,null);
});

test('real summary rejects a new claim about injuries absent from the original',async()=>{
 const result=await analyzeReal({text:'ตอนนี้ปลอดภัยแล้ว กำลังเล่าเหตุไฟไหม้เมื่อปีก่อน',reporterRole:'self'},'key',async()=>Response.json({choices:[{message:{content:JSON.stringify({category:'unknown',summary:'ตอนนี้ไม่มีผู้บาดเจ็บ',requestedHelp:'',suggestedAgencyIds:[],uncertainty:false})}}]}));
 assert.equal(result,null);
});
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
