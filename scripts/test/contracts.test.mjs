import test from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {validateContracts} from '../check-contracts.mjs';
const load=async p=>JSON.parse(await readFile(new URL('../../'+p,import.meta.url),'utf8'));
const inputs={incident:await load('contracts/incident.schema.json'),ai:await load('contracts/ai-analysis.schema.json'),catalog:await load('contracts/agency-catalog.json'),indexes:await load('firebase/firestore.indexes.json')};
test('published schemas and catalog agree with runtime contracts',()=>assert.deepEqual(validateContracts(inputs),[]));
test('duplicate or unknown agency and invalid telephone cannot ship',()=>{
 const bad=structuredClone(inputs);bad.catalog[1]={...bad.catalog[0],number:'tel:javascript'};assert.ok(validateContracts(bad).some(e=>e.includes('catalog')));
});
test('schema drift in category and required property is rejected',()=>{
 const bad=structuredClone(inputs);bad.ai.properties.category.enum.push('invented');bad.incident.required.push('missingProperty');const errors=validateContracts(bad);assert.ok(errors.some(e=>e.includes('category')));assert.ok(errors.some(e=>e.includes('required')));
});
test('malformed index fields are rejected before publishing infrastructure config',()=>{
 const bad=structuredClone(inputs);bad.indexes.indexes=[{collectionGroup:'pushOutbox',queryScope:'COLLECTION',fields:[{fieldPath:'state',order:'ASCENDING'},{fieldPath:'state',order:'ASCENDING'}]}];assert.ok(validateContracts(bad).some(e=>e.includes('index')));
});
