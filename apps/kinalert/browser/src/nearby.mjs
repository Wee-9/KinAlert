import {normalizePosition} from './core.mjs';

export const SEARCH_RADIUS_METERS=10000;
export const facilityLabels=Object.freeze({hospital:'โรงพยาบาล',police:'สถานีตำรวจ',fire_station:'สถานีดับเพลิง',aed:'จุด AED'});
const endpoint='https://overpass-api.de/api/interpreter';
const validPoint=p=>p&&Number.isFinite(p.latitude)&&Math.abs(p.latitude)<=90&&Number.isFinite(p.longitude)&&Math.abs(p.longitude)<=180;
const checkPoint=p=>{if(!validPoint(p))throw Error('invalid_location');};

export function aedAccessLabel(value){
  const labels={yes:'อนุญาตตามข้อมูล',public:'สาธารณะตามข้อมูล',permissive:'อนุญาตตามเงื่อนไขสถานที่',customers:'เฉพาะลูกค้า/ผู้ใช้บริการ',permit:'ต้องได้รับอนุญาต',private:'พื้นที่ส่วนบุคคล',no:'ไม่เปิดให้เข้าถึงทั่วไป'};
  return Object.hasOwn(labels,value)?labels[value]:value?'ตามข้อมูล: '+value:'ไม่ระบุ';
}

function aedDetails(tags){
  const text=(value,limit)=>typeof value==='string'?value.trim().slice(0,limit):'';
  const fields={access:text(tags.access,100),openingHours:text(tags.opening_hours,300),locationDescription:text(tags['defibrillator:location:th'],300)||text(tags['defibrillator:location'],300)||text(tags['defibrillator:location:en'],300)};
  return Object.fromEntries(Object.entries(fields).filter(([,value])=>value));
}

export function distanceMeters(a,b){
  checkPoint(a);checkPoint(b);
  const rad=x=>x*Math.PI/180;
  const h=Math.sin(rad(b.latitude-a.latitude)/2)**2+Math.cos(rad(a.latitude))*Math.cos(rad(b.latitude))*Math.sin(rad(b.longitude-a.longitude)/2)**2;
  return 6371000*2*Math.atan2(Math.sqrt(Math.min(1,h)),Math.sqrt(Math.max(0,1-h)));
}

export function normalizePlaces(payload,origin){
  checkPoint(origin);
  if(!Array.isArray(payload?.elements)||payload.remark)throw Error('invalid_response');
  const rows=[];
  for(const el of payload.elements){
    const tags=el?.tags??{};
    const type=tags.emergency==='defibrillator'?'aed':['hospital','police','fire_station'].includes(tags.amenity)?tags.amenity:tags.healthcare==='hospital'?'hospital':null;
    if(!type||['disused','abandoned','demolished','construction'].some(k=>tags[k]==='yes'||tags[k+':amenity']||tags[k+':healthcare']||tags[k+':emergency']))continue;
    if(!['node','way','relation'].includes(el.type)||!Number.isSafeInteger(el.id)||el.id<1)continue;
    const point={latitude:el.lat??el.center?.lat,longitude:el.lon??el.center?.lon};
    if(!validPoint(point))continue;
    const label=[tags['name:th'],tags.name,tags['name:en']].find(v=>typeof v==='string'&&v.trim());
    rows.push({id:el.type+'/'+el.id,type,name:label?label.trim().slice(0,200):facilityLabels[type]+' (ไม่ระบุชื่อ)',...point,...(type==='aed'?aedDetails(tags):{})});
  }
  return nearestFacilities(rows,origin);
}

function nearestFacilities(facilities,origin){
  const rows=facilities.flatMap(place=>{
    const distance=distanceMeters(origin,place);
    return distance<=SEARCH_RADIUS_METERS?[{...place,distanceMeters:Math.round(distance)}]:[];
  });
  rows.sort((a,b)=>a.distanceMeters-b.distanceMeters||a.id.localeCompare(b.id));
  const unique=[];
  for(const row of rows){
    if(unique.some(p=>p.id===row.id||(row.type!=='aed'&&p.type===row.type&&!row.name.includes('(ไม่ระบุชื่อ)')&&p.name===row.name&&distanceMeters(p,row)<75)))continue;
    unique.push(row);
  }
  return unique;
}

