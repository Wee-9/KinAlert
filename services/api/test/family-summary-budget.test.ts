import test from 'node:test';import assert from 'node:assert/strict';
import {FirestoreDatabase,encodeFields,decodeFields} from '../src/family/store.ts';
import {FamilyService} from '../src/family/domain.ts';
import {processAnalysis} from '../src/family/analysis.ts';
test('analysis recovers through single-field due query and stays below invocation budget',async()=>{
 const docs=new Map<string,any>();let requests=0,providerCalls=0;let query:any;
 const transport=async(path:string,body?:any)=>{requests++;assert.ok(requests<=50);if(path.endsWith(':beginTransaction'))return {transaction:'t'};if(path.endsWith(':rollback'))return {};if(path.endsWith(':runQuery')){query=body.structuredQuery;return [{document:{name:'analysisJobs/i',fields:encodeFields(docs.get('analysisJobs/i'))}}];}if(path.endsWith(':commit')){for(const w of body.writes){if(w.update)docs.set(w.update.name.split('/documents/')[1],decodeFields(w.update.fields));}return {};}const p=path.slice(1).split('?')[0];return docs.has(p)?{fields:encodeFields(docs.get(p))}:null;};
 docs.set('families/f',{members:{a:{}}});docs.set('families/f/incidents/i',{senderUid:'a',originalText:'รถเสีย',reporterRole:'self',status:'active',revision:1,aiConsentVersion:'2026-11-01-v1',ai:{state:'pending'},acks:{}});docs.set('analysisJobs/i',{familyId:'f',incidentId:'i',senderUid:'a',revision:1,state:'pending',attempts:0,leaseUntil:0,nextAttemptAt:0,expiresAt:100000});
 const db=new FirestoreDatabase({FIREBASE_PROJECT_ID:'test'} as any,transport);await processAnalysis(new FamilyService(db,()=>1000),async()=>{requests++;providerCalls++;return {category:'vehicle_issue',summary:'รถเสีย',requestedHelp:'',suggestedAgencyIds:[],uncertainty:true};});
 assert.equal(providerCalls,1);assert.equal(query.from[0].collectionId,'analysisJobs');assert.equal(query.orderBy[0].field.fieldPath,'nextAttemptAt');assert.equal(query.limit,1);assert.equal(docs.get('families/f/incidents/i').ai.state,'ready');assert.ok(requests<=16);
});
