import test from 'node:test';import assert from 'node:assert/strict';
import {FirestoreDatabase,encodeFields,decodeFields} from '../src/family/store.ts';import {FamilyService} from '../src/family/domain.ts';
test('eight devices drain across bounded invocations, never exceed50subrequests, and survive remaining pending',async()=>{
 const docs=new Map<string,any>();let requests=0,sends=0,tx=0;
 const transport=async(path:string,b?:any)=>{if(++requests>50)throw Error('subrequest_limit');
  if(path.endsWith(':beginTransaction'))return {transaction:'t'+tx++};
  if(path.endsWith(':rollback'))return {};
  if(path.endsWith(':runQuery'))return [...docs].filter(([p,d])=>p.startsWith('pushOutbox/')&&d.nextAttemptAt<=1000).map(([p,d])=>({document:{name:p,fields:encodeFields(d)}}));
  if(path.endsWith(':commit')){for(const w of b.writes){if(w.update){const p=w.update.name.split('/documents/')[1];docs.set(p,decodeFields(w.update.fields));}}return {};}
  const p=path.slice(1).split('?')[0];return docs.has(p)?{fields:encodeFields(docs.get(p))}:null;
 };
 docs.set('families/f',{members:{a:{},b:{},c:{},d:{},e:{}}});docs.set('families/f/incidents/i',{revision:1,deliveries:{}});
 for(const uid of ['b','c','d','e']){docs.set('users/'+uid,{familyId:'f',devices:{one:{registrationValue:'token-'+uid+'1',updatedAt:1000},two:{registrationValue:'token-'+uid+'2',updatedAt:1000}}});for(const deviceId of ['one','two']){const id=uid+deviceId;docs.set('pushOutbox/'+id,{familyId:'f',incidentId:'i',recipientUid:uid,deviceId,deviceUpdatedAt:1000,revision:1,state:'pending',attempts:0,leaseUntil:0,nextAttemptAt:1000,expiresAt:301000});docs.get('families/f/incidents/i').deliveries[id]={state:'pending'};}}
 let remaining=true;let rounds=0;while(remaining&&rounds<8){requests=rounds===0?18:0;const db=new FirestoreDatabase({FIREBASE_PROJECT_ID:'test'} as any,transport);const app=new FamilyService(db,()=>1000);remaining=await app.dispatch(async()=>{requests++;sends++;});assert.ok(requests<=50);rounds++;}
 assert.equal(sends,8);assert.ok(rounds>1);assert.equal([...docs].filter(([p,d])=>p.startsWith('pushOutbox/')&&d.state==='pending').length,0);
});
