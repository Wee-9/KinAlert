# แผนจัดระเบียบ ResQ และเตรียม GitHub
## งานปัจจุบัน — เพิ่มจุด AED ใกล้เคียง (2 พ.ย. 2026)

เป้าหมาย/flow: เพิ่ม AED ในเมนูแผนที่เดิม → GPS ครั้งเดียว → หมุดเขียว/ตัวกรอง/ระยะเส้นตรง10กม./เปิดเส้นทาง พร้อมข้อมูลตำแหน่งและการเข้าถึงตามที่แหล่งระบุ ไม่อ้างว่ามีพร้อมใช้หรือเปิด24ชม.เมื่อไม่ทราบ
แหล่งข้อมูล: OpenAEDMap country TH GeoJSON (OSM emergency=defibrillator) ตรวจHTTP200 มี77points; ฟรีและไม่ส่ง GPSผู้ใช้ไปหา provider นี้ ใช้ snapshot ในแอปเช่นประเภทเดิม คง v1/v2 สำหรับแอปเปิดค้าง
ไฟล์/ระบบ: exporter AED ใหม่+tests, catalog v3, browser nearby/Leaflet, Flutter nearby+tests, docs/build/frontend Workerเดิม; ไม่เปลี่ยน API/SOS/AI รักษางาน AI ที่กำลังทำอยู่
ตรวจรับ: AED จากข้อมูลจริงเท่านั้น, ไม่สมมติว่าทุกโรงพยาบาลมีAED, preserve access/opening-hours/description ที่มี, ไม่รวมอุปกรณ์คนละชั้นเพราะพิกัดใกล้, filter/map/list/routeตรง, v1/v2 hashเดิม, mobile/tablet+tests/build+production HTTPS ผ่าน

- [ ] ทำ importer/ข้อมูล AED v3 พร้อม provenance/hash/retrieval date และ tests
- [ ] เพิ่มประเภท AED ใน controller/แผนที่/ตัวกรอง/การ์ด/เส้นทาง พร้อม tests
- [ ] ตรวจข้อมูลจริงและ UI รวม empty/unknown/restricted access/legacy/cancel
- [ ] ตรวจ build/review และเผยแพร่ frontend ที่ไม่รวมงาน AI ที่ยังไม่พร้อม

## งานปัจจุบัน — เพิ่มสถานีดับเพลิงในแผนที่ (2 พ.ย. 2026)

เป้าหมาย: เพิ่มสถานีดับเพลิงใกล้ตำแหน่งผู้ใช้ พร้อมหมุดสีส้ม ตัวกรอง รายการระยะเส้นตรง และปุ่มเปิดเส้นทาง โดยใช้ flow เดิม
Flow/ไฟล์: ทดสอบ RED → ขยาย `scripts/export-nearby-places.py` และ catalog v2 → browser nearby/Leaflet → Flutter nearby screen → ตรวจ real-data/UI/build → เผยแพร่เฉพาะ frontend ที่ผ่านตรวจ
ตรวจรับ: มีข้อมูลดับเพลิงจริงทั้ง point/area, v1 เดิมยังอยู่เพื่อไม่ให้แอปเก่าที่เปิดค้างอ่านข้อมูลใหม่แล้วพัง, กรองหมุดและรายการตรงกัน, เส้นทางตรงแห่งที่เลือก, มือถือ/แท็บเล็ตไม่ล้น; ไม่เปลี่ยน SOS/API/AI และรักษางาน UI/AI ที่กำลังทำใน checkout

- [x] เพิ่ม tests และรองรับสถานีดับเพลิงใน exporter/controller/catalog v2 — Python5/5, nearby15/15; catalog3831 records รวมดับเพลิง299 publication2026-11-02T01:12:34Z; v1 hashเดิม
- [x] เพิ่ม filter/icon/หมุด/ข้อความและปุ่มเส้นทางในหน้าจอเดิม — หมุดส้ม/เปลวไฟ, จำกัด100ต่อประเภทก่อนเลือกมุมมอง100เพื่อไม่ตัดดับเพลิงทิ้ง
- [x] ตรวจข้อมูลจริง/ชุดทดสอบ/ภาพมือถือและแท็บเล็ต/release build — staged browser49/49, Flutter39ผ่าน/optional skip1, analyze clean, buildผ่าน; reviewerไม่มี important/critical; ชุดรวมของ checkout ยังมี expected-red tests ของงานAI แยกรายชื่อใน docs/nearby-map.md
- [x] สรุปและเผยแพร่ frontend โดยไม่รวมการเปลี่ยน AI ที่ยังไม่พร้อม — version454ef243-8372-4287-ae1f-53bb93a841fc จาก frozen frontend baseline4e74; HTTPS/hash22assetsตรง; production-origin QA พบดับเพลิงจริง/หมุด/ตัวกรอง/destinationถูก, Overpass0; ไม่ deploy API

ผลส่งมอบ: เมนูสถานีดับเพลิงบน URL เดิม ใช้ข้อมูลจริงจากชุดประเทศไทย299จุด และคง catalog v1 ให้แอปเก่าที่เปิดค้าง ภาพ/หลักฐาน `.tools/qa/fire-live-phone.png`, `fire-live-tablet.png`, `fire-deployed-verification.json`, `fire-live-browser-result.log`; GPS QA เป็นพิกัดจำลองของเบราว์เซอร์ ไม่อ้างว่าผ่าน iPhoneจริง ต้องให้ผู้ใช้ปิด/เปิดแอปใหม่แล้วลอง

## งานปัจจุบัน — เผยแพร่การถอดห้องทดลอง AI (2 พ.ย. 2026)

เป้าหมาย: นำการ์ดและหน้าห้องทดลอง AI ออกจากเว็บจริงตามคำสั่งผู้ใช้ โดยคง AI วิเคราะห์/สรุปเหตุให้ครอบครัว
ขอบเขต/flow: ตรวจ config และบัญชี → รัน checks/release build → เผยแพร่ frontend `resq-family-pilot` → ตรวจ HTTPS/asset hashes/ข้อความห้องทดลอง → บันทึกผล
ไฟล์/ระบบ: `apps/kinalert/lib/kin_alert_app.dart`, `lib/screens/settings_screens.dart`, UI/visual tests และคู่มือที่แก้แล้ว; build/web, Cloudflare Worker frontend เดิม, `docs/deploy-family.md`, `todo.md`; ไม่เผยแพร่ API หรือเปลี่ยนข้อมูลผู้ใช้
ตรวจรับ: checks/build ผ่าน, deployment สำเร็จ URL เดิม, assets บนเว็บตรง build, source/release ไม่มีหน้าห้องทดลอง และยังมีสวิตช์ AI เหตุจริง

- [x] ตรวจบัญชี/config และ build ที่จะเผยแพร่ — account ตรง config, assets เฉพาะ build/web
- [x] ตรวจ frontend และสร้าง release ใหม่ — browser 47/Flutter 38 ผ่าน, analyze clean, release build exit0; ชุดตรวจรวมพบ API tests ของงาน v4 ค้าง 5 รายการ บันทึกแยกและไม่เผยแพร่ API
- [x] เผยแพร่ frontend ที่ URL เดิม — version `4e74a868-9506-4709-9563-f82384dc617e`
- [x] ตรวจ HTTPS/asset hashes และการถอดห้องทดลอง — 23 assets ตรง SHA256, release ไม่มีข้อความ/ปุ่มห้องทดลอง และมี real-ai-toggle
- [x] บันทึก version ID ผลตรวจและข้อจำกัด — `docs/deploy-family.md`, `.tools/qa/remove-ai-lab-*.log` และ verification JSON

สถานะ: เผยแพร่และตรวจเว็บจริงแล้วที่ URL เดิม; ไม่ deploy API/เปลี่ยนข้อมูลผู้ใช้ ชุดตรวจรวมยังไม่ผ่านเพราะงาน incident-facts v4 แยกต่างหาก (API 46 ผ่าน/5 ไม่ผ่าน); frontend build/browser/widget tests และ production SHA256 ผ่าน งานค้างด้าน v4 อยู่ในรายการเดิมด้านล่าง; ไม่อ้างผลตรวจ iPhone จริงรอบนี้

## งานใหม่ — สรุปข้อเท็จจริงและเปิดหน้าโทรจาก AI (2 พ.ย. 2026)

ตรวจตามคำยืนยันล่าสุด: AIแนะนำหน่วยงานใดต้องเปิดเบอร์นั้นทุกประเภท (fire199/medical1669/police191) ไม่จำกัดตัวอย่างรถชน เป้าหมายตรวจจากAIจริง→ผลบนAPI→หน้าเบอร์และhandoff ไม่ hardcode1669 ขอบเขตเบื้องต้น tests/QA/docs; หากพบfaultจะบันทึกและแก้จุดนั้นก่อนเผยแพร่ รักษางานAEDที่กำลังทำ วิธีรับ: ทดสอบไฟไหม้/บาดเจ็บ/ทำร้ายด้วยข้อความสมมติ ไม่มีFCMหรือโทรจริง และตรวจว่าrecommendationกับหน้าที่เปิดตรงกัน

- [ ] ตรวจAIจริงทั้ง3ประเภทและเพิ่มregressionให้ชัดเจน
- [ ] ตรวจเว็บที่เผยแพร่: AIแนะนำfire→199/medical→1669/police→191 และhandoffครั้งเดียวต่อเหตุ
- [ ] แก้/เผยแพร่เฉพาะเมื่อพบข้อบกพร่อง พร้อมบันทึกผลจริงและข้อจำกัด

เผยแพร่ตามคำยืนยันผู้ใช้: API v4 และ frontendหน้าเบอร์เดียวบน Workersเดิม เป้าหมายใช้ข้อมูลจากAIเดิมและรถชนมีผู้บาดเจ็บเปิด1669จริงบนเว็บ Flow: ตรวจบัญชี/config → ตรึงrelease buildที่ผ่านตรวจเพื่อไม่รวมงานAEDที่กำลังทำ → upload/deployAPIคงsecret/vars/Cron → deployfrontend → HTTPS/hashและsynthetic live flow → อัปเดตผล ไม่โทรฉุกเฉินหรือส่งPushผู้ใช้จริง

- [x] ตรวจrelease/config/accountและตรึงassetsที่ผ่านตรวจ พร้อมmanifest — บัญชีตรง config, frozen release60files; ไม่รวมcatalogAEDv3ที่กำลังทำ และคงv1/v2+fireสถานีเดิม
- [x] เผยแพร่API v4และfrontendเดิมพร้อมversion IDs — API019da3e6-066e-4e5d-a8d1-b3d3fc69b45f rollout100%; frontend4d7db171-8185-4a0d-a66b-20870c29615c rollout100%; ใช้secret4ตัว/vars/Cronเดิม
- [x] ตรวจเว็บจริง/hash/auth guards/AIงานสมมติ และบันทึกข้อจำกัดiPhone — HTTPS/SHA25639publicassetsตรงrelease, auth/internal3guards401; live synthetic APIสร้างเหตุ/AIv4count1+medicalfirst/ack/idempotency/revokeผ่าน5กลุ่มและล้างfixtureแล้ว; productionFlutter browserใช้bridgeจำลองเปิด1669เบอร์เดียว+handoff1ครั้งและย้อนกลับไม่ซ้ำ

เผยแพร่สำเร็จที่ https://resq-family-pilot.resq-family-2b2c333a.workers.dev/ วันที่2พ.ย.2026 ตรวจproduction deployment IDsแล้ว หลักฐาน `.tools/qa/incident-deployed-assets.json`, `incident-deployed-api-live-result.json`, `incident-deployed-browser.json` และภาพ `incident-deployed-phone.png`/`incident-deployed-tablet.png`; API QAไม่ลงทะเบียนFCM/ไม่ส่งPushผู้ใช้จริง/ไม่โทรจริง เก็บquotaหนึ่งattemptตามจริง ไม่รีเซ็ตglobalusage; native iPhone/Safariยังต้องลองบนอุปกรณ์จริง หากbrowserบล็อกauto telให้แตะปุ่ม1669บนหน้าเฉพาะหน่วยงาน

ติดตามแก้จากคำทักของผู้ใช้: หน้าเดิมขึ้น3หน่วยงานไม่ตรงคลิป เป้าหมายใหม่เฉพาะส่วนโทรคือ AI เลือกหน่วยงานหลัก → หน้าเบอร์นั้นโดยตรง เช่นรถชนมีคนเจ็บ→1669 → ส่งต่อหน้ากดโทรหนึ่งครั้ง; ปุ่มเบอร์เดียวเป็นfallback และปุ่มเลือกอื่นเปิดเอง ขอบเขต `kin_alert_app.dart`, `ai_summary_screens.dart`, `sos_screens.dart`, promptจัดลำดับAIเดิม, widgettests/คู่มือ ไม่เปลี่ยนschema/model/Push/GPS

- [x] ทำ regression: เหตุรถชนเปิดเฉพาะ1669และhandoffครั้งเดียว; AIหลายหน่วยงานไม่เปิดหลายเบอร์; pending/ข้อมูลไม่พอ/ผลเก่าไม่โทร; manual fallback/เปลี่ยนหน่วยงาน — RED4→GREEN และเพิ่ม pending-page/race RED→GREEN
- [x] แก้หน้าเฉพาะหน่วยงานและnative-dialer handoffพร้อมguardsเดิม — ไม่แสดง3ปุ่มในหน้าหลังส่ง, เลือกรายการแรกในAIที่ตรงทะเบียน, เปิดtelครั้งเดียวหลังตรวจบัญชี/เหตุ/การยกเลิกซ้ำ; รายการอื่นเปิดเอง
- [x] ตรวจ Flutter/API/analyze/buildและภาพ390/768 อัปเดตผลและข้อจำกัดiPhoneก่อนส่ง — final check exit0 contracts7/API53/browser50/Flutter50, optional skip1, analyze clean, buildสำเร็จ; targeted17+capturesผ่าน; Groqข้อความรถชนจริงแบบสมมติเลือกmedical/count1 803ms; review1Important callback race แก้พร้อมtestแล้ว

ผลแก้หน้าโทรล่าสุด: `.tools/qa/incident-single-phone-final-check.log`, `incident-single-phone-final-ui.log`, `incident-single-phone-provider.json`; ภาพ `incident-390-calls.png` แสดง1669เบอร์เดียว. เทสทั้งหมดใช้bridgeจำลอง ไม่เปิดสายฉุกเฉินจริง; ยังไม่deployและไม่ทดสอบnative handoffบนiPhoneจริง หากbrowserบล็อกasync telให้แตะปุ่มเบอร์เดียวได้. ข้อกำหนดใหม่แทนการเลือก3หน่วยงาน/ไม่เปิดtelจากแบบก่อนหน้า

เป้าหมาย: AI ตัวเดิมสรุปว่าเกิดเหตุอะไร ผู้บาดเจ็บเท่าใด ความเร่งด่วนตามข้อความ พร้อมเปิดหน้าโทรหน่วยงานแนะนำ
ขอบเขต/flow/ไฟล์/เกณฑ์สำเร็จ/วิธีตรวจ: `docs/superpowers/specs/2026-11-02-incident-facts-and-call-design.md`
ข้อเสนอ: เก็บต้นฉบับ ส่งครอบครัวก่อน AI; ผลใหม่มีข้อมูลพร้อมหลักฐาน; ไม่บอกให้แสดงไม่ทราบ; หน้าโทรในแอปเด้งหนึ่งครั้งเฉพาะผู้แจ้งที่ยังอยู่หน้าหลังส่งเหตุ ผู้ใช้กดโทรเอง

- [x] ผู้ใช้ยืนยัน flow แจ้งเหตุเสร็จ → สรุปข้อความ → เด้งหน้าโทร (พร้อมวิดีโออ้างอิง)
- [x] ทำแผนและกรณีทดสอบผลมีโครงสร้าง/จำนวน/ความเร่งด่วน/หลักฐาน/ข้อมูลเก่า — API RED 5 failures → GREEN 18 targeted tests
- [x] ปรับ API prompt/validator/schema/version โดยใช้ Groq โมเดลเดิม — API suite สุดท้าย 53/53 และ typecheck ผ่าน
- [x] ปรับการ์ดสรุปและ flow เปิดหน้าโทร พร้อมป้องกันเด้งซ้ำ/ผลเก่า/ข้ามบัญชี — targeted widget9 ผ่าน รวม late-receipt หลังออกหน้าโทรเอง
- [x] ตรวจ API/contract/browser/Flutter/analyze/build และ layout มือถือ/แท็บเล็ต — final check exit0: contract7/API53/browser50/Flutter48 ผ่าน, optional visual test เดิม skip1, analyze clean, release build สำเร็จ; captureเพิ่ม9ผ่านและตรวจภาพ390/768พร้อมฟอนต์/ไอคอนจริง
- [x] อัปเดตคู่มือ ผลตรวจ งานค้าง และข้อจำกัดก่อนส่งงาน — docs/family-ai-summary.md, docs/family-ai-evaluation.md และแผน; review2Important แก้ด้วย RED→GREEN แล้ว

ผลส่งมอบ: โค้ดและ build พร้อมตาม flow แจ้งเหตุ → AI สรุป → เปิดหน้าโทรหน่วยงานแนะนำ ผู้ใช้กดโทรเอง ใช้ Groq openai/gpt-oss-20b เดิม; smoke จริงข้อความสมมติ4/4ผ่าน validation หลังปรับprompt (0.60–1.08วินาที ไม่ใช่ผลความแม่นยำทางการแพทย์). ผู้ตรวจพบ2Important: suffixปฏิเสธ/คำถาม/เหตุอดีต และการยกเลิกauto-navก่อนreceipt ทั้งคู่ reproduce RED→GREEN แล้ว; เพิ่มป้องกันcount=nullแอบแสดงจำนวนคนมุงดู. หลักฐาน `.tools/qa/incident-final-check.log`, `incident-final-visual.log`, `incident-provider-smoke.json`; รายละเอียดในแผน. ยังไม่deploy/commit/push, ไม่โทรหรือส่งแจ้งเตือนจริง, ยังไม่ได้ทดสอบiPhoneจริง และยังต้องประเมินความถูกต้องเชิงความหมายเพิ่ม รักษางานเดิมด้านล่าง

## งานปัจจุบัน — ตรวจข้อมูลโดยคนเดียว

ผู้ใช้เลือกตรวจคนเดียวแทนข้อเสนอเดิมสองคน เป้าหมาย: กรอก reviewer_1 สี่ช่องและ status single_reviewed → validate → export/train พร้อม provenance คนเดียวตามจริง
ขอบเขต: ML importer/trainer/tests, แบบฟอร์มสำเนาแบบย่อใน .tools และคู่มือภาษาไทย; รักษางานเมนูแผนที่ที่กำลังทำอยู่
ตรวจรับ: single_reviewed ใช้เฉพาะ reviewer_1, ป้าย/quote/uncertainty ยังตรวจครบ; pending ถูกข้าม; dual เดิมยังทำงาน; manifest/report ระบุ protocol/count ตามจริง ไม่อ้าง agreement จากสองคน

- [x] รองรับสถานะ single_reviewed และ provenance ใน importer/trainer
- [x] ตรวจ regression คนเดียว/สองคน/ป้ายไม่ครบ
- [x] เตรียม CSV แบบย่อและคู่มือไทยพร้อมตัวอย่าง
- [x] บันทึกผลจริงและงานที่ยังรอคนตรวจ

