import L from 'leaflet';
import 'leaflet/dist/leaflet.css';
import {directionsUrl,facilityLabels,aedAccessLabel} from './nearby.mjs';

const message=document.getElementById('map-message');
const say=text=>{message.textContent=text;message.hidden=false;};
const point=p=>p&&Number.isFinite(p.latitude)&&Math.abs(p.latitude)<=90&&Number.isFinite(p.longitude)&&Math.abs(p.longitude)<=180;

try{
  const data=JSON.parse(decodeURIComponent(location.hash.slice(1)));
  if(!point(data.location)||!Array.isArray(data.places))throw Error('invalid_map_data');
  // The hash stays within this origin; neither names nor coordinates enter tile URLs.
  const origin=[data.location.latitude,data.location.longitude];
  const map=L.map('map',{scrollWheelZoom:false}).setView(origin,14);
  map.attributionControl.setPrefix('<a href="https://leafletjs.com" target="_blank" rel="noopener">Leaflet</a>');
  const tiles=L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png',{
    maxZoom:19,
    attribution:'&copy; <a href="https://www.openstreetmap.org/copyright" target="_blank" rel="noopener">OpenStreetMap</a> contributors',
  }).addTo(map);
  let tileFailed=false;
  tiles.on('tileerror',()=>{tileFailed=true;document.getElementById('retry-tiles').hidden=false;say('โหลดพื้นแผนที่ไม่ได้ ตรวจอินเทอร์เน็ตแล้วใช้ปุ่มลองใหม่ หมุดและรายการสถานที่ยังใช้ได้');});
  document.getElementById('retry-tiles').addEventListener('click',()=>{tileFailed=false;message.hidden=true;tiles.redraw();});
  tiles.on('load',()=>{document.getElementById('retry-tiles').hidden=!tileFailed;});
  if(Number.isFinite(data.location.accuracyMeters)&&data.location.accuracyMeters>0){
    L.circle(origin,{radius:data.location.accuracyMeters,color:'#3b82f6',weight:1,fillOpacity:.12,interactive:false}).addTo(map);
  }
  L.circleMarker(origin,{radius:8,color:'#fff',weight:3,fillColor:'#1684fc',fillOpacity:1}).addTo(map).bindTooltip('ตำแหน่งของคุณ');
  const bounds=L.latLngBounds([origin]);
  for(const place of data.places){
    if(!point(place)||!Object.hasOwn(facilityLabels,place.type)||typeof place.name!=='string')continue;
    const latlng=[place.latitude,place.longitude];bounds.extend(latlng);
    const symbol=place.type==='aed'?'<svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true"><path fill="currentColor" d="M12 21 3.5 12.8C-1 8.3 5.5 1.3 12 7.2c6.5-5.9 13 1.1 8.5 5.6Z"/><path fill="#16a34a" d="m13 6-5 7h4l-1 5 5-7h-4Z"/></svg>':place.type==='hospital'?'+':place.type==='police'?'◆':'<svg viewBox="0 0 24 24" width="21" height="21" fill="currentColor" aria-hidden="true"><path fill-rule="evenodd" d="M13 2C14 7 20 10 20 15a8 8 0 0 1-16 0c0-4 3-7 5-9 0 3 1 4 2 5 2-3 2-6 2-9Zm-1 11c-2 2-3 3-3 5a3 3 0 0 0 6 0c0-2-2-3-3-5Z"/></svg>';
    const icon=L.divIcon({className:'facility-marker '+place.type,html:'<span aria-hidden="true"><b>'+symbol+'</b></span>',iconSize:[34,42],iconAnchor:[17,42],popupAnchor:[0,-40]});
    const marker=L.marker(latlng,{icon,title:place.name,alt:place.name,keyboard:true}).addTo(map);
    const popup=document.createElement('div');popup.className='facility-popup';
    const title=document.createElement('strong');title.textContent=place.name;popup.append(title);
    const detail=document.createElement('p');detail.textContent=facilityLabels[place.type];popup.append(detail);
    if(place.type==='aed'){
      for(const text of [place.locationDescription?'ตำแหน่งที่ระบุ: '+place.locationDescription:null,'การเข้าถึง: '+aedAccessLabel(place.access),'เวลาที่ระบุ: '+(place.openingHours??'ไม่ระบุ'),'ข้อมูลไม่ยืนยันความพร้อมใช้งานจริงหรือการเข้าถึง ณ ขณะนี้']){
        if(!text)continue;const line=document.createElement('p');line.textContent=text;popup.append(line);
      }
    }
    const route=document.createElement('a');route.textContent='เปิดเส้นทาง';route.href=directionsUrl(place);route.target='_blank';route.rel='noopener noreferrer';popup.append(route);
    marker.bindPopup(popup);
  }
  if(data.places.length)map.fitBounds(bounds,{padding:[35,35],maxZoom:15});
  document.getElementById('recenter').addEventListener('click',()=>map.setView(origin,14));
  new ResizeObserver(()=>map.invalidateSize()).observe(document.getElementById('map'));
}catch{
  say('ยังแสดงแผนที่ไม่ได้ กลับไปกดค้นหาตำแหน่งอีกครั้ง');
}
