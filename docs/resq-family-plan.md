# KinAlert บน iPhone/PWA — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** กด SOS พูดเหตุ นับถอยหลัง แล้วแจ้งครอบครัวผ่าน Push พร้อมเหตุและตำแหน่งอัตโนมัติ เตรียมโทร และรับทราบกลับได้จริง

**Architecture:** Flutter Web/PWAใหม่ ใช้Firebase Auth/Firestore/FCMของผู้ใช้เอง หน้าเว็บอยู่บนCloudflare Workers Static Assetsและtrusted TypeScript APIแยกWorker ตามhostingที่deployและพิสูจน์แล้ว บันทึกincident+outboxก่อนตอบรับ ส่งFCMฝั่งserverพร้อมrecoveryแยกจากหน้าโทร AIทำงานในdeadlineระหว่างcountdownและไม่บล็อกการส่งเหตุ

**Tech Stack:** Flutter/Dart, Firebase Auth/Firestore/Hosting/FCM, TypeScript, Cloudflare Workers, Firebase Emulator Suite, AI adapter สำหรับ mock/cloud_demo/local_private/fallback โดยยังไม่เลือก provider เหตุจริง

**Spec:** [resq-family-design.md](resq-family-design.md)

วันที่ปรับ: 26ตุลาคม2026 — pilotบนURLคงที่ผ่านเสียงไทย/GPS/Pushสามสถานะเบื้องต้นตามผู้ใช้ controlled live recoveryผ่าน ดู [test matrix](iphone-test-matrix.md) ผู้ใช้ขอเดินหน้าทำV1ครบflowก่อนแล้วรวมmanualQAไว้ช่วงท้าย ยังไม่ทำเครื่องหมายว่าQAที่เลื่อนผ่านแล้ว
แผนนี้แทน flow พิมพ์และตรวจยืนยันส่งครอบครัวแยกในฉบับก่อน และแทนข้อเสนอ Android เป็นหลัก
คู่มือสำหรับผู้ใช้: [เริ่มวันแรก](development.md) · [ทางเลือก AI/ค่าใช้จ่าย](resq-family-ai-costs.md) · [todo](../todo.md)

## การส่ง V1 และรอบทดสอบที่ผู้ใช้เลือก

ใช้ขอบเขตdesignเดิมและลำดับTasks2–8: บัญชี/กลุ่ม/อุปกรณ์ → SOSด้วยเสียง/GPS/countdown → incident/outbox/Push → รายละเอียด/รับทราบ/ประวัติ → AIจริงพร้อมfallback ไม่ต้องรอmanualQApilotครบทุกกรณีก่อนเริ่มTasks2–4 เพราะหลักฐานพื้นฐานผ่านแล้ว

ผู้พัฒนายังทำTDD/testsที่เหมาะสม, auth/rules/contract/integration checksและbuildระหว่างแต่ละงานเอง ไม่ขอผู้ใช้ลองทีละปุ่ม รายการphysicaldeviceที่ระบุในTasks2–8ให้เตรียมขั้นตอนและรวมตรวจรับในTask9 เมื่อV1พร้อมทดสอบแล้ว ข้อใดจำลองไม่ได้ให้บันทึกpendingจนมีผลจริง ไม่ใช้mockแทนผลบนiPhone

Task9รวมmanualQAค้างจากTask1 (10ประโยค/10Push/สิทธิ์/Focus/logout/network) กับสองบัญชี/กลุ่ม/countdown/ยกเลิก/AI/ตำแหน่ง/รับทราบครบflowในชุดเดียว ถ้าพบข้อผิดพลาดแก้แล้วทดสอบซ้ำส่วนที่เกี่ยวข้อง ไม่สัญญาว่าการทดสอบครั้งเดียวจะไม่พบbug

V1สำหรับทดสอบหมายถึงflowหลักประกอบครบและchecksอัตโนมัติผ่าน; V1พร้อมใช้จริงต้องผ่านphysicalacceptanceและเงื่อนไขข้อมูล/providerด้วย ยังไม่เลือกAIproviderหรือpaidplanแทนผู้ใช้ และไม่เรียกmock/rulesว่าAIจริง ข้อมูลบัญชี/credentialที่จำเป็นให้ขอเมื่อถึงขั้นนั้น ขณะที่งานอิสระทำต่อได้

## Global Constraints

