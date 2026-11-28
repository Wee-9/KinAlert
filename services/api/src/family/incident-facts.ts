import type {Doc} from './domain.ts';

const quotedFact={type:'object',properties:{description:{type:'string'},evidence:{type:'string'}},required:['description','evidence'],additionalProperties:false};
export const factsSchema={type:'object',properties:{
 event:quotedFact,
 injured:{type:'object',properties:{count:{type:['integer','null']},description:{type:'string'},evidence:{type:'string'}},required:['count','description','evidence'],additionalProperties:false},
 urgency:{type:'object',properties:{level:{type:'string',enum:['urgent','concern','unknown']},reason:{type:'string'},evidence:{type:'string'}},required:['level','reason','evidence'],additionalProperties:false},
 observations:{type:'array',items:quotedFact},
},required:['event','injured','urgency','observations'],additionalProperties:false};

const fields=(v:any,keys:string[])=>v&&typeof v==='object'&&!Array.isArray(v)&&Object.keys(v).sort().join(',')===[...keys].sort().join(',');
const short=(v:any,max:number,empty=false)=>typeof v==='string'&&v.length<=max&&(empty||Boolean(v.trim()));
const thaiDigits=(s:string)=>s.replace(/[๐-๙]/g,c=>String('๐๑๒๓๔๕๖๗๘๙'.indexOf(c)));

function numberWord(s:string):number|null{
 if(/^\d+$/.test(s))return Number(s);
 const digits:Record<string,number>={ศูนย์:0,หนึ่ง:1,เอ็ด:1,สอง:2,ยี่:2,สาม:3,สี่:4,ห้า:5,หก:6,เจ็ด:7,แปด:8,เก้า:9};
 const units:Record<string,number>={สิบ:10,ร้อย:100,พัน:1000,หมื่น:10000};
 const tokens=s.match(/ศูนย์|หนึ่ง|เอ็ด|สอง|ยี่|สาม|สี่|ห้า|หก|เจ็ด|แปด|เก้า|สิบ|ร้อย|พัน|หมื่น/g);
 if(!tokens||tokens.join('')!==s)return null;
 let total=0,current=0;
 for(const token of tokens){if(token in units){total+=(current||1)*units[token];current=0;}else current=digits[token];}
 return total+current;
}

// A count must explicitly refer to injured people, rather than another number
// elsewhere in the incident. Ambiguous/conflicting phrasing stays unknown.
function unambiguousCount(text:string,index:number,length:number):boolean{
 const before=text.slice(Math.max(0,index-48),index);
 const after=text.slice(index+length,index+length+60);
 const context=before+text.slice(index,index+length)+after;
 if(/(?:ไม่|ไม่มี|ไม่พบ)[^,。.!?]{0,12}$/.test(before.slice(-18)))return false;
 // Evidence can omit a qualifier: inspect the surrounding ORIGINAL as well.
 if(/(?:น่าจะ|อาจจะ|ประมาณ|เกือบ|อย่างน้อย|มากกว่า|ไม่เกิน|ไม่แน่ใจ|ไม่ชัดเจน|ไม่รู้ว่า|ไม่ทราบว่า|ยังไม่ทราบ|ยังไม่ยืนยัน|หรือเปล่า|ใช่ไหม|จริงไหม)/.test(context))return false;
 if(/(?:ไม่เป็นความจริง|ไม่จริง|ข่าวปลอม|ไม่ได้เกิด|เรื่องแต่ง|พูดเล่น)/.test(after))return false;
 if(/(?:สมมติ|ตัวอย่าง|ถ้า|หาก)/.test(before))return false;
 if(/(?:เมื่อวาน|ปีก่อน|ปีที่แล้ว|เดือนก่อน|เดือนที่แล้ว|สัปดาห์ก่อน|ในอดีต|ตอนนั้น|เคย)/.test(before)&&/(?:หายดี|รักษาหาย|ปลอดภัยแล้ว|จบแล้ว|ผ่านไปแล้ว)/.test(after))return false;
 return true;
}

function statedCounts(source:string):number[]{
 const text=thaiDigits(source.replace(/\s+/g,''));
 const pattern=/(?:ผู้(?:ได้รับ)?บาดเจ็บ|คนบาดเจ็บ|คนเจ็บ|บาดเจ็บ|เจ็บ)(?:ทั้งหมด|จำนวน|อยู่)?([0-9]+|[ศูนย์หนึ่งเอ็ดสองยี่สามสี่ห้าหกเจ็ดแปดเก้าสิบร้อยพันหมื่น]+)(?:คน|ราย)/g;
 const counts:number[]=[];
 for(const m of text.matchAll(pattern)){
  const prefix=text.slice(Math.max(0,m.index!-18),m.index);
  if(/(?:ไม่|ไม่มี|ไม่พบ|น่าจะ|อาจจะ|ประมาณ|ราว|เกือบ|อย่างน้อย|มากกว่า|ไม่เกิน|ไม่แน่ใจ|ไม่รู้)[^,。.!?]{0,12}$/.test(prefix))continue;
  if(!unambiguousCount(text,m.index!,m[0].length))continue;
  const value=numberWord(m[1]);if(value!==null)counts.push(value);
 }
 for(const m of text.matchAll(/ไม่มี(?:ผู้(?:ได้รับ)?บาดเจ็บ|คนบาดเจ็บ|คนเจ็บ|ใคร(?:บาด)?เจ็บ)/g)){
  if(unambiguousCount(text,m.index!,m[0].length))counts.push(0);
 }
 return counts;
}

function statedVagueCount(source:string):boolean{
 const text=source.replace(/\s+/g,'');
 for(const m of text.matchAll(/(?:ผู้(?:ได้รับ)?บาดเจ็บ|คนบาดเจ็บ|คนเจ็บ|บาดเจ็บ)(?:หลาย(?:คน|ราย)|จำนวนมาก)/g)){
  if(unambiguousCount(text,m.index!,m[0].length))return true;
 }
 return false;
}

export function validFacts(f:any,originalText?:string):f is Doc{
 if(!fields(f,['event','injured','urgency','observations']))return false;
 const quote=(q:any,empty=false)=>short(q,500,empty)&&(originalText===undefined||!q||originalText.includes(q));
 const fact=(v:any)=>fields(v,['description','evidence'])&&short(v.description,200)&&quote(v.evidence);
 if(!fact(f.event)||!fields(f.injured,['count','description','evidence'])||!fields(f.urgency,['level','reason','evidence']))return false;
 const {count,description,evidence}=f.injured;
 if(!(count===null||Number.isInteger(count)&&count>=0&&count<=10000)||!short(description,100)||!quote(evidence,true))return false;
 if(count===null){
  if(description!=='ยังไม่ทราบจำนวน'&&(!evidence||!evidence.includes(description)||!/(?:หลาย|จำนวนมาก)/.test(description)||!statedVagueCount(evidence)||originalText!==undefined&&!statedVagueCount(originalText)))return false;
 }else{
  if(!evidence||!statedCounts(evidence).includes(count))return false;
  if(originalText!==undefined){const counts=statedCounts(originalText);if(!counts.includes(count)||counts.some(c=>c!==count))return false;}
 }
 if(!['urgent','concern','unknown'].includes(f.urgency.level)||!short(f.urgency.reason,200)||!quote(f.urgency.evidence,f.urgency.level==='unknown'))return false;
 if(!Array.isArray(f.observations)||f.observations.length>4||!f.observations.every(fact))return false;
 return true;
}
