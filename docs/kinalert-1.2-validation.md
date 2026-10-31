# KinAlert 1.2 — ผลพัฒนาและส่งมอบ

วันที่ 1 พฤศจิกายน 2026

เอกสารนี้บันทึกรอบพัฒนา1.2ก่อนนำขึ้นGitHub ต่อมาผู้ใช้อนุมัติสร้างPrivate repository Wee-9/KinAlert แล้ว ดูผลนำขึ้นและActionsล่าสุดใน [คู่มือGitHub](github-handoff.md) ข้อความรอrepository/CIด้านล่างเป็นสถานะ ณ รอบตรวจเดิม

[เปิดแอป](https://resq-family-pilot.resq-family-2b2c333a.workers.dev/) · [คู่มือใช้งาน](kinalert-guide.md) · [ตรวจรับบนอุปกรณ์](v1-acceptance.md) · [ส่งมอบ/เผยแพร่](deploy-family.md)

## สิ่งที่ดีขึ้น

1. สถานะ Push แยกสิทธิ์บนเครื่องกับรายการลงทะเบียนบนเซิร์ฟเวอร์ ตรวจ permission จากเบราว์เซอร์ปัจจุบัน ไม่ขอสิทธิ์เองและไม่แสดงว่ารับได้จาก registration อย่างเดียว
2. ตั้งค่าระบุอุปกรณ์นี้/อุปกรณ์อื่น พร้อมถามยืนยันก่อนถอน แสดงเวลาติดต่อเซิร์ฟเวอร์สำเร็จล่าสุด และล้างสถานะทดสอบไมค์/GPSเมื่อเปลี่ยนบัญชี
3. ฟอร์มแสดงข้อผิดพลาดภาษาไทยข้างช่องก่อนเรียก API รองรับแสดง/ซ่อนรหัสผ่านและ autofill; local bridge error ไม่ถูก error ว่างจาก snapshot ซ่อนอีก ข้อความแจ้งผลปิดได้
4. คัดลอกคำเชิญมีผลยืนยัน หาก clipboard ใช้ไม่ได้แนะนำคัดลอกลิงก์เอง; คำเชิญจากลิงก์ยังอยู่หลังเข้าสู่ระบบครั้งแรก
5. หน้าแจ้งเหตุมีการ์ดเตรียมความพร้อมอยู่หลังปุ่มหลัก ไม่เพิ่มขั้นบังคับก่อน SOS; จำนวนผู้รับที่ลงทะเบียนและทางลัดเหตุ active มาจากข้อมูลจริง
6. แก้ 3 ปัญหาที่รบกวน flow ฉุกเฉิน: ไมค์ทดสอบเก่าปนใน SOS แบบพิมพ์, หน้าเหตุที่โหลดช้าทับ countdown ใหม่ และงานตั้งค่าค้างทำให้ปุ่ม SOS/ควบคุมการส่งใช้ไม่ได้
7. เตรียม CI แบบไม่มี secrets/deploy และ contract consistency checks พร้อมคู่มือปัจจุบัน อัปเดต dependency ของเครื่องมือที่ npm audit แจ้งโดยไม่ force downgrade Firebase

## ผลตรวจรอบสุดท้าย

| รายการ | หลักฐาน |
| --- | --- |
| API | 27/27 tests และ TypeScript ผ่าน |
| Browser/SOS/notification | 30/30 tests |
| Flutter | 21/21 tests; visual capture แยกรัน |
| Contract consistency | 4/4 regression tests และตรวจ schemas/catalog/indexes ผ่าน |
| รวมพฤติกรรมอัตโนมัติ | 82 ผ่าน 0 ล้มเหลว; visual test ถูก skip ในรอบปกติโดยตั้งใจ |
| วิเคราะห์/สร้าง release | Flutter analyze ไม่พบปัญหา; release web build สำเร็จหลังแก้ review ครบ |
| ภาพทดสอบ | capture แยกผ่าน 1 กรณี สร้าง34ภาพจาก17สถานะ ×390×844/768×1024; ข้อมูลสมมติ ไม่ใช่หลักฐานอุปกรณ์จริง |
| ติดตั้ง dependency | npm ci สอง package สำเร็จ, flutter pub get --enforce-lockfile ผ่าน |
| Dependency audit | npm audit ของ services/api และ browser เป็น0หลังอัปเดต ไม่ใช่การรับรองว่าไม่มีช่องโหว่ทุกชนิด |
| CI | YAML parse/โครงสร้างผ่านด้วย yaml package ใน Flutter toolchain; official action tags และ Flutter tag/revision ตรวจตรง; commands รันในเครื่อง แต่ยังไม่มี GitHub/Ubuntu run |
| Deployment | Wrangler4.156 dry-run และ frontend deploy ผ่าน; ไม่ deploy API เพราะไม่มี runtime API change |
| ไฟล์เผยแพร่ | index/config/browser/manifest/SW/DartJS/icons192/512/version รวม9ไฟล์ HTTP200 และSHA256ตรงbuild; configเป็นno-store |
| Public build | 44ไฟล์สแกนไม่พบรูปแบบ private key, Groq key หรือ server-secret markers ที่กำหนด; ไม่ใช่ secret scanner ทุกชนิด |
| เว็บจริง | หน้าเข้าใช้และ validation ข้อมูลว่างแสดงไทยได้ใน390/768 ไม่มีconsoleerrorในรอบตรวจ ไม่กรอกรหัสผ่านหรือสร้างบัญชีจริง |
| Auth guard | API /bootstrap ไม่มี token ตอบ401 |

ผลประเมิน rules-only รอบนี้30เคส accuracy0.467/macroF1ประมาณ0.415 เป็น baseline กฎ ไม่ใช่ AI จริงหรือผล Groqใหม่ ผล Groqที่ประเมินกับข้อมูลสมมติก่อนหน้านี้ดู [รายงานเดิม](evaluation.md) ไม่มีการเรียก Groqหรือส่งเหตุจริงในรอบนี้

## Review และการแก้

Fresh read-only review: 0 Critical, 3 Important, 0 Minor ทั้ง3ถูกยืนยันด้วย tests ที่ล้มเหลวก่อนแก้และผ่านหลังแก้ในหนึ่ง fix pass ไม่มี deferred minors:

- Settings mic → typed SOS: ทุก successful start retire recognizer เก่าและล้างข้อความ/ผลทดสอบ callback เก่าไม่ทำให้เริ่มนับด้วยข้อความผิด
- Held incident GET → new SOS: start invalidate detail generation และล้าง opening state คำตอบเก่าไม่กลับมาปิดบัง countdown
- Held refresh/Push setup → SOS: แยก emergencyPending ออกจาก setup pending คงการป้องกันส่งซ้ำ/frozen retry ใน SosController และปุ่มโทรอิสระ

## รุ่นที่เผยแพร่

- App1.2.0+5, browser snapshot1.2.0
- Frontend Worker version0c8ef954-2793-47f8-a1ae-ff525d2b3a3c
- คงURL/Firebase project/บัญชี/กลุ่ม/installation identityเดิม ไม่ต้องสร้างครอบครัวใหม่
- APIคงรุ่นเดิม599c57ed-7d4b-4058-aab2-5504238e0959; ไม่มีการเปลี่ยน schema/outbox/Cron/ข้อมูลจริง
- ToolingWrangler4.156.0; Firebase13.1.0คงเดิม override @grpc/grpc-js1.13.6เฉพาะdependencyฝั่งNode ดู [เหตุผล/แหล่งอ้างอิง](development.md)

## การตัดสินใจและขอบเขตที่ไม่ได้รับรอง

- ทำต่อในworkspaceเดิม ไม่มีHEADสำหรับสร้างdiff/merge และผู้ใช้ไม่ต้องการสำรอง: ไม่สร้างworktree/snapshot/commit/push เก็บledgerไว้เพราะยังไม่มีGit historyให้กู้คืน ต้นทุนคือเปรียบเทียบbaselineจากcommitไม่ได้
- ทำเฉพาะPWA/แบบเดิมและการส่งมอบ ไม่เปลี่ยนทิศผลิตภัณฑ์: คงAIเหตุจริงปิดไว้และGroqข้อมูลสมมติ ต้นทุนคือยังไม่ประเมินreal-incident AI/privacyรอบใหม่
- แก้เฉพาะtool dependencyตามadvisory ไม่force downgradeFirebase: ต้นทุนคือเปลี่ยนlockfile/toolchain จึงรันfullsuite/build/dry-runซ้ำและได้ผลผ่าน
- Reviewerตรวจcurrent-sourceและintegrationที่เกี่ยวข้อง ไม่อ้างfullauth/outboxauditใหม่: ใช้API suiteเดิมประกอบ ต้นทุนคือไม่ระบุว่าแต่ละข้อผิดพลาดเริ่มจากrevisionใด
- PhysicaliPhone/iPad/Safari/Focus/Push latency/สิทธิ์/การโทร ยังต้องตรวจจริง: fixture/viewport/VMไม่แทนเครื่องจริง ต้นทุนคืออาจมีปัญหาเฉพาะอุปกรณ์จนกว่าจะรับรองตามmatrix ไม่มีการโทรหรือส่งPushหาอุปกรณ์ผู้ใช้ระหว่างตรวจ
- ไม่ตรวจcredentials/billing/Cron/ความพร้อมcloudใหม่: เผยแพร่เฉพาะpublicfrontendและตรวจassets/authguard ต้นทุนคือรอบนี้ไม่ใช่การรับรองcloudcapacity/availability/ฉุกเฉินจริง
- CIเตรียมไว้และตรวจcommandsในWindowsพร้อมofficialpins แต่ไม่มีGitHubremote/Ubuntu/freshclone run: ต้นทุนคือยังมีความไม่แน่นอนเฉพาะrunnerจนกว่าผู้ใช้ระบุrepoและรันจริง
- ReviewerทำtargetedVMreproและดูภาพ; primaryรันfullsuite/build/audit ไม่อ้างเป็นสองindependentfullruns ต้นทุนคือไม่มีผลbuildซ้ำจากคนตรวจอีกเครื่อง
- ยังไม่ลบ6โฟลเดอร์ที่ automatic approval review ปฏิเสธด้วย blocked by policy ไม่หลบด้วยshellอื่นและไม่สร้างสำรองใหม่ ต้นทุนคือของเก่ายังอยู่บนดิสก์ ดู [รายการ](cleanup-status.md)

ดังนั้นส่วนพัฒนา/ตรวจอัตโนมัติ/เผยแพร่ของรอบนี้เสร็จแล้ว แต่แผนรวมยังมีphysicalacceptance,GitHubremote/run และการลบโฟลเดอร์ที่ถูกปฏิเสธ ไม่ทำเครื่องหมายแทนหลักฐานที่ยังไม่มี
