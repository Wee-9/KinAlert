# Incident Facts and Call Page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans inline. Steps use checkbox syntax. User confirmed the design flow; execute in current checkout, preserving existing unrelated work. No extra approval checkpoint or automatic commit/deploy.

**Goal:** แจ้งเหตุเสร็จ → AI ตัวเดิมสรุปข้อเท็จจริง/จำนวนผู้บาดเจ็บ/ความเร่งด่วน → เปิดหน้าโทรหน่วยงานแนะนำ
**Architecture:** Add optional structured `facts` to the backward-compatible analysis object; require them for new real-provider responses. Validate evidence against original text at provider and durable storage boundaries. Flutter displays facts and consumes the just-sent result once per incident to open its existing call page; browser supplies terminal incident status.
**Tech Stack:** TypeScript/Node tests, Groq openai/gpt-oss-20b, Flutter/Dart, existing browser bridge.
**Spec:** `docs/superpowers/specs/2026-11-02-incident-facts-and-call-design.md`

## Global Constraints
- Existing provider/model, role authority, original text/GPS, independent family receipt/Push, catalog call numbers, settings/quotas remain.
- Unknown injured count is null, never inferred as zero. Urgency levels: urgent/concern/unknown; no diagnosis or claim of safety.
- Updated by user's correction: one catalog-only tel handoff after AI completion for the current sender flow, with a focused single-number page and explicit phone-system call confirmation. Multiple agencies do not create multiple handoffs. Original no-tel design is superseded.
- Legacy/demo results remain readable. Preserve unrelated dirty checkout; no new worktree per recorded project preference.

## Review Focus
1. Counts referring to vehicles/bystanders or negation must not become confirmed injured counts.
2. Stale/closed/cross-account sender result must not trigger a call page.
3. Navigation away/back before late result must not pull user back to calls.
4. Pending→ready result while calls visible must not move call targets or change their numbers.
5. New facts missing or invalid must fail closed while original and calls remain available.

## Task 1: Structured provider result and persistence
**Files:** `services/api/src/family/ai.ts`, new `incident-facts.ts`, `analysis.ts`, `contracts/ai-analysis.schema.json`, `services/api/test/family-ai.test.ts`, `family-summary.test.ts`.
**Interfaces:** optional `facts` on legacy analysis; new real responses require it. `facts` contains `event:{description,evidence}`, `injured:{count:number|null,description,evidence}`, `urgency:{level,reason,evidence}`, `observations:[{description,evidence}]`. `validateAnalysis(value, originalText?)` validates shape and evidence; `analyzeReal` requires facts. `finishAnalysis` passes original text and records v4 for facts.
- [x] Write RED tests for paraphrased summary with grounded facts; exact/Thai/word counts, missing/vague count, unrelated number/negation, bad evidence/fields, witness/old/hypothetical instructions and legacy demo; persistence rejects invented evidence and retains original/acks.
- [x] Run `node --experimental-strip-types --test services/api/test/family-ai.test.ts services/api/test/family-summary.test.ts`; expect new assertions to fail because facts are rejected or required facts absent.
- [x] Implement schema, focused fact validator, provider prompt and durable validation. Keep demo schema old. Real response uses strict schema with required facts, bounded strings/lists and original evidence; requestedHelp remains quoted.
- [x] Run same tests and API typecheck; expect exit 0. Update task result in ledger/todo.

## Task 2: Summary UI and automatic call page
**Files:** `apps/kinalert/lib/kin_alert_app.dart`, `screens/ai_summary_screens.dart`, `screens/sos_screens.dart`, `apps/kinalert/browser/src/family.mjs`, existing browser tests, new `apps/kinalert/test/incident_facts_test.dart`.
**Interfaces:** browser `sentIncident` includes server status when polling. Flutter uses `sos.receipt.incidentId` plus `sentIncident.id`, status, uid/family and local navigation to guard navigation. Only a result for an observed current send can trigger; a ready snapshot on initial app load cannot auto-open old incidents. New analysis facts remain optional to UI.
- [x] Write RED widget tests: factual summary rows, unknown/legacy fallback; pending→ready auto-opens once and highlights recommendation; no call bridge invocation; no reopening after back/poll, navigating away/back, old detail/logout/new incident, no agencies, unavailable/disabled/closed; existing call positions stable while page visible. Browser RED test for terminal status.
- [x] Run targeted Flutter/browser tests; expect missing fact rows/auto-navigation/status to fail.
- [x] Add fact rendering and stable call button styles/keys. Keep fixed call-target order. Store pending automatic-call candidate from new sending→active transition or current pending receipt; cancel candidate on user navigation and consume on ready result. Reset on account change/new SOS. No provider wait blocks buttons.
- [x] Run new and existing summary/widget/browser tests; expect exit 0. Capture new UI at 390×844 and 768×1024 with actual Thai fonts and no overflow, inspect images. Update ledger/todo.

