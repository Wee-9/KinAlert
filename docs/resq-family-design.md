# KinAlert — แบบระบบ SOS ด้วยเสียงและ Push บน iPhone/PWA

วันที่ปรับ: 26 ตุลาคม 2026
สถานะ: ผู้ใช้เลือก Push เป็นช่องทางรุ่นแรกและอนุมัติ Task 1 แล้ว เริ่ม capability pilot โดยเสียง/GPS ผ่านเบื้องต้นจากผู้ใช้ Push/recovery ยังรอ ไม่ใช่ระบบเต็มที่ผ่านตรวจรับแล้ว
แผนลงมือทำ: [resq-family-plan.md](resq-family-plan.md) · เริ่มวันแรก: [setup-family.md](development.md) · งานติดตาม: [todo.md](../todo.md)

## 1. เป้าหมายและขอบเขตที่ผู้ใช้เลือก

คงแนวทางเดิม: กด SOS → พูดเหตุ → นับถอยหลัง → แจ้งครอบครัวพร้อมเหตุและตำแหน่งอัตโนมัติ → เตรียมโทรหน่วยงานที่เหมาะสม ผู้ใช้ไม่ต้องส่งครอบครัวแยกและไม่มีหน้าตรวจสรุปที่บังคับกดยืนยันก่อนส่ง
ครอบครัวแตะแจ้งเตือน เปิดเหตุ/ตำแหน่ง และกดรับทราบกลับได้จริง รองรับทั้งเจ้าของบัญชีขอความช่วยเหลือและผู้พบเห็นเหตุ
ผู้ใช้มี Windows และ iPhone ไม่มี Android; ต้องการ AI เป็นส่วนสำคัญ ใช้บริการฟรีเท่าที่ทำได้ มีเวลามากกว่า 2 เดือนหรือยังไม่กำหนดวันส่ง
รุ่นแรกใช้ Push เท่านั้น ไม่สมัครหรือส่ง SMS และไม่เปิด paid plan อัตโนมัติ
งานเดิมเป็นต้นแบบสำหรับ UI/กฎจัดประเภท/flow ไม่ใช้ demo-user หรือ Firebase ของเจ้าของเดิม และไม่ย้ายข้อมูลเดิม

## 2. ทางเลือกและข้อเสนอทางเทคนิค

| ทางเลือก | ประโยชน์ | ข้อแลกเปลี่ยน/ข้อสรุป |
| --- | --- | --- |
| PWA + Push | พัฒนาจาก Windows ทดสอบกับ iPhone ได้ ไม่ต้องเผยแพร่ผ่าน App Store | แนวทางที่ใช้วางแผน ต้องพิสูจน์เสียงและ Home Screen Push บนเครื่องจริง |
| Android native/Flutter | ใช้ความสามารถ Android โดยตรง | ผู้ใช้ไม่มี Android จึงไม่ใช้เป็นแพลตฟอร์มหลักรอบนี้ |
| iOS native | ใช้เครื่องมือ iPhone โดยตรง | ต้องจัด Mac/Xcode/signing เพิ่ม จึงเก็บเป็นทางเลือกภายหลัง |
| SMS จากเซิร์ฟเวอร์ | ผู้รับไม่ต้องติดตั้งแอป | มีค่าบริการและการตั้งผู้ส่ง ผู้ใช้เลือกพักไว้ |
| เปิด Messages ให้ผู้ใช้ส่ง | ทำข้อความร่างได้ | ต้องกดส่งแยก ไม่ตรงกับเป้าหมายนี้ |

ข้อเสนอของผู้จัดทำ: ใช้ Flutter Web เพื่อคงทักษะ/หน้าตาจากงานเดิม แยกแอปใหม่ที่ apps/kinalert/ และ trusted API ที่ services/api/
FCM ไม่มีค่าบริการส่ง Push แต่ฐานข้อมูล Hosting API และ AI มีโควต้าของตนเอง ไม่เรียกว่าทุกส่วนฟรีไม่จำกัด
Firebase Auth/Firestore/FCMใช้projectใหม่ ส่วนหน้าเว็บปัจจุบันเป็นCloudflare Workers Static AssetsและAPIเป็นWorkerแยกในบัญชีผู้ใช้ตามผลdeployจริง Firebase classicHostingเป็นทางเลือกเดิมที่ยังไม่ได้ใช้ ไม่เปิดbillingอัตโนมัติ
ไม่ใช้ Cloud Functions ในเส้นทางเริ่มต้นที่ไม่ผูก billing และไม่ใช้ Workers เป็นเครื่องรันโมเดล Ollama
Maps เริ่มจากปุ่มเปิดลิงก์แผนที่จากพิกัด ไม่ต้องซื้อ Maps API หรือทำแผนที่ฝังในแอปก่อน

