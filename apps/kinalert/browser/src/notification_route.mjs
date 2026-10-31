import {incidentRoute,notificationUrl} from './notification.mjs';
export async function routeNotification(data,origin,clients,pending){
 const windows=await clients.matchAll({type:'window',includeUncontrolled:true});
 const existing=windows.find(c=>{try{const url=new URL(c.url);return url.origin===origin&&['/','/index.html'].includes(url.pathname)&&c.frameType!=='nested';}catch{return false;}});
 if(!existing)return clients.openWindow(notificationUrl(data,origin));
 await existing.focus();const route=incidentRoute(data);if(!route)return;
 if(pending.size>=32&&!pending.has(existing.id))pending.delete(pending.keys().next().value);
 pending.set(existing.id,route);existing.postMessage({kind:'kinalert-open-incident',...route});
}
export function replayPendingRoute(client,origin,pending){
 if(!client?.id||!pending.has(client.id))return;
 try{if(new URL(client.url).origin!==origin)return;}catch{return;}
 client.postMessage({kind:'kinalert-open-incident',...pending.get(client.id)});
}
export function acceptPendingRoute(client,data,pending){const route=pending.get(client?.id);if(route&&route.familyId===data.familyId&&route.incidentId===data.incidentId)pending.delete(client.id);}
