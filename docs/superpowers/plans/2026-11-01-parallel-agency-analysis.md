# Parallel Agency Analysis Implementation Plan

> Execute inline with executing-plans. User approved continuous implementation and specifically authorized real incident text+reporterRole to Groq Free. No new design approval cycle. One fresh final review and one important-fix pass.

**Goal:** After countdown expiry or Send Now, notify family and recommend an agency in parallel; calling never waits for either.
**Spec:** latest user request overrides synthetic-only and during-countdown AI timing in docs/resq-family-design.md; retain approved KinAlert PDF UI, self/witness,5s,immutable retry, membership/privacy and truthful delivery statuses.
**Architecture:** freeze and submit original/rule incident as before. Separate ephemeral recommendation analysis begins only at send boundary and never mutates persisted incident/outbox. New authenticated API accepts text+role+consentVersion, forwards only text/role to existing Groq model; current demo endpoint unchanged. Flutter highlights fixed-order catalog buttons.
**Stack:** current Flutter/Dart/Node/Firebase/Workers/Groq pins, no new dependency or paid service.

## Constraints and rulings
- Approved provider: Groq Free. Only user's text+role go to provider. No separate GPS/family/contact/UID fields, no raw request logging. Text itself may contain personal details; UI must say this and link provider data policy, not promise zero retention.
- Global server feature flag defaults off; production enabled only after tests and existing approval. App AI enabled by default for this requested behavior; settings can disable before starting SOS, scoped to account on this installation. No extra prompt while reporting. Storage failure defaults off on load.
- Quota20requests/user/day and global200/day, no automatic AI retry; provider3800ms timeout, client4s deadline. Quota/provider/malformed response → explicit fallback. Model can return only medical/police/fire IDs; phone values always catalog1669/191/199, no diagnosis/dispatch/autodial.
- Keep origin/auth/installation IDs. User requested no backup; work in current directory on codex/parallel-agency-analysis, no worktree/snapshot. Preserve previous6folderdelete refusal; do not bypass.
- Actual development/live provider tests use synthetic examples only. No real emergency calls/notifications to real users. Existing GitHub delivery authorization supports publishing reviewed changes; no forced push or blind merge.

## Review focus
1. Held/failed AI cannot delay durable family submission, disable calls, mutate frozen retry or resubmit AI on retry.
2. Cancellation, hidden countdown, new SOS/account/reset must ignore stale AI; no request before countdown completion.
3. Provider receives only allowed data; absent consent, server flag, invalid/excess fields and overquota never invoke provider.
4. Model IDs/numbers/text cannot become arbitrary dial URLs; buttons do not move/change agency under the user's finger when late results arrive.
5. Count/rate/free quotas and timeouts work with real async failures; sender/family status must not imply provider acceptance means displayed/read/ack.

## Tasks
### 1. Controller tests and parallel boundary
- [ ] Add RED tests in browser/test/sos.test.mjs: noAIat4999,5000startsAI+submit,heldAIreceiptactive,timeoutfallback,late/resetignored,invalidresultfallback,retryoneAI/frozenpayloadunchanged,cancelnone.
- [ ] Move analyze call out of arm into send boundary; state.recommendation={status:pending|ai|fallback,analysis}, max4s driven by controller clock/tick. Same payload/idempotency and generations. Browser suite GREEN.
### 2. Trusted AI endpoint
- [ ] RED tests for real allowed payload/textRoleOnly/extraGPSdenied/consent/timeout/malformed and HTTPflag/auth/quotas/no-family-sendblocking.
- [ ] Add analyzeReal alongside demo using shared provider implementation; validate before forwarding, require consentVersion='2026-11-01-v1',1..1500chars,self/witness. No caller IDs/phone suggestions outside enum.
- [ ] New /ai/recommend endpoint with optional Services.analyzeReal, REAL_AI_ENABLED, separate perUID/global daily budgets; no changes to persisted incident.analysisSource='rules' or old demo restrictions. API suite+tsc GREEN.
### 3. Browser integration
- [ ] RED bridge tests: AItext/roleonlyafterSendNow,noGPS/names,disablemeansnocall,accountpreferenceisolation,403/offlinefallback,stale callbacks ignored.
- [ ] Wire analyze closure to authenticated /ai/recommend and account-scoped preference. Session reset clears transient result; old devices remain supported. No uncontrolled local/cloud data logging.
### 4. UI
- [ ] RED Flutter tests for pendingAIwithcallaccess, AIrecommendedagencyvalid, fallback/off/source truthful, stablebuttonorder, settings toggle; preserve responsive/largefont/self-witness.
- [ ] Show recommendation card directly during submitting/retry/active, separate from receipt/Push status; render fixed1669/191/199 buttons and badge labels without reordering. Manual phone page uses same catalog ordering and indication.
- [ ] Settings disclosure/toggle and readiness copy explain text to Groq and no separateGPS/names; update appversion1.3.0+6 and docs/contracts commentary. Visual fixture check390/768.
### 5. Verify and publish
- [ ] Fullchecks/analyze/releasebuild; one fresh read-only final review and RED→GREEN important fixpass.
- [ ] Synthetic-only provider/endpoint live check in own project with disposable accounts; cleanup fixtures. No real text/precise location/real notifications sent by agent.
- [ ] Deploy API flag+frontend on current Workers preserving secrets/Cron, verify public assets/auth/default oldclient behavior. GitHub branch/CI and concrete handoff. Physical iPhone/iPad acceptance remains user QA, no completeness fiction.