## 3. ข้อตกลงตัวเลขและค่าเริ่มต้นที่เสนอ

ค่าด้านล่างเป็นข้อเสนอของผู้จัดทำ ปรับจากผล pilot ได้ ไม่ใช่ค่าที่ผู้ใช้ระบุเอง:
- นับถอยหลัง 5,000 ms หลังได้ข้อความสุดท้ายจากเสียงหรือผู้ใช้กดจบการพูด
- AI budget 4,000 ms นับจากข้อความพร้อม; ไม่ต่อเวลานับถอยหลังเพื่อรอ AI
- ฟังเสียงสูงสุด 10 วินาที มีปุ่มจบการพูด/ส่งทันที; ระยะหยุดพูดให้ปรับตามผล iPhone
- GPS ใช้ snapshot จาก session นี้ มี accuracyMeters/capturedAt; ถ้าพิกัดเก่าเกิน 120 วินาทีไม่ใช้เป็นตำแหน่งปัจจุบัน
- หนึ่งกลุ่มต่อบัญชี สูงสุด 5 คน และ 2 อุปกรณ์รับ Push ต่อบัญชีในรุ่นทดสอบ
- คำเชิญสุ่ม ใช้ครั้งเดียว หมดอายุ 24 ชั่วโมง; owner นำ member ออกได้ ยังไม่ทำโอน owner
- ทั้ง self และ witness แจ้งครอบครัวเมื่อครบเวลาเป็นค่าเริ่มต้น โหมด witness ใช้ข้อความแจ้งสถานะผู้พบเห็นอย่างชัดเจน
- หากไม่เลือก provider AI ที่อนุญาตข้อมูลจริง ยังทดสอบครบ flow ด้วย mock/ข้อมูลสมมติได้ แต่ห้ามรายงานว่า AI เหตุจริงพร้อมใช้งานแล้ว

## 4. การตั้งค่าก่อนเกิดเหตุ

1. สมัคร/เข้าสู่ระบบด้วย email/password และสร้างหรือรับคำเชิญครอบครัว อีกบัญชีต้องยอมรับก่อนเป็นผู้รับ
2. เพิ่ม PWA ลง Home Screen บน iPhone ที่รองรับ Web Push (iOS 16.4 ขึ้นไป) เปิดจากไอคอน แล้วกดอนุญาต Push
3. ทดสอบไมค์ เสียงภาษาไทย ตำแหน่ง และส่งแจ้งเตือนทดสอบให้ครอบครัวด้วยข้อมูลสมมติ
4. แสดงรายชื่อผู้รับและอุปกรณ์ที่เปิดรับ พร้อมอธิบายว่าการเริ่ม SOS จะส่งอัตโนมัติหลังนับถอยหลัง ไม่ต้องยืนยันผู้รับทุกเหตุ
5. แสดงความพร้อมจริง: ไมค์/GPS/Push/ครอบครัว/เครือข่าย แยกกัน ไม่แสดง ready จากค่าคงที่

ไม่ให้ permission prompts และการสร้างกลุ่มเป็นขั้นตอนปกติระหว่าง SOS หากสิทธิ์ถูกถอนภายหลังให้แจ้งข้อจำกัดตามจริงและให้ใช้ทางสำรอง

## 5. Flow ระหว่างเกิดเหตุ

### 5.1 การเริ่มและบทบาท

