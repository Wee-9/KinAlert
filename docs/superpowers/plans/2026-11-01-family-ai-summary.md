# Family AI Summary Implementation Plan

> Execute inline; user requests implementation and has authorized real text+role to Groq. Supersedes unimplemented ephemeral sender-only architecture in parallel-agency-analysis plan. One fresh whole-change review and one RED→GREEN important-fix pass.

**Goal:** After countdown, send original incident/GPS to family immediately while AI independently summarizes facts and recommends catalog agencies; both sender and authorized family can see the result.
**Spec:** latest request + approved KinAlert behavior/PDF. Text/role only to Groq, original message always visible, authoritative self/witness/GPS/ack preserved. Own-model training remains a proposal, not implemented or approved as a replacement.
**Architecture:** optional aiConsentVersion in immutable payload; server atomically creates incident+push jobs+one analysisJobs record. Trigger private internal analysis invocation via existing dispatch secret. Separate invocation budgets keep AI independent of Push. Cron recovers one AI job per invocation. Store result under incident.ai without changing original summary/payload hash/revision/acks. Existing demo endpoint remains synthetic-only.

## Constraints
- Provider openai/gpt-oss-20b via Groq already configured; no new runtime dependencies or paid service. No raw text/profile/token logging. Provider gets only incident text and reporterRole; no separate GPS/name/family IDs.
- Server REAL_AI_ENABLED defaults off; UI account-scoped opt-out before SOS, default on under explicit owner authorization, storage error defaults off. No new prompt during countdown.
- Groq3.8s timeout, perUID20/day and global200/day, no provider-outage auto retry. Durable job lease30s/max2claim attempts/expiry3min for crash recovery, bounded job count1 per invocation.
- Only medical/police/fire IDs accepted, numbers come from catalog. No diagnosis, severity guess, invented missing details, automated dialing or dispatch. Show AI uncertainty and original text. AI cannot invent a requested action if unstated.
- Existing auth/membership/recipient snapshot enforced for reading result; revoked sender/closed incident invalidates pending analysis. Preserve request idempotency, source data, status revisions, opened/ack and generic Push payload.
- Keep branch/current checkout and no new backups/worktrees per user preference. Existing6folderdelete refusal stands. Development/live tests synthetic-only, no real-user notifications/calls.

## Review focus
1. Durable family receipt/outbox cannot await AI; AI polling/loading cannot disable SOS/call/retry or alter frozen request.
2. Crash/lease race/close/revoke/late result cannot overwrite new status, acks, another family or create duplicate provider calls on ordinary retry.
3. Only server-produced validated analysis may be labeled AI; provider must never receive metadata or client-injected summary fields.
4. AI pipeline stays below50subrequests per invocation; internal trigger authenticated, quota/timeout/unavailable truthful, old clients and old no-consent retries remain compatible.
5. UI self/witness/original/AI/GPS/Push/ack remain distinct; dial URLs come from static catalog and button order stays fixed as results arrive.

## Tasks and acceptance
### 1. Durable analysis domain
- [x] RED tests: incident receipt/outbox before held AI; optional consent+flag, onejob on retry, concurrent lease, expiry/attempt limit, quota, closed/revoked sender, late finish preserves acks/status/original.
- [x] Add optional consent validation/canonicalhash compatibility and atomic analysis job on create. Implement analysis module claim/process/finish, dueAnalysis in Memory/Firestore, terminal jobs removed from due query. No model result supplied by client is trusted.
### 2. Provider and worker
- [x] RED provider tests for exact text/role forwarding, unknown fields rejected, output validation/timeout/429, witness prompts. Retain demo tests.
- [x] Add analyzeReal shared provider path with strict schema. HTTP creates job without waiting; private /internal/analyze trigger with existing dispatch auth, separate invocations and Cron recovery. Test internal auth/bounded transport/receipt independent of held summary.
### 3. Bridge and controller
- [x] RED tests: consent frozen only after5000ms/SendNow; no AI request during counting; old or cancelled session/result ignored; settings perUID; pending result polling does not block controls.
- [x] Remove unused pre-countdown provider hook, add optional consent to frozen request, attach sender AI from authenticated incident detail with guards/backoff. Opt-out stops new job creation. Legacy clients no consent stay unchanged.
### 4. Flutter and docs
- [x] RED widgets: family AI pending/ready/unavailable/uncertain + original visible, witness identity unchanged, direct catalog calls for sender/receiver, stable button order, no false delivery/ack. Settings disclosure/opt-out.
- [x] AI card with facts summary, explicit requested help when present, classification, catalog recommendation. Show loading/fallback states; result updates without moving phone targets. Version1.3.0+6; update guide/contracts/rubric and capture390/768.
### 5. Verification and delivery
- [x] Fullchecks/analyze/build; fresh review, fix Important with failing regression first. Synthetic live provider/Firestore job checks only, clean fixtures. Final102 tests, reviewer3Important fixed, live5checks pass.
- [x] Deploy reviewed API+flag and frontend to existing Workers preserving credentials/Cron. Verify asset hashes/guards/old paths. Publish branch and CI evidence, no force push or unrelated cleanup. 9asset hashes/3authguards pass; DraftPR1 and GitHubActions41317501355 success.
- [x] Update todo/ledger/validation with actual results and physical iPhone/iPad acceptance pending. No claim own model trained or semantic AI correctness certified. See docs/kinalert-1.3-validation.md.