ผล: Python suite 29 tests ผ่าน; แบบฟอร์มใน .tools/ml-runs/2026-11-02/single-review เหลือ reviewer_1 สี่ช่อง+status/notes จำนวน144+85แถว ไม่ใส่ป้ายแทนคน; export จริงยัง0accepted/229pending. คู่มือไทย docs/kinalert-single-review-th.md. คนเดียวใช้ single_reviewed, manifest/artifact/report แสดงprotocolตามจริง; รอผู้ใช้กรอกก่อนtrain. งานเมนูแผนที่คงเนื้อหาเดิม

## งานปัจจุบัน — เมนูแผนที่สถานที่ใกล้เคียง (2 พ.ย. 2026)

ติดตามแก้จากภาพ iPhone 02:58: GPS/tiles ใช้ได้ แต่ไม่มีผลค้นหา; ยืนยัน upstream หลักตอบ 502 พร้อมข้อความ workers busy/queue full ไม่ใช่ GPS denied งานรอบนี้: เปรียบเทียบคำขอจริงจาก browser → เลือกเส้นทางข้อมูลที่ใช้งานได้ → test regression/fallback/cancel/cooldown → ตรวจข้อมูลสถานที่สดและ UI → build พร้อมสรุปสถานะก่อนเผยแพร่ ขอบเขตคาดว่า browser nearby controller/tests และข้อความผิดพลาดหน้า Flutter/คู่มือ; หากจำเป็นต้องเพิ่ม backend จะบันทึกขอบเขตเพิ่มก่อนลงมือ

- [x] วินิจฉัยต้นเหตุจาก upstream response จริง — main POST 502 ระบุ capacity เต็ม; alternate GET timeout
- [x] ทดสอบเส้นทางข้อมูลสำรองและเลือกวิธีแก้จากผลจริง — main/Private.coffee/mail.ru ไม่พร้อม; Geofabrik archive/range download สำเร็จ
- [x] สร้าง catalog โรงพยาบาล/ตำรวจประเทศไทยจาก Geofabrik OSM จริงพร้อมวันที่/attribution/สคริปต์อัปเดต — 3,531 records/575,392 bytes; 1,863 hospital + 1,668 police; archive publication 1 พ.ย. 2026; Python 4 tests และ actual export ผ่าน
- [x] แก้และตรวจ regression พร้อมผลค้นหาจริง — catalog ก่อน Overpass เมื่ออยู่ใน coverage; source-date UI, public-only cache, reset/cancel/fallback, cooldown หลัง response; browser 47/Flutter 38 ผ่าน
- [x] สรุป build/สถานะเผยแพร่และข้อจำกัดที่ยังมี — full check exit0, build สำเร็จ; real-data release QA ปทุมธานี 25 แห่ง, Overpass 0 requests, popup/ตำรวจ7จุดตรง; reviewer ไม่พบ important/critical; docs/nearby-map.md
- [x] เผยแพร่ frontend ที่แก้รอบนี้ — ผู้ใช้ยืนยันแล้ว; version 4dbbf7bb-33ef-4567-8029-5a8c337fe765 บน resq-family-pilot URL เดิม; HTTPS/hash 15 assets ตรง build; catalog3531 records; production-origin browser ใช้ข้อมูลจริงและ GPS จำลองปทุมธานี พบ25แห่ง/Overpass0 requests/filter/popupผ่าน; ไม่เปลี่ยน API/SOS/ML
- [ ] ตรวจ iPhone จริงอีกครั้งหลังเผยแพร่ — ต้องให้ผู้ใช้เปิดเวอร์ชันใหม่และกดอ่านตำแหน่งจริง

เป้าหมาย: เพิ่มเมนูแผนที่ตามคำอนุมัติของผู้ใช้ แสดงโรงพยาบาลและสถานีตำรวจใกล้ตำแหน่งปัจจุบัน พร้อมระยะเส้นตรงและปุ่มเปิดเส้นทาง
ขอบเขต: Flutter PWA/browser bridge, Leaflet/OpenStreetMap/Overpass, tests และคู่มือ; ไม่เปลี่ยน SOS/API/ML; ผู้ใช้ยืนยันให้เผยแพร่ frontend รอบแก้ availability แล้ว
Flow: เปิดเมนู → กดใช้ตำแหน่ง → อ่าน GPS ครั้งเดียว → ค้นหารัศมี 10 กม. → แสดงหมุด/รายการเรียงระยะ → กรองประเภท → เปิดเส้นทาง Google Maps
ไฟล์: `apps/kinalert/lib/screens/nearby_screen.dart`, `lib/ui/nearby_map*.dart`, `lib/kin_alert_app.dart`, browser nearby modules/family/build/package, web map assets, tests, `docs/nearby-map.md`; แผน `docs/superpowers/plans/2026-11-02-nearby-map.md`
ตรวจรับ: หมุด/รายการตรงกัน, กรองและระยะถูกต้อง, ลิงก์ปลายทางถูก, รองรับ GPS denied/timeout/offline/no-results, logout ล้างพิกัด, UI มือถือ/แท็บเล็ตไม่ล้น, browser/Flutter tests+analyze+release build ผ่าน

- [x] ทดสอบและพัฒนาการค้นหา/normalize/เรียงระยะ/สถานะผิดพลาด/ยกเลิกงานเก่า — nearby unit 9 cases RED→GREEN รวม cooldown 406/429
- [x] เชื่อม bridge และเมนูแผนที่พร้อมตัวกรอง/ระยะ/เส้นทาง — map UI 6 cases, bridge selected destination/logout ผ่าน
- [x] เพิ่มแผนที่จริงพร้อมหมุด/ตำแหน่ง/attribution และ tile error — release browser โหลด OSM tiles จริง ตรวจ popup/ตัวกรอง/recenter/บังคับ tile error และ retry ผ่าน
- [x] ตรวจชุดทดสอบและ release build พร้อม visual QA — scripts/check.ps1 exit 0: contract 7, API 43, browser 43, Flutter 37 ผ่าน/optional visual test skip 1; analyze clean; build/web สำเร็จ
- [x] ทบทวนโค้ด อัปเดตคู่มือ ผลตรวจและข้อจำกัดก่อนส่งงาน — reviewer ไม่พบ important/critical; docs/nearby-map.md; ภาพมือถือ390×844/แท็บเล็ต768×1024 และ GPS denied ใน .tools/qa
- [x] ยืนยันข้อมูลสถานที่จริงสำหรับประเทศไทย — ใช้ catalog จาก OSM/Geofabrik ที่มี source hashes/date; browser query สำเร็จโดยไม่พึ่ง Overpass; นอก coverage ยังอาจล้มเหลวตามบริการเดิม และไม่อ้างว่าข้อมูลเป็น live opening status

สถานะล่าสุด 2 พ.ย. 2026: availability fix เผยแพร่แล้ว version4dbbf7bb-33ef-4567-8029-5a8c337fe765 และตรวจ HTTPS/hash15assets+production-origin browser ผ่าน ภาพ QA ใช้สถานที่จริงจาก catalog + GPS browser-emulated ที่พิกัดสาธารณะปทุมธานี ไม่ใช่ GPS เครื่องผู้ใช้ งานค้างคือให้ผู้ใช้ตรวจ iPhone จริงและรักษา catalog ให้ใหม่ตามคู่มือ รักษางาน brand/profile/ML ที่ยังไม่ commit; นอกประเทศไทยยังใช้ Overpass ที่อาจไม่พร้อม

## งานปัจจุบัน — เพิ่มสถานการณ์ใหม่ 78 กลุ่มสำหรับผู้ตรวจ

เป้าหมาย: เติมสถานการณ์สมมติใหม่อย่างน้อย 78 กลุ่มที่ไม่ซ้ำใน template เพื่อเพิ่มขนาดชุดจาก 72 เป็นอย่างน้อย 150 scenario groups
ขอบเขต: `.tools/ml-runs/2026-11-02/human-scenario-authoring-template-v0.2.csv`, generator `ml/kinalert/prepare.py` เพื่อไม่ให้เขียนทับข้อความที่กรอกแล้ว, tests, คู่มือและ todo; ใส่เฉพาะ role/ข้อความ/รหัสสถานการณ์ ไม่เติม agency/summary/request labels ให้ผู้ตรวจ
Flow: สำรวจ seed เดิม → ทำ test ป้องกัน template ถูก overwrite → สร้าง 78 ข้อความไทยสมมติครอบคลุมเหตุชัด/หลายหน่วยงาน/ปฏิเสธ/อดีต/สมมติ/ผู้พบเห็น/ไม่ชัด/STT → ตรวจซ้ำ/PII/ช่องป้ายว่าง → สร้าง manifest ใหม่โดยไม่เทรน
ไฟล์/ระบบ: `ml/kinalert/prepare.py`, `ml/tests/test_reviewed_data.py` หรือ test ของ prepare, `.tools/ml-runs/2026-11-02/human-scenario-authoring-template-v0.2.csv`, `docs/kinalert-human-review-workflow.md`, `docs/ml-training-results.md`, `todo.md`; ไม่เปลี่ยน API/Groq/แอป
ตรวจรับ: เติม 85 แถวใหม่ IDs new-001..new-085 (เกินขั้นต่ำ 7); template ทั้งหมด 228 แถว มี incident text 85 แถว/85 กลุ่มใหม่ รวม 157 กลุ่ม; ไม่มีข้อความซ้ำในตัวเองหรือกับ 72 กลุ่มเดิม; agency/summary/request/reviewer fields ว่าง, status `not_started`; prepare ซ้ำแล้วรักษาข้อมูลกรอกไว้; human-reviewed rows ยังคง 0

- [x] เขียนแผนและ test สำหรับการรักษาข้อความที่ผู้ใช้กรอกเมื่อ regenerate
- [x] ปรับ prepare.py ให้ merge/preserve scenario template เดิมและรายงานจำนวน filled/blank แท้จริง
- [x] เติมอย่างน้อย 78 สถานการณ์สมมติที่หลากหลาย โดยไม่เติมป้ายคำตอบ
- [x] ตรวจ uniqueness, coverage, privacy, blanks และ manifest
- [x] รัน Python suite, อัปเดตคู่มือ/todo; ไม่เทรนจนผ่านการตรวจโดยคน

ผลตรวจ 2 พ.ย. 2026: เพิ่ม 85 draft scenarios (43 self/42 witness) ใน new-001..new-085; template 228 ช่อง มีเนื้อหา 85/ว่าง 143; exact normalized text ซ้ำภายใน/กับ 72 seed เดิม = 0; agency/summary/request/reviewer labels ว่าง, status not_started, author_notes ระบุ AI-authored; manifest/report hashes sync และ prepare ซ้ำแล้วข้อความอยู่ครบ. Python suite ผ่าน 25 tests. reviewed-data export ยัง 0 human rows/372 pending; ไม่ train.

## งานปัจจุบัน — ฝึกและประเมินจาก human-reviewed JSONL

เป้าหมาย: ทำให้ข้อมูลที่ผ่าน importer ฝึก routing และตัวคัดใจความ/คำขอได้เป็น artifacts คนละชุด พร้อมรายงานชัดว่าเป็น human-reviewed หรือ fixture
ขอบเขต: เพิ่ม `ml/kinalert/train_reviewed.py`, ปรับ `ml/kinalert/train.py` ให้รับ metadata/artifact prefix โดยคงผลการฝึกสังเคราะห์เดิม, tests, plan/docs; ไม่เรียก Groq ไม่ต่อ API/แอป ไม่ deploy
Flow: โหลด JSONL → ตรวจ human provenance/group split/source spans → ตัดแถว uncertainty=unclear ออกจาก router เท่านั้น → fit routing บน train, threshold validation, test held-out; fit summary/request แยก → export artifacts/report พร้อม checksums/readiness=false
ไฟล์/ระบบ: `ml/kinalert/train.py`, `ml/kinalert/train_reviewed.py`, `ml/kinalert/reviewed_data.py`, `ml/tests/test_reviewed_training.py`, `docs/superpowers/plans/2026-11-02-reviewed-training-plan.md`, `docs/ml-training-results.md`, `todo.md`; ไม่เปลี่ยน app/API/Groq
ตรวจรับ: ปฏิเสธ empty dataset/provenance ผิด/group leak/span ไม่ตรง/ขาด split; unclear ไม่กลายเป็น negative route; output ชื่อ/metadata human-reviewed และแยกจาก synthetic; fixture tests ไม่ถูกใช้ใน run จริง; metrics ต่อ labelและงาน; ไม่มี readiness claim

- [x] เพิ่มการตรวจ dataset JSONL และ trainer entry point แบบ fail-closed
- [x] เพิ่มพารามิเตอร์ artifact version/provenance โดยผลทางเดิมไม่เปลี่ยน
- [x] ทดสอบ empty/malformed/leakage/unclear filtering และชื่อ artifacts ด้วย fixture
- [x] อัปเดต docs/ผลและทดสอบเฉพาะ Python suite ทั้งหมด
- [ ] รันกับ dataset จริงเฉพาะเมื่อมี human-reviewed rows; จนกว่านั้นสรุปเป็น blocker ไม่ train จาก fixture

สถานะ 2 พ.ย. 2026: Python suite ผ่าน 24 tests. `train_reviewed` รับเฉพาะ JSONL ที่ manifest/hash ตรง, provenance เป็น human-reviewed, split/group/span ถูกต้อง; artifacts routing/summary/request แยกชื่อและ metadata. การเรียกกับไฟล์จริงหยุดด้วย `no_human_reviewed_rows` (ตามคาด), ไม่มี output โมเดลและไม่เรียก Groq. blocker: ต้องให้ผู้ตรวจสองคนกรอก CSV ก่อนฝึกจากข้อมูลจริง.

## งานปัจจุบัน — เตรียม pipeline สำหรับโมเดลจากข้อมูลที่คนตรวจ

เป้าหมาย: ทำให้ข้อมูลจาก blind queue และสถานการณ์ที่ผู้ตรวจติดป้ายแล้วแปลงเป็น dataset ฝึก/ประเมินได้อย่างทำซ้ำได้ เป็นขั้นก่อนทดลองแทน Groq
ขอบเขต: เพิ่ม importer/validator และการแบ่ง split แบบ group-level ใน `ml/kinalert/`; เพิ่มเอกสารและการทดสอบเฉพาะ pipeline; ไม่สร้าง human labels, ไม่เทรนจากป้ายสังเคราะห์เป็น human gold, ไม่ต่อ app/API และไม่ deploy
Flow: อ่าน CSV UTF-8 → ตรวจสถานะเห็นพ้อง/ตัดสินแล้วและฟิลด์ JSON → ตรวจ agency/uncertainty/exact quote spans → รวม variants ด้วย scenario group → deterministic grouped split → เขียน JSONL/manifest/report สถิติ
ไฟล์คาดว่าจะกระทบ: `ml/kinalert/reviewed_data.py`, `ml/tests/test_reviewed_data.py`, `ml/README.md`, `docs/kinalert-human-review-workflow.md`, `docs/ml-training-results.md`, `docs/superpowers/plans/2026-11-02-reviewed-data-pipeline.md`, `todo.md`
ตรวจรับ: ยังไม่เริ่มแถวที่ pending/ไม่เห็นพ้อง/needs_domain_review; แถวที่ใช้ต้องผ่าน labels/quote/source/status; ไม่มี scenario group ข้าม split; รายงานแยก human-reviewed ออกจาก synthetic และบอกจำนวน excluded; ใช้ fixture เพื่อทดสอบ importer เท่านั้น ไม่เอา fixture ไป train หรือกล่าวเป็นผลมนุษย์จริง

- [x] เขียนแผน implementation และกรณีทดสอบก่อนลงมือ
- [x] เพิ่มตัวอ่าน CSV แบบ fail-closed และตรวจความเห็นพ้อง/ป้าย/quote spans
- [x] แบ่ง train/validation/test ตาม unique scenario groups แบบ deterministic
- [x] สร้าง exporter JSONL+manifest ที่ระบุ provenance และจำนวนแถวที่ข้าม
- [x] ตรวจด้วย fixtures ชั่วคราวและทบทวนว่าไม่มีข้อมูล fixture ไปปะปน run จริง
- [x] อัปเดตเอกสาร/สถานะ; รอไฟล์ที่มนุษย์กรอกจริงก่อนฝึกและตัดสินเรื่องแทน Groq

ผลตรวจ 2 พฤศจิกายน 2026: `python -m unittest discover -s ml/tests -v` ผ่าน 24 tests. Importer สร้าง output จากไฟล์จริงปัจจุบันได้ 0 human-reviewed rows, 0 groups, ข้าม 372 pending/not_started rows, `replacement_ready=false`; trainer ปฏิเสธ dataset ว่าง. ข้อมูล fixture ใช้เฉพาะ tests ชั่วคราว. ยังไม่ฝึกโมเดล human/ต่อแอป/Groq. ขั้นถัดไปต้องได้ CSV ที่คนสองคนตรวจและ adjudicate แล้วจึง import → train → ตรวจ held-out metrics.

## งานปัจจุบัน — เตรียม blind human review package

เป้าหมาย: ให้ผู้ตรวจติดป้ายข้อมูล KinAlert ได้โดยไม่เห็นป้ายสังเคราะห์เดิม พร้อมแบบฟอร์มเปล่าเพื่อเพิ่มสถานการณ์อิสระถึง 150–300 กลุ่ม
ขอบเขต: ml/kinalert/prepare.py, .tools/ml-runs/2026-11-02 review CSV/manifest, docs/kinalert-human-review-workflow.md และ todo.md; ไม่แก้ชุดข้อมูล/น้ำหนักที่ฝึก ไม่สร้าง human label แทนผู้ใช้ ไม่ต่อแอป/Groq
Flow: เลือก 2 รูปแบบต่อกลุ่มเดิม → ซ่อน split/ป้าย provisional → ทำ reviewer fields ว่าง → เพิ่ม authoring template 228 rows → ตรวจ count/blank fields/links → อัปเดต manifest/report/คู่มือ
เกณฑ์สำเร็จ: blind queue 144 rows/72 unique groups, มี/ไม่มี explicit request อย่างละหนึ่งต่อกลุ่ม; authoring template 228 IDs ไม่ซ้ำและฟิลด์ content/labels ว่าง; เอกสารระบุเติมอย่างน้อย 78 กลุ่มใหม่เพื่อถึง 150 และไม่นับ paraphrase เป็นกลุ่มใหม่

- [x] สร้าง blind queue และ authoring template แบบทำซ้ำได้จาก prepare.py
- [x] เพิ่มคู่มือการตรวจแบบสองผู้ทบทวน/การตัดสินกรณีไม่ชัด/ความเป็นส่วนตัว
- [x] สร้างไฟล์ CSV ใน .tools และอัปเดต dataset manifest/report โดยคงโมเดลเดิม
- [x] ตรวจจำนวน unique group, blanks, provisional-label leakage และเอกสาร/ลิงก์
- [x] อัปเดต todo/แผนพร้อมขั้นถัดไป; ไม่รัน training ซ้ำจนกว่าจะมีป้ายจากมนุษย์

