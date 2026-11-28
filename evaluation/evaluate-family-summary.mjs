import {readFile,writeFile,mkdir} from 'node:fs/promises';
import {resolve,dirname} from 'node:path';import {fileURLToPath} from 'node:url';
import {analyzeReal} from '../services/api/src/family/ai.ts';
import {fallbackAnalysis} from '../apps/kinalert/browser/src/sos.mjs';
import {familySummaryCases} from './family-summary-cases.mjs';
export function metrics(rows){
 const eligible=rows.filter(r=>r.expectedAgencyIds!==null);let tp=0,fp=0,fn=0,exact=0;
 for(const row of eligible){const expected=new Set(row.expectedAgencyIds),predicted=new Set(row.analysis?.suggestedAgencyIds??[]);if(row.analysis&&expected.size===predicted.size&&[...expected].every(x=>predicted.has(x)))exact++;for(const x of predicted)expected.has(x)?tp++:fp++;for(const x of expected)if(!predicted.has(x))fn++;}
 return {cases:rows.length,available:rows.filter(r=>r.analysis).length,availability:rows.length?rows.filter(r=>r.analysis).length/rows.length:0,agencyScoredCases:eligible.length,agencyExactMatch:eligible.length?exact/eligible.length:null,agencyMicroPrecision:tp+fp?tp/(tp+fp):0,agencyMicroRecall:tp+fn?tp/(tp+fn):0,agencyMicroF1:2*tp+fp+fn?2*tp/(2*tp+fp+fn):0,semanticSummaryReview:'pending human review; automatic schema/quote checks do not prove factual correctness'};
}
if(process.argv[1]&&resolve(process.argv[1])===fileURLToPath(import.meta.url)){
 const args=process.argv.slice(2),option=(k,d)=>args.includes(k)?args[args.indexOf(k)+1]:d;const provider=option('--provider','rules'),output=resolve(option('--output','.tools/qa/family-summary-rules.json'));
 if(!['rules','groq'].includes(provider))throw Error('invalid_provider');const key=provider==='groq'?(await readFile(new URL('../.tools/secrets/groq-api-key.txt',import.meta.url),'utf8')).trim():null;
 const rows=[];let remaining=8000,limit=8000;
 for(const sample of familySummaryCases){let status=null,providerContent=null;const start=performance.now();
  const measured=async(url,options)=>{const r=await fetch(url,options);status=r.status;remaining=Number(r.headers.get('x-ratelimit-remaining-tokens')??8000);limit=Number(r.headers.get('x-ratelimit-limit-tokens')??8000);if(r.ok){const body=await r.clone().json();providerContent=body.choices?.[0]?.message?.content??null;}return r;};
  const analysis=provider==='groq'?await analyzeReal({text:sample.text,reporterRole:sample.reporterRole},key,measured):fallbackAnalysis(sample.text);
  rows.push({id:sample.id,reporterRole:sample.reporterRole,originalText:sample.text,expectedAgencyIds:sample.agencyIds,analysis,elapsedMs:Math.round(performance.now()-start),providerStatus:status,...(provider==='groq'?{providerContent}:{}),humanReview:'pending'});console.log(sample.id+': '+(analysis?'response':'unavailable'));
  if(provider==='groq'&&sample!==familySummaryCases.at(-1)){const refill=limit>0&&remaining<1500?Math.ceil((1500-remaining)/(limit/60000))+500:0;await new Promise(r=>setTimeout(r,Math.min(45000,Math.max(5000,refill))));}
 }
 await mkdir(dirname(output),{recursive:true});await writeFile(output,JSON.stringify({generatedAt:new Date().toISOString(),provider,promptVersion:provider==='groq'?'family-summary-v4':'rules',syntheticOnly:true,dataset:'12 provisional developer-labelled synthetic development checks; not held-out research data',metrics:metrics(rows),rows},null,2));console.log(JSON.stringify(metrics(rows)));
}
