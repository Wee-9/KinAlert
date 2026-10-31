import test from 'node:test';import assert from 'node:assert/strict';
import {familyHandle} from '../src/family/http.ts';
import {FamilyService,MemoryDatabase} from '../src/family/domain.ts';
import {demoCases} from '../src/family/ai.ts';
const origin='https://resq.example';const env={ALLOWED_ORIGIN:origin};
const app=new FamilyService(new MemoryDatabase(),()=>1000);const services={app,verify:async(t:string)=>{if(t==='invalid')throw Error();return t;},waitUntil:(_p:Promise<unknown>)=>{},dispatch:async()=>{},analyze:async()=>null};
const request=(path:string,method='GET',body?:any,token='alice',o=origin)=>new Request('https://api.example'+path,{method,headers:{Origin:o,Authorization:'Bearer '+token,...(body?{'Content-Type':'application/json'}:{})},...(body?{body:JSON.stringify(body)}:{})});
test('HTTP boundary rejects foreign origin, invalid token and oversized body',async()=>{
  assert.equal((await familyHandle(request('/bootstrap','GET',undefined,'alice','https://evil.example'),env,services)).status,403);
  assert.equal((await familyHandle(request('/bootstrap','GET',undefined,'invalid'),env,services)).status,401);
  assert.equal((await familyHandle(request('/families','POST',{name:'x'.repeat(20000)}),env,services)).status,413);
});
test('HTTP caller cannot select uid/recipients and unauthorized group access fails',async()=>{
  const r=await familyHandle(request('/families','POST',{name:'บ้าน',displayName:'Alice',uid:'bob'}),env,services);assert.equal(r.status,200);const {familyId}=await r.json();
  const b=await (await familyHandle(request('/bootstrap'),env,services)).json();assert.equal(b.uid,'alice');
  const denied=await familyHandle(request('/families/'+familyId+'/incidents','GET',undefined,'bob'),env,services);assert.equal(denied.status,403);
});
test('demo picker represents all six categories and both reporting roles without exposing test cases',async()=>{
 const result=await(await familyHandle(request('/ai/cases'),env,services)).json();const selected=result.cases.map((c:any)=>demoCases.find(v=>v.id===c.id)!);assert.equal(new Set(selected.map((c:any)=>c.category)).size,6);assert.equal(new Set(selected.map((c:any)=>c.reporterRole)).size,2);assert.ok(selected.every((c:any)=>c.split==='dev'));
});