- Windows+iPhone เป็นเครื่องเป้าหมายแรก ไม่ต้องซื้อ Android/Mac; iPhone Home Screen Web Push ต้อง iOS 16.4 ขึ้นไป
- ไม่แก้ source/Firebase/เว็บจริงของเจ้าของเดิม งานใหม่ apps/kinalert/ ไม่มี demo-user หรือ fallback project เก่า
- รุ่นแรกใช้ Push เท่านั้น ไม่มี SMS ไม่มี paid plan/ผูก billing อัตโนมัติ FCM ฟรีไม่เท่ากับทั้งระบบไม่มีโควต้า
- เสียงเป็นช่องทางหลัก พิมพ์เป็นทางสำรอง ต้องพิสูจน์เสียงไทยใน Home Screen ก่อนรับรอง MVP
- countdown 5,000 ms; AI budget 4,000 ms หลัง transcript พร้อม; ไม่ต่อเวลาหรือบังคับตอบคำถาม/ตรวจสรุปเพื่อส่ง SOS
- ฟังเสียงสูงสุด 10 วินาที; GPS snapshot เก่ากว่า 120 วินาทีไม่ใช้เป็นตำแหน่งปัจจุบัน
- reporterRole=self|witness มาจากปุ่มเริ่ม ทั้งสองโหมดแจ้งครอบครัวเป็นค่าเริ่มต้นที่ผู้จัดทำเสนอ
- หากแอปถูกพักก่อน request ให้ disarm กลับมาต้องกดเริ่มนับต่อ; ไม่มี silent delayed send และไม่รับรอง background tracking
- หนึ่งกลุ่ม/บัญชี สูงสุด 5 คน, 2 registrations/บัญชี, invite ใช้ครั้งเดียวหมดอายุ 24 ชั่วโมง
- incident+outbox durable ก่อน stored; สูงสุด 3 attempts/อุปกรณ์ภายใน 5 นาที ระยะ retry อย่างน้อย 60 วินาที
- idempotency=senderUid+requestId และ digest ของ payload ที่ freeze แล้ว retry เดิมต้องไม่สร้างเหตุใหม่
- ส่ง Push เฉพาะ recipient ที่ server อ่านและยังมีสิทธิ์; push_accepted ไม่เท่ากับ opened/acknowledged
- iPhone โทรผ่าน tel ต้องยืนยัน อาจต้องแตะใหม่หลัง timer; ปุ่มโทรไม่รอ AI/Push หรือการตอบ API
- provider เหตุจริงยังไม่เลือก; Gemini unpaid ใช้เฉพาะ caseId สมมติ allowlist, secrets อยู่ server ไม่อยู่ Git/เว็บ
- ทดสอบเฉพาะข้อมูลสมมติ/ผู้ร่วมทดสอบ ไม่ทดลองโทรหน่วยงานฉุกเฉินจริง
- ตรวจรับตามผลจริงก่อนทำเครื่องหมายเสร็จใน todo.md; ไม่ถือว่าหน้า UI หรือ HTTP 200 เป็นหลักฐานถึงเครื่อง

## Review Focus

1. แข่งกันระหว่างครบเวลา/ส่งทันที/ยกเลิก/แอปถูกพัก → เหตุไม่ซ้ำ ไม่ส่งร่างเก่าขณะกลับมา (Task 5/9)
2. เปลี่ยนไป Phone หรือ server หยุดหลัง commit → outbox ไม่หาย แยกผล stored กับ Push (Task 6/9)
3. notification เก่า หลัง logout/ออกกลุ่ม/จบเหตุ → ไม่เปิดข้อมูลผิดคน และอ่านสถานะล่าสุด (Task 4/6/7)
4. witness ใช้พิกัดผู้แจ้งหรือข้อความกำกวม → ไม่กล่าวว่าผู้แจ้งบาดเจ็บ ไม่เอา health profile ไปแทนผู้อื่น (Task 5/8/9)
5. AI เกิน deadline/ผิด schema/ข้อมูลเหตุจริงเข้าช่อง demo → ส่ง original ได้และป้องกันข้อมูลออก provider ที่ไม่เหมาะสม (Task 8/9)

## เครื่องมือและลำดับติดตั้ง

