# พัฒนา KinAlert

แอปที่ใช้งานจริงอยู่ใน `apps/kinalert` เปิด `KinAlert.code-workspace` เพื่อแยกแอป/API/เอกสาร ชุดทดสอบเก่าเฉพาะpilotถูกถอดพร้อมโค้ดที่เลิกใช้ กติกาSOS/สิทธิ์/PushของV1ยังอยู่และทดสอบในชุดปัจจุบัน

## เครื่องมือ

Flutter3.47.1/Dart3.13.1 อยู่ที่ `D:/Flutter/flutter` Node24.22.1และpub-cacheอยู่ใน `.tools` ใช้ environment ของโครงการ:

```powershell
. .\scripts\enter-dev.ps1
.\scripts\check.ps1
```

check.ps1 รัน contract consistency+regression, rules-only evaluation, API tests+tsc, browser tests, Flutter analyze/tests และreleasebuild ไม่ส่งข้อความ โทรจริง หรือเรียก Groq

สำหรับเครื่องที่ clone จาก GitHub: ติดตั้ง Git, Node24.22.1 และ Flutter3.47.1 แล้วเปิด terminal ใหม่ โฟลเดอร์ .tools ไม่ได้ขึ้น Git; enter-dev.ps1 ใช้ Node ที่ติดตั้งใน PATH ได้หากไม่มีชุดพกพาในโครงการ และค้น Flutter จาก PATH หากไม่มี D:/Flutter/flutter ถ้าติดตั้งที่อื่นระบุเองได้:

```powershell
. ./scripts/enter-dev.ps1 -NodeBin 'C:/Program Files/nodejs' -FlutterSdk 'D:/Flutter/flutter'
npm.cmd ci --prefix services/api
npm.cmd ci --prefix apps/kinalert/browser
Push-Location apps/kinalert
flutter pub get --enforce-lockfile
Pop-Location
./scripts/check.ps1
```

Linux/macOS ใช้คำสั่งใน .github/workflows/family-checks.yml แทนสคริปต์ PowerShellของWindows สำหรับชุดตรวจปกติไม่ต้องมี service-account/Groq key ไฟล์ app-config.js เป็น public web configuration ของโครงการเดิม; การเปิดแอปจริงยังต้องมีบัญชีผู้ใช้และสิทธิ์ API

เครื่องมือ deploy ใช้ Wrangler4.156.0 แทน4.152.0 หลังพบ advisory ใน dependency ของเครื่องมือ; browser ยังคง Firebase13.1.0 พร้อม override @grpc/grpc-js1.13.6 สำหรับ Node dependency ของ Firestore ที่ไม่ได้ import ในหน้าเว็บ ตรวจ npm audit ของทั้งสอง package เป็น0หลังแก้ ดู [gRPC advisory](https://github.com/advisories/GHSA-m9gg-hp2v-232j) และ [Undici advisory](https://github.com/advisories/GHSA-xjj6-f33q-929c) การไม่มี audit finding ไม่ใช่ผลรับรองความปลอดภัยทั้งหมด

รันบนคอม:

```powershell
cd apps/kinalert/browser
npm run build
cd ..
flutter run -d chrome --web-port 8790
```

สร้างเว็บอย่างเดียว: `scripts/build-app.ps1` ผลอยู่ `apps/kinalert/build/web` การทดสอบPushต้องHTTPSและiPhone/iPadเปิดจากHomeScreen

## ส่วนสำคัญ

| ส่วน | ไฟล์ |
| --- | --- |
| session/snapshot/navigation | apps/kinalert/lib/kin_alert_app.dart |
| theme/brand/cards/avatars | apps/kinalert/lib/ui/ |
| 12หน้าจอ | apps/kinalert/lib/screens/ |
| Firebase/เสียง/GPS/Push | apps/kinalert/browser/src/family.mjs |
| countdown/คำขอเดิม | apps/kinalert/browser/src/sos.mjs |
| notification privacy/link | apps/kinalert/browser/src/notification.mjs, sw.mjs |
| APIสิทธิ์/สมาชิก/เหตุ/outbox | services/api/src/family/ |
| FirebaseJWT/OAuth | services/api/src/auth.ts, google.ts, env.ts |

บัญชีFirebase `resq-family-dev` และชื่อCloudflareWorkers/URLเดิมคงไว้เพื่อไม่เปลี่ยนoriginหรือการลงทะเบียนPush ไม่ใช่ชื่อแบรนด์บนหน้าจอ ชื่อpackage/app/notification/manifestคือKinAlert เก็บlegacyinstallation keyและpublicconfigaliasสำหรับความต่อเนื่อง; ห้ามเปลี่ยนโดยไม่ทำmigration

คีย์อยู่ `.tools/secrets` และWorkers secretsเท่านั้น app-config.jsเป็นpublicwebconfig ไม่มีservice-accountหรือGroqkey pilot-config.jsคงไว้เฉพาะรองรับserviceworkerเดิม ไม่ใช้กับหน้าแอปใหม่

## เผยแพร่

จากapps/kinalert: `../../services/api/node_modules/.bin/wrangler.cmd deploy --config wrangler.jsonc`
API configปัจจุบันอยู่services/api/wrangler.jsonc entrypointเป็นsrc/family/index.ts ใช้versions upload/deployเพื่อคงCronเดิม ห้ามเผยแพร่โฟลเดอร์รากหรือsecrets

ทดสอบliveแบบdisposable: `node --experimental-strip-types scripts/verify-v1-live.mjs --ai` ใช้เฉพาะprojectใหม่ของผู้ใช้ สร้างและลบfixtureบัญชี/เอกสารของตัวเอง ไม่ส่งPushหาอุปกรณ์จริง

ภาพตรวจlayout: `flutter test test/visual_capture_test.dart --dart-define=CAPTURE_UI=true` จากโฟลเดอร์แอป ภาพข้อมูลสมมติอยู่ `.tools/qa/kinalert` ใช้fontWindowsเฉพาะQA ไม่แนบfontระบบในแอป

## ชุดตรวจบน GitHub

เตรียม .github/workflows/family-checks.yml แบบไม่มี secrets/deploy ใช้ lockfile และ SDK revision เดียวกับเครื่องนี้; ยังไม่มีผล run บน GitHub จนผู้ใช้ระบุ repository ดู [ขั้นตอนส่งมอบและเผยแพร่](deploy-family.md)

contract consistency เปรียบเทียบ category/agency/เบอร์โทรกับ runtime และโครงสร้าง schema/index ไม่ใช่ JSON Schema validator เต็มรูปแบบ ส่วน payload/สิทธิ์/Firestore transaction ตรวจด้วย API tests และ live disposable checks ที่แยกรันเมื่อได้รับอนุญาต
