# KinAlert Readiness and Delivery Implementation Plan

> Use superpowers:executing-plans inline; user already requested continuous improvement to completion. One fresh final reviewer after tasks, not per task. Existing PDF/behavior scope approved; no repeated design approval.

**Goal:** Finish practical readiness and handoff gaps in the approved KinAlert PWA, keeping SOS fast and its data truthful.
**Architecture:** Keep current Flutter snapshot bridge/API. Add public capability metadata to snapshots, derive presentation from it, validate forms before bridge calls, and run secret-free CI checks without deployment.
**Tech Stack:** existing pinned Flutter/Dart, Node24, FirebaseJS, Workers TypeScript; no new runtime dependency.
**Spec:** docs/resq-family-design.md and docs/ui/KinAlert-UI-Final.pdf; approved self/witness/5s/4s behavior and synthetic-only Groq scope remain binding.

## Global Constraints
- Existing user authorization to implement continuously and publish updated app on existing origin persists. No purchases, actual emergency calls, real-user Push tests or new credentials.
- No new backups/worktrees/snapshots (user preference), no HEAD available in root Git; work in place without commits/push. Keep ledger manually because helper scripts require commits.
- Six previously denied folder removals remain blocked; no attempts to bypass automatic approval review.
- No truth claims from registration alone: permission, installation and actual display are separate. No fabricated online/family-safe status.

## Review Focus
1. Revoked Notification permission and missing device registration cannot be shown as enabled; current device and other devices remain distinguishable.
2. Switching accounts or starting SOS during capability checks cannot leak stale test results or delay/cancel SOS.
3. Validation does not block phone access; transient errors must remain visible, removable and actionable without revealing raw credentials.
4. Readiness/active-incident UI must fit 390/768 and large text without pushing core actions out of reach or navigating away from armed SOS.
5. CI must not need credentials/deploy/rewrite source locks, and legacy IDs are retained for installed client continuity.

## Task1: Capability truth
Files: browser/src/family.mjs; browser/test/family-browser.test.mjs; lib/screens/settings_screens.dart.
Interfaces: snapshot.notificationPermission, isIos, pushSupported, currentInstallationId, lastSyncedAt (successful bootstrap timestamp), structured test success flags.
- [x] Add failing browser tests for denied permission with existing server registration, permission changes, current installation, session reset and successful-sync timestamp.
- [x] Expose capability metadata without IDs/tokens beyond existing opaque installation ID; refresh permission snapshot on visible return, never request permission automatically.
- [x] Update settings truthful separate permission/registration and explicit this-device labels. Test regressions RED→GREEN. Expected browser/Flutter suites green.

## Task2: Input/action feedback
Files: lib/kin_alert_app.dart, screens/settings_screens.dart, family_screens.dart; browser/src/family.mjs and tests.
- [x] Reproduce local bridge exception hidden by empty snapshot.error and stale notice/test state after session reset.
- [x] Test input validation before backend calls; errors Thai and dismissible. Login existing password not arbitrarily strengthened.
- [x] Implement form validation, sensible autofill/keyboard/visibility toggle, Thai expected errors, copy-invite success feedback; clear stale feedback on new action/session changes.
- [x] Add cancel/confirm dialog for revoke device; identify this vs another device and keep SOS phone independent. Expected all affected tests green.

## Task3: Preparation and active events
Files: screens/sos_screens.dart, settings_screens.dart, kinalert_ui_test.dart, visual_capture_test.dart.
- [x] Test compact preparation status and navigation to family/settings; enabled does not mean delivery; SOS stays accessible. Test active count from actual status only.
- [x] Add compact hints below SOS/phone actions, real recipient-with-device count, current permission and active-events shortcut; no map/online/ack fiction. Settings gives next concrete step for Home Screen/permission and shows last successful server sync.
- [x] Render34fixtureviewsat390x844/768x1024; existingtext1.4SOS regression retained. Physical Safari/full large-text acceptance remains manual.

## Task4: Reproducible handoff
Files: .github/workflows/family-checks.yml, scripts/check-contracts.mjs, scripts/check.ps1, docs/development.md, docs/v1-acceptance.md, docs/deploy-family.md.
- [x] Validate JSON schema/catalog/index structural relationships with Node builtins; regression test RED missing checker→GREEN4 cases. Not a full schema validator.
- [x] CI uses official actions/pinned SDK, npm ci from lockfiles, API/browser tests+tsc, contracts, rules-only evaluation, Flutter analyze/test/release build. No Groq/service-account/deploy secrets, no cloud side effects.
- [x] Local commands tested and YAML parsed; existing installed SDK revision verified against official tag rather than cloning a second SDK. Updated acceptance/owner/deploy/rollback docs; actual Ubuntu/GitHub/freshclone remains external prerequisite.

## Task5: Verify and publish
- [x] Full check82tests/analyze/releasebuild/34fixtureviews; freshreview0Critical/3Important/0Minor; all3ImportantRED→GREEN and final suite green, no rereview.
- [x] Frontend published same Worker version0c8ef954-2793-47f8-a1ae-ff525d2b3a3c;9asset hashes/HTTP200/configcache/API401 and actual login/validation at390/768 verified. No API runtime deploy.
- [x] Exact results/remaining external acceptance in todo and docs/kinalert-1.2-validation.md; no false physical/GitHub/cleanup completion.

Ruling: work improves approved behavior and delivery, no new product direction; readiness metadata remains local capability+server snapshot, not background tracking. Cost if wrong: more prompts may be wanted later, but no new data shared or cloud AI activated.