หน้าแรกมีปุ่มหลัก “ฉันต้องการความช่วยเหลือ” (self) และปุ่ม “ฉันพบเห็นเหตุ” (witness) การกดปุ่มเป็นการเลือกบทบาทและเริ่ม flow ในครั้งเดียว ไม่ถามซ้ำหลังพูด
ระบบฟังเมื่อผู้ใช้เริ่มและแอปอยู่เบื้องหน้า ไม่อ้างว่าฟังเสียงปลุกตลอดเวลาหลังปิดแอป
เสียงเป็นช่องทางหลัก พิมพ์/คีย์บอร์ดพิมพ์ด้วยเสียงเป็นทางสำรอง; หากเสียง Home Screen ใช้ไม่ได้ ต้องแก้/ทบทวนวิธีรับเสียงก่อนรับรอง MVP
ถ้าไม่มีข้อความเพราะไมค์ใช้ไม่ได้หรือยังไม่พูด ให้แสดงพิมพ์หรือ “SOS ทันทีโดยไม่มีรายละเอียด” ไม่เริ่มส่งข้อความว่างเอง

### 5.2 ระหว่างนับถอยหลัง

เริ่ม GPS ตั้งแต่กด SOS; เมื่อข้อความพร้อมให้เริ่ม countdown, AI และเตรียมเบอร์ขนานกัน หน้าจอแสดงข้อความ บทบาท ผู้รับ และเบอร์ที่เสนอ พร้อม “ยกเลิก”, “ดำเนินการทันที” และ “โทร”
กฎท้องถิ่นให้ผลเริ่มต้นและเลือกได้เฉพาะ agencyId ในรายการที่ตรวจสอบแล้ว AI ที่ผ่าน schema อาจปรับประเภท/สรุปได้ก่อน deadline ไม่สร้างเบอร์โทรเอง
ไม่บังคับตอบคำถาม AI ไม่บังคับตรวจสรุปหรือกดส่งครอบครัวแยก
เมื่อ AI ช้า/โควต้าหมด/ผลผิดรูป ให้ส่ง originalText กับผลกฎที่ใช้ได้และระบุ analysisSource; ถ้าไม่ทราบประเภทให้ใช้ unknown และแสดงรายชื่อโทรด่วนที่ตรวจสอบแล้ว
ปุ่มดำเนินการทันทีข้ามเวลาที่เหลือ ใช้ข้อมูลที่มี ไม่รอ AI/GPS
เมื่อยกเลิกก่อนเริ่มส่ง request ต้องไม่มี event หรือ Push; timer กับปุ่มใช้ state transition เดียวป้องกันการส่งซ้ำ

### 5.3 เมื่อครบเวลา

client ส่ง requestId เดิมหนึ่งครั้งไป API; server ตรวจสิทธิ์แล้วบันทึกเหตุและงานแจ้งเตือนลงฐานข้อมูลแบบ atomic ก่อนตอบว่ารับงานแล้ว
server อ่านสมาชิก/การตั้งค่าผู้รับเอง ไม่เชื่อ recipients จาก client การส่ง Push ดำเนินต่อที่ server แม้หน้าแอปถูกพักหลังเปลี่ยนไป Phone
client เตรียมการโทรได้โดยไม่รอผล Push; iPhone ต้องให้ผู้ใช้ยืนยันการโทร และ tel link หลัง timer อาจต้องใช้การแตะใหม่ จึงมีปุ่มโทรชัดเจนเสมอ
ถ้า API ยังไม่ตอบ ห้ามปิดกั้นปุ่มโทรและห้ามอ้างว่าแจ้งครอบครัวแล้ว หากผู้ใช้เลือกโทรก่อน server รับงาน อธิบายว่างานแจ้งอาจยังไม่ถูกส่ง
หากไม่มีอินเทอร์เน็ตไม่สามารถส่งเหตุ/Push ได้ เก็บร่างในหน่วยความจำและให้ retry ด้วย requestId เดิม ไม่มี silent auto-send หลังกลับมาออนไลน์ในรุ่นแรก

### 5.4 สลับแอป/ล็อกจอและการยกเลิกหลังส่ง