## Task 3: Integration verification and delivery record
**Files:** `docs/family-ai-summary.md`, `docs/family-ai-evaluation.md`, this plan, spec, `todo.md`; QA artifacts under ignored `.tools/qa`.
- [x] Update current docs for v4, new unknown/urgency fields and internal call navigation; historical evaluation remains labeled v3 and does not certify v4.
- [x] Run `scripts/check.ps1` with full log; expect contracts/API/browser/Flutter/analyze/release build exit 0. Investigate named failures before completion.
- [x] Use one fresh reviewer per requesting-code-review skill for scoped change with spec/plan and Review Focus, excluding unrelated edits. Resolve Important/Critical findings with RED→GREEN and relevant checks.
- [x] Record evidence/limitations; current version not deployed unless authorized later, real-device/real-provider validation distinct from mocked tests. Mark only verified work complete. No automatic commit, push, or deployment.

## Execution record

### Production deployment authorized and complete

User explicitly requested publication. API v4 `019da3e6-066e-4e5d-a8d1-b3d3fc69b45f` and frontend `4d7db171-8185-4a0d-a66b-20870c29615c` now100% live on existing origins, preserving secrets/vars/Cron. Published frozen tested release60files, excluding unreferenced WIP AEDv3; retained existing v1/v2 map/fire data. Verified39publicasset HTTPS/SHA256 matches and3unauthenticated guards401. Live synthetic three-account API check passes durable receipt, v4/count1/medical primary, ack/role/original, onejob retry and revoked/outsider denial; fixtures cleaned, one global quota attempt retained. Production Flutter browser with stubbed bridge shows1669only/onehandoff/back-no-repeat at390/768. Logs `incident-deployed-assets.json`, `incident-deployed-api-live-result.json`, `incident-deployed-browser.json` in `.tools/qa`. Native iPhone call-screen handoff still requires physical device check; no real emergency calls or real-user notifications. This supersedes earlier not-deployed status below. No commit/push.

### User correction: single agency and native phone handoff

User clarified that collision should open1669 directly, rather than show3 choices. Added focused agency card from first recognized AI recommendation, one guarded postFrame handoff through existing catalog call bridge, and explicit alternative-agency selection. Removed all3 phone buttons from the default stored/AI-waiting page; manual catalog remains reachable on demand. Provider prompt orders the existing agency list with primary first; no schema/model change.

TDD: original single-page assertions4 RED failures; passing widget16, then added pending-page no3buttons RED and reviewer navigation-before-handoff race RED. Both fixed and final targeted17/capture passed. Reviewer found1Important postFrame cancellation race; callback now rechecks dismissal/signed-in/opening-incident plus original identity/status guards. Synthetic actual Groq collision check returned medical primary/count1 in803ms. No real tel handlers invoked during tests; fixture bridge only. Final suite/build evidence recorded in todo after completion. Native iPhone/Safari launch remains device-dependent and untested physically; single-number button is fallback. No deployment/commit/push in this correction.

Final correction verification: `scripts/check.ps1` exit0, contract7/API53/browser50/Flutter50 passed, optional capture skip1; analyze clean, release build succeeded. Targeted summary+incident capture tests17 passed; new390 screenshot inspected and captures also cover768. Logs `.tools/qa/incident-single-phone-final-check.log` and `incident-single-phone-final-ui.log`. No unrelated changes reverted.

Baseline: targeted existing API/provider+persistence tests 10/10 passed before code changes. Current checkout branch codex/parallel-agency-analysis has pre-existing unrelated changes; preserve them. User's flow confirmation authorizes implementation; inline execution selected as routine implementation detail, no repeated permission request.

Completed 2 Nov 2026. Final `scripts/check.ps1` exit0: contract7, API53, browser50, Flutter48 passed (one pre-existing optional visual capture skipped), TypeScript/Flutter analyze clean and release build succeeded. Final capture command `flutter test --no-pub test/incident_facts_test.dart --dart-define=CAPTURE_INCIDENT_UI=true` passed9; inspected 390×844/768×1024 images with real Thai/icon fonts. `git diff --check` clean (line-ending notices on unrelated existing files only).

Review: fresh read-only reviewer identified two Important findings, no Critical: (1) suffix denial/questions/unconfirmed and resolved historical counts could pass, (2) manual navigation before first receipt could re-arm auto calls. Both reproduced with failing tests before fixes; final suite above includes their regressions. Additional RED→GREEN test prevents a null-count description from presenting bystanders or an unverified number as injured. Count checks conservatively reject ambiguous supported-text patterns; they are not a complete Thai semantic parser.

Live provider: direct Groq smoke with four synthetic incident messages, no production incident/Push/account mutation. First pass2/4 accepted (invalid quotes/missing reason/inferred count rejected). Improved explicit prompt checks and example; second pass4/4 accepted, HTTP200, elapsed599–1073ms. Collision count1/medical, missing count and urgency unknown, uninjured witness not assumed to be injured, vague count remains nonnumeric. This is development smoke, not held-out accuracy, medical certification, or real-device acceptance. Detailed results `.tools/qa/incident-provider-smoke.json`; final full check `.tools/qa/incident-final-check.log`; captures `.tools/qa/incident-{390,768}-{calls,facts}.png` and `incident-final-visual.log`.

Delivery limits: preserved checkout/branch and pre-existing work; no commit, push, deployment, real calls or real notifications. Real iPhone/PWA acceptance and broader semantic evaluation remain separate. Existing build notices for deprecated pwa strategy/CupertinoIcons font lookup remain; build exit0 and MaterialIcons render in captured new UI.
