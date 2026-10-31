# V1 review และหลักฐานก่อนตรวจรับ

26 ตุลาคม2026 — Fresh whole-implementation review หนึ่งรอบ ตาม executing-plans; ไม่ส่ง reviewer ซ้ำ Source เดิมรับช่วงไม่เปลี่ยน SHA256 ของ resq_app/lib/main.dart ยังคงเดิม

## ประเด็นที่พบและแก้

พบ7Important,0Critical,ไม่มีMinorค้าง ทุกประเด็นตรวจซ้ำด้วย regression ที่เห็น fail ก่อนแก้:

1. ผลส่งไม่ทราบแล้วกดยกเลิกทำให้ทิ้งrequestId: ตอนนี้ retry ไม่ใช่ countdown cancellation เก็บคำขอเดิมและลองเพื่อยืนยันreceiptก่อนจบ/ยกเลิกเหตุที่บันทึกแล้ว
2. Logout ระหว่างนับ/ส่งและcallbackเก่า: หยุด SOS ก่อนรอเครือข่าย ทุกผล submit ตรวจgenerationและstateก่อนเปลี่ยนหน้าจอ
3. ร่างofflineยังไม่ถึงserverแต่GPSเก่า: คำขอเดิมยังใช้idempotencyเดิม เซิร์ฟเวอร์ละพิกัดที่เกิน120วินาทีและแจ้งเหตุผล ไม่อ้างว่าพิกัดเก่าเป็นตำแหน่งปัจจุบัน
4. งานPushยุติแต่หน้ารายละเอียดค้างpending: อัปเดตoutboxกับdeliveryในtransactionเดียว หน้าจอแยกรอส่ง/ผู้ให้บริการรับแล้ว/ยุติการส่งเฉพาะrevisionล่าสุด
5. Tokenที่FCMระบุUNREGISTERED: ยุติและถอนเฉพาะtoken/versionที่ยังตรงกับงาน ไม่ลบtokenใหม่ที่หมุนมาแล้ว และไม่ถอนเพราะ429/503หรือpayloadผิด
6. Pollingเมื่อserverล่ม: แยกเวลาattempt ทำbackoff5–60วินาที และไม่pollขณะoffline; bootstrapไม่ถี่กว่า30วินาทีสำหรับautomatic refresh หน้าเหตุยังอ่านสถานะได้ราว5วินาที
7. ส่ง8อุปกรณ์เกิน50subrequestsของFree: จำกัด2งานต่อinvocation และFirestoreไม่เกิน40requests เผื่อส่วนอื่น10requests งานที่เหลือเรียกinvocationใหม่ด้วยsecretฝั่งserverและจำกัดdepth4; Cronกู้เมื่อส่งต่อไม่ได้ ทดสอบ8อุปกรณ์ด้วยtransportจำกัด50 โดยไม่ส่งproviderจริง

## ผลตรวจหลังแก้

- API42/42, browser22/22, Flutter8/8, tsc และ flutter analyze ผ่าน (รวมdeadlineจริง3.8s/429/503และตัวเลือกdemoครบหมวด/บทบาท)
- Release web build ผ่าน; มีwarningSDKเรื่องdeprecatedpwa-strategyและfontfamilyที่ไม่มีการใช้Cupertino ไม่ใช่buildfailure
- ทดสอบlive APIซ้ำ9ข้อด้วยบัญชีFirebaseสมมติ3บัญชี ผ่านและลบบัญชี/เอกสารเฉพาะชุดทดสอบแล้ว ไม่ส่งPushไปอุปกรณ์จริง
- เผยแพร่V1 APIล่าสุด version `599c57ed-7d4b-4058-aab2-5504238e0959` พร้อมGroqserversecret; frontend `3187b5d0-9982-4e87-abf5-4a8c27f6ca1e` ที่URLเดิม ตรวจ8assetsHTTP200และSHA256ตรงbuild
- ตรวจ43publicbuildfilesไม่พบFirebaseprivatekey/dispatchsecret/Groqkey คีย์AIอยู่เฉพาะlocalignoredfileและWorkersecret
- ตรวจหน้าloginจริงในbrowserdesktopและviewport390×844: ภาษาไทย/ฟอร์ม/ปุ่มแสดงครบ ไม่มีconsoleerror ข้อนี้ไม่ใช่การรับรองSafari/iPhoneจริง