function limitPerType(places){
  const counts=new Map();
  return places.filter(place=>{
    const count=counts.get(place.type)??0;
    counts.set(place.type,count+1);
    return count<100;
  });
}

function inRing(location,ring){
  const x=location.longitude,y=location.latitude;let inside=false;
  for(let i=0,j=ring.length-1;i<ring.length;j=i++){
    const [xi,yi]=ring[i],[xj,yj]=ring[j];
    if((yi>y)!==(yj>y)&&x<(xj-xi)*(y-yi)/(yj-yi)+xi)inside=!inside;
  }
  return inside;
}

export function normalizeCatalog(catalog,origin){
  checkPoint(origin);
  const polygons=catalog?.coverage?.coordinates;
  const validRing=ring=>Array.isArray(ring)&&ring.length>=4&&ring.every(p=>Array.isArray(p)&&p.length===2&&validPoint({longitude:p[0],latitude:p[1]}))&&ring[0][0]===ring.at(-1)[0]&&ring[0][1]===ring.at(-1)[1];
  if(![1,2,3].includes(catalog?.version)||catalog.license!=='ODbL-1.0'||typeof catalog.attribution!=='string'||!catalog.attribution.includes('OpenStreetMap')||typeof catalog.publishedAt!=='string'||!Number.isFinite(Date.parse(catalog.publishedAt))||catalog.coverage?.type!=='MultiPolygon'||!Array.isArray(polygons)||!polygons.length||!polygons.every(p=>Array.isArray(p)&&p.length&&p.every(validRing))||!Array.isArray(catalog.places)||!catalog.places.length||catalog.places.length>100000)throw Error('invalid_catalog');
  const placeValid=p=>{
    if(!validPoint(p)||typeof p.id!=='string'||!Object.hasOwn(facilityLabels,p.type)||typeof p.name!=='string'||!p.name.trim()||p.name.length>200)return false;
    if(p.type!=='aed')return /^gf:(point|area):[nwr]?\d{1,20}$/.test(p.id);
    return catalog.version===3&&/^osm:(node|way|relation):[1-9]\d{0,19}$/.test(p.id)&&Object.entries({access:100,openingHours:300,locationDescription:300}).every(([key,limit])=>p[key]===undefined||(typeof p[key]==='string'&&p[key].length<=limit));
  };
  if(!catalog.places.every(placeValid))throw Error('invalid_catalog');
  if(catalog.version===3){
    const source=catalog.source?.aed;
    if(!source||source.url!=='https://openaedmap.org/api/v1/countries/TH.geojson'||typeof source.retrievedAt!=='string'||!Number.isFinite(Date.parse(source.retrievedAt))||!(/^[a-f0-9]{64}$/).test(source.sha256)||source.recordCount<1||source.recordCount!==catalog.places.filter(p=>p.type==='aed').length)throw Error('invalid_catalog');
  }
  if(!polygons.some(p=>inRing(origin,p[0])&&!p.slice(1).some(h=>inRing(origin,h))))return null;
  return nearestFacilities(catalog.places,origin);
}

async function loadThailandCatalog(signal){
  const response=await fetch('data/nearby-thailand-v3.json',{credentials:'omit',signal});
  if(!response.ok)throw Error('catalog_unavailable');
  return response.json();
}

export function directionsUrl(place){
  checkPoint(place);
  const url=new URL('https://www.google.com/maps/dir/');
  url.searchParams.set('api','1');url.searchParams.set('destination',place.latitude+','+place.longitude);
  return url.href;
}

function locateOnce(){
  return new Promise((resolve,reject)=>{
    if(!globalThis.navigator?.geolocation){reject(Error('unsupported'));return;}
    navigator.geolocation.getCurrentPosition(p=>{
      try{resolve(normalizePosition(p));}catch{reject(Error('invalid_location'));}
    },reject,{enableHighAccuracy:true,maximumAge:0,timeout:10000});
  });
}
const empty=()=>({status:'idle',error:'',location:null,places:[],updatedAt:0});

