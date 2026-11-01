import test from 'node:test';import assert from 'node:assert/strict';
import {MemoryDatabase,FamilyService} from '../../services/api/src/family/domain.ts';
import {noDeviceDeliveries,cleanupSyntheticAccounts} from '../lib/family-summary-live.mjs';
test('live verifier accepts an actual no-device incident without a deliveries property',async()=>{
 const service=new FamilyService(new MemoryDatabase());const {familyId}=await service.createFamily('a','Test','A');const receipt=await service.createIncident('a',familyId,{requestId:'no-device-test',reporterRole:'self',originalText:'รถเสีย',summary:'รถเสีย',category:'vehicle_issue',requestedHelp:'',agencyIds:[],analysisSource:'rules',location:null});
 const detail=await service.detail('a',familyId,receipt.incidentId);assert.equal(detail.deliveries,undefined);assert.equal(noDeviceDeliveries(detail),true);assert.equal(noDeviceDeliveries({deliveries:{a:{}}}),false);
});
test('cleanup persists partial deletion and recovers deletion-before-save without dropping other errors',async()=>{
 const manifest={accounts:['a','b','c'].map(id=>({email:'kinalert-ai-test-'+id+'@example.invalid',refreshToken:id}))};let fail=true,saves=0;const deleted=new Set();
 const identity=async(method,body)=>{if(method==='refresh'){if(deleted.has(body.refreshToken))throw Object.assign(Error('gone'),{code:'USER_NOT_FOUND'});return {idToken:body.refreshToken};}if(body.idToken==='b'&&fail)throw Object.assign(Error('network'),{code:'NETWORK'});deleted.add(body.idToken);};
 await assert.rejects(cleanupSyntheticAccounts(manifest,identity,async()=>saves++),/network/);assert.equal(manifest.accounts[0].deleted,true);assert.equal(saves,1);
 // Simulate process death after deleting B but before saving its completed marker.
 deleted.add('b');fail=false;await cleanupSyntheticAccounts(manifest,identity,async()=>saves++);assert.ok(manifest.accounts.every(x=>x.deleted));assert.equal(saves,3);assert.ok(deleted.has('c'));
 await cleanupSyntheticAccounts(manifest,identity,async()=>saves++);assert.equal(saves,3);
});
