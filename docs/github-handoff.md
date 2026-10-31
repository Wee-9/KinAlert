# KinAlert บน GitHub

[Repository: Wee-9/KinAlert](https://github.com/Wee-9/KinAlert) — Private, สาขาหลัก main

นำขึ้นตามคำสั่งผู้ใช้วันที่1พฤศจิกายน2026 Initial commit cf34846fc2dc0ae1384078f72bdd7586c438298d รวม127ไฟล์ แอป1.2.0+5 พร้อม source/tests/contracts/evaluation/Firebase rules/CI และคู่มือ ไม่รวมคีย์ของเซิร์ฟเวอร์ caches/build/generated JS หรือโฟลเดอร์โค้ดเก่า

## เปิดบนเครื่องอื่น

เข้าบัญชี GitHub ที่มีสิทธิ์ repository Private แล้วใช้ Git:

```text
git clone https://github.com/Wee-9/KinAlert.git
cd KinAlert
```

ติดตั้ง Node24.22.1 และ Flutter3.47.1 แล้วทำตาม [คู่มือพัฒนา](development.md) ไฟล์ .tools ไม่ได้อยู่ใน Git; บน Windows สคริปต์รองรับเครื่องมือใน PATH หรือพารามิเตอร์ -NodeBin/-FlutterSdk ชุดตรวจปกติไม่ต้องใช้ Firebase service-account หรือ Groq key

app-config.js และ pilot-config.js เป็น public Firebase web configuration สำหรับระบบเดิม ไม่ใช่ private key โครงการนี้เข้าถึงข้อมูลส่วนตัวผ่าน API ที่ตรวจ FirebaseJWT/สมาชิก ไม่ควรนำ server credentials มาใส่ไฟล์เหล่านี้

## การตรวจบน GitHub

[Actions](https://github.com/Wee-9/KinAlert/actions) รันติดตั้งจาก lockfiles, API/browser tests, contracts, rules-only evaluation, Flutter analyze/test/release build แบบไม่มี deploy secrets ไม่เรียก Groqจริง ไม่ส่ง Pushหรือโทรหาอุปกรณ์ผู้ใช้

Run แรก: [41250640058](https://github.com/Wee-9/KinAlert/actions/runs/41250640058) จาก initial commit cf34846 สถานะ **completed / success** บน GitHub Ubuntu ผ่านทั้งการติดตั้งจาก lockfiles, API/browser/contracts/evaluation, Flutter analyze/tests และ release build ตรวจผลจาก GitHub API โดยตรง

commit ส่งมอบถัดจาก initial commit เปลี่ยนเฉพาะ README/todo/เอกสาร ไม่เปลี่ยน source, dependencies หรือ workflow ใช้ [skip ci] สำหรับเอกสารตาม [GitHub Docs](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/skip-workflow-runs) เพื่อไม่เรียก build เดิมซ้ำ ผล CI ข้างต้นรับรองโค้ดชุดเดียวกัน ไม่อ้างว่าเป็น run ของ commit เอกสาร

## ดูแลโค้ดต่อ

ก่อน commit/push ครั้งถัดไป รัน scripts/check.ps1 และตรวจ git diff หลีกเลี่ยง git add . เมื่อยังไม่ตรวจรายการไฟล์ ไม่ใช้ force push โดยไม่จำเป็น .gitignore กัน source เก่าที่ไม่เกี่ยวข้องและข้อมูลลับออกแล้ว; .gitattributes เก็บ PDF/ภาพเป็น binary โดยตรวจ SHA256 ของ PDF ที่ commit ตรงไฟล์อ้างอิง

GitHub repository นี้แยกจากการ deploy เว็บ การ push ไม่เปลี่ยน Worker/Firebase จริงโดยอัตโนมัติ ดู [คู่มือเผยแพร่](deploy-family.md) สำหรับขั้นตอนแยก

การนำขึ้น GitHub ไม่ใช่การรับรอง physical iPhone/iPad/Focus/latency และไม่ได้ลบ6โฟลเดอร์ที่ถูกระบบสิทธิ์ปฏิเสธ ดู [รายการตรวจรับ](v1-acceptance.md) และ [สถานะจัดระเบียบ](cleanup-status.md)
