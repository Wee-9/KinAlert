import test from 'node:test';import assert from 'node:assert/strict';
import {familyNotification,notificationUrl} from '../src/notification.mjs';
test('Push payload exposes no incident content, deep links are validated and revisions deduplicate',()=>{
 const data={kind:'family_incident',familyId:'family-1',incidentId:'incident-1',revision:'2',summary:'secret',latitude:'13.7'};
 const n=familyNotification(data);assert.ok(!JSON.stringify(n).includes('secret'));assert.ok(!JSON.stringify(n).includes('13.7'));assert.equal(n.options.tag,'resq-incident-1-2');
 assert.equal(n.title,'KindAlert');assert.equal(n.options.body,'มีการแจ้งเหตุหรืออัปเดตในครอบครัว แตะเพื่อดูรายละเอียด');
 assert.equal(notificationUrl({familyId:'../evil',incidentId:'abc'},'https://resq.example'),'https://resq.example/');
 assert.equal(notificationUrl(n.options.data,'https://resq.example'),'https://resq.example/?family=family-1&incident=incident-1');
});
