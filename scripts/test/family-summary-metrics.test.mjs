import test from 'node:test';import assert from 'node:assert/strict';
import {metrics} from '../../evaluation/evaluate-family-summary.mjs';
test('unavailable AI cannot score as a correct empty-agency result and multi-label errors count correctly',()=>{
 const result=metrics([{expectedAgencyIds:[],analysis:null},{expectedAgencyIds:['medical','fire'],analysis:{suggestedAgencyIds:['medical','police']}},{expectedAgencyIds:null,analysis:{suggestedAgencyIds:[]}}]);assert.equal(result.agencyExactMatch,0);assert.equal(result.agencyMicroPrecision,.5);assert.equal(result.agencyMicroRecall,.5);assert.equal(result.agencyMicroF1,.5);assert.equal(result.available,2);assert.equal(result.agencyScoredCases,2);
});
