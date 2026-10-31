# KinAlert — หลักฐาน capability pilot

วันที่เริ่ม: 26 ตุลาคม 2026 (Asia/Bangkok)
อุปกรณ์: iPhone ของผู้ใช้ iOS 27.0.1 ตามที่ผู้ใช้แจ้ง ไม่ใช่ผลอ่านเครื่องโดย agent
เป้าหมาย: Task 1 เท่านั้น ไม่มี AI จริง/แจ้งเหตุถึงหน่วยงานใน pilot นี้
วิธีทำงานล่าสุดตามผู้ใช้: ย้ายรายการmanualQAที่ยังค้างไปรวมกับTask9เมื่อV1ประกอบครบ ไม่ขอทดสอบทีละปุ่มระหว่างพัฒนา ฟังก์ชันใหม่ยังไม่ถูกนับว่าผ่านจากผลpilotหรือการเลื่อนรายการ

| รายการ | ผล | หลักฐาน/ข้อจำกัด |
| --- | --- | --- |
| Flutter CLI | ผ่าน | Flutter 3.47.1 / Dart 3.13.1 ใช้สร้างแอปใหม่แยกจากงานเก่า |
| Windows User PATH | ตั้งแล้ว | เพิ่ม D:/Flutter/flutter/bin โดยคงค่าเดิม terminal เดิมต้องเปิดใหม่ |
| Web toolchain | ผ่าน doctor ส่วนเว็บ | Chrome พร้อม Android cmdline-tools และ Visual Studio ไม่พร้อม ไม่ใช้กับ PWA |
| Node สำหรับ Firebase13 | พร้อม | Node24.22.1 ใน .tools ตรวจ SHA256 กับ nodejs.org ไม่ทับ Node22 ของเครื่อง |
| Firebase CLI | พร้อม | tools/ ตรึง 15.34.1 ตรวจ --version แล้ว |
| Flutter widget tests/analyzer/release build | ผ่าน Pilot0.1.1 | widget3/3, analyzerไม่พบปัญหา และ release buildผ่าน รวม foreground banner; มีคำเตือน SDK เรื่อง pwa-strategy deprecated/font fallback ไม่อ้างว่าไม่มี warning ทุกชนิด |
| Browser core/lifecycle tests | ผ่าน 10/10 | รวม GPS/เงื่อนไข Push/privacy/reload logout/เสียงเก่าทับใหม่/Console mode และ foreground event |
| API tests/typecheck | ผ่าน 17/17 + tsc | auth/allowlist/idempotency/recovery/clock/lease เป็นผล offline ไม่ใช่ FCM จริง |
| Worker deployment/secrets | ผ่านฝั่งตั้งค่า | deploy resq-family-pilot-api และตั้งสอง secrets แล้ว compatibility_date2026-10-25 (UTC); ยังไม่พิสูจน์ CPU Free หรือ Push ถึงเครื่องผ่าน API |
| Server credential/Firestore/FCM permission | ผ่านออนไลน์ | OAuth, metadata Bangkok/FIRESTORE_NATIVE, diagnostic write/read/delete และ actual indexed query0งานผ่าน; FCM validate_only ผ่าน ไม่ได้ส่งข้อความจริง |
| Public API guardrails/positive registration | ผ่านออนไลน์เบื้องต้น | no-auth401/foreign-origin403/invalid-token401/allowed preflight204; ผู้ใช้ login/registerสำเร็จและตรวจFirestoreพบ1registrationตรงUIDที่อนุญาต ยังไม่ทดสอบบัญชีนอกallowlistแบบออนไลน์ |
| HTTPS static pilot | ย้ายเป็นURLคงที่แล้ว | Workers Static Assets HTTP200/root+7ไฟล์ตรงbuildเดิม/APIoriginปรับแล้ว ปิดlocalserver+tunnelแล้วยังเปิดได้; iPhoneต้องเพิ่มHome Screen/ลงทะเบียนบนoriginใหม่และทดสอบซ้ำ |
| URLคงที่บนiPhone/registrationใหม่ | ผ่านตามผู้ใช้และserver evidence | ผู้ใช้ยืนยันเปิด/ลงทะเบียนใหม่ได้ ตรวจพบregistrationเพิ่มเป็น2รายการ ล่าสุด10:12:36UTC; ผลการลงทะเบียนแยกจากการแสดงแจ้งเตือน |
| เสียงไทยและGPSบนURLคงที่ | ผ่านเบื้องต้นตามผู้ใช้ยืนยัน | ผู้ใช้ตอบว่าเสียงและGPSใช้ได้ทั้งคู่หลังคำแนะนำทดสอบจากไอคอนใหม่ ไม่เก็บพิกัดจริง/transcriptในแชต ยังไม่ครบ10ประโยค/denied/timeout/accuracy |
| API PushสามสถานะบนURLคงที่ | ผ่านเบื้องต้นตามผู้ใช้ | ผู้ใช้ยืนยันล็อกจอ/เปิดResQ/สลับแอปและแตะกลับได้ครบ; serverยืนยัน4งานใหม่accepted attempts1เวลา10:15:07–10UTC แต่queuedติดกันจึงไม่จับคู่1:1กับแต่ละสถานะ ไม่มี10trialreliability/Focus/denied proof |
| เสียงไทยเบื้องต้นบน iPhone | ผ่านตามผู้ใช้ยืนยันบนoriginเดิม | ตอบว่าทั้งเสียงและ GPS ใช้ได้หลังคำแนะนำ Home Screen ยังไม่ครบชุด 10 ประโยค/เสียงรบกวน และยังต้องยืนยันสิทธิ์บนoriginใหม่ |
| GPS เบื้องต้นบน iPhone | ผ่านตามผู้ใช้ยืนยันบนoriginเดิม | ไม่ขอให้ส่งพิกัดจริงในแชต ยังไม่ทดสอบ denied/timeout/accuracy ตามครบ matrix และยังต้องยืนยันสิทธิ์บนoriginใหม่ |
| Push ตอนล็อกจอ/ใช้แอปอื่น | ผ่านเบื้องต้นตามผู้ใช้ยืนยัน | ผู้ใช้รายงานว่าแสดงทั้งสองกรณี ยังไม่ครบ 10 ครั้ง/Focus/denied/deep link |
| Push ขณะเปิด ResQ | ผ่านเบื้องต้นตามผู้ใช้ยืนยันหลังแก้ | หลังทดสอบรุ่น Pilot0.1.1 ผู้ใช้ตอบว่า “ขึ้นครับ”; มี MaterialBanner ภายในแอป browser10/10 และ widget3/3 ผ่าน แยกจากผลบนอุปกรณ์ |
| API→durable outbox→Cron→FCM→iPhone | ผ่านรอบแรก | เห็นjob pendingที่23:22:22UTC แล้วaccepted attempts1ที่23:23:05UTC; ผู้ใช้ยืนยันแจ้งเตือนขึ้นตอนล็อกจอและแตะกลับResQได้ เป็นprovider accepted+user device evidence แยกกัน ไม่ใช่delivery/read/ackอัตโนมัติ |
| Cron retry/expiry/missing-device ออนไลน์ | ผ่าน controlled probes | invalid/non-real tokenลอง3ครั้งแล้วfailed; pendingหลังfailureพักประมาณ59.8วินาทีก่อนeligibleครั้งถัดไป; expired0attempts; missing-device1attemptแล้วfailed ไม่ใช่ผลlogout/revokeจริงบนiPhone |
| Durable retry ข้าม deployment | ผ่าน controlled probe | โค้ดเดิมเปลี่ยนเป็นversion8e2b7419-0823-4141-bacd-c1ca0e331867เวลา23:27:14UTC ขณะjobค้าง จากนั้นjobเดิมfailed attempts3เวลา23:29:10UTC; ไม่ใช่การปิดCloudflareทั้งหมด |
| Probe cleanup / credentials | ผ่าน | ลบ3probe jobs+1synthetic registrationครบ ตรวจคง1registrationจริง+1jobจริงaccepted; ตรวจ52public assetsและconfigไม่มีprivate keyฝังอยู่ ค่าkeyไม่ถูกพิมพ์ |
| CPU quantiles | ยังไม่มีตัวเลข | GraphQLให้accountและschemaได้ แต่metricsชุดWorkerยังว่าง จึงไม่อ้าง0CPU/รับรองcapacity; unitของcpuTimeP50/P99ยืนยันจากschemaเป็นmicroseconds |
| browser visual inspection โดย agent | ถูกปฏิเสธ | browser origin gate บล็อก localhost และ Firebase Console ห้ามกล่าวว่า agent ตรวจหน้าเว็บจริงแล้ว |