การนับถอยหลังรุ่นแรกใช้ขณะเปิดแอปเบื้องหน้า หากถูกพักก่อนเริ่ม request ให้ disarm และกลับมาแสดง “ขั้นตอนถูกพัก” ต้องกดเริ่มนับต่อ ไม่ส่งเหตุเก่าเงียบ ๆ เมื่อกลับมา
หาก request ออกไปแล้ว ผลอาจถูกบันทึกแม้ client ไม่ได้รับคำตอบ ให้ตรวจ requestId เดิมเมื่อกลับมา ไม่สร้าง event ใหม่
หลัง server รับงานแล้วใช้ “ยกเลิกเหตุ/จบเหตุ” แทนปุ่มยกเลิก countdown; ข้อความที่ส่งไปแล้วเรียกคืนไม่ได้ แต่รายละเอียดและแจ้งเตือนอัปเดตต้องบอกสถานะใหม่
ไม่อ้างว่า background timer หรือ GPS ติดตามต่อเนื่องได้ทุกกรณี

## 6. ผู้พบเห็นและข้อมูลที่ครอบครัวเห็น

self: “สมาชิกขอความช่วยเหลือ” พร้อมคำพูด สรุปประเภทเหตุ ตำแหน่งผู้แจ้ง เวลา และปุ่มรับทราบ/ติดต่อกลับ
witness: “สมาชิกกำลังแจ้งเหตุที่พบเห็น” พร้อมข้อความว่าการแจ้งนี้ไม่ยืนยันว่าผู้แจ้งได้รับบาดเจ็บ
role มาจากปุ่มที่ผู้ใช้เลือก ไม่ให้ AI เปลี่ยนเอง หากเนื้อหาขัดกับบทบาทให้คง originalText/บทบาทและแสดงความไม่แน่ชัด ไม่หยุด SOS เพื่อซักถาม
ตำแหน่งที่อ่านได้คือ reporter position ทั้งสองโหมด ไม่เรียกเป็นตำแหน่งผู้บาดเจ็บโดยอัตโนมัติ และไม่ใช้โปรไฟล์สุขภาพผู้แจ้งแทนผู้อื่น
ถ้าพิกัดไม่มีหรือความแม่นยำต่ำแสดงตามจริง ไม่แต่งพิกัด ผู้ส่งอัปเดต snapshot เมื่อเปิดเคส active ได้ ไม่เผยแพร่ตำแหน่งใหม่หลังจบเหตุ

Push บน lock screen เป็นข้อความทั่วไป “KinAlert: มีการแจ้งเหตุใหม่ในครอบครัว” ไม่มีสรุปสุขภาพ พิกัด หรือ transcript
แตะแล้วตรวจ session/สิทธิ์ก่อนเปิดรายละเอียด มี inbox ดูย้อนหลังแม้ไม่ได้รับ Push และปุ่มรับทราบที่ส่งผลย้อนถึงผู้แจ้ง

## 7. Push ฝั่งเซิร์ฟเวอร์และสถานะที่ไม่สับสน

event กับ outbox job ต้อง durable ก่อนตอบรับ; ข้อเสนอคือ Firestore transaction/commit แล้ว dispatch ทันทีจาก Worker พร้อม Cron กู้ pending/retry ไม่พึ่ง ctx.waitUntil อย่างเดียว
pilot ต้องพิสูจน์ auth/signing/FCM/Firestore และ Cron บน Free plan ก่อนล็อกวิธีนี้ ไม่มีการเพิ่ม paid queue หรือ upgrade แอบแฝง
จำกัดการลองส่งสูงสุด 3 ครั้งต่ออุปกรณ์ภายใน 5 นาที เริ่มครั้งแรกทันที อีกสองครั้งกำหนด nextAttemptAt อย่างน้อย 60 วินาที ใช้ lease ป้องกัน worker หลายตัวหยิบซ้ำ
ก่อน dispatch ตรวจสมาชิก/registration/สถานะเหตุอีกครั้ง; registration ใช้ไม่ได้ให้เพิกถอนและแสดงเหตุยังอยู่ใน inbox
FCM อาจส่งซ้ำได้ ใช้ incidentId+revision เป็น notification tag/dedup ฝั่งผู้รับ ไม่รับรอง exactly-once Push
ถ้ายกเลิก/จบเหตุ ให้หยุด pending alert เก่าและส่ง status update แยก revision; ข้อความเก่าที่ provider รับแล้วอาจมาถึงช้า จึงเปิดดูสถานะล่าสุดจาก server เสมอ

