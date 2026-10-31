import test from 'node:test';import assert from 'node:assert/strict';
import {classifyFcmError} from '../src/family/provider.ts';
test('only structured UNREGISTERED is permanent; payload/429/outage remain retryable',()=>{
 assert.equal(classifyFcmError({error:{details:[{'@type':'type.googleapis.com/google.firebase.fcm.v1.FcmError',errorCode:'UNREGISTERED'}]}}),'unregistered');
 for(const code of ['INVALID_ARGUMENT','UNAVAILABLE','QUOTA_EXCEEDED'])assert.equal(classifyFcmError({error:{details:[{'@type':'type.googleapis.com/google.firebase.fcm.v1.FcmError',errorCode:code}]}}),'provider_unavailable');
});
