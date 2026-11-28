import test from 'node:test';
import assert from 'node:assert/strict';
import {analyzeReal,validateAnalysis} from '../src/family/ai.ts';

const text='รถชน มีคนบาดเจ็บ1คน เลือดเต็มไปหมด ช่วยด้วย';
export const analysis=(original=text,count:number|null=1)=>({
 category:'injury_report',summary:original===text?'เกิดอุบัติเหตุรถชน มีผู้บาดเจ็บ 1 คน ผู้แจ้งระบุว่ามีเลือดมาก':`สรุป: ${original}`,requestedHelp:'ช่วยด้วย',suggestedAgencyIds:['medical'],uncertainty:false,
 facts:{event:{description:'อุบัติเหตุรถชน',evidence:'รถชน'},injured:{count,description:count===null?'ยังไม่ทราบจำนวน':`${count} คน`,evidence:original.includes('มีคนบาดเจ็บ1คน')?'มีคนบาดเจ็บ1คน':original},urgency:{level:'urgent',reason:'ผู้แจ้งระบุว่ามีเลือดมาก',evidence:'เลือดเต็มไปหมด'},observations:[{description:'ผู้แจ้งระบุว่ามีเลือดมาก',evidence:'เลือดเต็มไปหมด'}]},
});
const provider=(value:any)=>async()=>Response.json({choices:[{message:{content:JSON.stringify(value)}}]});

test('real AI accepts a rewritten Thai summary grounded in structured facts and uses the same provider model',async()=>{
 let sent:any;
 const result=await analyzeReal({text,reporterRole:'witness'},'key',async(_url,options)=>{sent=JSON.parse(options!.body as string);return provider(analysis())();});
 assert.ok(result);assert.equal(result.facts.injured.count,1);assert.equal(result.summary,analysis().summary);
 assert.equal(sent.model,'openai/gpt-oss-20b');assert.ok(sent.response_format.json_schema.schema.required.includes('facts'));
 assert.deepEqual(JSON.parse(sent.messages[1].content),{reporterRole:'witness',incident:text});
 for(const phrase of ['witness','negation','hypothetical','past resolved','unknown','injured','evidence'])assert.ok(sent.messages[0].content.includes(phrase),phrase);
});

test('new real analysis requires facts; legacy analysis stays valid for old stored results and demo',async()=>{
 const legacy={category:'injury_report',summary:text,requestedHelp:'',suggestedAgencyIds:['medical'],uncertainty:true};
 assert.ok(validateAnalysis(legacy));assert.equal(await analyzeReal({text,reporterRole:'self'},'key',provider(legacy)),null);
});

test('short real reports retain the AI agency when its event description copies the entire report but evidence is empty',async()=>{
 for(const [original,agency,category] of [['ไฟไหม้','fire','unsafe'],['มีคนบาดเจ็บ','medical','injury_report'],['มีคนกำลังทำร้ายฉัน','police','unsafe']] as const){
  const value={category,summary:original,requestedHelp:'',suggestedAgencyIds:[agency],uncertainty:true,facts:{event:{description:original,evidence:''},injured:{count:null,description:'ยังไม่ทราบจำนวน',evidence:''},urgency:{level:'unknown',reason:'ข้อมูลยังไม่เพียงพอ',evidence:''},observations:[]}};
  const result=await analyzeReal({text:original,reporterRole:'self'},'key',provider(value));
  assert.ok(result,original);assert.equal(result.facts.event.evidence,original);assert.equal(result.suggestedAgencyIds[0],agency);
 }
});

test('empty event evidence is not repaired using a rewritten or context-stripped claim',async()=>{
 const original='ตอนนี้ไม่มีไฟไหม้';
 const value={category:'unsafe',summary:original,requestedHelp:'',suggestedAgencyIds:['fire'],uncertainty:true,facts:{event:{description:'ไฟไหม้',evidence:''},injured:{count:null,description:'ยังไม่ทราบจำนวน',evidence:''},urgency:{level:'unknown',reason:'ข้อมูลยังไม่เพียงพอ',evidence:''},observations:[]}};
 assert.equal(await analyzeReal({text:original,reporterRole:'self'},'key',provider(value)),null);
 value.facts.event.description='ไม่พบเหตุเพลิงไหม้';
 assert.equal(await analyzeReal({text:original,reporterRole:'self'},'key',provider(value)),null);
});

test('facts require exact source evidence and reject fabricated details and unexpected fields',()=>{
 const valid=analysis();assert.ok(validateAnalysis(valid,text));
 for(const change of [
  {...valid,facts:{...valid.facts,event:{description:'รถชน',evidence:'ไฟไหม้'}}},
  {...valid,facts:{...valid.facts,injured:{count:2,description:'2 คน',evidence:'มีคนบาดเจ็บ1คน'}}},
  {...valid,facts:{...valid.facts,urgency:{level:'safe',reason:'ไม่มีอันตราย',evidence:''}}},
  {...valid,facts:{...valid.facts,observations:[{description:'หมดสติ',evidence:'หมดสติ'}]}},
  {...valid,facts:{...valid.facts,phone:'999'}},
 ])assert.equal(validateAnalysis(change,text),null);
});