// Ephemeral and independent of SOS: never writes incident GPS or localStorage.
export class NearbyController{
  constructor({locate=locateOnce,fetcher=globalThis.fetch,catalogLoader=loadThailandCatalog,now=Date.now,online=()=>globalThis.navigator?.onLine!==false}={}){
    this.locate=locate;this.fetcher=fetcher;this.catalogLoader=catalogLoader;this.now=now;this.online=online;this.sequence=0;this.state=empty();this.catalog=null;
  }
  reset(){this.sequence++;this.abort?.abort();this.abort=null;this.state=empty();}
  async load(){
    if(['locating','loading'].includes(this.state.status))return;
    if(this.state.status==='ready'&&this.now()-this.state.updatedAt<60000)return;
    if(this.state.status==='error'&&this.now()<(this.state.retryAt??0))return;
    const seq=++this.sequence;
    let timeout,queried=false;
    this.state={...empty(),status:'locating'};
    try{
      if(!this.online())throw Error('offline');
      const location=await this.locate();if(seq!==this.sequence)return;
      checkPoint(location);
      if(!Number.isFinite(location.accuracyMeters)||location.accuracyMeters<0)throw Error('invalid_location');
      this.state={...this.state,location,status:'loading'};
      if(this.catalogLoader){
        this.abort=new AbortController();const catalogAbort=this.abort;
        timeout=setTimeout(()=>catalogAbort.abort(new DOMException('Catalog timed out','TimeoutError')),5000);
        try{
          const catalog=this.catalog??await this.catalogLoader(catalogAbort.signal);
          if(seq!==this.sequence)return;
          const places=normalizeCatalog(catalog,location);
          this.catalog=catalog; // Only the public facility catalog survives reset, never user GPS.
          if(places!==null){
            this.state={status:'ready',error:'',location,places:limitPerType(places),updatedAt:this.now(),source:'thailand_catalog',dataDate:catalog.publishedAt.slice(0,10),aedDataDate:catalog.source?.aed?.retrievedAt?.slice(0,10)??''};
            return;
          }
        }catch{
          // A missing/corrupt asset must not be presented as a successful empty search.
        }finally{clearTimeout(timeout);}
        if(seq!==this.sequence)return;
      }
      const {latitude,longitude}=location;
      const around=`(around:${SEARCH_RADIUS_METERS},${latitude},${longitude})`;
      const query=`[out:json][timeout:15];(nwr[amenity=hospital]${around};nwr[healthcare=hospital]${around};nwr[amenity=police]${around};nwr[amenity=fire_station]${around};nwr[emergency=defibrillator]${around};);out center;`;
      this.abort=new AbortController();
      const abort=this.abort;
      queried=true;
      timeout=setTimeout(()=>abort.abort(new DOMException('Nearby query timed out','TimeoutError')),20000);
      const response=await this.fetcher(endpoint,{method:'POST',credentials:'omit',headers:{'Content-Type':'application/x-www-form-urlencoded;charset=UTF-8'},body:new URLSearchParams({data:query}).toString(),signal:abort.signal});
      if(seq!==this.sequence)return;
      if(!response.ok)throw Error([406,429,502,503,504].includes(response.status)?'service_busy':'service_unavailable');
      let body;try{body=await response.json();}catch{if(abort.signal.aborted)throw abort.signal.reason;throw Error('invalid_response');}
      if(seq!==this.sequence)return;
      const places=limitPerType(normalizePlaces(body,location));
      this.state={status:'ready',error:'',location,places,updatedAt:this.now(),source:'overpass',dataDate:''};
    }catch(e){
      if(seq!==this.sequence)return;
      const known=['offline','unsupported','invalid_location','invalid_response','service_busy','service_unavailable'];
      const error=e?.code===1?'permission_denied':e?.code===2?'position_unavailable':e?.code===3?'location_timeout':e?.name==='TimeoutError'?'query_timeout':known.includes(e?.message)?e.message:'service_unavailable';
      this.state={...this.state,status:'error',error,places:[],retryAt:queried?this.now()+30000:0};
    }finally{clearTimeout(timeout);if(seq===this.sequence)this.abort=null;}
  }
}
