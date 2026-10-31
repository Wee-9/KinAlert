import test from 'node:test';import assert from 'node:assert/strict';
import {routeNotification,replayPendingRoute,acceptPendingRoute} from '../src/notification_route.mjs';
test('existing app is focused and messaged without navigation, preserving unknown request memory',async()=>{
 const messages=[],pending=new Map();let navigated=0,opened=0,focused=0;
 const client={id:'app1',url:'https://kin.test/',navigate:async()=>navigated++,focus:async()=>focused++,postMessage:m=>messages.push(m)};
 const clients={matchAll:async()=>[client],openWindow:async()=>opened++};
 await routeNotification({familyId:'f',incidentId:'i'},'https://kin.test',clients,pending);
 assert.equal(navigated,0);assert.equal(opened,0);assert.equal(focused,1);assert.equal(messages[0].kind,'kinalert-open-incident');assert.equal(pending.size,1);
 replayPendingRoute(client,'https://kin.test',pending);assert.equal(messages.length,2);
 acceptPendingRoute(client,{familyId:'f',incidentId:'other'},pending);assert.equal(pending.size,1);
 acceptPendingRoute(client,{familyId:'f',incidentId:'i'},pending);assert.equal(pending.size,0);
});
test('a cold app opens the constrained incident URL; foreign or invalid routes never reach an existing client',async()=>{
 let url;await routeNotification({familyId:'f',incidentId:'i'},'https://kin.test',{matchAll:async()=>[],openWindow:async v=>url=v},new Map());assert.equal(url,'https://kin.test/?family=f&incident=i');
 const messages=[];const client={id:'app1',url:'https://kin.test/',focus:async()=>{},postMessage:m=>messages.push(m)};
 await routeNotification({familyId:'../evil',incidentId:'i'},'https://kin.test',{matchAll:async()=>[client]},new Map());assert.equal(messages.length,0);
 const pending=new Map([['app1',{familyId:'f',incidentId:'i'}]]);replayPendingRoute({...client,url:'https://evil.test/'},'https://kin.test',pending);assert.equal(messages.length,0);
});