test('injured counts accept Arabic, Thai digits and Thai words and preserve missing or vague counts',()=>{
 for(const [source,count] of [['รถชน คนเจ็บ 2 คน',2],['รถชน ผู้บาดเจ็บ ๒ คน',2],['รถชน มีผู้บาดเจ็บสองคน',2],['รถชน มีคนเจ็บสิบเอ็ดคน',11],['รถชน มีผู้บาดเจ็บยี่สิบเอ็ดคน',21],['รถชน ไม่มีผู้บาดเจ็บ',0],['รถชน มีคนบาดเจ็บหลายคน',null],['รถชน ไม่รู้ว่ามีคนเจ็บไหม',null]] as const){
  const value=analysis(source,count);value.requestedHelp='';value.facts.urgency={level:'unknown',reason:'ข้อมูลไม่เพียงพอ',evidence:''};value.facts.observations=[];
  assert.ok(validateAnalysis(value,source),source);
 }
});

test('injured counts cannot come from vehicles, bystanders, reporter-only negation or uncertain/conflicting statements',()=>{
 for(const [source,count] of [['รถชน 2 คัน',2],['รถชน มีคนดู 2 คน',2],['รถชน ฉันไม่เจ็บ อีกคนเลือดออก',0],['รถชน ไม่มีคนเจ็บ 2 คน',2],['รถชน น่าจะมีคนเจ็บสองคน',2],['รถชน มีคนเจ็บ1คน บางคนบอกมีคนเจ็บ2คน',1]] as const){
  const value=analysis(source,count);value.facts.injured.evidence=source;value.requestedHelp='';value.facts.urgency={level:'unknown',reason:'ข้อมูลไม่เพียงพอ',evidence:''};value.facts.observations=[];
  assert.equal(validateAnalysis(value,source),null,source);
 }
});

test('unknown facts cannot invent a vague injury description without a source quote',()=>{
 const value=analysis('รถชน',null);value.requestedHelp='';value.facts.injured.evidence='';value.facts.injured.description='หลายคน';value.facts.urgency={level:'unknown',reason:'ข้อมูลไม่เพียงพอ',evidence:''};value.facts.observations=[];
 assert.equal(validateAnalysis(value,'รถชน'),null);
});

test('null count cannot disguise a numeric count or label vague bystanders as injured',()=>{
 for(const [source,description] of [['รถชน มีคนมุงดู2 คน','2 คน'],['รถชน มีคนมุงดูหลายคน','หลายคน'],['รถชน ข่าวว่ามีคนเจ็บหลายคนไม่จริง','หลายคน']] as const){
  const value=analysis(source,null);value.requestedHelp='';value.facts.injured={count:null,description,evidence:source};value.facts.event.evidence=source;value.facts.urgency={level:'unknown',reason:'ข้อมูลไม่เพียงพอ',evidence:''};value.facts.observations=[];
  assert.equal(validateAnalysis(value,source),null,source);
 }
 const source='รถชน มีคนเจ็บหลายคน';const valid=analysis(source,null);valid.requestedHelp='';valid.facts.injured={count:null,description:'หลายคน',evidence:'มีคนเจ็บหลายคน'};valid.facts.urgency={level:'unknown',reason:'ข้อมูลไม่เพียงพอ',evidence:''};valid.facts.observations=[];
 assert.ok(validateAnalysis(valid,source));
});

test('suffix denial, questions, unconfirmed counts and resolved history cannot become confirmed counts',()=>{
 for(const [source,count,evidence] of [
  ['รถชนจริง แต่ข่าวว่ามีคนเจ็บ2คนไม่เป็นความจริง',2,'มีคนเจ็บ2คน'],
  ['รถชน มีคนเจ็บ2คนหรือเปล่ายังไม่ทราบ',2,'คนเจ็บ2คน'],
  ['รถชน ไม่มีคนเจ็บใช่ไหม ยังไม่ยืนยัน',0,'ไม่มีคนเจ็บ'],
  ['เมื่อวานมีคนเจ็บ2คน ตอนนี้หายดีแล้ว',2,'มีคนเจ็บ2คน'],
  ['สมมติว่ามีคนเจ็บ2คนจะทำอย่างไร',2,'มีคนเจ็บ2คน'],
 ] as const){
  const value=analysis(source,count);value.requestedHelp='';value.facts.injured.evidence=evidence;value.facts.event.evidence=source;value.facts.urgency={level:'unknown',reason:'ข้อมูลไม่เพียงพอ',evidence:''};value.facts.observations=[];
  assert.equal(validateAnalysis(value,source),null,source);
 }
});