| สิ่งที่ใช้ | สถานะที่ตรวจ | ช่วงที่ต้องใช้ |
| --- | --- | --- |
| VS Code, Git, Node/npm, Chrome | พบในเครื่อง; Node/npm ล่าสุดที่บันทึก 22.15.0/10.9.2 | ตั้งแต่เริ่ม ตรวจเวอร์ชันอีกครั้งก่อนตรึง CLI |
| Flutter/Dart | ไม่อยู่ PATH; Dart ใน D:/flutter/flutter เป็น 3.13.1 แต่งานเดิมกำหนด ^3.13.2 | Task 1 เลือก SDK ที่รองรับ dependencies และตรึงเวอร์ชัน ห้ามลด SDK constraint เพื่อหลบปัญหา |
| Firebase CLI / FlutterFire CLI | ไม่อยู่ PATH | Task 1 ตั้ง project ใหม่/HTTPS pilot |
| Wrangler | ไม่อยู่ PATH | Task 1 ใช้ devDependency ใน services/api ไม่ต้อง global |
| JDK 21+ | java ที่พบชี้ Java 8 | Task 3 เมื่อใช้ Firestore Emulator ไม่จำเป็นกับหน้า PWA แรก |
| Safari/iPhone | มีเครื่องจริง ยังไม่ทราบ iOS | Task 1 อ่านรุ่นใน Settings และทดสอบ Home Screen |
| Google/Firebase, Cloudflare, GitHub | ใช้บัญชีของผู้ใช้ | ผู้ใช้ล็อกอิน/ตั้ง recovery เอง ไม่ส่งรหัสผ่านในแชต |
| Ollama/โมเดล | ไม่พบคำสั่ง ยังไม่วัด RAM/GPU | เฉพาะ Task 8 ถ้าเลือก local AI |

ไม่ติดตั้ง Android Studio, Android emulator, Xcode หรือโมเดล AI ในวันแรก
รายการนี้เป็นผลสำรวจ ไม่ใช่หลักฐานว่า build หรือ Push ผ่านแล้ว

## โครงสร้างไฟล์และสัญญาระหว่างส่วน

สร้างเฉพาะไฟล์ที่ถึงงาน ไม่สร้างโฟลเดอร์ feature ว่างทั้งหมด:
- apps/kinalert/lib/app/: bootstrap, router, environment; lib/features/auth/ และ family/: session/กลุ่ม
- apps/kinalert/lib/features/sos/: sos_controller.dart, speech_adapter.dart, location_adapter.dart, call_adapter.dart, agency_catalog.dart
- apps/kinalert/lib/features/incidents/: incident_repository.dart, detail/inbox/history; features/notifications/: registration/deep link; features/ai/: ai_adapter.dart
- apps/kinalert/web/: manifest.json, firebase-messaging-sw.js; test/ และ integration_test/ ทดสอบตาม feature
- services/api/src/: index.ts, auth/verify_token.ts, families/, devices/, incidents/create.ts, incidents/ack.ts, push/dispatch.ts, push/recover.ts, ai/analyze.ts
- services/api/test/, package.json, wrangler.jsonc; firebase/: firebase.json, firestore.rules, firestore.indexes.json, tests/, package.json
- contracts/: incident.schema.json, ai-analysis.schema.json, agency-catalog.json; evaluation/: dev-cases.jsonl, test-cases.jsonl, results/
- docs/: setup-family.md (คู่มือเริ่ม), iphone-test-matrix.md (ผลจริง), deploy-family.md, evaluation.md

คำว่า lib/, test/ ในงาน Flutter ด้านล่างหมายถึงใต้ apps/kinalert/; src/ และ API test หมายถึง services/api/
ค่า field ใช้ชื่อเดียวกับ spec; types สาธารณะต้องมีใน Dart models และ JSON schema:
- ReporterRole=self|witness; AnalysisSource=ai|rules|original
- EventLocation={latitude:number,longitude:number,accuracyMeters:number,capturedAt:ISO8601}
- AiAnalysis={category:vehicle_issue|lost|unsafe|injury_report|other|unknown,summary:string,requestedHelp:string,suggestedAgencyIds:string[],uncertainty:boolean}
- IncidentCreateInput={requestId,reporterRole,originalText,summary,category,requestedHelp,agencyIds,analysisSource,location:EventLocation|null}
- IncidentReceipt={incidentId,storedAt,pushState:pending|no_recipients}; 200 retry คืน receipt เดิม
- SosController.start(role), finishSpeech(text), sendNow(), cancel(), onVisibilityChanged(visible); states=idle/listening/counting/submitting/active/paused/cancelled
- analyzeIncident(input,deadlineMs)->AiAnalysis|null; ส่งเฉพาะข้อความ/บทบาทที่โหมดอนุญาต ไม่มี GPS/contact/profile
- createIncident(uid,familyId,input)->IncidentReceipt; dispatchPending(now), recoverPending(now) เป็นงาน server ไม่ให้ client ส่ง recipient uid เอง
- private API ใช้ Bearer Firebase ID token; client uid ไม่ใช่ตัวกำหนดสิทธิ์

Endpoints:
- POST /families; POST /families/{id}/invites; POST /invites/accept; DELETE /families/{id}/members/{uid}
- POST /devices; DELETE /devices/{installationId}
- POST /families/{id}/incidents; POST /families/{id}/incidents/{incidentId}/opened; POST .../ack; PATCH ... {status:resolved|cancelled}
- POST /ai/analyze {mode,reporterRole,caseId?,text?}; cloud_demo รับ caseId สมมติ allowlist เท่านั้น
- /dev/test-push เฉพาะ dev และอุปกรณ์ของ uid ผู้เรียก ไม่มี endpoint ส่ง Push อิสระใน prod