## คำตัดสินและข้อจำกัด

- RootGitยังไม่มีHEAD: ทำในโฟลเดอร์แอปใหม่ เก็บbackup+SHA/ledgerแทนcommit/worktree; ต้นทุนคือยังไม่มีcommit-isolation จนตั้งGitสำหรับส่งมอบ
- ใช้JS Firebase bridgeตามpilotแทนFlutterFire: ลดการเปลี่ยนแพลตฟอร์มในรอบweb แต่ต้องตรวจทั้งDart/JSและติดตามFCMtokenAPIที่SDKประกาศdeprecatedก่อนproduction
- APIควบคุมprivate reads/writesแทนclientlisteners และคงrulesdeny-all: ไม่ขอสิทธิ์Console/rulesadminเพิ่ม แต่มีlatencyและreadcostของpolling
- สมาชิก/อุปกรณ์/ackใช้boundedmapsเพื่อtransactionบนfixedpaths: เหมาะกับเพดาน5คน/2เครื่อง การขยายเพดานภายหลังต้องทบทวนschema
- SOScontrollerอยู่JSพร้อมfakeclock แทนไฟล์Dartที่แผนเสนอ: timingอยู่ใกล้speech/visibility แต่ต้องดูแลtestsทั้งbridgeและFlutter
- ใช้liveauthenticatedFirestore403และrealtransactionintegrationแทนติดตั้งJDK/emulatorในรอบนี้เพราะrulesไม่เปลี่ยน: ไม่อ้างemulatorcoverage หากเปลี่ยนrulesต้องเพิ่มemulatorchecks
- GPSเก่าถูกละจากincidentใหม่เมื่อmanualretry เพื่อคงrequestเดิมและไม่ทำให้ติดค้าง: ต้นทุนคือบางเหตุไม่มีmap ต้องบอกผู้รับตามจริง
- boundedself-continuationต้องมีsecretเฉพาะserverหนึ่งตัวและอาจถอยไปรอCronหากเรียกต่อไม่ได้ ไม่มีpaidqueueหรือแพ็กเกจเสียเงิน
- การแสดงPush/Focus/สิทธิ์/โทร/Safariจริง/เปลี่ยนบัญชีเป็นTask9; unit testsและprovideracceptedใช้แทนผลจากอุปกรณ์ไม่ได้
- Cloudflareตัวอย่างแรก22invocations/errors0, CPU P50=4.24ms/P99=14.033ms: ไม่พอรับรองcapacityของFree10ms แม้มีburstflexibility ไม่มีการเปิดPaid ต้องติดตามเมื่อทดสอบจริง
- Groqจริง80เคสครบ: test30accuracy90%,macroF1~0.912,p95~1.325s; validใน4s29/30 ยังสรุปตกหล่น/แนะนำหน่วยงานไม่ครบ SemanticreviewโดยCodexพบ1/78คำตอบที่อาจกล่าวเกินข้อมูลและยังรอคนยืนยัน จึงไม่อ้างfabricationrateที่รับรองแล้ว ดูdocs/evaluation.md เหตุจริงไม่ส่งcloudAIจนมีข้อตกลงใหม่
- ไม่รวมSMS/nativebackground/GitHubpush/productionoperations/retentionpolicyในV1รอบนี้ catalogอ้างแหล่งราชการที่บันทึกในcontracts แต่ไม่รับรองพื้นที่ครอบคลุมบริการจากการreviewcode

หลักฐานละเอียดระหว่างทำอยู่ในignored execution ledger; ชุดตรวจรับผู้ใช้คือ [v1-acceptance.md](v1-acceptance.md)
