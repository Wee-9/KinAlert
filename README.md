# KinAlert

แอปแจ้งเหตุถึงครอบครัวด้วยเสียง พิกัด และการตอบรับ รองรับ iPhone/iPad ผ่าน PWA

โค้ดโครงการ: [Wee-9/KinAlert](https://github.com/Wee-9/KinAlert) — Private repository · [วิธี clone และดูแล GitHub](docs/github-handoff.md)

[เปิด KinAlert](https://resq-family-pilot.resq-family-2b2c333a.workers.dev/) · [คู่มือใช้งาน](docs/kinalert-guide.md) · [วิธีพัฒนา](docs/development.md) · [ผลรุ่น1.2ล่าสุด](docs/kinalert-1.2-validation.md) · [งานที่ติดตาม](todo.md)

## โค้ดที่ใช้งาน

- apps/kinalert — Flutter PWA + browser bridge, UI ขาว–แดงตาม [แบบอ้างอิง](docs/ui/KinAlert-UI-Final.pdf)
- services/api — FirebaseJWT, ครอบครัว, คำเชิญ, เหตุ, การรับทราบ และ durable Push
- contracts — รูปแบบข้อมูลและรายการหน่วยงานที่ตรวจแหล่งอ้างอิง
- evaluation — ผลและสคริปต์ประเมิน Groq กับข้อมูลสมมติ
- firebase — deny-all client rules; private reads/writes ผ่าน API
- scripts — enter-dev.ps1, check.ps1, build-app.ps1, verify-v1-live.mjs

เปิด KinAlert.code-workspace เพื่อทำงาน ทดสอบด้วย scripts/check.ps1 ไม่ต้องติดตั้ง Android/Xcode สำหรับ PWA

## ขอบเขตปัจจุบัน

SOS self/witness → พูดหรือพิมพ์ → countdown5วินาที → บันทึกเหตุและแจ้งครอบครัว → เปิดหน้าการโทร → ผู้รับดูเหตุ/พิกัด/รับทราบ → ประวัติ/จบเหตุ

เวอร์ชัน 1.3 เพิ่ม AI สรุปเหตุให้ครอบครัวและแนะนำหน่วยงานหลังนับถอยหลัง โดยส่งต้นฉบับและ GPS ให้ครอบครัวก่อน ไม่รอ AI เปิด/ปิด AI ได้ในตั้งค่า Groq ได้รับเฉพาะข้อความเหตุและบทบาทผู้แจ้ง ไม่แนบพิกัดหรือข้อมูลสมาชิกเป็นฟิลด์เพิ่ม ข้อความที่พูดอาจมีข้อมูลส่วนตัวอยู่แล้ว ดู [การทำงานและข้อจำกัด](docs/family-ai-summary.md) ห้องทดลองเดิมยังใช้ข้อมูลสมมติเท่านั้น [ผลประเมินเดิม](docs/evaluation.md) ไม่ใช่การรับรองฉุกเฉินจริง ไม่มีการติดตามGPS/ฟังเสียงเบื้องหลัง ไม่มีSMS และไม่เปิดบริการเสียเงิน

ชื่อโครงการ/hostnameเดิมเป็นรหัสเชื่อมต่อที่คงไว้เพื่อให้บัญชีและPushเดิมใช้ต่อได้ ไม่ใช่แบรนด์บนหน้าจอ

[สถานะลบไฟล์เก่าและข้อจำกัดสิทธิ์](docs/cleanup-status.md) — มี6โฟลเดอร์เก่าที่ยังลบไม่ได้เพราะautomatic approval reviewปฏิเสธ จึงยังไม่อ้างว่าลบครบ