ผลตรวจ 2 พฤศจิกายน 2026: blind queue 144 แถว/72 กลุ่ม ครบสองรูปแบบต่อกลุ่ม ป้าย reviewer ว่างและไม่มี split; template 228 ID ไม่ซ้ำ ทุกช่องเนื้อหา/ป้ายว่าง; manifest SHA256 ตรงกับ report และ hashes ของ CSV ตรง. ป้ายที่มนุษย์ตรวจยัง 0; ขั้นถัดไปคือส่ง blind queue ให้ผู้ตรวจสองคนและกรอกสถานการณ์ใหม่อย่างน้อย 78 เคส โดยไม่เปิด provisional reference.

## งานปัจจุบัน 2 พฤศจิกายน 2026 — เตรียมข้อมูลและเริ่มเทรนโมเดลจริง

ผู้ใช้อนุมัติให้ดาวน์โหลดXL-SumThai เตรียมKinAlertdatasetทั้งrouting/summary และเริ่มtrain ทำงานต่อเนื่องให้มากที่สุด เป้าหมายแทนGroqในที่สุด;ผลรอบนี้เป็นresearchprototype ไม่เปิดแทนproductionโดยไม่มีการประเมิน
Flow: ตรวจข้อมูลXL-Sumที่มีในเครื่อง+provenance → validate/splitตามกลุ่ม → fitโมเดลrouting/summary/request → validationเลือกthreshold → heldout evaluation → export/reload/inference → รายงานข้อจำกัด
ไฟล์/ระบบ: ml/ใหม่, docs/labelguide/modelcards/reports, .tools/datasetsสำหรับrawXL-Sumและcache, todo.md; ไม่เปลี่ยนแอปที่deployหรือดึงเหตุจริง
ตรวจรับ: trainทำจริงและรันซ้ำได้, ไม่มีgroup/exactduplicateleakage, originalspanตรง, modelreloadตรง, รายงานsynthetic/humanreviewpendingตามจริง, แยกข้อที่ทำไม่ได้จากข้อที่ผ่าน
สถานะเริ่มต้นที่ตรวจพบ: ไฟล์XL-Sum Thai JSONL อยู่ในเครื่องแล้ว;จำนวน train/validation/test ตรง 6616/826/826, schema และBBC Thai URLs ผ่าน, ไม่พบ ID ซ้ำ, เก็บ hash แยกไฟล์แล้ว ไม่มี tarball ต้นฉบับให้เทียบ checksum จึงระบุข้อจำกัด provenance ไว้;ใช้ CPU/NumPy ที่ติดตั้งอยู่ ไม่พยายามข้ามข้อจำกัดเครือข่าย

- [x] Task1 ตรวจไฟล์XL-Sum ที่มีอยู่แบบ streaming;จำนวน/schema/source URL/ID/hash บันทึกแล้ว โดยยังไม่มี upstream tarball checksum
- [x] Task2 สร้างและvalidateKinAlertsyntheticdatasetพร้อมsummary/requestspansและgroupedsplits;ป้ายรอคนตรวจ
- [x] Task3 ฝึกโมเดลroutingและextractive summary/requestจริงบนCPUพร้อมvalidation/heldoutและbaseline
- [x] Task4 export/local inference/artifact-reload smoke/report; TypeScript parity remains pending พร้อมบันทึกผลและข้อจำกัด

แผนimplementation: docs/superpowers/plans/2026-11-02-local-model-training.md
Final review: single-line speech candidate issue fixed with multi-granularity windows, top-one threshold calibration, inline/line-break metrics, and Thai combining-mark edge handling; fresh review found no critical/important issue. Still not production-ready: 0 human-reviewed examples and TypeScript parity/app integration/device QA remain pending.
ผล 2 พฤศจิกายน 2026: XL-Sum 8268 rows ตรวจ schema/count/source/unique ID และบันทึก file SHA256; KinAlert synthetic v0.2 3456 rows/72 scenario groups with line-break/inline pairs + review queue 72 กลุ่ม; ฝึก router, family summary selector, family help selector และ XL-Sum weak selector ด้วย CPU/NumPy; artifact ทั้ง 4 โหลดผ่าน checksum และผลเลือก passage เป็น exact source substring; training-report + inference-validation + evaluation-predictions 2170 rows บันทึกไว้ใน `.tools/ml-runs/2026-11-02/`, สรุปเอกสาร `docs/ml-training-results.md`. ข้อจำกัด: human-reviewed rows 0, metrics ยังสังเคราะห์/weak labels, archive checksum ไม่ยืนยัน, ยังไม่ integrate หรือแทน Groq.

## แผนเสนอ 2 พฤศจิกายน 2026 — เทรนโมเดลและนำมาใช้

คำขอ: วางแผน/แนะนำขั้นตอนเทรนและนำโมเดลไปใช้ ยังไม่ใช่คำสั่งเริ่มเทรนหรือตัด Groq ออกจากระบบจริง
เป้าหมายที่ผู้ใช้เลือกแล้ว: แทนGroqทั้งเลือกหลายหน่วยงานและสรุปให้ครอบครัวในที่สุด มีtraining/evaluationของทั้งสองงานแยกกัน ไม่ใช้Groqเป็นdependencyในruntimeปลายทาง
ขอบเขตการทำรอบนี้: ตรวจarchitecture/ข้อจำกัดเดิม สเปกเครื่อง/แพ็กเกจแบบอ่านอย่างเดียว และเขียนแผนใน docs/model-training-roadmap.md เท่านั้น ไม่ติดตั้ง/ฝึก/ดึงเหตุจริง/แก้แอป/deploy
Flowที่เสนอ: นิยามป้าย → pilotdataset/ตรวจคน → แยกscenario groups → train/validation → blindtest → export/parity → serverjobแยกจากreceipt → iPhone/iPadQA → rolloutมีflag
ระบบที่คาดว่าจะกระทบเมื่อเริ่มจริง: ml/routingใหม่, APIanalysis/provider metadata/jobs, browser/Flutter/cards/contracts, tests/evaluation/docs; คงต้นฉบับ/GPS/สิทธิ์/การส่งPushและปุ่มโทรเดิม
ตรวจรับแผน: แยกclassifierกับsummarizerชัด, ไม่อ้างtrainแล้ว, มีanti-leakage/metrics/parity/hostinggate/physicalQA และแยกค่าโมเดลจากโควต้าhosting/Groq

- [x] ตรวจเครื่อง: Ryzen7 7435HS, RAMประมาณ16GB, RTX2050; Python3.12.14 bundledมีNumPy/pandas ยังไม่พบsklearn/torch/matplotlib/pytestในinterpreterนี้ ไม่รับรองGPU/CUDA/VRAM
- [x] เขียนข้อเสนอ A: เทรนroutingก่อนและคงGroqสรุป; B: ต่อโมเดลเลือกใจความเพื่อลดการพึ่งGroq; C: fine-tuneThaiTransformerเมื่อbaselineยังไม่พอ พร้อมขั้นตอน6–8สัปดาห์และหลักฐานวิชา
- [x] ผู้ใช้เลือกB: ต้องการแทนGroqทั้งroutingและsummaryในที่สุด ปรับแผนและown-onlyacceptanceแล้ว;ยังไม่เริ่มimplementation
- [x] ค้นdatasetเพื่อย่นเวลา: ตรวจแหล่งผู้เผยแพร่XL-SumThai/ThaiSum/HumAID/ThaiLLM med-app พร้อมภาษา/ป้าย/สิทธิ์/ข้อจำกัด บันทึกdocs/dataset-shortlist.md;ยังไม่downloadข้อมูลเต็มหรือเทรน เสนอฐานสรุปหนึ่งแหล่ง+KinAlertpilotที่คนตรวจ ไม่อ้างว่าพบdatasetไทยตรงทั้งสองงานพร้อมใช้
- [ ] ตรึงlabelguide/นโยบายหลายหน่วยงาน และป้ายช่วงใจความ/คำขอพร้อมเกณฑ์ประเมินแยกสองงาน
- [ ] สร้างpilot150–300ตัวอย่างที่คนตรวจ; ขยายข้อมูล/แบ่งกลุ่มTrainValTestโดยไม่รั่ว
- [ ] เริ่มimplementationenvironment/train/evaluate/export/parity/integrationหลังตกลงขอบเขต ยังไม่เริ่มในรอบวางแผนนี้

แผน: docs/model-training-roadmap.md ข้อจำกัดCloudflareFreeCPU10ms/128MBต้องพิสูจน์ก่อนรับรองว่าใส่โมเดลในWorkerเดิมได้ ไม่เพิ่มค่าใช้จ่ายโดยอัตโนมัติ

## งานปัจจุบัน — วิเคราะห์หน่วยงานหลังนับถอยหลังพร้อมแจ้งครอบครัว

คำสั่งล่าสุด: ให้AIวิเคราะห์และสรุปให้ครอบครัวด้วย จึงเปลี่ยนจากผลโทรชั่วคราวฝั่งผู้แจ้งเป็นผลAIแยกที่เซิร์ฟเวอร์บันทึกให้สมาชิกที่มีสิทธิ์อ่าน ข้อความเดิม/GPS/frozenpayload/การรับทราบไม่ถูกเขียนทับ ใช้Groqที่อนุญาตไว้ก่อน การเทรนโมเดลเองยังเป็นข้อเสนอไม่อ้างว่าทำแล้ว
แผนที่ใช้ต่อ: docs/superpowers/plans/2026-11-01-family-ai-summary.md (แทนโครงร่างephemeralในparallel-agency-analysis) Flow: บันทึกเหตุ+outboxทันที →ส่งPushและเรียกงานAIคนละinvocation →ครอบครัวอ่านต้นฉบับได้ทันที/สรุปอัปเดตเมื่อพร้อม;มีdurableAIjob/lease/quota/expiryเพื่อไม่ค้างกำลังสรุปตลอด

ข้อมูลเพิ่มจากผู้ใช้: ต้องการพิจารณาเทรนโมเดลเองแทนGroq และส่งภาพเกณฑ์อาจารย์(Demo,Design/Training,ProcessReview,TestingResults)แล้ว บันทึกเทียบเกณฑ์ใน docs/assessment-alignment.md การเลือกเปลี่ยนproviderยังเป็นคำถามรอคำตอบ ไม่ตีความภาพว่าอนุมัติเทรน/ใช้ข้อมูลจริงเพิ่มเติม;flowแจ้งครอบครัวขนานกับตัววิเคราะห์ยังคงเดิม

ผู้ใช้สั่งให้ทำงานคล้ายโค้ดเดิม: พูด/พิมพ์เหตุ → นับถอยหลังครบ → วิเคราะห์หน่วยงานที่ควรโทร พร้อมแจ้งครอบครัว และยืนยันผ่านคำถามให้ส่งข้อความเหตุจริง+บทบาทไป Groq Free แล้ว ไม่แนบGPS/รายชื่อให้Groq
เป้าหมาย: ส่งข้อความเดิม+GPSเข้าระบบครอบครัวทันทีโดยไม่รอAI;คำแนะนำโทรเป็นผลแยกที่อัปเดตบนหน้าผลส่ง/กำลังส่ง/ลองคำขอเดิม ให้โทรจากcatalogเดิมเท่านั้น
Flow: เก็บข้อความ/บทบาท/GPS →5sหรือส่งทันที →สองงานขนาน: durableincident+Push และAIแนะนำหน่วยงาน≤4s →แสดงสถานะแต่ละงานตามจริง/ปุ่มโทรกดยืนยันเอง →รับทราบ/ประวัติเดิม
ไฟล์/ระบบ: browserSOS+bridge, Flutterหน้าส่งเหตุ/โทร/ตั้งค่า, API endpoint AIจริง+โควต้า/featureflag, tests/contracts/docs/CloudflareAPI+frontend และGitHubbranch codex/parallel-agency-analysis
ตรวจรับ: 4999msไม่เรียกAI/ไม่ส่ง;ครบ5000msเรียกทั้งคู่โดยAIไม่กั้นreceipt;retryไม่ส่งAIซ้ำ/ไม่เปลี่ยนfrozenpayload;ยกเลิกไม่ส่งทั้งคู่;lateAI/accountchangeไม่ปน;serverส่งGroqเฉพาะtext/roleและปฏิเสธextras;เบอร์จากcatalogเท่านั้น;fullchecks/build/review/syntheticlivecheckผ่านก่อนdeploy

- [x] Task1 ตรึงแผน/เขียนregressionREDสำหรับparallel/countdown/lateAI/frozenretry
- [x] Task2 APIจริง:validateเฉพาะข้อมูลที่อนุญาต,auth,featureflag,quota/timeout/fallback,ไม่แก้incidentเดิม
- [x] Task3 bridge+SOSส่งขนาน/ตั้งค่าเปิดปิดAI/ข้อมูลไม่ปนข้ามบัญชี
- [x] Task4 UIคำแนะนำโทรบนหน้าหลังนับ พร้อมสถานะAI/ครอบครัวแยกกันและปุ่มโทรคงตำแหน่ง
- [x] Task5 fullchecks102/review3Importantแก้RED→GREEN/Groq12ตัวอย่างพัฒนา/live5checksผ่านและล้างfixture/deployAPI+frontend/9assetshashตรง/CIจริงผ่าน/DraftPR1และคู่มือ

ผลส่งมอบ1.3.0+6: AIคัดใจความจากต้นฉบับให้ครอบครัวและแนะนำหน่วยงานหลังบันทึกเหตุแล้ว ไม่รอAIก่อนแจ้งต้นฉบับ/GPS;สรุปที่เขียนเพิ่มนอกต้นฉบับถูกปฏิเสธเพื่อลดการเติมข้อมูลเอง APIversion54a09c6e-f8c4-413d-9765-6cdac9438e57/frontend31f33789-962c-4dba-ae40-a2bc55231f6a sourcef47342b รายละเอียดdocs/kinalert-1.3-validation.md
ข้อจำกัดคงเหลือ: physical iPhone/iPad QAรุ่นใหม่นี้ยังไม่รับรอง;AIเลือกหน่วยงานไม่ครบในบางกรณีและการคัดข้อความอาจตกบริบท คะแนน12เคสเป็นdevelopmentไม่ใช่heldout;ยังไม่เทรนโมเดลเอง;DraftPRยังไม่merge main;Minorรูปแบบบรรทัดเอกสารเลื่อนไว้ ไม่เปลี่ยน6โฟลเดอร์ที่คำสั่งลบเคยถูกปฏิเสธ

ขอบเขตเดิมที่ถูกเปลี่ยนโดยคำสั่งใหม่นี้: synthetic-onlyยังคงสำหรับห้องทดลองเดิม แต่endpointใหม่อนุญาตข้อความเหตุจริง;AIเริ่มหลังcountdownแทนระหว่างcountdown ไม่อัปเดตเหตุ/frozenpayloadย้อนหลัง ไม่โทรหรือแจ้งเหตุจริงแทนผู้ใช้ระหว่างพัฒนา

## งานปัจจุบัน — นำ KinAlert ขึ้น GitHub

ผู้ใช้สั่งนำโค้ดขึ้น GitHub และยืนยันสร้าง repository ใหม่ Wee-9/KinAlert แบบ Private
เป้าหมาย/ขอบเขต: initial commit เฉพาะโครงการ KinAlert ปัจจุบัน พร้อม tests/contracts/CI/คู่มือ ไม่รวม secrets, tool caches, build, source เก่า หรือข้อมูลผู้ใช้จริง ไม่เปลี่ยนระบบที่เผยแพร่
Flow: ตรวจบัญชี/ปลายทาง → คัดไฟล์และตรวจembeddedGit/secrets → commitในเครื่อง → สร้างprivate repositoryและpush → ตรวจremotecommit/visibility/CI
ไฟล์/ระบบ: .gitignore, todo/คู่มือGitHub, root Git/index/history, GitHub repositoryและActions; ไม่ลบโฟลเดอร์เก่าที่ถูกปฏิเสธ ไม่สร้างbackup/worktreeใหม่
ตรวจรับ: repositoryเป็นPrivateและownerตรงที่ผู้ใช้เลือก; commitบนremoteตรงlocal; ไฟล์สำคัญครบโดยไม่มีcredential/legacy/generated output; CIมีผลจริงหรือรายงานสิ่งที่ขวางตามจริง

- [x] ตรวจบัญชีGit Credential ManagerตรงWee-9;สร้างPrivate repositoryสำเร็จและตรวจowner/visibilityแล้ว
- [x] จัดignore/allowlist ตรวจ127ไฟล์ประมาณ12.3MB ไม่พบserversecrets/embeddedGit/symlink/ไฟล์เกิน10MiB;ไม่รวมโฟลเดอร์เก่าและgeneratedbundles ตั้งgitattributesให้PDF/ภาพเป็นbinaryเพื่อไม่เปลี่ยนbytesเมื่อclone
- [x] ตรวจsecrets/embeddedGit/ขนาดไฟล์ แล้วสร้างinitialcommit cf34846 จำนวน127ไฟล์;PDFที่commitมีSHA256ตรงไฟล์อ้างอิง
- [x] pushไปPrivate repository Wee-9/KinAlert สาขาmain;remoteSHAตรงlocal cf34846fc2dc0ae1384078f72bdd7586c438298d ไม่มีforcepush
- [x] ตรวจremote/Private/ownerตรง;GitHub Actions run41250640058 completed/success บนUbuntuผ่านติดตั้ง+tests+analyze+releasebuild;คู่มือgithub-handoff.mdครบ
ผลตรวจในเครื่องสำหรับงานนำขึ้นGitHub: enter-devใช้ชุดpinnedและระบุpathเองผ่าน;ปฏิเสธsystemNode22ตามข้อกำหนด24.22.1อย่างถูกต้อง;contract4tests+consistencyผ่าน;git diff --cached --checkไม่มีปัญหาหลังตั้งbinaryattributesและเก็บEOFของgoogle.tsให้เรียบร้อย ไม่เปลี่ยนruntimeของแอป/API
GitHub Actions run41250640058จากinitialcommit cf34846ผ่านแล้ว ตัวเชื่อมต่อGitHubAppยังมองPrivate repoใหม่ไม่เห็น(404);ใช้GitCredentialManagerของWee-9สำหรับcreate/push/ตรวจREST ไม่ขยายสิทธิ์Appหรือเปิดเผยtoken
การส่งมอบท้ายงานเปลี่ยนเฉพาะเอกสาร ใช้[skip ci]ไม่เรียกbuildเดิมซ้ำ โค้ดและworkflowยังเป็นชุดที่CIผ่าน;ไม่มีการdeployแอปใหม่ เปลี่ยนcloudcredentials หรือสร้างbackupในงานนำขึ้นGitHub

## งานต่อ 1 พฤศจิกายน 2026 — KinAlert ความพร้อมและส่งมอบ

ผู้ใช้สั่งพัฒนาแอปให้ดีขึ้นและเสร็จตามแผน ดำเนินการต่อภายใน PWA/แบบ UI/ขอบเขตเดิมโดยไม่เปิดรอบอนุมัติใหม่ ไม่เปิด AI เหตุจริงหรือบริการเสียเงิน
เป้าหมาย: ผู้ใช้รู้ขั้นเตรียมครอบครัว/อุปกรณ์ตามสถานะจริง กรอกข้อมูลผิดแล้วแก้ได้ ไม่ถอนอุปกรณ์โดยพลาด และโครงการมีชุดตรวจส่งมอบที่รันได้โดยไม่มี secrets
Flow: เข้าใช้และตรวจฟอร์ม → สร้าง/เข้าร่วมครอบครัว → เตรียม Push/ไมค์/GPS → SOSเดิม → ติดตามเหตุ active → ดูแลอุปกรณ์
ระบบที่กระทบ: apps/kinalert browser+Flutter/tests, scripts/check, .github/workflows, docs/คู่มือตรวจรับ; ไม่เปลี่ยน API schema/ข้อมูลครอบครัว/hostname
วิธีตรวจรับ: regression RED→GREEN ของ permission/device/form/error/session, responsive/large text, fullcheck+releasebuild, CI smokeในเครื่อง, freshreviewหนึ่งรอบ และเผยแพร่ลิงก์เดิม