## รอบอุปกรณ์ที่ต้องเติม

- [ ] พูดสมมติ 10 ประโยคใน Safari แล้วเทียบ Home Screen จด transcript/เวลาจบ/เริ่มซ้ำ
- [ ] GPS allowed/denied/timeout พร้อม accuracy และ capturedAt เฉพาะผู้ทดสอบ
- [ ] Push foreground/สลับแอป/ล็อกจอ/Focus/ปิดสิทธิ์/แตะกลับหน้า
- [ ] ล็อกจอรับ Push อย่างน้อย 10 ครั้ง บันทึกถึง/ไม่ถึง/เวลา ไม่ตัด failure ออก
- [ ] ออกจากระบบหลัง reload/เปลี่ยนบัญชี/เพิกถอน token (เมื่อใช้ API mode)
- [x] controlled retryจากงานค้างข้ามWorker deploymentแล้วจบตามกำหนด พร้อมexpiry/missing-deviceและcleanup; แยกprovider acceptedจากผู้ใช้เห็นจริง
- [ ] ทดสอบเครือข่ายหยุด/กลับมาและlogout/revokeจริงบนiPhoneเพิ่มเติม; ไม่อ้างว่าcontrolled probeครอบคลุมทุกfailure
- [ ] คนละเครือข่ายอย่างน้อยหนึ่งรอบ

ผลส่งมอบปัจจุบัน: ขั้นเตรียมเครื่องและพิสูจน์ความสามารถพื้นฐานผ่านครบแล้วบนURLคงที่: เปิดเว็บ/registration/เสียงไทย/GPS/API Pushสามสถานะและแตะกลับตามผู้ใช้ พร้อมcontrolled live recoveryข้ามdeployment ส่วน10trial/สิทธิ์/Focus/logout/network/CPUยังต้องทำก่อนปิดTask1เต็ม ไม่ถือว่าพร้อมใช้งานฉุกเฉินจากผลเบื้องต้น
