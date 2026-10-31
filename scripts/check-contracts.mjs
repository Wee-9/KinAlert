import {readFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
import {categories,agencies} from '../services/api/src/family/domain.ts';
import {catalog as browserCatalog} from '../apps/kinalert/browser/src/sos.mjs';

export function validateContracts({incident,ai,catalog,indexes}) {
 const errors=[];
 const same=(a,b)=>Array.isArray(a)&&a.length===b.length&&[...a].sort().join('|')===[...b].sort().join('|');
 for(const [name,schema] of Object.entries({incident,ai})) {
  if(schema?.type!=='object'||!schema.properties||!Array.isArray(schema.required)||schema.required.some(k=>!Object.hasOwn(schema.properties,k)))errors.push(name+': invalid required properties');
  if(!same(schema?.properties?.category?.enum,categories))errors.push(name+': category differs from runtime');
  const key=name==='incident'?'agencyIds':'suggestedAgencyIds';
  if(!same(schema?.properties?.[key]?.items?.enum,agencies))errors.push(name+': agency differs from runtime');
 }
 if(!Array.isArray(catalog)||!same(catalog.map(a=>a.id),agencies))errors.push('catalog: IDs must match runtime without duplicates');
 else for(const agency of catalog) {
  const runtime=browserCatalog.find(a=>a.id===agency.id);
  if(!/^\d{3,10}$/.test(agency.number)||agency.number!==runtime?.number||agency.name!==runtime?.name)errors.push('catalog: telephone/name differs from browser');
  if(!/^https:\/\//.test(agency.sourceUrl??'')||!/^\d{4}-\d{2}-\d{2}$/.test(agency.verifiedAt??''))errors.push('catalog: source and verification date required');
 }
 if(!Array.isArray(indexes?.indexes)||!Array.isArray(indexes?.fieldOverrides))errors.push('indexes: invalid root');
 else for(const index of indexes.indexes) {
  const fields=index.fields??[];
  if(!index.collectionGroup||!['COLLECTION','COLLECTION_GROUP'].includes(index.queryScope)||fields.length<2||new Set(fields.map(f=>f.fieldPath)).size!==fields.length||fields.some(f=>!f.fieldPath||!['ASCENDING','DESCENDING','CONTAINS'].includes(f.order??f.arrayConfig)))errors.push('index: invalid or duplicate fields');
 }
 return errors;
}

if(process.argv[1]&&resolve(process.argv[1])===fileURLToPath(import.meta.url)) {
 const load=async p=>JSON.parse(await readFile(new URL('../'+p,import.meta.url),'utf8'));
 const errors=validateContracts({incident:await load('contracts/incident.schema.json'),ai:await load('contracts/ai-analysis.schema.json'),catalog:await load('contracts/agency-catalog.json'),indexes:await load('firebase/firestore.indexes.json')});
 if(errors.length){console.error(errors.join('\n'));process.exitCode=1;}else console.log('Contract consistency passed: incident, AI, agency catalog, Firestore indexes');
}
