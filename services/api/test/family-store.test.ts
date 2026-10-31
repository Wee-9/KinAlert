import test from 'node:test';
import assert from 'node:assert/strict';
import { encodeFields,decodeFields,FirestoreDatabase } from '../src/family/store.ts';
test('Firestore codec preserves nested null, double coordinates, booleans and arrays',()=>{
  const v={members:{alice:{joinedAt:123}},location:{latitude:13.75,longitude:100.5},a:[null,true,'x',1.2],n:null};
  assert.deepEqual(decodeFields(encodeFields(v)),v);
});
test('transaction retries ABORTED from start and commits all writes atomically',async()=>{
  const calls:any[]=[];let commits=0;
  const transport=async(path:string,body?:any)=>{calls.push({path,body});
    if(path.endsWith(':beginTransaction'))return {transaction:'tx'+commits};
    if(path.includes('/users/a?transaction='))return {fields:encodeFields({n:commits})};
    if(path.endsWith(':commit')){if(commits++===0)throw Object.assign(new Error('conflict'),{status:409});return {};}
    if(path.endsWith(':rollback'))return {};throw Error('unexpected');};
  const db=new FirestoreDatabase({FIREBASE_PROJECT_ID:'test'} as any,transport);
  const result=await db.transaction(async tx=>{const u=await tx.get('users/a');tx.set('users/a',{n:u!.n+1});tx.set('things/b',{ok:true});return u!.n;});
  assert.equal(result,1);assert.equal(commits,2);assert.equal(calls.filter(c=>c.path.endsWith(':commit'))[1].body.writes.length,2);
});