สถานะแยกกัน:
- stored: server บันทึกเหตุและงานแจ้งแล้ว
- push_pending / push_accepted / push_failed: ผลการส่งคำขอให้ provider ต่ออุปกรณ์ ไม่ใช่หลักฐานว่าเครื่องแสดงแล้ว
- opened: ผู้รับเปิดรายละเอียดจริง
- acknowledged: ผู้รับกดรับทราบจริง พร้อม uid/time
ไม่มี timer ตั้งว่าอ่านแล้ว กำลังช่วย หรือหน่วยงานรับเรื่องแล้ว

## 8. AI และวิธีใช้ฟรี

ใช้โมเดลสำเร็จรูป ไม่ train from scratch แยก speech-to-text ออกจาก AI จัดข้อมูล ไม่ถือว่าไมค์ทำงานแล้วเท่ากับ AI ถูกต้อง
pilot ต้องบันทึก speech engine/เงื่อนไขเครือข่ายและการประมวลผลเสียงของระบบที่ใช้; local_private หมายถึงโมเดลจัดข้อมูล ไม่ได้ยืนยันว่าการถอดเสียงของ iPhone เป็น offline หรืออยู่บนเครื่องทั้งหมด
AiAnalysis = category (vehicle_issue/lost/unsafe/injury_report/other/unknown), summary, requestedHelp, suggestedAgencyIds, uncertainty (boolean)
ห้ามสร้าง GPS/ผู้รับ/สถานะการโทร/เบอร์โทร/ข้อเท็จจริงที่ผู้ใช้ไม่ได้พูด; summary ต้องคงคำว่า “พบเห็น” และความไม่แน่ชัด
ไม่มี missingQuestion ในเส้นทาง SOS และผล AI ที่มาหลังส่งแล้วไม่แก้ข้อความเหตุอัตโนมัติในรุ่นแรก
มี deadline 4,000 ms และผลลัพธ์ตรวจ schema; ระบบส่งเหตุต่อได้ด้วย rules/original แม้ AI ใช้ไม่ได้

| โหมด | ใช้กับอะไร | ข้อจำกัด |
| --- | --- | --- |
| mock | ทดสอบ UI/นับถอยหลังด้วยผลกำหนดไว้ | ไม่อ้างเป็น AI จริง |
| cloud_demo | ตัวอย่างสมมติที่ server allowlist ผ่าน caseId | ไม่ส่ง raw event/GPS/profile/contact ไป Gemini unpaid |
| local_private | โมเดลผ่าน Ollama ในคอมที่ควบคุม หลังวัดทรัพยากร/ความเร็ว | คอมต้องเปิด มี HTTPS gateway ที่ยืนยันตัวตน ไม่เปิด Ollama ตรง |
| fallback | originalText + กฎที่ตรวจสอบแล้ว | ใช้เมื่อไม่มี AI ที่เหมาะกับข้อมูล ไม่ใช่ AI จริง |

provider สำหรับเหตุจริงยังไม่ถูกเลือก ไม่ถือว่าผู้ใช้ยอมรับให้คอมเปิดตลอดเวลา
[ตาราง AI และค่าใช้จ่าย](resq-family-ai-costs.md) มี Groq Free เป็นตัวเลือกประเมินด้วยข้อมูลสมมติ ก่อนใช้ข้อมูลจริงต้องตรวจเงื่อนไข/การตั้งค่าบัญชีและสิ่งที่ส่งออก ไม่สลับ provider/paid อัตโนมัติ
RAG เป็นงานเพิ่มหลัง SOS/Push ผ่าน ไม่อยู่ระหว่าง countdown และตัดออกจาก MVP ได้ก่อนตัดเสียงหรือการทดสอบจริง

## 9. ข้อมูล สิทธิ์ และสัญญาหลัก

