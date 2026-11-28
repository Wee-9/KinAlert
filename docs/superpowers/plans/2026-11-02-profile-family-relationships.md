# KindAlert personal profile and family relationships

**Goal:** เพิ่มข้อมูลส่วนตัว/สุขภาพที่ครอบครัวดูได้ แต่เจ้าของข้อมูลแก้ไขเอง และให้เจ้าของกลุ่มกำหนดความสัมพันธ์สมาชิกได้ พร้อมแสดงจำนวนสมาชิกไม่มีตัวหาร
**Architecture:** ข้อมูล profile อยู่ users/{uid}.profile; อ่าน/เขียนผ่าน trusted API เท่านั้น อ่านข้อมูลสมาชิกต้องตรวจสมาชิกทั้งผู้ดูและเป้าหมายทุกครั้ง ความสัมพันธ์อยู่ families/{id}.members.{uid}.relationship แยกจาก role
**Tech Stack:** TypeScript Worker/Firestore, browser bridge, Flutter PWA เดิม
**Spec:** คำขอภาพอ้างอิงและคำตอบผู้ใช้ให้สมาชิกครอบครัวดูข้อมูลสุขภาพได้ 2 พฤศจิกายน 2026

## ขอบเขตและ flow

- ตั้งค่า → หน้าเดียวชื่อ “ข้อมูลส่วนตัว” แบ่งหัวข้อข้อมูลทั่วไป/ข้อมูลสุขภาพ/ผู้ติดต่อฉุกเฉิน ไม่มีแท็บ → แก้ไข → บันทึก/ยกเลิก ตามคำแก้ล่าสุดของผู้ใช้
- ข้อมูล: ชื่อ–นามสกุล ชื่อเล่น เบอร์โทร อีเมลติดต่อ กรุ๊ปเลือด โรคประจำตัว แพ้ยา แพ้อื่นๆ และผู้ติดต่อฉุกเฉินสูงสุด 3 ราย (ชื่อ/โทร/ความสัมพันธ์)
- ครอบครัว → แตะสมาชิก → ดูข้อมูลส่วนตัว/สุขภาพแบบอ่านอย่างเดียว; เจ้าของข้อมูลเท่านั้นมีแก้ไข
- เจ้าของกลุ่มกดกำหนดความสัมพันธ์สมาชิก เช่น แม่/ลูก/พี่ชาย; ไม่เปลี่ยน role/admin
- ป้ายจำนวนเป็น “สมาชิก 2 คน”; เพดาน backend เดิม 5 คนยังคงอยู่
- ไม่แนบข้อมูลสุขภาพใน Push, AI, incident snapshot หรือ bootstrap ทั้งกลุ่ม; ไม่ persist profile ใน localStorage/SW

## งานและการตรวจ

1. API: เพิ่ม PATCH/GET /profile, GET /families/:fid/members/:uid/profile, PATCH /families/:fid/members/:uid พร้อม whitelist/validation; tests บันทึก/ล้าง/สิทธิ์/ออกกลุ่ม/ไม่เปลี่ยน devices/role และ HTTP no-store
2. Bridge: จัด state profile เปิดเอง/สมาชิก/บันทึก/ความสัมพันธ์; ล้างข้อมูลเมื่อออกระบบหรือเปลี่ยนกลุ่ม; payload profile เป็น JSON string ผ่าน AppBridge เดิม
3. Flutter: หน้าดู/แก้ไขที่แยกเป็น profile_screens.dart; หน้าเดียวเลื่อนอ่านทุกหัวข้อ/รายชื่อผู้ติดต่อ; ทางเข้าตั้งค่าและสมาชิก; ความสัมพันธ์ owner-only และจำนวนไม่แสดง /5
4. Tests: RED→GREEN API และ widget tests บันทึก/ยกเลิก/ไม่เปิดแก้สมาชิกอื่น/relationship/count; ตรวจ layout มือถือและแท็บเล็ต
5. check.ps1/build, live API disposable fixtures โดยไม่ใช้ข้อมูลสุขภาพจริง; deploy API แบบ versions คง Cron/secrets และ frontend เดิม ตรวจ HTTPS/hash และบันทึกผล

ค่าเริ่มต้นเก่า: ไม่พบ profile แสดง “ยังไม่ระบุ”; ไม่ตีความช่องแพ้ว่างเป็น “ไม่แพ้”; สมาชิกเก่าไม่มี relationship แสดง “ยังไม่ระบุความสัมพันธ์”