private reads ใช้ Firestore listeners ภายใต้ rules; writes สำคัญผ่าน API
401=ไม่มี session, 403=ไม่มีสิทธิ์, 409=requestId payload ต่าง/ขัดเงื่อนไข, 410=invite หมดอายุ, 429=โควต้า, 503=บริการไม่พร้อม
ทุก API error ต้องไม่ทำให้ UI รายงาน stored หรือครอบครัวรับทราบโดยไม่มีหลักฐาน

## Task 1: พิสูจน์เสียงไทย + GPS + Push บน iPhone

**Files:** apps/kinalert/lib/main.dart (pilot), web/manifest.json, web/firebase-messaging-sw.js, services/api/src/dev/test_push.ts, wrangler.jsonc, docs/iphone-test-matrix.md
**Consumes:** เครื่อง/บัญชีของผู้ใช้; **Produces:** SDK ที่ตรึงและผล capability pilot ใช้ตัดสินว่าจะไปต่อ PWA ได้จริง
เป็น pilot ก่อนงานผลิต ใช้ข้อมูลสมมติ ไม่คัดลอก main.dart เดิมทั้งไฟล์

- [ ] อ่าน iOS จริง ตั้ง Flutter PATH ให้ถูก แล้วบันทึก flutter --version, flutter doctor -v, node --version, npm --version; ไม่แก้ SDK constraint งานเก่า
- [ ] ผู้ใช้สร้าง Firebase dev ใหม่ Spark + Cloudflare Free ตรวจว่าไม่เปิด billing แล้วบันทึก project ID; ติดตั้งเฉพาะ CLI ที่ใช้และตรึง dependencies
- [ ] สร้าง pilot login/test เสียงไทย/test GPS/test Push บน HTTPS dev มี manifest และ service worker เดียวที่ควบคุม Push; pin API registration ตาม SDK ที่ทดลองจริง
- [ ] ทดสอบประโยคไทยสมมติอย่างน้อย 10 ประโยคทั้ง Safari และ Home Screen บันทึก transcript, permission, วิธีจบเสียง และข้อจำกัด Siri/เครือข่าย ไม่ใช้ dictation สำรองแทนผลผ่านเสียงหลัก
- [ ] ทดสอบ GPS จริง/ปฏิเสธสิทธิ์ และ Push foreground/สลับแอป/ล็อกจอ/แตะเปิด โดยผู้รับเริ่มอนุญาตจากปุ่มเอง
- [ ] ตรวจWorker auth/signing/Firestore write/FCMและกู้test outboxด้วยCron ใช้jobสมมติของผู้ทดสอบ หลักฐานพื้นฐานผ่านแล้วจึงเริ่มส่วนครอบครัวได้ตามคำขอใหม่; ตัวเลขCPU/atomicityของincidentจริงยังต้องตรวจตามtaskที่เกี่ยวข้อง
- [ ] ทดสอบ tel ผ่าน mock launcherก่อน; บนเครื่องจริงตรวจ UI ยืนยันด้วยเบอร์ทดสอบที่ตกลงกัน ห้ามโทรเบอร์หน่วยงาน
- [ ] เขียนผ่าน/ไม่ผ่าน/สาเหตุ/SDK ลง test matrix ถ้าเสียงหรือ Push ไม่ผ่านให้แก้ pilot ก่อน ไม่เพิ่ม SMS/paid/native อัตโนมัติ

**ตรวจรับ:** มีผลเสียงไทย Home Screen, GPS และ Push ที่แสดงบน iPhone จริง พร้อมผล Worker recovery ไม่ใช่แค่ HTTP 200
**Commit checkpoint:** เก็บเฉพาะ pilot ที่จะใช้ต่อและหลักฐานสมมติ หลังตรวจ Git ขอบเขตถูกต้อง; ไม่ stage .git/credentials/backup

## Task 2: App shell และบัญชีจริง

**Files:** lib/app/, core/config/, features/auth/, test/auth/session_test.dart, docs/setup-family.md
**Consumes:** project/SDK จาก Task 1; **Produces:** session uid จริงและ demo/dev config แยกจากของเดิม

- [ ] เขียน test แล้วรันให้เห็น failure: logout→login route, สลับ uid→private state ว่าง, config ไม่ครบ→หยุดพร้อมข้อความ; demo ต้องไม่ initialize cloud
- [ ] ทำ login/register/reset password/bootstrap และ reset state ตาม tests; ไม่มี demo-user/project คนเดิมใน runtime
- [ ] รันจาก apps/kinalert/: flutter analyze, flutter test test/auth, flutter build web --dart-define=APP_ENV=demo
- [ ] เปิด dev บนคอม+iPhone คนละบัญชี ตรวจ reload/logout และบันทึกผลก่อน commit ช่วงนี้