users/{uid}: profile และ familyId; ไม่มี demo-user
users/{uid}/devices/{installationId}: registrationType/value, permissionState, updatedAt; ค่าส่ง Push อ่านโดย server เท่านั้น
families/{familyId}: ownerUid; members/{uid}: role(owner/member), joinedAt; familyInvites/{tokenHash}: expiresAt, usedBy (server only)
families/{familyId}/incidents/{incidentId}: senderUid, recipientUids, requestId, reporterRole(self/witness), originalText, summary, category, requestedHelp, agencyIds, analysisSource(ai/rules/original), location?, status(active/resolved/cancelled), revision, createdAt
.../incidents/{incidentId}/acks/{uid}: openedAt?, acknowledgedAt?; .../deliveries/{installationId_revision}: server only state/attempts/providerResult
pushOutbox/{jobId}: server only familyId/incidentId/recipientUid/deviceId/revision/state/nextAttemptAt/leaseUntil/attempts/expiresAt
location = latitude, longitude, accuracyMeters, capturedAt; null คือไม่มีพิกัด ไม่ใช่ (0,0)

API ตรวจ Firebase ID token signature/issuer/audience/expiry และสมาชิกทุกครั้ง ไม่ใช้ CORS หรือ decode-only เป็น auth
service account และ AI keys อยู่ server secrets เท่านั้น server ที่ข้าม rules ต้องตรวจสิทธิ์เองพร้อม API tests แยกจาก rules tests
เหตุอ่านได้เฉพาะ sender หรือ recipientUids ที่ยังเป็นสมาชิกปัจจุบัน สมาชิกใหม่ไม่เห็นเหตุเก่าที่ไม่ได้รับ สมาชิกออกแล้วหมดสิทธิ์ request ใหม่
ผู้รับต้องไม่ใช่ sender; ไม่มีผู้รับให้บันทึกเหตุได้พร้อมสถานะ no_recipients และห้ามแสดงว่าแจ้งครอบครัวแล้ว
ack โดย receiver ที่มีสิทธิ์เท่านั้น; sender เท่านั้น resolve/cancel; เวลา ack ครั้งแรกไม่เปลี่ยนเมื่อ retry
idempotency ใช้ senderUid+requestId พร้อม request digest; retry payload เดิมคืน incidentId เดิม ถ้า requestId เดิมแต่ payload ต่างตอบ 409
ไม่ cache เหตุส่วนตัวใน service worker ไม่ persist Firestore private cache ในรุ่นแรก logout ล้าง state และเพิกถอน registration ของ session; cache เฉพาะ app shell
สิ่งที่ผู้รับเคยเห็นหรือ screenshot ไปแล้วไม่สามารถเรียกคืนได้

## 10. เกณฑ์สำเร็จและขอบเขตทดสอบ

ปรับวิธีทำงานตามคำขอผู้ใช้26ตุลาคม2026: ทำV1ให้ครบflowก่อน แล้วให้ผู้ใช้ตรวจบนiPhoneรวบยอดช่วงท้าย ผู้พัฒนาตรวจอัตโนมัติ/build/integrationระหว่างทำเอง เกณฑ์ด้านล่างยังคงเป็นเกณฑ์รับรองV1 ไม่ใช่ประตูบังคับmanualQAทุกข้อก่อนพัฒนาฟังก์ชันถัดไป และยังไม่ถือว่าข้อที่เลื่อนผ่านแล้ว

