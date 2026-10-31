import {readFile,writeFile,mkdir} from 'node:fs/promises';
import {dirname,resolve} from 'node:path';
import {analyzeDemo,demoCases} from '../services/api/src/family/ai.ts';
import {categories} from '../services/api/src/family/domain.ts';
import {fallbackAnalysis} from '../apps/kinalert/browser/src/sos.mjs';
const args=process.argv.slice(2);const option=(k,d)=>args.includes(k)?args[args.indexOf(k)+1]:d;
const split=option('--split','test'),provider=option('--provider','rules'),output=resolve(option('--output','results/latest.json'));
if(!['dev','test','all'].includes(split)||!['rules','groq'].includes(provider))throw Error('invalid_options');
const key=provider==='groq'?(await readFile(new URL('../.tools/secrets/groq-api-key.txt',import.meta.url),'utf8')).trim():null;
if(provider==='groq'&&!/^gsk_\S+$/.test(key))throw Error('invalid_local_key_format');
const selected=demoCases.filter(c=>split==='all'||c.split===split);const rows=[];
for(const c of selected){let providerStatus=null,providerError=null,remainingTokens=null,tokenLimit=null,retryAfter=null;
 const measuredFetch=async(url,options)=>{try{const r=await fetch(url,options);providerStatus=r.status;remainingTokens=Number(r.headers.get('x-ratelimit-remaining-tokens'));tokenLimit=Number(r.headers.get('x-ratelimit-limit-tokens'));retryAfter=Number(r.headers.get('retry-after'));return r;}catch(e){providerError=e.name;throw e;}};
 const start=performance.now();const result=provider==='groq'?await analyzeDemo({mode:'cloud_demo',caseId:c.id},key,measuredFetch):fallbackAnalysis(c.text);const elapsedMs=Math.round(performance.now()-start);
 rows.push({caseId:c.id,split:c.split,reporterRole:c.reporterRole,text:c.text,expected:c.category,predicted:result?.category??'unavailable',analysis:result,elapsedMs,deadlineMet:Boolean(result)&&elapsedMs<=4000,providerStatus,providerError:providerError??(!result?(providerStatus===200?'invalid_response':'provider_unavailable'):null),fabricationReview:'pending'});
 console.log(c.id+': '+(result?'response':'unavailable')+' '+elapsedMs+'ms');
 if(provider==='groq'&&c!==selected.at(-1)){const refillMs=tokenLimit>0&&remainingTokens<2200?Math.ceil((2200-remainingTokens)/(tokenLimit/60000))+300:0;const delay=Math.min(60000,Math.max(3100,refillMs,(retryAfter||0)*1000));await new Promise(r=>setTimeout(r,delay));}
}
function metrics(part){const labels=categories;const f1=labels.map(label=>{const tp=part.filter(r=>r.expected===label&&r.predicted===label).length,fp=part.filter(r=>r.expected!==label&&r.predicted===label).length,fn=part.filter(r=>r.expected===label&&r.predicted!==label).length;return 2*tp/(2*tp+fp+fn||1);});const sorted=part.map(r=>r.elapsedMs).sort((a,b)=>a-b);return {count:part.length,macroF1:f1.reduce((a,b)=>a+b,0)/labels.length,accuracy:part.filter(r=>r.expected===r.predicted).length/part.length,medianMs:sorted[Math.floor(sorted.length*.5)],p95Ms:sorted[Math.min(sorted.length-1,Math.ceil(sorted.length*.95)-1)],deadlineRate:part.filter(r=>r.deadlineMet).length/part.length,fabricationRate:null,fabricationNote:'Requires human review of summaries against original; schema validation is not semantic fabrication measurement.'};}
const report={generatedAt:new Date().toISOString(),provider,model:provider==='groq'?'openai/gpt-oss-20b':null,promptVersion:'1',split,syntheticOnly:true,metrics:metrics(rows),bySplit:Object.fromEntries(['dev','test'].filter(s=>rows.some(r=>r.split===s)).map(s=>[s,metrics(rows.filter(r=>r.split===s))])),rows};
await mkdir(dirname(output),{recursive:true});await writeFile(output,JSON.stringify(report,null,2));console.log(JSON.stringify(report.metrics));