**ตรวจรับ:** เปิดแอปใหม่จาก source ได้ มี uid/session จริง คนละบัญชีไม่เห็น state คนเดิม

## Task 3: กลุ่มครอบครัวและขอบเขตสิทธิ์

**Files:** features/family/, src/auth/verify_token.ts, src/families/, API test/families.test.ts, firebase/firestore.rules, firebase/tests/family.rules.test.mjs
**Consumes:** verified uid; **Produces:** familyId, membership, invite และ read policy ตาม spec

- [ ] เขียน tests ของ API+rules ก่อน: A owner, B accept ครั้งเดียว, C นอกกลุ่มถูกปฏิเสธ, invite เกิน 24h, กลุ่มเกิน 5, อยู่สองกลุ่ม, สมาชิกใหม่อ่านเหตุเก่าที่ไม่ใช่ recipient, removed member
- [ ] ตั้ง JDK 21+ สำหรับ emulator แล้วรัน tests ให้เห็น failure ของ behavior ที่ขาด
- [ ] ตรวจ ID token signature/issuer/audience/expiry และทำ invites hash/transaction; server ที่ใช้ service account ต้องตรวจสิทธิ์เอง
- [ ] ทำ UI สร้างกลุ่ม/รับ invite/ดูสมาชิก/owner นำ member ออก; recipient ต้องยอมรับจริง ไม่ใช้รายชื่อจำลอง
- [ ] รัน npm test ใน services/api และจาก firebase รัน npx firebase emulators:exec --only firestore "npm test"; ผ่านแล้วบันทึกผลและ commit

**ตรวจรับ:** A/B เชื่อมกลุ่มจริง C อ่าน/เขียนไม่ได้ทั้ง client และ API

## Task 4: อุปกรณ์รับ Push การตั้งค่าล่วงหน้า และ inbox

**Files:** features/notifications/, features/incidents/inbox.dart, src/devices/, src/push/, API test/devices.test.ts, test/notifications/registration_test.dart
**Consumes:** auth/family/registration pilot; **Produces:** registrations ผูก uid และ deep link ที่ตรวจสิทธิ์

- [ ] เขียน/รัน tests ก่อน: permission denied/unsupported, registration เปลี่ยน, เกิน 2 อุปกรณ์, logout, notification เก่าของอีก uid, generic payload ไม่มีพิกัด/transcript
- [ ] ทำ onboarding Home Screen/ไมค์/GPS/Push/ผู้รับพร้อมปุ่มทดสอบ; แสดงสถานะจริงและอธิบาย auto-send ก่อนใช้งาน SOS
- [ ] ใช้ service worker ที่รับผิดชอบชัด ไม่ซ้อน cache/handler จาก generated Flutter worker; logout เพิกถอน registration และล้างข้อมูลส่วนตัว
- [ ] notification คลิกแล้ว login+ตรวจสิทธิ์อีกครั้งก่อนเปิดรายละเอียด; inbox ใช้งานได้แม้ Push ปิด โดยไม่เรียก inbox ว่า background notification
- [ ] รัน npm test + flutter test test/notifications และทดสอบ Push คอม→iPhone ก่อน commit

**ตรวจรับ:** iPhone ลงทะเบียนรับจริง อุปกรณ์ปิด permission เห็นข้อจำกัด ไม่เปิดข้อมูลผิดบัญชี

## Task 5: เสียง บทบาท Countdown และปุ่มโทร