- [x] Task1 สถานะสิทธิ์แจ้งเตือนจริง/อุปกรณ์นี้/เวลาซิงก์สำเร็จ; browser regressionผ่านและไม่ขอpermissionเอง
- [x] Task2 ฟอร์มและข้อผิดพลาดภาษาไทย/ผลคัดลอกคำเชิญ/ยืนยันถอนอุปกรณ์;6usabilitytests RED→GREEN
- [x] Task3 ทางลัดเตรียมความพร้อมและเหตุactiveจากข้อมูลจริง โดยไม่ขวาง SOS/โทร;ภาพ34fixtureที่390/768ผ่าน
- [x] Task4 CI แบบไม่ใช้ secrets และคู่มือส่งมอบ/ตรวจรับ KinAlert;79tests+analyze/buildผ่าน, YAML parseผ่าน, pinnedSDKtagตรงเครื่อง, npmciสำเร็จ ไม่ใช่ผลrunบนGitHub
- [x] Task5 ตรวจครบ/reviewพบ3Importantและแก้RED→GREENครบ;82tests+tsc/analyze/releasebuildผ่าน;deployและตรวจ9assets/SHA256/เว็บจริง390/768เรียบร้อย

ยังติดข้อจำกัดเดิม: ลบ6โฟลเดอร์ถูกautomatic approval reviewปฏิเสธ ห้ามหลบด้วยshellอื่น; physical iPhone/iPad QAและGitHub remoteยังต้องอาศัยผู้ใช้ ไม่ทำเครื่องหมายผ่านแทน
แผนย่อย: docs/superpowers/plans/2026-11-01-kinalert-readiness.md
พบระหว่างติดตั้งจากlockfile: npm auditเตือนdependencyเดิม จึงอัปเดตWrangler4.156.0และoverride gRPC1.13.6เฉพาะNode dependency; auditสองpackageเป็น0หลังแก้ รันfullcheck/build/dryrunซ้ำผ่านแล้ว
ส่งมอบรอบ1.2: App1.2.0+5/frontendversion0c8ef954-2793-47f8-a1ae-ff525d2b3a3c,APIเดิมไม่เปลี่ยน;34fixtureภาพและเว็บจริงหน้าเข้าใช้/validationผ่าน ไม่เรียกGroqหรือส่งเหตุจริงรอบนี้ รายละเอียดและrulings docs/kinalert-1.2-validation.md;ภาพทดสอบไม่ใช่iPhone/iPadphysicalQA

## งานปัจจุบัน 1 พฤศจิกายน 2026 — KinAlert UI และจัดระเบียบขั้นสุดท้าย

คำสั่งผู้ใช้: ทำUIตาม KinAlert-UI-Final.pdf ให้ครบ ทำต่อจนเสร็จ เปลี่ยนแบรนด์ ResQ เป็น KinAlert ลบสิ่งไม่เกี่ยวข้องและไม่สำรอง ผู้ใช้รายงานว่าV1ทดสอบผ่านแล้ว; บันทึกเป็นuser-reported acceptance ไม่เติมผลFocus/10trialsที่ไม่ได้ระบุ
เป้าหมาย: แอปเดิมใช้งานต่อด้วยUIขาวแดงครบ12หน้าจอ/4เมนู ข้อมูลสมาชิก/เหตุ/สถานะมาจากระบบจริง คงบัญชี/Push/URLและโครงการFirebaseเดิม
Flow: เข้าใช้/เตรียมครอบครัว → เลือกself/witness → พูด/พิมพ์ → countdown5s → durable incident/Push → โทรที่ผู้ใช้ยืนยัน → เปิดเหตุ/รับทราบ → ติดตาม/จบเหตุ/ประวัติ; AIเหตุจริงยังใช้ข้อความเดิม/กฎสำรอง ห้องทดลองGroqใช้ข้อมูลสมมติ
ขอบเขตไฟล์: apps/kinalert(ย้ายจากapps/resq), services/api shared env+branding, scripts, docs, manifest/icons; ไม่เปลี่ยนproject/account IDs/secret/installation storage keys ไม่ลบข้อมูลบนระบบจริง
ลบหลังตรวจreferences: resq_app,web-static,.local-backups,tools(FirebaseCLIเก่าที่runtimeไม่ใช้), docs/UI/outputsรุ่นซ้ำ, pilot Dart/browser/APIที่ไม่ถูกใช้, native scaffoldที่ไม่ใช่web; ไฟล์จำเป็น .tools และ .gitคงไว้ ไม่สร้างbackupใหม่
เกณฑ์สำเร็จ: UI responsive iPhone+iPadตรงreferenceโดยไม่มีข้อมูลปลอม, auth/role/countdown/cancel/retry/ack/device testsผ่าน, API/browser/Flutter/analyze/buildผ่าน, ตรวจภาพจริง, deployเว็บลิงก์เดิมและตรวจassets; UIที่เปลี่ยนต้องretestบนเครื่องจริง ไม่อ้างuserreportก่อนเปลี่ยนเป็นผลหลังเปลี่ยน

- [x] อ่านPDF2หน้าเป็นภาพและตรึงmapping12หน้าจอ/ข้อจำกัด เก็บแบบอ้างอิงในdocs/ui
- [x] ปรับtestsและเห็นREDก่อนแก้พฤติกรรมUI/navigation/notification route แล้วตรวจGREEN
- [x] เปลี่ยนแบรนด์/จัดโครงสร้างapps/kinalert/theme+หน้าจอจริงครบflow คงบัญชีและinstallation identity
- [ ] ลบของเก่าครบโดยไม่สำรอง — ถอดpilot source/tests/scripts/docsที่ไม่ใช้แล้ว แต่6โฟลเดอร์ยังอยู่เพราะautomatic approval reviewปฏิเสธคำสั่งลบด้วยblocked by policy; ไม่หลบข้อจำกัด ดูdocs/cleanup-status.md
- [x] checksผ่าน63กรณี(API27/browser22/Flutter14)+tsc/analyze/releasebuild; freshreview0Critical/2Important/0Minor และแก้2Importantพร้อมRED→GREENแล้ว
- [x] ตรวจ28ภาพfixtureที่390×844/768×1024และเว็บเผยแพร่จริงdesktop/390/768; deployลิงก์เดิม ตรวจ9assetsตรงSHA256/HTTP200 ไม่มีconsoleerrorในหน้าเข้าใช้ พร้อมคู่มือ

ผลส่งมอบUIวันที่1พฤศจิกายน: frontendversion11040f43-281c-4430-8357-504a83a37a03; liveintegration11checksผ่านและล้างบัญชี/ข้อมูลสมมติแล้ว ตรวจpublicbuild45ไฟล์ไม่พบserversecrets เหตุจริงยังไม่ส่งGroq รายละเอียดdocs/kinalert-ui-validation.md
งานค้าง: ลบ6โฟลเดอร์ที่ถูกปฏิเสธ และretestเฉพาะUI/การโทร/Pushกลับเข้าแอปบนiPhone+iPadจริงหลังเปลี่ยนUI ผล“testผ่านแล้ว”ของผู้ใช้เป็นก่อนUIชุดนี้ ไม่อ้างว่ารับรองphysicalQAชุดใหม่หรือFocus/ความพร้อมใช้งานฉุกเฉินแล้ว

รายละเอียดแผน: docs/superpowers/plans/2026-11-01-kinalert-ui.md

วันที่สำรวจ: 19 ตุลาคม 2026
สถานะ: ผู้ใช้ขอพัฒนาV1ให้ครบflowก่อนแล้วทดสอบบนiPhoneรวบยอด ยืนยันpilotพื้นฐานผ่านพอให้พัฒนาต่อ งานQAอุปกรณ์ที่เหลือย้ายเข้ารอบรับV1 ไม่ทำเครื่องหมายว่าทดสอบผ่านแล้วระหว่างเลื่อน

## วิธีทำงานล่าสุด: ทำ V1 ให้ครบก่อนรวมการทดสอบโดยผู้ใช้

26 ตุลาคม — เริ่ม implementation: สำรอง source47ไฟล์พร้อม SHA256 ที่ .local-backups/v1-start-2026-10-26 แล้ว; baseline API17/17+tsc และ browser10/10 ผ่าน ผู้ใช้เลือก Groq Free ประเมินด้วยข้อมูลสมมติเท่านั้น คีย์ยังไม่พร้อม ไม่ส่งเหตุจริง/GPS/สมาชิกให้ผู้ให้บริการ AI

สถานะล่าสุด V1: API42tests+tsc, browser22tests, Flutter8tests+analyze และrelease buildผ่าน; review7Importantแก้พร้อมregressionRED→GREENแล้ว เว็บV1เผยแพร่ที่URLเดิมและตรวจdesktop/ขนาดมือถือแล้ว LiveAPIทดสอบบัญชีสมมติ/สิทธิ์/transaction/AIจริงและล้างfixtureแล้ว Groq80เคสสมมติครบ: test30ถูก90%,macroF1~0.912,p95~1.325s,validใน4s29/30 ไม่พบ429 เหตุจริงยังใช้ข้อความเดิม/กฎสำรองตามขอบเขตที่อนุญาต ไม่อ้างว่าV1ผ่านiPhoneจริง ดู docs/v1-review.md, docs/evaluation.md และ docs/v1-acceptance.md

คำสั่งผู้ใช้26ตุลาคม2026: พัฒนาให้เป็นเวอร์ชัน1ก่อน แล้วค่อยทดสอบรวบยอด ไม่ขอให้ทดสอบทีละปุ่มระหว่างประกอบflowอีก
เป้าหมาย/ขอบเขต: คงspec ResQ Familyที่ตกลงเดิม ทำTasks2–8ให้เป็นV1สำหรับทดสอบบนPWAเดิมก่อน ผู้พัฒนารันautomated tests/build/integrationเองระหว่างทำ; รวมmanualQAที่ค้างจากTask1กับTask9ไว้ท้ายV1 ไม่ซื้อบริการหรือเพิ่มSMS/native/background tracking
Flow V1: ตั้งบัญชี/ครอบครัว/อุปกรณ์ล่วงหน้า → เลือกตนเองหรือผู้พบเห็น → พูดเหตุพร้อมGPS → countdown5วินาที/AIbudget4วินาที → durable incident+outbox → แจ้งครอบครัวอัตโนมัติ → เตรียมโทร → ผู้รับดูเหตุ/แผนที่/รับทราบ → ประวัติ/จบเหตุ
ไฟล์/ระบบที่จะกระทบเมื่อพัฒนา: apps/resq/lib, browser bridge, services/api, contracts, firebase rules/indexes, evaluation, docs; คงFirebaseใหม่และCloudflareของผู้ใช้ ไม่แตะsourceเดิม
ตรวจรับ: ก่อนส่งชุดV1ให้ผู้ใช้ต้องbuild/checksที่เกี่ยวข้องผ่าน, ชุดsimulationของauth/สมาชิก/ซ้ำ/ยกเลิก/retry/deadlineผ่าน และแสดงว่าแต่ละส่วนใช้AIจริงหรือfallbackตามจริง จากนั้นผู้ใช้ทดสอบสองบัญชี/อุปกรณ์/สิทธิ์/เน็ต/Pushรวบยอด ถ้าพบปัญหาแก้และทดสอบซ้ำส่วนที่กระทบ ไม่เรียกV1พร้อมใช้จริงก่อนตรวจรับ
ข้อมูลที่จำเป็นจากผู้ใช้ยังขอได้เฉพาะเมื่อจำเป็น เช่นaccount/AI providerหรือsecretในเครื่อง ไม่มีการขอรหัสผ่าน/คีย์ในแชต ไม่หยุดพัฒนาอิสระเพื่อขอQAรายปุ่ม

- [x] บันทึกการเปลี่ยนลำดับmanualQAตามคำขอผู้ใช้ โดยคงผลpilotเดิมและงานค้างครบ
- [x] Task2–4 implementation+automated/live API checks: app shell/บัญชี กลุ่มครอบครัว/คำเชิญ อุปกรณ์และการตั้งค่าล่วงหน้า; V1 physical QAยังอยู่Task9
- [x] Task5–7 implementation+automated/live API checks: SOS self/witness เสียง/GPS/countdown/โทร durableแจ้งครอบครัว เปิดเหตุ/รับทราบ/ประวัติ; การส่ง/แสดงจริงบนiPhone V1ยังรอตรวจรวมTask9
- [x] Task8 implementation+evaluationเบื้องต้น: Groqจริงโหมดข้อมูลสมมติ/secretserver/deadline/fallback/80เคส+ผลดิบ; semanticfabricationยังรอคนยืนยันและrealcloudAIยังไม่เปิด ไม่รายงานrulesหรือmockเป็นAIจริง
- [x] V1พร้อมทดสอบรวบยอดในฐานะcandidate: automated checks/build/integrationผ่านและรวบknown limitations/วิธีสร้างบัญชีทดสอบ/ผลAIแล้ว ไม่ใช่รับรองการใช้งานฉุกเฉินจริง
- [ ] Task9+QAที่เลื่อน: ผู้ใช้ตรวจครบflowและกรณีล้มเหลวบนiPhoneแบบรวบยอด แก้แล้วretestเฉพาะที่กระทบ
- [ ] Task10: ส่งมอบV1ที่ผ่านรับรอง พร้อมGitHubเมื่อผู้ใช้ระบุrepository/สิทธิ์และสั่งนำขึ้น

## งานล่าสุด: แก้ลิงก์ pilot เปิดไม่ได้ด้วย URL คงที่

ผู้ใช้ขอเปิดตัวทดสอบอีกครั้งแต่ลิงก์เดิมเข้าไม่ได้ สาเหตุยืนยัน: localhost8790ยังตอบ200 แต่ quick tunnel DNSเป็นENOTFOUND และcloudflaredแจ้งUnauthorized: Tunnel not foundหลังเครือข่ายหลุด
เป้าหมาย/ขอบเขต: เผยแพร่build pilotเดิมเป็นWorkers Static Assetsในบัญชีผู้ใช้ ให้เว็บเปิดโดยไม่พึ่งคอม ปรับAPI exact originให้ตรง URLใหม่ ไม่เพิ่มfeature ไม่เปลี่ยนFirebase/sourceเก่า/แผนเสียเงิน
Flow: ตรวจบัญชี/ชื่อWorker → ตั้งstatic assetsจากapps/resq/build/webเท่านั้น → dry-run/deployเว็บ → ปรับAPI ALLOWED_ORIGINและdeploy versionโดยคงCron → ตรวจHTTPS/assets/config/SW/cache/CORS → ผู้ใช้ติดตั้งHome ScreenและลงทะเบียนPushบนoriginใหม่
ไฟล์/ระบบ: apps/resq/wrangler.jsonc, apps/resq/web/_headersและสำเนาในbuild, services/api/wrangler.jsonc, docs/และtodo; CloudflareสองWorkersในบัญชีเดิม ไม่มีคีย์serverในเว็บ
ตรวจรับ: URLคงที่HTTP200และไฟล์จำเป็นถูกต้องโดยไม่ใช้tunnel, CORSยอมรับเฉพาะoriginใหม่, secrets/Cronเดิมยังอยู่; ผลเสียง/GPS/Pushบนoriginใหม่ต้องให้ผู้ใช้ทดสอบ ไม่ยกผลoriginเก่ามารับรองแทน

- [x] ระบุสาเหตุจากHTTP/DNS/tunnel logsจริง
- [x] ตรวจบัญชีและชื่อเว็บWorkerไม่ชนงานอื่น
- [x] ตั้งstatic hosting/headersและdry-run โดยคงbuild/Firebase/VAPIDเดิม ตรวจpublic build43ไฟล์ไม่มีprivate keyก่อนเผยแพร่
- [x] deployเว็บและปรับAPIoriginใหม่โดยคงsecrets/Cron: frontendversionbc3b3273-e6a4-4527-88b2-c27a076ce1e7; APIversion45810ba0-12b1-46fe-81bf-675459a4126b
- [x] ตรวจHTTP/assets/config/cache/CORSและบันทึกURL/วิธีติดตั้งใหม่ในdocs/open-pilot.md: root+7ไฟล์ตรงbuild, SW/WASM/cacheถูกต้อง; newpreflight204/no-auth401, old/foreign403; Cronเดิมคงอยู่ ปิดlocalserver+tunnelแล้วยังHTTP200
- [x] ผู้ใช้ยืนยันเปิดHome Screen originใหม่/ลงทะเบียนกับเซิร์ฟเวอร์แล้ว ตรวจFirestoreพบregistrationรวม2รายการ ล่าสุด2026-10-26T10:12:36.270Z ไม่พิมพ์token/ID
- [x] ผู้ใช้ยืนยันPushขึ้นครบ3สถานะและแตะกลับได้บนoriginใหม่; serverยืนยัน4งานใหม่accepted attempts1ที่10:15:07–10UTC ใช้ประมาณ48–50วินาที บันทึกuserreportแยกจากprovider ไม่จับคู่แต่ละสถานะกับ4งานที่queuedติดกันอย่างเด็ดขาด
- [x] ผู้ใช้ยืนยันเสียงไทยและGPSใช้ได้ทั้งคู่บนoriginใหม่ ไม่ขอtranscriptหรือพิกัดจริงในแชต
- [ ] ทำmatrixซ้ำ/denied/Focus/logout/network/CPUเพิ่มเติมก่อนจบTask1เต็ม ผลพื้นฐานไม่ใช่10trialreliabilityหรือการรับรองใช้ฉุกเฉิน

## งานปัจจุบัน: Cloudflare Free และการส่ง Push จากเซิร์ฟเวอร์

ผู้ใช้ยังไม่มี Cloudflare และขอวิธีสมัครฟรีพร้อมให้ทำขั้นถัดไป เป้าหมายคือ trusted API ของ pilot ที่บันทึกงานและส่ง Push อัตโนมัติ ไม่ต้องกด Firebase Console ทุกครั้ง
ขอบเขต: ตรวจแพ็กเกจ/CLI/auth status, เตรียมคู่มือและคำสั่งเชื่อมบัญชี/ตรวจ deploy, ตั้งค่าเฉพาะ Worker resq-family-pilot-api กับ Firebase resq-family-dev เมื่อข้อมูลพร้อม ไม่ซื้อโดเมน ไม่เปิด Paid ไม่แตะเว็บเดิม
ผู้ใช้ต้องสมัคร ยืนยันอีเมล ยอมรับเงื่อนไขและอนุญาต OAuth ด้วยตนเอง ไม่มีการขอรหัสผ่าน/token/private key ผ่านแชต
ตรวจรับ: บัญชี Free ของผู้ใช้เชื่อม Wrangler ได้ → vars/credentials/index ของ project ใหม่ครบ → deploy dev Worker → iPhone ลงทะเบียนและได้ Push จาก endpoint พร้อม recovery จริง จึงทำเครื่องหมายผ่าน

