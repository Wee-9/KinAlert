export const catalog=[
 {id:'medical',name:'แพทย์ฉุกเฉิน',number:'1669',sourceUrl:'https://www.rnh.go.th/main/index.php/service/emergency-services-in-1669',verifiedAt:'2026-10-26'},
 {id:'police',name:'เหตุด่วนเหตุร้าย',number:'191',sourceUrl:'https://www.191.go.th/',verifiedAt:'2026-10-26'},
 {id:'fire',name:'ดับเพลิง',number:'199',sourceUrl:'https://www.disaster.go.th/upload/download/file_attach/58cb60f5607de.pdf',verifiedAt:'2026-10-26'},
];
export function fallbackAnalysis(text){let category='unknown',ids=[];
 if(/ไฟไหม้|เพลิงไหม้/.test(text)){category='unsafe';ids=['fire'];}
 else if(/เจ็บ|บาดเจ็บ|เลือด|คนล้ม|หมดสติ|หายใจ/.test(text)){category='injury_report';ids=['medical'];}
 else if(/ข่มขู่|เดินตาม|ทำร้าย|ไม่ปลอดภัย/.test(text)){category='unsafe';ids=['police'];}
 else if(/หลงทาง|ทางกลับ|กลับ.*ไม่เจอ/.test(text))category='lost';
 else if(/รถเสีย|เครื่องดับ|ยางแบน/.test(text))category='vehicle_issue';
 else if(/มารับ|กระเป๋า|ช่วยติดต่อ/.test(text))category='other';
 return {category,summary:text,requestedHelp:'',suggestedAgencyIds:ids,uncertainty:true};
}
export function freshLocation(location,now){if(!location)return null;const at=typeof location.capturedAt==='number'?location.capturedAt:Date.parse(location.capturedAt);
 if(!Number.isFinite(at)||now-at>120000||at>now+10000||!Number.isFinite(location.latitude)||Math.abs(location.latitude)>90||!Number.isFinite(location.longitude)||Math.abs(location.longitude)>180||!Number.isFinite(location.accuracyMeters)||location.accuracyMeters<0)return null;
 return {...location,capturedAt:new Date(at).toISOString()};}
function validAnalysis(v){return v&&['vehicle_issue','lost','unsafe','injury_report','other','unknown'].includes(v.category)&&typeof v.summary==='string'&&v.summary.trim()&&v.summary.length<=500&&typeof v.requestedHelp==='string'&&v.requestedHelp.length<=300&&typeof v.uncertainty==='boolean'&&Array.isArray(v.suggestedAgencyIds)&&v.suggestedAgencyIds.length<=3&&v.suggestedAgencyIds.every(id=>catalog.some(a=>a.id===id))&&!/[0-9๐-๙]{3,}|https?:/i.test(v.summary+v.requestedHelp)&&Object.keys(v).sort().join(',')==='category,requestedHelp,suggestedAgencyIds,summary,uncertainty';}
export class SosController {
 constructor({now=Date.now,uuid=()=>crypto.randomUUID(),submit,analyze}={}){this.now=now;this.uuid=uuid;this.submit=submit;this.analyze=analyze;this.generation=0;this.state={phase:'idle'};this.visible=true;}
 start(role){if(['submitting','counting','listening','retry'].includes(this.state.phase))throw Error('finish_or_cancel_current');if(!['self','witness'].includes(role))throw Error('invalid_role');this.generation++;this.frozen=null;this.state={phase:'listening',reporterRole:role,text:'',location:null,seconds:5,analysisSource:'rules',error:''};}
 location(value){if(['listening','counting','paused'].includes(this.state.phase))this.state.location=freshLocation(value,this.now());}
 finishSpeech(text){if(this.state.phase!=='listening')return;this.state.text=text.trim().slice(0,1500);if(!this.state.text){this.state.error='ยังไม่มีข้อความ ใช้ช่องพิมพ์หรือพูดใหม่';return;}
 this.state.analysis=fallbackAnalysis(this.state.text);this.arm();}
 arm(){this.state.phase='counting';this.started=this.now();this.state.seconds=5;const generation=++this.generation;
 if(this.analyze)Promise.resolve(this.analyze(this.state.text,this.state.reporterRole)).then(v=>{
  if(!validAnalysis(v)||generation!==this.generation||this.state.phase!=='counting'||this.now()-this.started>=4000)return;
  this.state.analysis=v;this.state.analysisSource='ai';
 }).catch(()=>{});}
 tick(){if(this.state.phase==='counting'){this.state.seconds=Math.max(0,Math.ceil((5000-(this.now()-this.started))/1000));if(this.now()-this.started>=5000&&this.visible)void this.sendNow();}}
 async sendNow(){if(this.state.phase!=='counting'||!this.visible)return;const a=this.state.analysis;this.frozen=Object.freeze({requestId:this.uuid(),reporterRole:this.state.reporterRole,originalText:this.state.text,summary:a.summary,category:a.category,requestedHelp:a.requestedHelp,agencyIds:[...a.suggestedAgencyIds],analysisSource:this.state.analysisSource,location:freshLocation(this.state.location,this.now())});this.generation++;return this.sendFrozen();}
 async sendFrozen(){const generation=this.generation;const current=this.state;current.phase='submitting';current.error='';try{const receipt=await this.submit(this.frozen);if(generation!==this.generation||current!==this.state)return;current.receipt=receipt;current.phase='active';}catch(error){if(generation!==this.generation||current!==this.state)return;current.phase='retry';current.error=String(error.message||'ส่งไม่สำเร็จ');}}
 retry(){if(this.state.phase==='retry'&&this.visible)return this.sendFrozen();}
 cancel(){if(['submitting','active','retry'].includes(this.state.phase))return;this.generation++;this.frozen=null;this.state={phase:'cancelled'};}
 visibility(visible){this.visible=visible;if(!visible&&['listening','counting'].includes(this.state.phase)){this.generation++;this.state.phase='paused';}}
 resume(){if(this.state.phase!=='paused'||!this.visible)return;if(!this.state.text?.trim()){this.state.phase='listening';return;}this.state.analysis??=fallbackAnalysis(this.state.text);this.arm();}
 reset(){this.generation++;this.frozen=null;this.state={phase:'idle'};}
}
