import {accessToken} from '../google.ts';
import type {ApiEnv} from '../env.ts';
import type {Database,Doc,Transaction} from './domain.ts';
const encode=(v:any):any=>v===null?{nullValue:null}:Array.isArray(v)?{arrayValue:{values:v.map(encode)}}:typeof v==='object'?{mapValue:{fields:encodeFields(v)}}:typeof v==='boolean'?{booleanValue:v}:typeof v==='number'?Number.isInteger(v)?{integerValue:String(v)}:{doubleValue:v}:{stringValue:v};
const decode=(v:any):any=>'nullValue'in v?null:'mapValue'in v?decodeFields(v.mapValue.fields??{}):'arrayValue'in v?(v.arrayValue.values??[]).map(decode):'integerValue'in v?Number(v.integerValue):'doubleValue'in v?v.doubleValue:'booleanValue'in v?v.booleanValue:v.stringValue;
export const encodeFields=(v:Doc):Doc=>Object.fromEntries(Object.entries(v).filter(([,val])=>val!==undefined).map(([k,val])=>[k,encode(val)]));
export const decodeFields=(v:Doc):Doc=>Object.fromEntries(Object.entries(v).map(([k,val])=>[k,decode(val)]));
export class FirestoreDatabase implements Database {
  private requestsUsed=0;
  remainingBudget(){return 40-this.requestsUsed;}
  env:ApiEnv;root:string;name:string;transport:(path:string,body?:any,method?:string)=>Promise<any>;
  constructor(env:ApiEnv,transport?:(path:string,body?:any,method?:string)=>Promise<any>){this.env=env;this.name='projects/'+env.FIREBASE_PROJECT_ID+'/databases/(default)/documents';this.root='https://firestore.googleapis.com/v1/'+this.name;
    const request=transport??(async(path,body,method)=>{const r=await fetch(this.root+path,{method:method??(body?'POST':'GET'),headers:{Authorization:'Bearer '+await accessToken(env),'Content-Type':'application/json'},...(body?{body:JSON.stringify(body)}:{}),signal:AbortSignal.timeout(10000)});
      if(r.status===404)return null;if(!r.ok)throw Object.assign(new Error('datastore_unavailable'),{status:r.status});return r.status===204?{}:r.json();});
    this.transport=async(path,body,method)=>{if(this.requestsUsed>=40)throw Object.assign(new Error('invocation_budget'),{code:'invocation_budget'});this.requestsUsed++;return request(path,body,method);};
  }
  async get(path:string){const d=await this.transport('/'+path);return d?decodeFields(d.fields??{}):null;}
  async list(collection:string):Promise<Doc[]>{
    const split=collection.split('/');const collectionId=split.pop()!;const parent=split.length?'/'+split.join('/'):'';
    const rows=await this.transport(parent+':runQuery',{structuredQuery:{from:[{collectionId}],orderBy:[{field:{fieldPath:'createdAt'},direction:'DESCENDING'}],limit:100}});
    return (rows??[]).filter((r:any)=>r.document).map((r:any)=>({...decodeFields(r.document.fields??{}),id:r.document.name.split('/').at(-1)}));
  }
  async due(now:number):Promise<Doc[]>{const rows=await this.transport(':runQuery',{structuredQuery:{from:[{collectionId:'pushOutbox'}],where:{fieldFilter:{field:{fieldPath:'nextAttemptAt'},op:'LESS_THAN_OR_EQUAL',value:{integerValue:String(now)}}},orderBy:[{field:{fieldPath:'nextAttemptAt'},direction:'ASCENDING'}],limit:10}});
    return (rows??[]).filter((r:any)=>r.document).map((r:any)=>({...decodeFields(r.document.fields??{}),id:r.document.name.split('/').at(-1)}));
  }
  async dueAnalysis(now:number):Promise<Doc[]>{const rows=await this.transport(':runQuery',{structuredQuery:{from:[{collectionId:'analysisJobs'}],where:{fieldFilter:{field:{fieldPath:'nextAttemptAt'},op:'LESS_THAN_OR_EQUAL',value:{integerValue:String(now)}}},orderBy:[{field:{fieldPath:'nextAttemptAt'},direction:'ASCENDING'}],limit:1}});return (rows??[]).filter((r:any)=>r.document).map((r:any)=>({...decodeFields(r.document.fields??{}),id:r.document.name.split('/').at(-1)}));}
  async transaction<T>(work:(tx:Transaction)=>Promise<T>):Promise<T>{for(let attempt=0;attempt<4;attempt++){
    const {transaction}=await this.transport(':beginTransaction',{options:{readWrite:{}}});const writes=new Map<string,Doc|null>();const reads=new Map<string,Doc|null>();
    try{const result=await work({get:async path=>{if(reads.has(path))return structuredClone(reads.get(path)!);const d=await this.transport('/'+path+'?transaction='+encodeURIComponent(transaction));const value=d?decodeFields(d.fields??{}):null;reads.set(path,value);return structuredClone(value);},set:(p,v)=>{writes.set(p,structuredClone(v));},delete:p=>{writes.set(p,null);}});
      await this.transport(':commit',{transaction,writes:[...writes].map(([path,value])=>value===null?{delete:this.name+'/'+path}:{update:{name:this.name+'/'+path,fields:encodeFields(value)}})});return result;
    }catch(e:any){try{await this.transport(':rollback',{transaction});}catch{}if([409,412].includes(e.status)&&attempt<3)continue;throw e;}
  }throw new Error('transaction_exhausted');}
}