- [x] ตรวจเอกสาร Cloudflare ทางการ: สมัครอีเมล/รหัสผ่านและยืนยันอีเมล; Workers Free มี100,000requests/day และ10msCPU/invocation ต้องวัดจริงก่อนรับรอง
- [x] ตรวจ API suite17/17 และ tsc ผ่านในรอบนี้; CLI Wrangler4.152 มี login --browser=false / --device / whoami --json
- [x] ตรวจ Wrangler status: loggedIn=false; เตรียม docs/cloudflare-pilot.md และ scripts/cloudflare-pilot.ps1 สำหรับ Status/Login/DryRun พร้อมตั้ง origin ของ pilot จริง ไม่เปิด API mode ก่อน server พร้อม
- [x] ผู้ใช้ยืนยันว่าสมัคร Cloudflare และยืนยันอีเมลแล้ว; ยังต้องตรวจ plan/account หลัง OAuth
- [x] เชื่อม Wrangler เข้าบัญชีและตรวจ Account ID ของผู้ใช้
  - OAuth callback session9830 หมดเวลารอ authorization code; official device flow session97577 สำเร็จหลังผู้ใช้อนุญาต และ whoami ยืนยัน loggedIn=true มีบัญชีเดียวที่เพิ่งสร้าง
  - ตั้ง account_id จากผลจริงและสร้าง workers.dev subdomain resq-family-2b2c333a สำเร็จ; Workers scripts ยังว่างก่อนตั้งค่า ไม่ใช่การ deploy API
  - Workers account-settings อ่านได้ default_usage_model=standard ซึ่งไม่ยืนยัน Free/Paid; subscriptions API ตอบ403 ภายใต้ scopes ที่จำกัด จึงไม่อ้างว่าตรวจ billing แล้ว ไม่มีการเพิ่ม scopes/เปิด Paid/ซื้อโดเมน
  - ตรวจ syntax helper และ Worker dry-run ผ่านหลังปรับคำสั่ง; hash source เดิม main.dart ยังตรง baseline ไม่มีการ deploy
- [x] ตั้งค่า dev API/server credentials ของ Firebase ใหม่โดยไม่เปิดเผยในแชต
  - deploy TEST_UIDS เฉพาะบัญชีทดสอบแล้ว ผู้ใช้รายงาน login/register สำเร็จและตรวจพบ1registrationจริงของ UID ที่อนุญาต ไม่อ่าน/พิมพ์รหัสผ่านหรือ registration token
  - ผู้ใช้รายงาน region Bangkok และ index Enabled แล้ว ต่อมาตรวจ metadata/query/read-write-delete ออนไลน์ผ่านจริง
  - ผู้ใช้แจ้งว่าวาง JSON แล้ว พบชื่อ .json.json ในโฟลเดอร์ที่ระบุและแก้ชื่อเป็น firebase-service-account.json โดยไม่ทับไฟล์อื่น; ตรวจ type/project/account/token endpoint/RSA format ผ่านโดยไม่พิมพ์ค่าลับ
  - รอบเชื่อม server: ตรวจสิทธิ์ Firestore/query และ FCM validate_only ด้วยบัญชีนี้ → ตรวจ Cloudflare account/Worker เป้าหมาย → deploy dev API แบบ fail closed และตั้ง Worker secrets → ตรวจ auth/origin/allowlist แล้วจึงเปิด API mode; ยังไม่ถือว่า Push/recovery ผ่านจนมีผลจริง
  - ผลออนไลน์ก่อน deploy: service-account OAuth ผ่าน; database metadata ยืนยัน asia-southeast3/FIRESTORE_NATIVE; สร้าง-อ่าน-ลบ diagnostic สมมติผ่านและลบแล้ว; query outbox จริงผ่าน0งาน; FCM validate_only ผ่านโดยไม่ได้ส่งข้อความ
  - บัญชี server ใช้ Cloud Datastore User + Firebase Cloud Messaging API Admin; JSON อยู่ในเครื่องและส่งสองค่าเข้า Worker secrets แล้ว ไม่มีคีย์ใน public config/Git; API mode เปิดใช้งานแล้ว
  - หลังตั้ง UID: Worker dry-run ผ่าน (73.55KiB/gzip16.69KiB) ยังไม่ deploy; ส่งขั้นสร้าง Firestore ให้ผู้ใช้พร้อม Bangkok/Singapore และข้อจำกัด location เปลี่ยนไม่ได้
- [x] deploy dev Worker และตั้งสอง server secrets ในบัญชีที่ตรวจแล้ว; endpoint ปฏิเสธ no-auth401/foreign-origin403/invalid-token401 และรับ preflight204
- [x] iPhone login/registerและรับ Push จาก API/Cron รอบแรก: durable job pending→acceptedในครั้งแรก และผู้ใช้ยืนยันเห็นตอนล็อกจอ/แตะกลับเข้าResQได้
- [x] ตรวจ live retry/expiry/missing-device และ durable retryข้ามdeployment: retry3ครั้งแล้วfailed, expired0attempts, missing-device1attemptแล้วfailed; ลบ3probe jobsและ1synthetic registrationแล้ว ตรวจคง1อุปกรณ์จริง/1jobจริงaccepted
- [ ] ตรวจ CPU metrics, logout/revoke จริง และ matrix อุปกรณ์ที่ยังเหลือ; ยังไม่จบ Task1
  - เปิด API mode ใน source/build โดยคง Firebase/VAPIDเดิม สำรอง Console config ไว้ .tools; HTTPSเสิร์ฟถูกต้อง ผู้ใช้ยืนยันลงทะเบียนกับเซิร์ฟเวอร์แล้ว ตรวจ Firestoreตรง UIDพบ1registration updated2026-10-25T23:18:29.128Z (UTC)
  - Cron tail ยืนยัน3รอบต่อเนื่อง outcome Ok เวลา23:19/20/21UTC หลังเริ่ม propagateแล้ว ส่งขั้นกดส่งทดสอบ1ครั้ง/รอรับงาน/ล็อกจอให้ผู้ใช้ รอทั้ง job accepted และเห็นจริงบนiPhone
  - GraphQL metrics คืนaccounts1แต่ชุดข้อมูลว่าง ไม่ใช่0CPU ยังต้องตรวจ metrics เมื่อมีข้อมูล
  - probeใช้invalid registrationที่ไม่มีผู้รับจริง/ไม่มีdevice/expired แยกจากjobจริงทั้งหมด ระยะพักหลังfailureประมาณ59.8วินาทีก่อนeligibleในCronรอบถัดไป; ช่วงleased pendingไม่นับเป็นbackoffหลังจบงาน
  - deployโค้ดเดิมversion8e2b7419-0823-4141-bacd-c1ca0e331867ที่23:27:14UTC แล้วprobeเดิมจบfailed attempts3ที่23:29:10UTC หลักฐานข้ามdeployment ไม่ใช่การปิดCloudflareทั้งระบบ
  - deployment แรกเจอ compatibility date อนาคตเมื่อเทียบ UTC จึงตั้ง2026-10-25และ deployสำเร็จ ไม่เปลี่ยนวันอ้างอิงผู้ใช้26ตุลาคม; Cron ใหม่อาจใช้เวลา propagateถึง15นาที ต้องรอผลจริงก่อนทดสอบเวลา15–75วินาที

## งานล่าสุด: แสดงข้อความเมื่อเปิด ResQ อยู่

ผลผู้ใช้: Push แสดงบนจอล็อกและขณะใช้แอปอื่น แต่ไม่แสดงขณะเปิด ResQ
สาเหตุที่ตรวจพบ: onMessage อัปเดตข้อความสถานะใน card เท่านั้น ไม่มี UI แจ้งเตือนชัดเจนใน foreground
ขอบเขตแก้: apps/resq/browser/src/browser.mjs และ lib/main.dart พร้อม regression tests/build/test matrix ไม่แก้ background service worker หรือส่งข้อความทดสอบแทนผู้ใช้
ตรวจรับ: callback foreground สร้าง event แต่ละครั้ง → Flutter แสดง MaterialBanner ที่เห็นได้แม้เลื่อนหน้าอยู่ → ปิดได้/ข้อความใหม่แจ้งอีกครั้งได้; ไม่อ้างว่าคนอ่านหรือรับทราบจาก banner

- [x] เขียนและเห็น regression tests ล้มเหลวก่อนแก้: browser ไม่มี sequence และ widget ไม่มี MaterialBanner
- [x] เพิ่ม event sequence และแถบแจ้งเตือนในแอป รุ่น Pilot0.1.1
- [x] รัน browser10/10 และ Flutter3/3, analyzerไม่พบปัญหา และ release buildผ่าน; ตรวจ hash ว่า public config source/build คงเดิม และ main.dart งานเก่ายังตรง baseline
- [x] ผู้ใช้ทดสอบ foreground อีกครั้งบน iPhone แล้วตอบว่า “ขึ้นครับ” หลังคำแนะนำ Pilot0.1.1 บันทึกเป็นผลผู้ใช้ยืนยัน แยกจากผลอัตโนมัติและ background ที่ผ่านแล้ว

## กำลังทำ: Task 1 — capability pilot

ผู้ใช้อนุมัติให้ตรวจเครื่อง ตั้ง Flutter และทำตัวทดสอบตามแผนแล้ว แจ้ง iOS 27.0.1 (ข้อมูลจากผู้ใช้ ยังไม่ได้ตรวจเครื่องจริง) และให้สร้าง Firebase project ใหม่ในบัญชีตนเอง
ขอบเขต: เครื่องมือ Flutter/CLI ที่จำเป็น แอป pilot ใหม่ apps/resq/, API dev services/api/, script และเอกสารผลทดสอบ ไม่แก้ source หรือ Firebase ของงานเดิม ไม่เพิ่ม SMS/paid plan
ตรวจรับ: Flutter version/doctor และ build ได้; มีหน้าเสียงไทย/GPS/Push; HTTPS/Home Screen และผลจริงบน iPhone ต้องแยกจากผลอัตโนมัติบนคอม

- [x] ตรวจ Flutter/Node/พื้นที่ดิสก์และตั้ง PATH/SDK ให้ใช้กับ pilot ได้: Flutter3.47.1/Dart3.13.1 สำหรับแอปใหม่ Node24.22.1 แยกใน .tools และ Firebase CLI15.34.1
- [x] สร้าง pilot พร้อมทดสอบที่จำเป็นและ build บนคอม: ล่าสุด Flutter3/3, browser10/10 และ analyzer/release buildผ่าน; API17/17, tsc และ Worker dry-run ผ่านจากช่วงก่อน (รอบนี้ไม่แก้ API)
- [ ] ตั้ง Firebase dev/Worker Free ในบัญชีผู้ใช้และ HTTPS URL ใหม่
- [ ] ทดสอบเสียง GPS Push และ recovery/matrix บน iPhone ร่วมกับผู้ใช้ให้ครบ: เสียง/GPS/Console Pushสามสถานะผ่านเบื้องต้น; API Pushล็อกจอและlive recovery probesผ่านแล้ว แต่APIอีกสองสถานะ/10ครั้ง/Focus/denied/network/จริงlogoutและCPUยังรอ
- [x] บันทึกผลจริง ข้อจำกัด งานค้าง และตรวจ source เดิมไม่เปลี่ยน: docs/iphone-test-matrix.md, docs/connect-firebase-pilot.md และ hash main.dart ตรง baseline

บัญชี/URL: ผู้ใช้สร้าง Firebase project resq-family-dev / number798972355557 และใส่ public Web config/VAPID แล้ว ตรวจว่าตรงกันทั้ง source/build ใน Console mode; ยังไม่สร้าง server credentials/Cloudflare deployment
HTTPSปัจจุบัน: https://resq-family-pilot.resq-family-2b2c333a.workers.dev/ (Cloudflare Static Assets ไม่ต้องเปิดคอมไว้) ลิงก์trycloudflareเดิมหมดอายุและหยุดserver82094/tunnel24109แล้ว ดูdocs/open-pilot.md
สิ่งที่ติดขัด: browser origin policy ปฏิเสธ Firebase Console และ localhost; แม้ผู้ใช้อนุญาตเปิด Firebase ใหม่ ระบบ saved permission/managed policy ยังบล็อก ห้ามใช้ CLI/alternate surface เพื่อข้ามการปฏิเสธนั้น ผู้ใช้ต้องทำขั้น Console เองหรือแก้ permission ที่ต้นทาง
ขั้นต่อไป: ยืนยันบัญชี Cloudflare Free ของผู้ใช้และเตรียม trusted API/recovery ให้ส่งอัตโนมัติโดยไม่กด Console พร้อมทำ matrix ส่วนที่เหลือ; ไม่ต้องส่ง config/token/private key ในแชต
ข้อจำกัดที่เลือก: ใช้ SDK เดิมกับแอปใหม่อิสระ ไม่รับรอง build แอปเก่า; root ยังไม่มี HEAD/.git เขียนไม่ได้จึงยังไม่ commit/worktree; getToken ใช้เฉพาะ pilot ที่ตรึง SDK ต้องทบทวนก่อน production; Task1 ยังไม่เสร็จจนมี Push/recovery จริง

ledger: .superpowers/sdd/resq-family-plan/progress.md (เป็นบันทึกภายในเครื่อง ไม่ใช่ผลผ่าน Task 1)

## งานปัจจุบัน: ปรับแผน ResQ Family ให้แจ้งครอบครัวผ่านแอป

ข้อสรุปจากผู้ใช้: รุ่นแรกใช้การแจ้งเตือนผ่านแอป ไม่ใช้ SMS; คงพูดเหตุ → นับถอยหลัง → แจ้งครอบครัวพร้อมเหตุ/ตำแหน่งอัตโนมัติ → เตรียมโทร และรองรับผู้พบเห็นเหตุ

ขอบเขตรอบนี้: ปรับ docs/resq-family-design.md, docs/resq-family-plan.md และเอกสารเริ่มงานที่เกี่ยวข้อง พร้อมรายการงานในไฟล์นี้ ไม่แก้ product source ไม่ติดตั้งเครื่องมือ ไม่สร้างบัญชี/deploy/โทร/ส่ง Push จริง

เกณฑ์สำเร็จ: เอกสารหลักตรงกันเรื่องเสียง การส่งอัตโนมัติ Push เท่านั้น บทบาทผู้แจ้ง fallback และ iPhone; มีงานแรกที่ทดสอบเสียง/GPS/Push บนเครื่องจริง มีเครื่องมือ/ไฟล์/วิธีตรวจรับ และไม่มีขั้นตอนบังคับส่งครอบครัวแยกตามแผนเก่า

- [x] ปรับ design และระบุข้อเสนอเริ่มต้นที่ผู้ใช้ยังไม่ได้เลือกเอง: 5 วินาที/AI 4 วินาที/แจ้งทั้ง self และ witness โดยแยกข้อความ
- [x] ปรับแผนงาน 10 Tasks พร้อมสัญญาข้อมูล ลำดับงาน และเกณฑ์ตรวจรับ รวม durable outbox/recovery ก่อนเปลี่ยนไป Phone
- [x] จัด docs/setup-family.md เป็นคู่มือวันแรกและรายการเครื่องมือจำเป็น พร้อมลิงก์จาก README และปรับบริบทเอกสาร AI ให้ตรง countdown
- [x] ตรวจแบบโดยผู้ตรวจอิสระตามทักษะ brainstorming: ผล “nothing important left”; ทำ self-review coverage/interfaces/Review Focus ของแผนแล้ว
- [x] ตรวจเอกสาร 6 ไฟล์ ลิงก์ภายใน 28 รายการ Task 1–10 และค่าหลักข้าม design/plan: ไม่พบ failure; ไม่มี apps/resq หรือ services/api ถูกสร้าง

ผลตรวจ source: SHA-256 ของ resq_app/lib/main.dart ยังเป็น D4B347CDFCA9E4F0D2B36E347F6D0C3E6B9DF6A8D8F6C2549EA0828E4F9FDB32 ตรง baseline; diff ใน repo เดิมยังเป็น .gitignore/README/ไฟล์สำรองที่ย้ายจากรอบจัดระเบียบ ไม่ได้แก้ product source ในรอบนี้ ไม่มีการ run build/ทดสอบแอป เพราะงานนี้ปรับเอกสารเท่านั้น

งานค้างที่ต้องพิสูจน์: iOS จริง, เสียงไทยใน Home Screen, GPS/Push บนเครื่อง, Worker Free กับ durable recovery และ provider AI สำหรับข้อมูลเหตุจริง ยังไม่มีการสร้างบัญชี/project/tokens/deploy ใหม่หรือผูก billing
ลำดับเริ่ม: เปิด docs/setup-family.md → ตรวจ iOS/บัญชี → เลือก SDK และตั้ง Flutter PATH (ชุดที่พบมี Dart 3.13.1 ต่ำกว่างานเดิม ^3.13.2) → ทำ capability pilot ใน Task 1; JDK 21+ ใช้เมื่อเริ่ม emulator และ Ollama รอการเลือก AI

งานถัดไปหลังส่งแผน: Task 1 เป็น pilot บน iPhone จริง ยังไม่ถือว่าเสียงหรือ background Push ผ่านจนมีหลักฐาน ไม่ต้องซื้อ Android หรือเริ่มด้วยระบบ AI เต็มก่อน

## บันทึกประวัติก่อนปรับแผน Push

เนื้อหาตั้งแต่ส่วนนี้ลงไปเก็บเป็นประวัติการหารือ หากขัดกับแผนปัจจุบันให้ยึด design/plan ที่ปรับในรอบล่าสุดและงานปัจจุบันด้านบน

## ข้อกำหนดล่าสุด 26 ตุลาคม 2026: SOS รวดเร็วและบทบาทผู้แจ้ง

ข้อกำหนดที่ผู้ใช้ยืนยัน: คงการพูดเหตุการณ์และนับถอยหลังจากงานเดิม ให้ระบบเลือกเบอร์ช่วยเหลือ และเมื่อครบเวลาให้แจ้งเหตุการณ์พร้อมตำแหน่งถึงครอบครัวใน flow เดียว ไม่ต้องสั่งส่งครอบครัวแยก ต้องรองรับผู้พบเห็นที่ไม่ได้ประสบเหตุเองด้วย ผู้ใช้ถามความเป็นไปได้ของ SMS ยังไม่ได้เลือกผู้ให้บริการหรืออนุมัติค่าใช้จ่าย

ขอบเขตรอบหารือนี้: บันทึกข้อกำหนดและทำเครื่องหมายแผนเดิมที่ต้องปรับ ไม่เปลี่ยน source/ติดตั้งบริการ/ส่ง SMS/โทร/เปิด billing