**Files:** features/sos/*, contracts/agency-catalog.json, contracts/incident.schema.json, test/sos/sos_controller_test.dart
**Consumes:** family readiness + speech/GPS adapters; **Produces:** frozen IncidentCreateInput และ submission effect ครั้งเดียวเมื่อครบเวลาหรือ sendNow
catalog ต้องมี agencyId/ชื่อ/เบอร์/sourceUrl/verifiedAt ตรวจแหล่งทางการก่อนใส่เบอร์จริง; tests ใช้ fixture ไม่โทรจริง

- [ ] เขียน fake-clock tests ก่อน: self/witness start, 4,999ms→ยังไม่ส่ง, 5,000ms→ส่งหนึ่งครั้ง, sendNow แข่ง timer→หนึ่งครั้ง, cancel ก่อน deadline→ศูนย์ครั้ง
- [ ] เพิ่ม tests: visibility hidden→paused ไม่ส่งเมื่อกลับมา, empty speech→ไม่มี auto countdown, GPS null/stale>120s, AI ช้า/ผิด schema, witness role ไม่เปลี่ยนตาม AI
- [ ] รัน flutter test test/sos ให้ fail ตาม behavior ที่ยังไม่มี แล้วทำ state machine + speech/location/call adapters ตาม interface ข้างต้น
- [ ] ใส่ปุ่มสองบทบาทเริ่มฟังได้ในแตะเดียว; ไม่มีหน้าตรวจ/ยืนยันส่งครอบครัวแยก มี cancel/sendNow/call และ fallback พิมพ์หรือ SOS ไม่มีรายละเอียด
- [ ] AI และ GPS ทำงานขนาน countdown; ตรึง payload+requestId เมื่อ submitting แล้ว retry ไม่อ่าน GPS/แก้ summary ใหม่
- [ ] ประกาศ AiAdapter interface และ mock/null provider ที่ features/ai/ai_adapter.dart ให้ Task 5 build ได้ก่อน Task 8; map suggestedAgencyIds ที่ผ่าน catalog เป็น agencyIds ของ input ไม่พึ่ง provider จริง
- [ ] ทดสอบ call adapter ว่าใช้เฉพาะ catalog, กดโทรได้แม้ AI/API ไม่พร้อม และ timer ไม่อ้างว่าโทรสำเร็จ; รัน flutter analyze/test แล้ว commit

ตัวอย่าง assertion สำคัญ: fakeClock.elapse(5s); sendNow(); expect(submissionCount, 1); ส่วน cancel ก่อน 5s ต้อง expect(submissionCount, 0)

**ตรวจรับ:** flow ใน UI ไม่ต้องกดส่งครอบครัวซ้ำ มีผล fake-clock และผลเสียง iPhone จริง

## Task 6: บันทึกเหตุ Outbox ส่ง Push และกู้เมื่อ server หยุด

**Files:** src/incidents/create.ts, src/push/dispatch.ts, src/push/recover.ts, src/index.ts (scheduled), API test/incidents.test.ts/outbox.test.ts, firebase/firestore.indexes.json, features/incidents/incident_repository.dart
**Consumes:** frozen input และ verified membership; **Produces:** IncidentReceipt หลัง durable commit กับ Push state ตามจริง

- [ ] เขียน/รัน failing tests: payload เดิม retry→incidentId เดิม/event count=1, payload ต่างใช้ requestId เดิม→409, ไม่มีผู้รับ→no_recipients, sender ปลอม/coords ผิด→ปฏิเสธ
- [ ] เพิ่ม tests: commit สำเร็จแล้ว request timeout/worker crash, FCM error หลัง commit, lease แข่งกัน, retry สูงสุด 3/หมด 5 นาที, removed recipient, stale revision หลัง cancel
- [ ] ใช้ Firestore atomic transaction ทำ event+recipient snapshot+outbox แล้วค่อยตอบ stored; dispatch ครั้งแรกทันที Cron กู้ pending/retry ตามเงื่อนไขใน spec
- [ ] ตรวจสิทธิ์/registration/สถานะล่าสุดก่อน dispatch ส่ง generic payload+incidentId/revision/tag และแยก provider accepted จากเครื่องแสดงจริง
- [ ] client retry input เดิม; เมื่อ stored ให้แสดงชื่อผู้รับ/สถานะและปุ่มโทร ไม่รอ Push; เมื่อ offline หรือผลไม่ทราบแสดงตามจริงและไม่ auto-send ร่างหลังออนไลน์
- [ ] รัน npm test และ flutter test ของ repository; ทดลอง crash recovery บน dev แล้วคอม↔iPhone คนละบัญชี/คนละเครือข่ายก่อน commit

**ตรวจรับ:** เปิด Phone หลัง stored ได้โดยงานแจ้งยังอยู่ server กู้ได้ ไม่เกิด event ซ้ำ และไม่อ้างว่า FCM accepted คืออ่านแล้ว

## Task 7: รายละเอียดเหตุ รับทราบ ยกเลิก และประวัติ

**Files:** features/incidents/detail.dart/history.dart, src/incidents/ack.ts/status.ts, API test/ack.test.ts, integration_test/family_flow_test.dart
**Consumes:** incident+membership; **Produces:** opened/ack uid/time และ status revision

- [ ] เขียน tests ก่อน: receiver ack ได้, sender/C ack ไม่ได้, retry คงเวลาแรก, removed member เข้าไม่ได้, sender เท่านั้น cancel/resolve, closed ไม่กลับ active
- [ ] ทำรายละเอียด original+summary+role+ตำแหน่งผู้แจ้ง+accuracy/time และ Maps link; witness ไม่แสดงเป็นผู้บาดเจ็บ ไม่มี health profile ของผู้แจ้งแทนผู้อื่น
- [ ] ทำ opened เมื่อเปิดจริง ack เมื่อกดจริง sender เห็น realtime; ไม่ใช้ timer สร้างผลตอบรับ
- [ ] cancel/resolve เพิ่ม revision หยุด pending alert เก่า และสร้าง status-update jobs; UI แจ้งว่าข้อความที่ส่งแล้วเรียกคืนไม่ได้
- [ ] รัน npm test + flutter test ที่เกี่ยวข้อง + integration flow บนอุปกรณ์; ทดสอบ notification เก่าหลัง logout/จบเหตุ แล้วบันทึกผลก่อน commit

**ตรวจรับ:** ผู้รับเปิดแผนที่และรับทราบกลับได้จริง ผู้ส่งเห็นผลและจบเหตุได้

## Task 8: AI จริงภายใน deadline และการประเมิน

**Files:** features/ai/ai_adapter.dart, src/ai/analyze.ts, contracts/ai-analysis.schema.json, API test/ai.test.ts, evaluation/*, docs/evaluation.md
**Consumes:** text/role ที่โหมดอนุญาต; **Produces:** AiAnalysis|null ภายใน budget และผลเปรียบเทียบกับกฎเดิม

- [ ] เขียน/รัน tests: JSON/category/agencyId ผิด, invented coordinates/phone, timeout 4,000ms, 429, outage, witness เปลี่ยนบทบาท, cloud_demo รับ raw event/GPS ต้องปฏิเสธ
- [ ] ทำ mock+schema validator+rules/original fallback ไม่มี missingQuestion หรือบังคับตรวจสรุปก่อนส่ง; ผลมาหลังส่งแล้วไม่แก้ event อัตโนมัติ
- [ ] ใช้ cloud_demo กับ caseId สมมติ allowlist และ key ใน secrets; เปรียบเทียบ provider ฟรีที่บัญชีเข้าได้ด้วยข้อมูลสมมติ ไม่เลือก Groq/ส่งเหตุจริงเพราะเห็นคำว่า Free อย่างเดียว
- [ ] สรุปตัวเลือก provider เหตุจริง/ข้อมูลที่ส่ง/โควต้าและค่าใช้จ่ายจาก [เอกสาร AI](resq-family-ai-costs.md); local ต้องวัด RAM/GPU/latency ก่อนติดตั้งและมี HTTPS gateway ยืนยันตัวตน
- [ ] ถ้ายังไม่เลือกหรือไม่ผ่าน ให้ flow ใช้ fallback และแสดงว่า AI เหตุจริงยังเป็นงานค้าง ไม่ปิดกั้นการทดสอบ SOS/Push
- [ ] ทำ 80 เคสสมมติ dev50/test30 มี self/witness/กำกวม/ข้อมูลขาด/บริการล้มเหลว; เทียบ rules กับ AI โดย label เดียวกัน รายงาน macro-F1, fabrication, median/p95 และสัดส่วนผ่าน 4s
- [ ] นิยาม evaluation/package.json script evaluate แล้วรัน npm run evaluate -- --split test --output results/latest.json; แยก test จาก prompt tuning บันทึกผลและ commit

**ตรวจรับ:** มีหลักฐาน AI จริงในโหมดที่อนุญาต พร้อมผลประเมินซ้ำได้ การปิด AI ไม่ทำให้ SOS หยุด
**งานเพิ่มภายหลัง:** RAG คู่มือ 10–20 เรื่อง ใช้หลังส่งเหตุ มี citations ที่ตรวจสอบได้ ไม่อยู่ใน countdown และไม่เป็นเกณฑ์ผ่าน MVP

## Task 9: ตรวจรับครบ flow บน iPhone และกรณีล้มเหลว

**Files:** docs/iphone-test-matrix.md, docs/acceptance-family.md, integration_test/, API tests

- [ ] รัน flutter analyze, flutter test, flutter build web; npm test ของ API และ emulator rules ตาม Task 3
- [ ] ทดสอบเสียง+countdown+self/witness+GPS+Push+ack บน iPhone/คอมคนละบัญชี รวมคนละเครือข่าย
- [ ] ทำ matrix Safari/Home Screen, foreground/background/ล็อกจอ, ไมค์/GPS/Push denied, Focus, เน็ตช้า/ขาด, สลับแอปขณะนับ, registration เปลี่ยน และ service worker รุ่นเก่า
- [ ] รับ Push ตอน iPhone ล็อกจออย่างน้อย 10 ครั้ง บันทึกทั้งถึง/ไม่ถึงและ latency ไม่ลบ failure ออกจากรายงาน
- [ ] วัด end-of-speech→stored, stored→เห็น Push, opened→ack แยกกัน; ตรวจ AI ช้าไม่ต่อเวลา และ API ช้าไม่ปิดปุ่มโทร
- [ ] ตรวจ privacy/ข้ามกลุ่ม/notification ผิดบัญชีและ payload/log ไม่มีข้อมูลที่ไม่ควรส่ง; ดู quota Firestore/Workers/AI และ 429/503 โดยไม่ upgrade
- [ ] บันทึกงานไม่ผ่าน/ข้อจำกัด ไม่ใช้ภาพ mock หรือ server success เป็นหลักฐานแทนเครื่องจริง แล้ว commit รายงานที่ไม่มีข้อมูลส่วนตัว

**ตรวจรับ:** มีหลักฐานทุกข้อใน spec ส่วน 10 และข้อจำกัดที่แจ้งตามจริง

## Task 10: GitHub ระบบใหม่ และส่งมอบ

**Files:** root .gitignore/README.md/ResQ.code-workspace, .github/workflows/family-checks.yml, docs/deploy-family.md, docs/setup-family.md

- [ ] จัด root Git สำหรับงานใหม่ แยก resq_app/ กับ web-static/ เดิมและ backup/secrets ออกจาก stage; ห้าม git add . จนตรวจ embedded repo; ไม่สร้าง .git ซ้อนใน apps/services
- [ ] ตั้ง CI Flutter/API/schema/evaluation แบบ mock ไม่มีข้อมูลจริง/paid API พร้อม SDK/dependency lock ที่ตรง pilot
- [ ] ตรวจ project/URL ของผู้ใช้ก่อน deploy classic Hosting+Workers Free ไม่แตะเว็บเดิม; test endpoint ต้องไม่มีใน prod
- [ ] clone ไปโฟลเดอร์ใหม่ ติดตั้งตามคู่มือแล้ว build/test ซ้ำ ตรวจ service worker update และการเพิกถอนสมาชิก/อุปกรณ์
- [ ] ส่งมอบรายการบัญชีที่ผู้ใช้เป็นเจ้าของ SDK/คำสั่งรัน/โควต้า/backup/ข้อจำกัด/ผลประเมิน ไม่ใส่ secrets แล้ว commit งานส่งมอบ

**ตรวจรับ:** ผู้ใช้ build ซ้ำและดูแล project ใหม่ได้ พร้อมผลทดสอบและเอกสารส่งอาจารย์
การ commit/push/deploy ทำเฉพาะช่วง implementation ที่มีสิทธิ์และขอบเขต ไม่ใช่ผลที่เกิดแล้วจากการเขียนแผนนี้

## ลำดับเวลาเสนอ 8–10 สัปดาห์

| ช่วง | งาน | ผลที่ต้องเห็น |
| --- | --- | --- |
| สัปดาห์ 1 | Task 1 | เสียงไทย/GPS/Push iPhone + Worker Free/recovery pilot |
| สัปดาห์ 2–3 | Task 2–4 | บัญชี กลุ่ม อุปกรณ์ และการตั้งค่าล่วงหน้า |
| สัปดาห์ 4–5 | Task 5–7 | พูด→countdown→Push+ตำแหน่ง→ack และเตรียมโทร |
| สัปดาห์ 6–7 | Task 8 | AI ที่วัดผลและ fallback ได้จริง |
| สัปดาห์ 8–9 | Task 9 | ตรวจรับเครื่องจริงและแก้ข้อผิดพลาด |
| สัปดาห์ 10/สำรอง | Task 10 | ระบบใหม่ที่ build ซ้ำได้และคู่มือส่งมอบ |

เป็นกรอบเสนอ ไม่ใช่วันส่งที่ผู้ใช้ยืนยัน ลด RAG/แผนที่ฝัง/งานตกแต่งก่อนลดเสียง Push GPS สิทธิ์และการรับทราบ
เริ่มจาก [คู่มือวันแรก](development.md) และ Task 1 ไม่เริ่มย้าย main.dart เดิมทั้งหมด ไม่เริ่ม train AI

## ผล self-review ของแผน

ตรวจ coverage กับ spec: เสียง/บทบาท/countdown/โทร (Task 1/5), durable Push (1/6), สมาชิกและ privacy (2/3/4), รับทราบ/จบเหตุ (7), AI/การประเมิน (8), เครื่องจริง/ส่งมอบ (9/10)
Interfaces ใช้ ReporterRole, IncidentCreateInput, IncidentReceipt และ AiAnalysis ชุดเดียวกัน; Review Focus ทั้งห้าข้อมี test owner ระบุแล้ว
provider AI เหตุจริงและผล capability ยังเป็นงานค้างที่แผนระบุ ไม่ถือว่าเทคโนโลยีผ่านเพียงเพราะเลือกในเอกสาร
