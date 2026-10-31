# สถานะการจัดระเบียบ KinAlert

ผู้ใช้อนุญาตลบสิ่งไม่เกี่ยวข้องโดยไม่สำรอง วันที่1พฤศจิกายน2026 ไม่สร้างbackup/worktree/snapshotใหม่

## ดำเนินการแล้ว

- แอปปัจจุบันย้ายapps/resq→apps/kinalert; workspaceและbuild/checkscriptsใช้pathใหม่
- ถอดDartpilot/bridgeเก่าและbrowserpilotพร้อมtestsเฉพาะpilot
- APIใช้ApiEnvแยกจากhandlerเก่า ถอดpilot endpoints/store/recovery/protocol/testsและconfigpilot; activeAPIใช้wrangler.jsoncเดียว
- เปลี่ยนชื่อแบรนด์,package,manifest,notification,iconsเป็นKinAlert คงinfrastructureIDsและlegacyinstallation/publicconfigที่จำเป็น
- เก็บPDFอ้างอิงของผู้ใช้ไว้docs/ui/KinAlert-UI-Final.pdf ไม่แก้ไฟล์Downloads

## ยังลบไม่ได้เนื่องจากautomatic approval reviewปฏิเสธ

ตรวจabsolute pathภายในD:/ResQและไม่มีreparsepointแล้ว แต่คำสั่งPowerShellลบทั้งโฟลเดอร์ถูกปฏิเสธด้วย“blocked by policy” ไม่มีการพยายามใช้shellอื่นหลบข้อจำกัด:

- resq_app
- web-static
- .local-backups (สำรองเดิม ไม่ใช่สำรองใหม่)
- tools (FirebaseCLIชุดเก่าที่appปัจจุบันไม่เรียก)
- output (ชุดส่งออกแบบเก่า/ซ้ำ)
- docs/ui/final (แบบชื่อResQเดิม)

ส่วนเหล่านี้ยังอยู่บนดิสก์และไม่ถูกใช้โดยbuildปัจจุบัน ต้องให้ผู้ใช้ลบเองหรือเปลี่ยนสิทธิ์เครื่องมือ จึงจะเรียกว่าจัดระเบียบครบตามคำขอได้ ไม่ได้ลบproject/account/ข้อมูลในcloud หรือ .tools/secrets/.git
