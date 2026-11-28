# KindAlert UI refresh

**Goal:** ปรับ UI ทุกหน้าของแอปปัจจุบันให้เป็นชุดเดียวกัน ดูสะอาด ทันสมัย และอ่านภาษาไทยง่าย โดยใช้โลโก้ครอบครัวและโทนขาว–แดงเดิม
**Architecture:** ปรับ shared theme/widgets ก่อน แล้วเก็บรายละเอียดแต่ละ screen; ไม่เปลี่ยน business logic, API, permissions, navigation destinations หรือ SOS timing
**Tech Stack:** Flutter Material 3, bundled Sarabun font assets, PWA เดิม
**Spec:** ผู้ใช้ขอ “ปรับ UI ทุกหน้าให้มันดูดีขึ้น” และยืนยันให้ทำต่อ; ใช้แบรนด์ล่าสุด KindAlert และข้อมูลส่วนตัวหน้าเดียวตามที่ตกลง

## แนวทาง

- แดง #EF1525 คงเดิม; พื้น #F5F7FB, card ขาว, หมึกเข้มและตัวรอง muted; สีเขียว/เหลือง/น้ำเงินคงความหมายเดิม
- ฟอนต์ไทย Sarabun ฝังในแอป ไม่อาศัยฟอนต์ระบบหรือโหลดจาก CDN ขณะใช้งาน; แนบ OFL และบันทึกที่มา
- มุมการ์ด 22–24, ระยะห่าง 8/12/16/24, ปุ่มสูงอย่างน้อย 52, icon target 44, form focus/error สม่ำเสมอ
- SOS ต้องเป็น action หลัก ไม่มี animation/decoration บังการส่งหรือยกเลิก; สถานะต่างกันด้วยข้อความ+ไอคอน ไม่พึ่งสีอย่างเดียว
- โปรไฟล์ยังหน้าเดียวชื่อข้อมูลส่วนตัว; ครอบครัวยังสมาชิก N คน/ความสัมพันธ์ owner-only

## ขอบเขตหน้าจอ

Login/register, SOS home/self/witness/listening/countdown/paused/stored/calls, family/create/join/invite, personal profile/view/edit/contacts, history/inbox/detail/timeline, settings/readiness/AI, nearby map/filter/list/error

## ลำดับและตรวจรับ

1. Theme + fonts + cards/notices/avatars/pills/timeline + app shell
2. ปรับ hero/login/family/history/profile และส่วนหัวของ nearby/settings/AI ให้ใช้ระบบเดียวกัน
3. ใช้ชุด regression เดิม ไม่เขียน tests ที่ยืนยันเพียงสี/ค่าระยะห่าง; ปรับ visual harness ให้ใช้ฟอนต์จริงของแอปและตรวจภาพทุก scene ที่ 390/768 พร้อม large-text tests เดิม
4. check.ps1/analyze/tests/build; reviewer อิสระอ่านเฉพาะการเปลี่ยนหน้าตา/ภาพ QA และหาจุดที่ทำให้ใช้งานยากหรือ layout พัง
5. เผยแพร่ frontend เดิมหลังตรวจผ่าน, ตรวจ root/JS/fonts/assets HTTPS/hash; บันทึก version และข้อจำกัดอุปกรณ์จริง

งานใน checkout ที่มีอยู่ต้องรักษาไว้ โดยเฉพาะ profile/branding/nearby/ml ไม่ reset ไม่สร้างสำรอง source ใหม่ ไม่เปลี่ยน API หรือ commit/push โดยไม่มีคำขอ