ข้อเสนอเพื่อหารือ ยังไม่ใช่แบบอนุมัติ:
- เตรียม AI และ GPS ขนานกับการนับถอยหลังประมาณ 5 วินาที มีปุ่มยกเลิกและข้ามเวลารอ; AI ช้าหรือผิดพลาดยังส่งคำพูดเดิมและตำแหน่งที่อ่านได้ โดยไม่แต่งข้อมูล
- ตั้งค่าผู้รับและการแจ้งอัตโนมัติก่อนเกิดเหตุ ไม่บังคับตรวจสรุปหรือถาม AI เพิ่มก่อนส่ง SOS; เลือกเบอร์จากรายการที่ตรวจสอบแล้ว
- เมื่อครบเวลา ส่งเหตุครั้งเดียวให้เซิร์ฟเวอร์รับงานแจ้งครอบครัว และเตรียมขั้นตอนโทรแยกจากผลการส่ง SMS/Push เพื่อไม่ให้การแจ้งเตือนที่ช้าบล็อกการโทร
- SMS อัตโนมัติบน iPhone/PWA ต้องใช้บริการฝั่งเซิร์ฟเวอร์ มีค่าใช้จ่ายและต้องมีอินเทอร์เน็ตจากผู้ส่ง ไม่ใช่ส่งเงียบจากซิม iPhone; iOS แสดงการยืนยันก่อนโทรผ่าน tel link
- แยกผู้ประสบเหตุ/ผู้พบเห็นให้ชัดในเหตุและข้อความถึงครอบครัว พิกัดผู้พบเห็นต้องระบุว่าเป็นตำแหน่งผู้แจ้ง ไม่สมมติว่าเป็นจุดผู้บาดเจ็บ และไม่แนบข้อมูลสุขภาพผู้แจ้งแทนผู้บาดเจ็บ
- ยังต้องเลือกนโยบายแจ้งครอบครัวในโหมดผู้พบเห็น และช่องทาง Push/SMS หรือใช้ร่วมกันตามงบ; ห้ามเรียกส่งสำเร็จว่าอ่านแล้วหรือหน่วยงานรับเรื่องแล้ว

ผลตรวจและงานถัดไป:
- [x] อ่าน flow เดิม confirmEmergency: สร้าง family_alerts ใน Firestore แล้วเรียก tryEmergencyCall ยังไม่ใช่หลักฐานว่า SMS/Push ถึงเครื่องผู้รับจริง
- [x] ตรวจเอกสาร Apple เรื่องยืนยันก่อนโทร และอัตรา/เงื่อนไข SMS ประเทศไทยจาก Twilio; ผู้ให้บริการที่ใช้จริงต้องตรวจใหม่ก่อนผูกบริการ
- [x] ทำหมายเหตุบน design/plan เดิมว่าข้อเสนอพิมพ์และยืนยันส่งแยกต้องปรับตามข้อกำหนดนี้
- [ ] ตกลงนโยบายผู้พบเห็นและช่องทางแจ้งครอบครัว แล้วปรับ design/plan เต็มก่อน implementation
- [ ] เพิ่มการพิสูจน์เสียงภาษาไทยใน Safari และ Home Screen PWA บน iPhone จริงใน pilot แรก พร้อม GPS/Push; ยังไม่รับรองว่าทำงานเมื่อสลับแอปหรือล็อกจอ
- [ ] ทดสอบครบเวลาส่งครั้งเดียว, ยกเลิกก่อนส่ง, AI/GPS ไม่พร้อม, ออฟไลน์, การยืนยันโทรบน iPhone, SMS/Push ถึงเครื่องและรับทราบกลับ โดยไม่โทรหรือส่งไปหน่วยงานจริงระหว่างทดสอบ