- iPhone จริงเปิดจาก Home Screen รับเสียงภาษาไทย อ่าน GPS มี timestamp/accuracy และรับ Push ตอนสลับแอป/ล็อกจอได้ตามผลทดสอบที่บันทึก
- A ส่งด้วยเสียง → countdown → server stored → B ได้ Push → เปิดเหตุ/ตำแหน่ง → กดรับทราบ → A เห็น uid/time โดยไม่กดส่งครอบครัวแยก
- ขั้นต่ำ iPhone+คอมคนละบัญชี ทดสอบ iPhone ทั้งผู้รับและผู้ส่ง และคนละเครือข่ายอย่างน้อยหนึ่งรอบ; ยืม iPhone เพิ่มถ้าทำได้
- ทดสอบยกเลิกก่อนส่ง/หลังส่ง กดซ้ำ network timeout หลัง commit AI เกิน deadline GPS denied ไมค์ denied ไม่มีเน็ต สลับแอปขณะนับถอยหลัง permission off และบัญชีนอกกลุ่ม
- รายงานเวลา end-of-speech→stored, stored→เห็น Push, opened→ack แยกกัน ไม่สัญญาว่า 5 วินาทีเท่ากับครอบครัวได้รับเสมอ
- ทดสอบ Push ขณะ iPhone ล็อกจออย่างน้อย 10 ครั้ง บันทึกถึง/ไม่ถึง/เวลา/Focus; ไม่สรุปว่า emergency-grade จากจำนวนนี้
- การทดสอบสายใช้ mock launcher/เบอร์ทดสอบที่ตกลงกัน ไม่โทรเบอร์ฉุกเฉินจริง
- ประเมิน AI เทียบกฎเดิมด้วยชุดสมมติ 80 เคส (dev 50/test 30) รวม self/witness รายงาน macro-F1, การแต่งข้อมูล, latency และอัตราผ่าน deadline
- ยังไม่รับรองพร้อมใช้งานจริงเมื่อเสียง/Push/สิทธิ์หรือ provider AI สำหรับข้อมูลจริงยังไม่ผ่าน

ไม่รวม SMS, dispatch/GPS ไปหน่วยงานรัฐ, background tracking, ฟังปลุกตลอดเวลา, ตรวจอุบัติเหตุอัตโนมัติ, วินิจฉัย, App Store/Play Store และย้ายข้อมูลเก่า

## 11. หลักฐานและสิ่งที่ยังต้องพิสูจน์

งานเดิม confirmEmergency สร้าง family_alerts แล้วเรียก tryEmergencyCall แต่การเขียน collection ไม่ยืนยันว่า Push ถึงเครื่องจริง ส่วนเลือกหน่วยงานใน flow หลักเดิมเป็นกฎคำสำคัญ ไม่ใช่หลักฐานว่า Gemini ใช้ตัดสินอยู่แล้ว
ยังไม่ทราบ iOS จริง, เสียงใน Home Screen PWA, RAM/GPU, provider AI เหตุจริง และผล Worker Free pilot
การเลือกเทคโนโลยี/ค่าเริ่มต้นด้านบนเป็นข้อเสนอที่ตรวจและแก้ได้จาก pilot ไม่ใช่ผลทดสอบสำเร็จ
การสร้างบัญชี การลงชื่อเข้าใช้และตั้ง recovery ทำโดยผู้ใช้ ไม่เก็บรหัสผ่านในเอกสาร

ผล builder check รอบปรับ Push: ผู้ตรวจอิสระอ่านแบบแล้วรายงาน “nothing important left” ไม่มีคำถามสำคัญที่ต้องตอบก่อนวางแผนเพิ่ม ผลนี้เป็นการตรวจเอกสาร ไม่ใช่ผลทดสอบอุปกรณ์หรือการรับรองระบบจริง

## 12. เอกสารอ้างอิง

- [iPhone Home Screen Push/Focus](https://webkit.org/blog/13878/web-push-for-web-apps-on-ios-and-ipados/)
- [Safari Speech Recognition](https://webkit.org/blog/11648/new-webkit-features-in-safari-14-1/)
- [Apple ยืนยันก่อนโทรผ่าน tel](https://developer.apple.com/library/archive/featuredarticles/iPhoneURLScheme_Reference/PhoneLinks/PhoneLinks.html)
- [FCM Web setup และ service worker](https://firebase.google.com/docs/cloud-messaging/web/get-started)
- [FCM trusted server](https://firebase.google.com/docs/cloud-messaging/server-environment)
- [FCM ไม่มีค่าบริการ](https://firebase.google.com/products/cloud-messaging)
- [Workers Free pricing](https://developers.cloudflare.com/workers/platform/pricing/)
- [Workers Cron Triggers](https://developers.cloudflare.com/workers/configuration/cron-triggers/)
- [Firebase ID token verification](https://firebase.google.com/docs/auth/admin/verify-id-tokens)
- [Gemini unpaid terms](https://ai.google.dev/gemini-api/terms)
- [Ollama local operation](https://docs.ollama.com/faq)
- [Maps URLs](https://developers.google.com/maps/documentation/urls/get-started)