แหล่งอ้างอิง: [Apple Phone Links](https://developer.apple.com/library/archive/featuredarticles/iPhoneURLScheme_Reference/PhoneLinks/PhoneLinks.html), [Apple Message UI](https://developer.apple.com/documentation/messageui), [Twilio Thailand pricing](https://www.twilio.com/en-us/sms/pricing/th), [Twilio Thailand delivery guidelines](https://www.twilio.com/en-us/guidelines/th/sms)

## ทิศทางปัจจุบัน: ResQ Family บน iPhone/PWA

ผู้ใช้เลือก ResQ Family และขอแผนละเอียด เครื่องมือ วิธีใช้ AI ฟรี และข้อแตกต่าง Android กับเว็บบนมือถือ
ข้อมูลยืนยันเพิ่ม: ผู้ใช้มี iPhone และไม่มี Android ดังนั้นข้อเสนอ Android เป็นหลักในบันทึกก่อนหน้าถูกแทนด้วย PWA บน iPhone เป็นเป้าหมายแรก
รอบนี้แก้เฉพาะเอกสารออกแบบ แผน และการติดตามงาน ไม่ติดตั้งเครื่องมือ ไม่สร้างบัญชี/project ไม่เปลี่ยน source หรือ deploy

- [x] ตรวจเงื่อนไข iPhone Home Screen/Web Push และข้อกำหนดบริการใช้ฟรีจากเอกสารผู้ให้บริการ
- [x] จัดทำ docs/resq-family-design.md: ขอบเขต เป้าหมาย สถาปัตยกรรม ข้อมูล สิทธิ์ และข้อจำกัดของ PWA/AI
- [x] จัดทำ docs/resq-family-plan.md: เครื่องมือ ลำดับงาน ไฟล์ที่กระทบ วิธีทดสอบ และเกณฑ์ตรวจรับ
- [x] ตรวจแผนด้วยมุมมองผู้ลงมือทำและตรวจเอกสารก่อนส่งผู้ใช้: builder check เหลือคำถามเรื่อง AI เมื่อคอมปิด; ตรวจลิงก์ภายใน 16 รายการ เอกสารหลัก 4 ไฟล์ และ Task 1–10 ผ่าน
- [ ] ผู้ใช้ตรวจแผนก่อนเริ่ม implementation

ข้อเสนอสำคัญ: ใช้ Flutter Web เป็น PWA เพื่อคงเทคโนโลยีจากงานเดิม; ใช้ Firebase ใหม่ (Spark) และฝั่งส่ง Push ใน Cloudflare Workers Free โดยต้องพิสูจน์ข้อจำกัดการใช้งานจริงก่อนเลือกเป็นสถาปัตยกรรมสุดท้าย
AI ฟรีแยกโหมด: Gemini free สำหรับข้อมูลสมมติ/ไม่อ่อนไหวตามเงื่อนไข; local Qwen/Gemma ผ่าน Ollama สำหรับการทดลองข้อมูลจริงโดยผู้ใช้ควบคุมเครื่อง การเปิดใช้งานจาก iPhone ต้องมี gateway ที่ยืนยันตัวตนและเครื่องเปิดอยู่ ไม่ใช้ localhost ของ iPhone แทนคอม
เกณฑ์แรกก่อนขยายงาน: อ่าน GPS จริงและรับ Push บน iPhone ที่เพิ่มลง Home Screen แล้วได้ พร้อมผลทดสอบ background/lock screen; หากไม่ผ่านต้องแก้หรือปรับขอบเขตก่อนสร้างระบบทั้งหมด
ผล builder check: ไม่พบช่องว่างที่ขัดขวาง pilot แต่ยังต้องยืนยันความต้องการ AI กับเหตุจริงเมื่อคอมปิด ผู้ใช้ตอบว่าขอดูทางเลือกและค่าใช้จ่ายก่อน ขณะนี้ยังไม่ล็อก provider หรือรับรองการทำงานตลอดเวลา
รอบเปรียบเทียบ AI: จัดทำ docs/resq-family-ai-costs.md พร้อม Groq Free, Gemini Free, OpenRouter Free, local AI และตัวอย่าง paid API; คำนวณตัวอย่างค่าใช้และแยกยอดเติมเครดิตเริ่มต้นออกจากค่าใช้รายเดือน ยังไม่มีการสมัครบริการ/ผูก billing/ติดตั้งโมเดล
ผลตรวจรอบวางแผน: hash main.dart ตรงต้นฉบับ source หลักไม่มี diff เพิ่ม ไม่มี apps/resq/ หรือ services/api/ ถูกสร้าง และ commit เดิมยังเป็น c96af69

## บริบทล่าสุด 26 ตุลาคม 2026: AI และครอบครัวเป็นแกนหลัก

ข้อมูลที่ผู้ใช้แจ้ง:
- เป้าหมายเดิมคือส่ง GPS ไปหน่วยงาน แต่ยังทำการเชื่อมต่อจริงไม่ได้ อาจารย์แนะนำให้เน้นส่วนที่ทำได้ เช่น ครอบครัว
- ต้องการให้ AI เป็นส่วนหลักของโครงการ และมี flow ที่ใช้งานจริงได้
- ยังไม่ได้กำหนดเว็บหรือแอป ผู้ใช้ขอให้แนะนำแพลตฟอร์ม
- เวลาที่เหลือ: มากกว่า 2 เดือนหรือยังไม่กำหนดวันส่งแน่นอน
- ความต้องการจากก่อนหน้า: สนใจ AI ที่ไม่มีค่า API หรือใช้โควต้าฟรี และยังไม่มีสิทธิ์ Firebase เดิม

ข้อเสนอเพื่อหารือ (ยังไม่ใช่แบบที่อนุมัติแล้ว):
- ใช้ Flutter Android เป็นตัวหลัก และทำขอบเขตส่งเหตุ+GPS ถึงสมาชิกครอบครัวที่ยอมรับคำเชิญแล้ว พร้อมการกดรับทราบจริงจากอีกบัญชี/อีกเครื่อง
- AI เปลี่ยนคำบอกเล่าภาษาไทยเป็นสรุปเหตุ ประเภทเหตุ สิ่งที่ต้องการให้ครอบครัวช่วย และคำถามข้อมูลที่ขาด ผู้ใช้ตรวจ/แก้และยืนยันก่อนส่ง
- พิกัด เวลา และความแม่นยำมาจากอุปกรณ์ ไม่สร้างโดย AI; เริ่มแชร์เป็นเหตุครั้งเดียวหรืออัปเดตขณะเปิดเคส ไม่ติดตามตลอดเวลา
- ครอบครัวเห็นแผนที่ สรุปเหตุ และปุ่มรับทราบ/กำลังติดต่อ โดยสถานะเปลี่ยนจากการกระทำจริง ไม่ใช้ timer สมมติว่าคนอ่านแล้ว
- AI ล้มเหลวยังส่งข้อความเดิมพร้อมตำแหน่งได้; ปฏิเสธ GPS/notification/internet ไม่พร้อมต้องแสดงสถานะตามจริง
- ใช้โมเดลสำเร็จรูปก่อน ไม่ train from scratch; ประเมินภาษาไทยกับชุดเคสที่แยกจากตัวอย่างใน prompt แล้วค่อยเลือก provider ภายใต้ค่าใช้จ่ายที่ยอมรับได้
- เพิ่มค้นคู่มือประกอบคำตอบ (RAG) หลัง flow สองเครื่องทำงานได้และประเมินคุณภาพพื้นฐานแล้ว

สิ่งที่ต้องพิสูจน์ก่อนอ้างว่าใช้งานจริง:
- บัญชี A และ B เชื่อมครอบครัวกันได้; บัญชี C ที่ไม่เกี่ยวข้องเข้าถึงข้อมูลไม่ได้
- A ส่ง -> B ได้รับการแจ้งเตือนตามเงื่อนไขอุปกรณ์ -> เปิดเห็น GPS ของ A -> กดรับทราบ -> A เห็นผลตอบรับ
- แยกสถานะเซิร์ฟเวอร์รับข้อมูล/ส่งคำขอแจ้งเตือน/ผู้รับเปิด/ผู้รับกดยืนยัน ไม่ใช้คำว่าแจ้งเตือนสำเร็จครอบคลุมทุกขั้น
- ตรวจ foreground/background และกรณีไม่มีสิทธิ์; Android ที่ถูก force stop อาจต้องเปิดแอปใหม่ก่อน FCM กลับมารับข้อความได้
- ทดสอบ AI เทียบกฎเดิมด้านจัดประเภทเหตุ ข้อมูลที่ตกหล่น/แต่งเพิ่ม และเวลาตอบ ไม่ประเมินเฉพาะว่าพูดคุยได้

ข้อจำกัดที่ต้องออกแบบต่อ: FCM ต้องมีฝั่งส่งใน trusted server; FCM ไม่คิดค่าบริการ แต่ถ้าเลือก Cloud Functions deploy ต้องใช้ Blaze จึงต้องทบทวน hosting/billing กับข้อจำกัดใช้ฟรีก่อนตัดสิน architecture
แผน docs/rebuild-plan.md เดิมเป็นร่างก่อนข้อเสนอนี้ และยังไม่อนุมัติ ต้องปรับลำดับให้ AI/ครอบครัวอยู่ในรุ่นหลักแทนการเก็บไว้ช่วงต่อยอดเมื่อเลือกแนวทางแล้ว
รอบนี้เป็นคำแนะนำและบันทึกความต้องการ ไม่สร้างระบบ บัญชีใหม่ หรือ config ภายนอก

แหล่งอ้างอิงข้อจำกัดที่ตรวจ:
- https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages
- https://firebase.google.com/docs/cloud-messaging/server-environment
- https://firebase.google.com/products/cloud-messaging
- https://firebase.google.com/docs/functions/get-started
- https://ai.google.dev/gemini-api/docs/structured-output

## ทิศทางล่าสุด: สร้าง ResQ ของผู้ใช้เอง

ผู้ใช้ถามว่านำงานเดิมมาทำใหม่ทั้งหมดเองได้หรือไม่ และขอแผน
แผน: docs/rebuild-plan.md เสนอ Flutter ใหม่ใน apps/resq/ ใช้ UI เดิมเป็นต้นแบบ และสร้าง Firebase/GitHub/Hosting ใหม่ในบัญชีผู้ใช้
สมมติฐานแผน: เริ่มเว็บก่อน Android, เก็บงานเก่าอ้างอิง, ไม่ย้ายข้อมูลเก่าอัตโนมัติ, เพิ่ม AI/ครอบครัวข้ามบัญชีหลังระบบหลักผ่าน
ขอบเขตรอบนี้: เอกสารแผนเท่านั้น ไม่มีการสร้าง project ภายนอก ติดตั้ง SDK เปลี่ยน source หรือผูก billing

- [x] สำรวจหลักฐานที่มี: เว็บออนไลน์เป็น Flutter, build หลักตรงไฟล์ในเครื่อง, source หลายจุดใช้ demo-user, ผู้ใช้ยังไม่มีสิทธิ์ Firebase เดิม
- [x] จัดทำแผนเป็นช่วง พร้อมโครงสร้างไฟล์ Flow เกณฑ์ตรวจรับ งานต่อยอด และข้อมูลที่ผู้ใช้ต้องเตรียมใน docs/rebuild-plan.md
- [ ] ตรวจรับแผนกับผู้ใช้ก่อนเริ่มสร้างระบบใหม่
- [ ] ช่วง 1: ตั้ง SDK/สร้างแอปใหม่และเปิด demo จาก source บน Chrome
- [ ] ช่วง 2: ย้าย UI เป็นส่วนและแยก repository interfaces
- [ ] ช่วง 3: Firebase/Auth/Firestore/rules ใหม่ภายใต้บัญชีผู้ใช้
- [ ] ช่วง 4: โปรไฟล์และผู้ติดต่อจริงแยกตาม UID
- [ ] ช่วง 5: ตำแหน่ง/แผนที่/บันทึกเหตุพร้อมสถานะจริง
- [ ] ช่วง 6: AI/เสียง โดยแยกจากความพร้อมของระบบหลักและทบทวนค่าใช้จ่ายก่อน
- [ ] ช่วง 7: GitHub/CI/Hosting ใหม่ คู่มือ และทดสอบ clone/build ซ้ำ

ผลต่อแผนเก่า: การขอสิทธิ์ Firebase เดิมและการรวมประวัติ Git เดิมไม่ใช่เงื่อนไขเริ่มระบบใหม่อีกต่อไป คงรายการเดิมไว้เป็นบันทึก การย้ายข้อมูลหรือควบคุมเว็บเดิมยังต้องประสานเจ้าของเดิมหากต้องการภายหลัง
ข้อจำกัดแผน: ยังไม่ยืนยัน SDK/แพ็กเกจใหม่ที่ติดตั้งได้จริง ยังไม่ได้ตัดสิน provider/model AI หรือเปิดบริการคิดเงิน และยังไม่ได้สร้าง Firebase project ID ใหม่
ผลตรวจเอกสารแผน: ตรวจว่าครบ 7 ช่วง ข้อกำหนดและเกณฑ์ตรวจรับ ลิงก์ภายในเปิดได้ และคงเนื้อหา todo เดิม; source หลักของแอปไม่มี diff เพิ่มและยังไม่สร้าง apps/resq/

## รอบดำเนินการปัจจุบัน: จัดพื้นที่ทำงาน

### ตรวจรับช่วงงานเพิ่มเติม

บริบทล่าสุด: ผู้ใช้ได้รับไฟล์จากผู้อื่นและไม่ทราบวิธีตั้งระบบ เป้าหมายคืออธิบายขั้นตอนรับช่วงให้ทำตามได้และตรวจของที่มีจริงก่อนติดตั้งเพิ่ม
ขอบเขต: ตรวจไฟล์และลองเปิด build/web ที่ได้รับมาบน localhost โดยไม่แก้แอป ไม่อัปเดต SDK ไม่แก้ Firebase และไม่ส่งข้อมูล SOS/ข้อมูลส่วนตัว

- [x] พบ client config ชี้ Firebase project resq-emergency-2026-tt และพบไฟล์ Flutter web ที่ build มาแล้วครบ index.html/main.dart.js/flutter_bootstrap.js
- [ ] ตรวจหน้าเริ่มต้นผ่านเบราว์เซอร์: serve build เดิมที่ 127.0.0.1:8765 แล้ว ตรวจ HTTP ไฟล์เริ่มต้น 4 รายการตอบ 200 แต่ยังดูหน้าจอไม่ได้เพราะไม่มี browser session เชื่อมต่อ
- [x] จัดทำคู่มือรับช่วง docs/handover.md แยกสิ่งที่ทำจากไฟล์ได้กับข้อมูล/สิทธิ์ที่ต้องขอคนส่งงาน พร้อมข้อความคัดลอกส่งให้คนเดิม
- [x] บันทึกผลจริงและข้อจำกัดใน docs/handover.md โดยไม่อ้างว่า build เดิมตรงกับ source หรือใช้งานบริการภายนอกได้ครบ; ตรวจลิงก์ README ผ่านและ source หลักไม่มี diff เพิ่ม

ข้อมูลจากผู้ใช้: ให้ URL https://resq-emergency-2026-tt.web.app/?v=315 แล้ว และยืนยันว่าได้รับเฉพาะไฟล์กับลิงก์เว็บ ยังไม่ได้รับการเชิญบัญชีเข้า Firebase
ผลเทียบออนไลน์: HTTP 200 และ SHA-256 ตรงกับ build/web ในเครื่องครบ index.html, flutter_bootstrap.js, main.dart.js และ version.json; บันทึก docs/live-site-check.md และ comparison.json ใน .local-backups/live-site-2026-10-19/
- [x] ระบุว่าเว็บออนไลน์เป็น Flutter และมีชุด build หลักตรงกับไฟล์ที่รับมา โดยไม่อ้างว่า source ปัจจุบัน build ได้ตรงกัน
- [ ] รับสิทธิ์ Firebase จากผู้ดูแลเดิม เพื่อปรับตั้ง/ตรวจฟังก์ชัน backend และ App Check development โดยไม่เปลี่ยนระบบจริงโดยไม่มีขอบเขต
- [ ] ตั้ง SDK ให้ตรง แล้วตรวจ build จาก source; รอบตรวจลิงก์ยังไม่ได้เปลี่ยน SDK หรือ source
หลักฐานเพิ่มเติม: .dart_tool/package_config.json ที่รับมาระบุ Flutter 3.47.2 / Dart 3.13.2 ซึ่งต่างจาก SDK ที่ติดตั้งในเครื่องปัจจุบัน

การตรวจรับ: HTTP ส่งไฟล์เริ่มต้นได้และระบุผลหน้าแอปที่เห็นจริง; คู่มือมีรายการข้อมูลที่ขอคนเดิมแบบคัดลอกส่งได้; source และ SDK ไม่เปลี่ยน

คำสั่งล่าสุด: ช่วยจัดระเบียบ แบ่งส่วนทำงานให้เป็นระเบียบ
ขอบเขตที่เลือก: เก็บทั้งเว็บ HTML และ Flutter ย้ายเฉพาะเว็บและไฟล์สำรอง เพิ่มคู่มือและ VS Code workspace ไม่รวมประวัติ Git ไม่ติดตั้ง SDK ไม่ push/deploy ในรอบนี้
แผนด้านล่างที่เกี่ยวกับรวม Git, ตั้งเครื่อง และแยกโค้ด Flutter ยังคงเป็นงานติดตาม ไม่ใช่เกณฑ์เสร็จของรอบจัดไฟล์นี้

- [x] สำรองไฟล์ที่จะย้าย โค้ดหลัก และ Git metadata ทั้งสองชุด พร้อมบันทึก hash และ diff เดิม; แตกสำเนาตรวจ hash ครบ 6 รายการและอ่าน commit เดิมได้
- [x] ย้ายเว็บสามไฟล์ไป web-static/ และเก็บไฟล์สำรองแอปใน resq_app/archive/ เพื่อให้ยังอยู่ในขอบเขต Git ของแอป; hash ตรงครบ
- [x] เพิ่ม .gitignore สำหรับไฟล์สำรองในเครื่องและไฟล์ generated โดยไม่แก้ Git index; ตรวจ check-ignore ผ่าน
- [x] เพิ่ม README, คู่มือตั้งเครื่อง, คู่มือแบ่งงาน/แผนที่โค้ด และ VS Code workspace; ตรวจ path 3 โฟลเดอร์และลิงก์คู่มือภายใน 14 ลิงก์ผ่าน
- [x] ตรวจ hash ก่อน/หลัง, ลิงก์เว็บ, JavaScript syntax, workspace JSON, Git history และงานแก้ค้างเดิม; node --check ผ่าน, HEAD แอปเดิม, source หลักไม่มี diff
- [x] บันทึกผลตรวจและข้อจำกัดจริงก่อนส่งงาน ใน docs/reorganization-record.md

ผลรอบนี้: แยกพื้นที่งานและไฟล์อ้างอิงแล้ว; main.dart ยังไม่แยกไฟล์, ยังไม่มีผล Flutter build หรือทดสอบผ่าน browser/Firebase, ยังไม่รวม Git และยังไม่ push
ผลตรวจทานแยกอิสระ: ไม่พบปัญหาระดับสำคัญ; ยืนยัน hash ของไฟล์งาน ลิงก์ workspace/คู่มือ และ Git metadata ทั้งสองชุดตรงสำเนาก่อนจัดไฟล์
ตำแหน่งสำเนา: .local-backups/2026-10-19-reorganization/ (ถูก ignore); สำรองเฉพาะไฟล์ที่เกี่ยวข้องกับการจัดงานและ Git metadata ไม่รวม build/cache ทั้งหมด

การตัดสินใจ: ทำใน D:/ResQ ตามคำสั่งจัดไฟล์ที่ผู้ใช้ใช้อยู่ เนื่องจาก Git ชั้นนอกยังไม่มี commit และไฟล์เว็บยัง untracked จึงไม่สร้าง worktree ที่จะขาดไฟล์ต้นฉบับ ไม่สร้าง commit อัตโนมัติ และไม่แก้ .git ทั้งสองชุด
การตัดสินใจ: ใช้ resq_app/archive/ แทน archive ที่ root เพื่อให้การย้ายไฟล์สำรองอยู่ใน repository เดิม; หลังรวม Git ในอนาคตจึงประเมินตำแหน่งใหม่ได้
วิธีตรวจรับ: ไฟล์ที่ย้าย hash ตรงต้นฉบับ, main.dart ไม่เปลี่ยน, ลิงก์เว็บอ้างไฟล์ที่มีอยู่จริง, โค้ด JavaScript ผ่าน node --check, ประวัติ Git เดิมยังอยู่ และเอกสารระบุพื้นที่ทำงานพร้อมคำสั่งเริ่มต้น

## เป้าหมายและขอบเขต

จัดไฟล์ที่ได้รับมาให้เข้าใจง่าย รักษาไฟล์และประวัติเดิม เตรียมสภาพแวดล้อมให้รันซ้ำได้ และเตรียม repository สำหรับ GitHub
รอบแรกสร้างเอกสารแผน; รอบปัจจุบันจัดไฟล์ตามขอบเขตด้านบน โดยไม่เปลี่ยน Git history และไม่เชื่อมต่อหรือเผยแพร่ไปยัง GitHub/Firebase
แนวทางรอบปัจจุบัน: เก็บทั้งเว็บ HTML และแอป Flutter โดยแยกโฟลเดอร์ให้ชัดเจน ยังไม่ระบุว่าเลิกพัฒนาชุดใด

## ผลตรวจที่ยืนยันแล้ว

- [x] ตรวจโครงสร้างไฟล์: root มี index.html, script.js, style.css และแอป Flutter ใน resq_app/
- [x] ตรวจ Git ชั้นนอก: D:/ResQ ใช้ branch main ยังไม่มี commit และไม่มี remote ที่ตั้งค่าไว้
- [x] ตรวจ Git ชั้นใน: resq_app/ เป็น repository แยก ใช้ branch master มี commit c96af69 และไม่มี remote ที่ตั้งค่าไว้
- [x] พบงานแก้ค้างใน Git ชั้นใน: lib/lib/lib/main_backup.txt ต่างจาก commit 1 บรรทัดเข้า/1 บรรทัดออก ต้องเก็บไว้
- [x] พบไฟล์ที่ถูก track และควรจัดการภายหลัง: .firebase/hosting.YnVpbGRcd2Vi.cache, firepit-log.txt และไฟล์สำรองข้างต้น
- [x] ตรวจโค้ดหลัก: resq_app/lib/main.dart มี 7,955 บรรทัด รวมหน้า Home, AI, SOS, แผนที่, ครอบครัว และโปรไฟล์
- [x] ตรวจเครื่องมือจากคำสั่ง: Git 2.49.0, Node.js 22.15.0, npm 10.9.2 และ Java 1.8.0_441 เรียกได้; พบคำสั่ง VS Code
- [x] พบ SDK ที่ D:/flutter/flutter: metadata ระบุ Flutter 3.47.1 และ Dart 3.13.1 แต่คำสั่ง flutter/dart ไม่อยู่ใน PATH ของ session
- [x] ตรวจข้อกำหนด: pubspec.yaml ต้องการ Dart ^3.13.2; pubspec.lock ระบุ Dart >=3.13.2 <4.0.0 และ Flutter >=3.44.0
- [x] ตรวจ local.properties: flutter.sdk ยังชี้ C:/flutter ซึ่งไม่พบที่ตำแหน่งนั้น
- [x] ตรวจ Android: source/target Java 17, AGP 9.1.0 และ Gradle wrapper 9.3.1; Java ที่เลือกใช้อยู่ยังเป็นรุ่น 8
- [x] ไม่พบคำสั่ง gh, firebase และ adb ใน PATH ของ session
- [x] ตรวจการทดสอบเดิม: widget_test.dart มีเพียง expect(true, isTrue) จึงยังไม่ยืนยันการทำงานของแอป

ข้อจำกัดของผลตรวจ:
- ไม่มี remote ไม่ได้ยืนยันว่าไม่มี repository บน GitHub ที่อื่น เพียงแต่ local ทั้งสองชุดยังไม่ได้เชื่อม
- ไม่พบ Android Studio จากรายการโปรแกรมและตำแหน่งมาตรฐานที่ตรวจ; Android SDK ใน AppData ตรวจไม่ได้เพราะสิทธิ์อ่านถูกปฏิเสธ จึงยังสรุปว่าไม่ได้ติดตั้งทั้งหมดไม่ได้
- อ่านรายการส่วนขยาย VS Code ไม่สำเร็จเพราะเข้าถึง user profile ไม่ได้ จึงยังไม่ยืนยัน Flutter/Dart extension
- ยังไม่ได้รัน flutter doctor, pub get, analyze, test หรือ build และยังไม่ได้ตรวจสิทธิ์เข้าถึง Firebase ของผู้ใช้

## ทางเลือกโครงสร้าง

1. แนะนำ: ใช้ repository เดียวที่ D:/ResQ คง resq_app/ ไว้ และย้ายเว็บสามไฟล์ไป web-static/ หลังสำรอง รักษาประวัติ Git ชั้นในด้วยวิธีนำเข้าประวัติ เช่น git subtree แบบไม่ squash
2. ใช้สอง repository แยกเว็บกับแอป เหมาะหากพัฒนาแยกทีม/แยก release แต่ต้องดูแลสอง remote
3. ใช้แอป Flutter เป็นตัวหลักและเก็บเว็บ HTML เป็นงานอ้างอิง เหมาะเมื่อผู้ใช้ยืนยันว่าเลิกพัฒนาเว็บ HTML แล้ว

โครงสร้างที่เสนอสำหรับทางเลือก 1:

```text
ResQ/
  .git/                 # repository หลักเพียงชุดเดียวหลังนำเข้าประวัติสำเร็จ
  .gitignore
  README.md             # ภาพรวมและวิธีเริ่มงาน
  todo.md
  docs/
    setup.md            # เครื่องมือ เวอร์ชัน และวิธีรัน
    project-structure.md
  web-static/
    index.html
    script.js
    style.css
  resq_app/             # คงโครงสร้าง Flutter และชื่อแพ็กเกจเดิม
    lib/
    test/
    android/
    ios/
    web/
    windows/
    macos/
    linux/
    pubspec.yaml
    pubspec.lock
    firebase.json
  archive/              # เฉพาะไฟล์อ้างอิงที่ตรวจแล้วว่าเหมาะจะเก็บใน repository
```

ไม่ย้าย resq_app/web/ ออก เพราะเป็น Flutter web runner คนละส่วนกับเว็บ HTML ที่ root
ไม่ย้าย android/, ios/ หรือ platform runner ออกจากแอป
ไม่สร้างโฟลเดอร์ว่างโดยไม่มีไฟล์ใช้งานจริง

## แผนดำเนินการหลังผู้ใช้ตรวจแผน

### ช่วง 1: สำรองและกำหนดแหล่งงานหลัก

- [ ] ยืนยันว่าจะเก็บทั้งสองตัวหรือใช้ตัวใดเป็นหลัก และเลือก repository เดียวหรือแยก repository
- [ ] สำรอง working tree และ .git ทั้งสองชุดไปตำแหน่งที่ตกลงไว้ ไม่รวมไว้ในไฟล์ที่จะ push
- [ ] เก็บรายการไฟล์และ hash ก่อนย้าย พร้อมสำรอง diff ของ main_backup.txt แยกไว้
- [ ] ตรวจสำเนาว่าเปิดอ่านได้ มี commit c96af69 และมีงานแก้ค้างครบก่อนแตะ Git เดิม

ตรวจรับ: สำเนามีไฟล์ต้นฉบับครบ ตรวจ hash เทียบได้ และกู้คืน commit กับ diff ได้

### ช่วง 2: ทำให้เครื่องมือพร้อมและบันทึกสภาพเดิม

- [ ] เลือก Flutter SDK ที่มี Dart >=3.13.2 <4.0.0 และตรงข้อกำหนดใน lockfile ไม่ลดข้อกำหนด SDK เพื่อข้ามปัญหาโดยไม่มีผลทดสอบ
- [ ] ตั้ง PATH ให้ชี้ bin ของ SDK ที่เลือก และแก้ android/local.properties ให้ตรงเครื่อง โดยไม่ commit ค่าเฉพาะเครื่อง
- [ ] รัน flutter --version และ flutter doctor -v; บันทึกข้อผิดพลาดที่มีอยู่ก่อนจัดโครงสร้าง
- [ ] สำหรับ Android: ตรวจ/ติดตั้ง Android Studio หรือ Android SDK พร้อม command-line tools และเลือก JDK 17 ที่เข้ากับ AGP 9.1 จากนั้นตรวจ licenses/device ตามความจำเป็น
- [ ] สำหรับเว็บ Flutter: ใช้ Chrome ที่พบในเครื่องเพื่อทดสอบก่อน ลดขั้นตอนติดตั้ง Android หากผู้ใช้ยังไม่ต้องใช้
- [ ] รัน flutter pub get, flutter analyze, flutter test และ flutter build web ภายใน resq_app; บันทึกผลจริงและแยกปัญหาเดิมออกจากปัญหาที่เกิดหลังย้าย
- [ ] ติดตั้ง Firebase CLI เฉพาะเมื่อจะจัดการ Firebase/deploy; gh เป็นเครื่องมือเสริม ไม่จำเป็นต่อ git push

ตรวจรับ: SDK ตรงข้อกำหนด รันคำสั่ง Flutter ได้ และมีผล baseline ของ analyze/test/build หรือบันทึก blocker พร้อมวิธีแก้ชัดเจน

### ช่วง 3: จัดไฟล์และ Git โดยรักษาประวัติ

- [ ] เพิ่ม .gitignore ที่ root และปรับของแอปให้ไม่เก็บ build, cache, log, local settings หรือข้อมูลลับ โดยคง source และ pubspec.lock
- [ ] ตรวจไฟล์ Firebase ก่อน stage: แยก client configuration ออกจาก credentials จริง ไม่ลบ firebase_options.dart หรือ google-services.json แบบเหมารวม
- [ ] ย้าย index.html, script.js, style.css ไป web-static/ ด้วยกัน ตรวจ relative links ให้ครบ
- [ ] ย้าย main_backup.txt ไป archive/ หลังยืนยันเนื้อหาและเก็บ diff แล้ว; ไม่นำ log/cache ไปปะปนกับ source
- [ ] นำเข้าประวัติ repository แอปเข้า repository หลักโดยรักษา commit เดิม เช่น subtree import แบบไม่ squash; ทำจากสำเนาที่ตรวจแล้ว ไม่ลบ .git ชั้นในโดยไม่มีสำรอง
- [ ] นำงานแก้ค้างกลับมาครบ ตรวจ log และ git diff เทียบต้นฉบับก่อนจบช่วง
- [ ] นำ log/cache ที่ track อยู่แล้วออกจาก index ให้ถูกต้อง เพราะเพิ่ม .gitignore อย่างเดียวไม่หยุด track ไฟล์เดิม
- [ ] เขียน README.md, docs/setup.md และ docs/project-structure.md ให้เปิดงานต่อได้

ตรวจรับ: ไฟล์งานครบและ hash ตรงสำหรับไฟล์ที่เพียงย้าย, commit เดิมยังค้นพบได้, diff เดิมยังอยู่, ไม่มี repository ซ้อนโดยไม่ตั้งใจ, เว็บและ Flutter build ได้เทียบ baseline

### ช่วง 4: เตรียมและนำขึ้น GitHub

- [ ] ระบุ GitHub repository เป้าหมายและความเป็น private/public ตามที่ผู้ใช้ต้องการ; ตรวจ remote ที่อาจมีงานอยู่แล้วก่อนเชื่อม
- [ ] ตั้งชื่อ/อีเมลผู้ commit ตามข้อมูลผู้ใช้ และตรวจวิธี authentication โดยไม่เก็บ token ในไฟล์งาน
- [ ] ตรวจรายการ staged files, git diff --cached และรายชื่อไฟล์ขนาดใหญ่ก่อน commit; ไม่ใช้ git add ทั้งหมดโดยไม่ตรวจ Git ซ้อนและไฟล์ generated
- [ ] เมื่อผู้ใช้สั่งให้นำขึ้น GitHub จึงตั้ง remote และ push โดยไม่ force ทับประวัติปลายทาง
- [ ] ทดลอง clone ลงโฟลเดอร์ใหม่แล้วทำตาม README; ตรวจว่าไม่มีไฟล์สำคัญที่อาศัยอยู่แต่ในเครื่องเดิม

ตรวจรับ: GitHub มี source/history ตามที่ตกลง ไม่มี cache/credentials ที่ไม่ควรเผยแพร่ และ clone ใหม่แล้ว setup/build ได้ตามเอกสาร

### ช่วง 5: แยกโค้ด Flutter (เสนอเป็นงานถัดไป)

- [ ] หลังโครงสร้างไฟล์และ baseline เสถียร ค่อยออกแบบการแยก main.dart เป็น app/, features/ และ shared/ ตามหน้าที่จริง
- [ ] เริ่มแยกทีละหน้าหรือ service และเพิ่มการทดสอบพฤติกรรมที่จำเป็น; ไม่เปลี่ยน flow พร้อมกับการย้ายโฟลเดอร์รอบแรก

ตรวจรับ: analyze/test/build ผ่านตามเกณฑ์ที่ตกลง และ flow หลักทำงานเหมือน baseline

## ไฟล์และระบบที่คาดว่าจะกระทบ

- Git metadata ของสอง repository: เฉพาะช่วงรวมประวัติหลังสำรองและตรวจแผน
- เว็บสามไฟล์ที่ root: เปลี่ยนตำแหน่งไป web-static/ และแก้ลิงก์เฉพาะที่จำเป็น
- .gitignore ที่ root และ resq_app/: แยก source ออกจากไฟล์ generated/local
- main_backup.txt, .firebase cache และ firepit-log.txt: แยกไฟล์อ้างอิงกับไฟล์ที่ไม่ควร track
- README.md, docs/ และ todo.md: เพิ่มวิธีเริ่มงานและติดตามผล
- Flutter SDK/PATH/JDK/Android SDK และ local.properties: เฉพาะช่วงตั้งเครื่องหลังอนุมัติ
- GitHub/Firebase: รอบสำรวจไม่ได้เปลี่ยนแปลง; GitHub ต้องมีคำสั่งให้นำขึ้น ส่วน deploy Firebase อยู่นอกขอบเขตการจัดไฟล์

## งานค้างและขั้นตอนถัดไป

- เก็บเว็บ HTML และ Flutter ทั้งคู่แล้ว ยังไม่ได้กำหนดว่าจะเลิกพัฒนาชุดใด
- ผู้ใช้สั่งให้จัดระเบียบแล้ว และดำเนินการเฉพาะขอบเขตจัดพื้นที่ทำงานตามผลรอบปัจจุบัน; งานรวม Git/ติดตั้ง SDK/แยกโค้ดอยู่ในช่วงติดตาม
- Flutter SDK ที่พบยังมี Dart ต่ำกว่าข้อกำหนด และ PATH/local.properties ไม่ตรงกัน จึงยังไม่ยืนยันว่ารันแอปได้
- Android SDK และ VS Code extensions ยังมีข้อจำกัดสิทธิ์ตรวจตามที่ระบุข้างต้น
- ยังไม่ทราบ GitHub เป้าหมายและสิทธิ์ Firebase; ไม่จำเป็นต่อการพิจารณาแผนรอบนี้

## แหล่งอ้างอิงเครื่องมือ

- Flutter PATH: https://docs.flutter.dev/install/add-to-path
- Dart รวมมากับ Flutter SDK: https://dart.dev/get-dart
- ตั้ง Android สำหรับ Flutter: https://docs.flutter.dev/platform-integration/android/setup
- ความเข้ากันได้ AGP 9.1 / JDK 17: https://developer.android.com/build/releases/agp-9-1-0-release-notes

## งานภาพร่าง UI ResQ Family V2 — 1 พฤศจิกายน 2026

คำขอ: ขยายภาพร่างอ้างอิง 6 ฟังก์ชันให้เข้ากับแผน ResQ Family ที่วางไว้ และชูส่วนครอบครัวเป็นจุดเด่น
เป้าหมาย/ขอบเขต: ภาพแนวทาง 12 หน้าจอใน 2 แผ่น พร้อมข้อกำหนด UI ใน docs/ui/; เป็นงานออกแบบ ไม่เปลี่ยน source/API/deployment หรือผลตรวจรับ V1 เดิม
Flow: เตรียมบัญชี/กลุ่ม/อุปกรณ์ → เลือก self/witness → พูด/พิมพ์ → countdown 5 วินาที → บันทึกเหตุ/งาน Push → ครอบครัวเปิดเหตุ/พิกัด/รับทราบ → ผู้แจ้งติดตามและจบเหตุ
เกณฑ์สำเร็จ: มีภาพฝั่งผู้แจ้งและผู้รับ อ่านโครงสร้างหลักได้; ใช้ navigation 4 ส่วนตามแอป; แยกบันทึก/ส่ง Push/เปิดดู/รับทราบ; พิกัดเป็น snapshot ของผู้แจ้ง มีเวลา/ความคลาดเคลื่อน; ไม่มีการอ้างติดตามสมาชิกสด/ปลอดภัย/หน่วยงานรับเหตุจากข้อมูลที่ไม่มี
วิธีตรวจ: เทียบกับ docs/resq-family-design.md, docs/resq-family-plan.md, docs/v1-review.md และ apps/resq/lib/family_app.dart; เปิดตรวจภาพจริงและตรวจไฟล์/ลิงก์หลังบันทึก

- [x] อ่านแผนและตรวจหน้าปัจจุบัน: navigation แจ้งเหตุ/ครอบครัว/ประวัติ/ตั้งค่า; ครอบครัวมีบทบาทและจำนวนอุปกรณ์ ไม่ใช่ตำแหน่งสมาชิกต่อเนื่อง
- [x] บันทึกข้อกำหนด 12 หน้าจอ พร้อม mapping จากภาพอ้างอิงและสถานะผิดพลาดใน docs/ui/resq-family-ui-v2.md
- [x] สร้างภาพแผ่น 1: เตรียมครอบครัวและแจ้งเหตุ — docs/ui/resq-family-v2-sender.png
- [x] สร้างภาพแผ่น 2: รับเหตุ รับทราบ และติดตาม — docs/ui/resq-family-v2-receiver.png
- [x] ตรวจภาพ/ไฟล์/ลิงก์และบันทึกผล: เปิดตรวจภาพทั้งสองจากผล image_gen; PNG 1254×1254 ทั้งคู่และ SHA256 สำเนาตรงต้นฉบับ; เอกสารครบ 12 หน้าและลิงก์ local 7 จุดมีไฟล์จริง; เก็บ prompt ฉบับใช้สร้างไว้คู่ภาพ

ผล/ข้อจำกัด: ส่งมอบภาพแนวทาง 2 แผ่นและข้อกำหนดแล้ว; ข้อความเล็กบางส่วนและรายละเอียดตัวอย่างในภาพต้องจัดใหม่ตามเอกสารเมื่อนำไปใช้จริง ภาพไม่ใช่ interactive prototype หรือผลตรวจระบบ V1 งานถัดไปคือผู้ใช้ทบทวนทิศทางก่อนสั่งนำ UI ไปใช้จริง; ไม่เปลี่ยนผล Task9 ที่ยังรอตรวจบน iPhone
- Firebase CLI: https://firebase.google.com/docs/cli

## UI ฉบับส่งมอบ Final — 1 พฤศจิกายน 2026

คำขอ: ปรับภาพ UI เป็นตัว Final พร้อมส่ง โดยยึดภาพ V2 ทั้ง 12 หน้าและคำอธิบายการใช้ AI ในบทสนทนา
ขอบเขต: ปรับภาพ 2 แผ่น; จัด PDF 2 หน้า, PNG, ZIP และข้อกำหนดข้อความ; ไม่แก้ source/API/deploy หรือเปิด AI เหตุจริง
Flow: ครอบครัว/คำเชิญ → self/witness → เสียง/พิมพ์ → countdown → stored/Push → ผู้รับเปิด/รับทราบ → ผู้แจ้งติดตาม/จบเหตุ
ไฟล์: docs/ui/final/, output/pdf/ResQ-Family-UI-Final.pdf, output/resq-family-ui-final.zip และ todo.md
ตรวจรับ: ครบ 12 หน้าจอ, สี/ข้อความ/เมนู 4 ส่วนสม่ำเสมอ, ส่วน AI ทดลองระบุข้อมูลสมมติ, ไม่อ้างสด/ปลอดภัย/ถึงเครื่องโดยไม่มีข้อมูล; PDF เปิดได้ 2 หน้าและ render ไม่ตัดขอบ, ZIP แตกอ่านได้และรายการครบ

- [x] สรุปข้อกำหนดและข้อความ Final จาก V2/แผน V1 — docs/ui/final/ResQ-Family-UI-Final.md ครบ 12 หน้าและลิงก์ local 6 จุดตรวจแล้ว
- [x] สร้างและตรวจภาพ Final ฝั่งผู้แจ้ง 01–06 — PNG 1254×1254; หน้า countdown ระบุข้อความเดิม/กฎสำรองแทนการสื่อว่าใช้ AI เหตุจริง
- [x] สร้างและตรวจภาพ Final ฝั่งครอบครัว 07–12 พร้อม AI ทดลอง — PNG 1254×1254; AI มีป้ายข้อมูลสมมติและตัวอย่างประเภท/สรุป; วันที่ประวัติใช้ข้อความสัมพัทธ์
- [x] จัด PDF และ render ตรวจสองหน้า — pypdf ยืนยัน 2 หน้า 720×720 pt ภาพหนึ่งรูป/หน้า; Poppler render เปิดตรวจแล้ว ไม่มีขอบหรือปุ่มสำคัญถูกตัด
- [x] ตรวจแพ็ก ZIP/ไฟล์ปลายทาง อัปเดตผลและส่งมอบ — 5 ไฟล์, CRC ผ่านทุกไฟล์และ SHA256 ตรง manifest; มี PDF/PNG สองภาพ/README/manifest พร้อมส่งต่อ

ผลส่งมอบ: output/pdf/ResQ-Family-UI-Final.pdf และ output/resq-family-ui-final.zip พร้อมภาพ/ข้อกำหนดใน docs/ui/final/; สร้างภาพด้วย built-in image_gen และเก็บ prompt จริงคู่ไฟล์ ข้อจำกัด: ไฟล์นำเสนอแบบคงที่ ข้อความอยู่ในภาพ ไม่ใช่ Figma/prototype; การนำ UI ไปใช้จริงและ QA iPhone V1 คงเป็นงานแยกเดิม ไม่มี source/API/deploy เปลี่ยนจากงานออกแบบนี้

## เปลี่ยนชื่อชุด UI เป็น KinAlert — 1 พฤศจิกายน 2026

เป้าหมาย/ขอบเขต: ผู้ใช้เลือกชื่อ KinAlert; ปรับชื่อบนภาพ Final ทั้งสองแผ่น หัวแอป การแจ้งเตือน โค้ดตัวอย่าง เอกสาร metadata PDF และแพ็ก ZIP โดยคง 12 หน้าจอ/Flow/สถานะ AI เดิม เก็บชุดชื่อเดิมไว้เป็นประวัติ ไม่เปลี่ยน deployment หรือบัญชีบริการ
ไฟล์: docs/ui/kinalert-final/, output/pdf/KinAlert-UI-Final.pdf, output/kinalert-ui-final.zip และ todo.md
ตรวจรับ: เปิดภาพตรวจไม่เหลือ ResQ ในจุดแสดงแบรนด์; KinAlert สะกดตรงกัน; PDF 2 หน้า render ไม่ตัดขอบ; metadata/README/manifest/ชื่อไฟล์ใช้ชื่อใหม่; ZIP CRC/SHA256 และลิงก์เอกสารผ่าน

- [x] ปรับข้อกำหนดและไฟล์ข้อความเป็น KinAlert โดยคงลิงก์แผนเดิม — README/ข้อกำหนด/prompt/สคริปต์แพ็กเกจใช้ชื่อใหม่
- [x] เปลี่ยนชื่อบนภาพฝั่งผู้แจ้ง 01–06 และตรวจภาพ — โลโก้/หัวแอป KinAlert และรหัส KIN-DEMO; PNG 1254×1254
- [x] เปลี่ยนชื่อบนภาพฝั่งครอบครัว 07–12 และตรวจภาพ — โลโก้และผู้ส่งแจ้งเตือน KinAlert; PNG 1254×1254
- [x] สร้าง PDF/ZIP ชื่อใหม่และ render ตรวจ — PDF 2 หน้า 720×720 pt ผ่าน pypdf และ Poppler; เปิดตรวจชื่อและขอบภาพสองหน้าจริง
- [x] ตรวจความสม่ำเสมอของชื่อ/ไฟล์/ลิงก์ อัปเดตผลและส่งมอบ — ZIP 5 ไฟล์ผ่าน CRC/SHA256; metadata/ชื่อไฟล์/README/manifest ไม่เหลือชื่อเก่า; ข้อกำหนดครบ 12 หน้าและลิงก์ local 6 จุดผ่าน

ผลส่งมอบ: output/pdf/KinAlert-UI-Final.pdf และ output/kinalert-ui-final.zip พร้อม PNG/ข้อกำหนด/prompt ใน docs/ui/kinalert-final/; ชุดชื่อเดิมเก็บเป็นประวัติ ข้อจำกัด: เป็นการเปลี่ยนชื่อในภาพและไฟล์ออกแบบ การเปลี่ยนชื่อใน source/manifest ของแอปที่เผยแพร่ยังไม่อยู่ในงานออกแบบนี้

## ใช้โลโก้ครอบครัวและชื่อแสดง KindAlert ในแอปจริง — 2 พฤศจิกายน 2026

คำขอ: นำโลโก้ที่ออกแบบไปใช้กับไอคอน และเปลี่ยนชื่อที่แสดงเป็น **KindAlert** ตามตัวสะกดล่าสุดของผู้ใช้
ขอบเขต: แอปปัจจุบัน apps/kinalert (สำรวจพบย้ายจาก apps/resq แล้ว), โลโก้หัวแอป, PWA manifest/Apple title/favicon/Push title และ assets ไอคอน; เผยแพร่ frontend เดิมหลังตรวจผ่าน ไม่เปลี่ยน URL, Firebase, API, คีย์ภายใน/installation ID หรือข้อมูลสมาชิก
Flow: เปิดเว็บ → เห็นโลโก้และชื่อใหม่ → เพิ่ม Home Screen ด้วย metadata ใหม่ → ใช้งาน SOS/ครอบครัว/Push เดิม
ไฟล์: apps/kinalert/lib/ui/kin_widgets.dart, kin_alert_app.dart, screens/settings_screens.dart, pubspec.yaml, assets/brand/, web/index.html, manifest.json, icons/, favicon.png, _headers, browser/src/notification.mjs, test/kinalert_ui_test.dart; docs/deploy-family.md และ todo.md
ตรวจรับ: โลโก้จาก docs/branding/kinalert/kinalert-app-icon.png ปรากฏจริง; ไอคอนขนาดตรง manifest และไม่มี alpha ใน maskable; display title ทุกจุดเป็น KindAlert; ชุด check.ps1 ผ่าน; build และ HTTPS ของ URL เดิมใช้ชื่อ/ไอคอนใหม่และไฟล์ตรง build

- [x] สำรวจสถานะจริง/แผน/จุดแสดงชื่อและไอคอน; พบ source เป็น KinAlert และโลโก้หมุดเดิม ไม่มีการเปลี่ยนงาน model-training ที่ค้างอยู่
- [x] แปลงโลโก้ต้นฉบับเป็นขนาดไอคอนมาตรฐานและเพิ่ม asset โลโก้หัวแอป — ตรวจขนาดจริง/พื้นหลังทึบ และ maskable safe area ผ่าน
- [x] ปรับ display name/metadata/Push title และ expectation ของ test เดิม; version URL ไอคอนเพื่อไม่ใช้แคชภาพเดิม — ข้อความที่แสดงใช้ KindAlert; คง internal identifier/installation key
- [x] รัน check.ps1 และตรวจ build/ภาพที่แสดงจริง — contracts7/API37/browser31/Flutter27, analyze, release build ผ่าน; visual captureมือถือ390/แท็บเล็ต768ผ่าน หลังให้ harness precache ภาพก่อนถ่าย รัน Flutter27ซ้ำผ่าน
- [x] เผยแพร่ frontend ไป Worker เดิมและตรวจ metadata/ไฟล์ HTTPS — version37a192f3-62bc-4703-ac5c-2e19755b276b, rootและ15assetsHTTP200/hashตรงbuild; manifest/HTML/compiledapp/PushSWเป็นKindAlertและไอคอนno-cache; ไม่deployAPI ไม่ส่งPush/โทรจริง

ข้อจำกัดที่ต้องตรวจตามจริง: metadata ของ Home Screen ที่ติดตั้งไว้แล้วอาจคงชื่อ/ไอคอนในเครื่อง ไม่ถือว่าตรวจ iPhone จริงจากการตรวจเว็บ ผู้ใช้เปลี่ยนตัวสะกดจาก KinAlert เป็น KindAlert ในงานนี้; ไม่เปลี่ยนภาพ/ZIP เก่าที่เป็นประวัติออกแบบ

ผลส่งมอบ: แอปที่ URL เดิมใช้โลโก้ครอบครัวและชื่อ KindAlert แล้ว ผลตรวจ/ข้อจำกัดอยู่ docs/branding/kindalert-app-update.md; visual QA มือถือและแท็บเล็ตผ่าน assetถูกโหลดก่อนถ่าย; งาน model-training/ml และไฟล์เดิมที่ไม่เกี่ยวข้องยังคงอยู่ ไม่ commit/push ในงานเปลี่ยนแบรนด์นี้

## ข้อมูลส่วนตัว/สุขภาพ และความสัมพันธ์ครอบครัว — 2 พฤศจิกายน 2026

ขอบเขตที่อนุมัติ: หน้าเดียวชื่อ “ข้อมูลส่วนตัว” รวมข้อมูลทั่วไป/สุขภาพ/ผู้ติดต่อฉุกเฉิน ไม่แบ่งแท็บตามคำแก้ล่าสุด; สมาชิกในครอบครัวดูได้ตามคำตอบผู้ใช้ แต่เจ้าของข้อมูลแก้ไขเอง; เจ้าของกลุ่มกำหนดความสัมพันธ์; ป้าย “สมาชิก 2 คน” ไม่มี /5
Flow/ไฟล์/เกณฑ์ตรวจรับ: docs/superpowers/plans/2026-11-02-profile-family-relationships.md; กระทบ API domain/http, browser bridge, Flutter screens และ tests, deploy API/frontend เดิม ไม่กระทบงาน ml ที่ทำแยกอยู่

- [x] สำรวจโครงสร้างจริงและยืนยันสิทธิ์การมองเห็นข้อมูลสุขภาพกับผู้ใช้แล้ว
- [x] API บันทึก/อ่านโปรไฟล์และความสัมพันธ์ — 6 tests ผ่าน รวมสิทธิ์/validation/ไม่คัดลอกสุขภาพเข้าเหตุหรือ Push; TypeScript ผ่าน
- [x] เชื่อม browser state/ล้างข้อมูลและหน้าดู/แก้ไขโปรไฟล์ใน Flutter — หน้ารวมเดียว ไม่มีแท็บ; browser regression 2 เคส RED→GREEN ล้างทันทีเมื่อ logout และกัน late save
- [x] เพิ่มทางเข้าจากตั้งค่า/ครอบครัว, owner-only relation และจำนวนสมาชิก — widget 4 tests ผ่าน รวม save/cancel/ผู้ติดต่อ/readonly/ความสัมพันธ์; ป้ายสมาชิกไม่มี /5
- [x] ตรวจ RED→GREEN, check.ps1, layout มือถือ/แท็บเล็ต และ integration ข้อมูลสมมติ — contracts7/API43/browser43/Flutter37/analyze/build ผ่าน; visual capture390/768ผ่าน; live API6กลุ่มด้วยบัญชีสมมติ3บัญชีผ่านและล้าง fixture แล้ว
- [x] deploy API/frontend เดิม ตรวจเว็บจริง และบันทึกผล/ข้อจำกัด — API efac841d-ece7-4035-95f3-1967eab9ecf1 rollout100%; frontend006b2917-6986-43cf-af9a-d8e412aae598; root+15assetsHTTP200/SHA256ตรงbuild คงCron/secrets

ข้อกำหนดข้อมูล: ช่องว่างเป็นยังไม่ระบุ ไม่ใช่ยืนยันว่าไม่มีโรคหรือไม่แพ้ยา; แชร์เฉพาะสมาชิกปัจจุบัน ตรวจสิทธิ์ทุก request และไม่ส่งข้อมูลสุขภาพใน notification/AI

ผลส่งมอบ: หน้า “ข้อมูลส่วนตัว” พร้อมใช้ที่ URL เดิม เข้าจากตั้งค่าหรือแตะสมาชิกในครอบครัว; ผลตรวจ/ข้อจำกัดใน docs/personal-info.md ไม่อ้างการทดสอบกรอกข้อมูลบน iPhone จริงแทนผู้ใช้ งานไฟล์ ml/nearby ที่มีอยู่ถูกคงไว้ ไม่มีการ commit/push ในรอบนี้

## ปรับ UI ทุกหน้า — 2 พฤศจิกายน 2026

เป้าหมาย/ขอบเขต/flow/ไฟล์/วิธีตรวจ: docs/superpowers/plans/2026-11-02-ui-refresh.md; ปรับหน้าตาแอป KindAlert ทุกหน้า ผ่าน shared theme/widgets และเก็บรายละเอียด screens คง Flow/สิทธิ์/API เดิม

- [x] สำรวจหน้าจอจริง/สถานะ checkout และเลือกแนวขาว–แดงสะอาด ฟอนต์ไทยฝังในแอป
- [x] ปรับ theme/fonts/shared widgets และ app shell — Sarabun400–800พร้อมOFL, สี/ฟอร์ม/ปุ่ม/nav/card/notice/avatar/pill และพื้นที่หัวแอปสม่ำเสมอ
- [x] เก็บรายละเอียด SOS/login/family/history/profile/settings/AI/map ทุกหน้า — ภาพQAมือถือออกครบทุกflowหลัก; profileอ่านกระชับ/section icons, SOSเด่น, empty/historyและฟอร์มปรับตามชุดเดียวกัน
- [ ] ตรวจภาพมือถือ/แท็บเล็ต ตัวอักษรใหญ่ และ regression/build ทั้งชุด
- [ ] ตรวจ review และเผยแพร่ frontend URL เดิม พร้อมตรวจ HTTPS/hash

งานค้าง: กำลังปรับระบบภาพรวมและรายละเอียดตามหน้า; จะไม่ถือว่าผ่านจากการเปลี่ยน theme จนมีภาพและผลตรวจรองรับ
