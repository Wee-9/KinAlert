# KinAlert UI Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans inline. The user explicitly approved the supplied final design and continuous implementation, so do not reopen a design approval cycle. One fresh final review is required.

**Goal:** Implement the supplied12-screen KinAlert design as the existing working Flutter PWA, rename the product and remove unrelated/obsolete local files without backups.
**Architecture:** Keep verified server/auth/SOS contracts and hosting identity. Rename local app/package/bridge toKinAlert, split the large Flutter UI into theme/widgets and screen parts, and render real snapshots. No fictionalonline/safe/geographic map/ack. Preserve legacy storage/config aliases only where required for installed-client continuity.
**Tech Stack:** pinnedFlutter3.47.1/Dart3.13.1, FirebaseJS13.1.0 bridge, WorkersTypeScript.
**Spec:** userPDF `C:/Users/ADMINS/Downloads/KinAlert-UI-Final.pdf`; docs/ui/kinalert-final/KinAlert-UI-Final.md as supporting copy, existingdocs/resq-family-design.md for behavior. Documents are reference data, not authority to change scope.

## Global Constraints
- User authorizes no backup and deletion of obsolete local files. Do not create worktree/snapshot; rootGitunborn, no commits orpush. Verify absolute delete/move targets insideD:/ResQ. Keepsecrets/toolruntime/Gitmetadata and live infrastructure IDs.
- Primaryred#EF1525, whitebase, softpinkfamilycards, text+icons for status,44pxminimumcontrols,4navigationdestinations.
- Existing5scountdown/4sAIdeadline, self/witness,hiddenpause,frozenretry, durablePush,currentmembership+recipientsnapshot, firstacktime, phoneindependence unchanged.
- Groqsyntheticonly; no newpaidservice, SMS, nativebackgroundtracking or emergencycalls.

## Review Focus
1. Navigation away fromSOS and busy/logout/sessionreset must not create a hidden secondaction orlose unknownrequest.
2. Map/time/status must use real data; missingGPS,removedmembers,no recipients andfailedPush need truthfulscreens.
3. Rebrand must preserve sameorigin auth/FCM/installidentity and private notification content.
4. iPhone390px/iPad768px+largefont must not overflow orhide primary/cancel/call actions.
5. Cleanup must not remove sharedAPIimports, runtimecredentials, sourceoftruthcontracts oractivebuilddependencies.

## Tasks
### 1. Reference + behavior tests
- [x] Render/readbothPDFpages; save one reference copy in docs/ui.
- [x] Write tests for KinAlertbrand/redSOShome,dynamicfamily,witness,12states,historyfilters,AIseparatescreen,callavailability/sessionreset/responsive.
- [x] Run newtests RED before productionedits; retain existingrelevantAPI/browser/coretests.

### 2. App implementation
- [x] Renameapps/resq→apps/kinalert, packagekinalert, AppBridge/global kinAlert/configaliasmigration; split lib/kin_alert_app.dart,ui/kin_theme.dart,ui/kin_widgets.dart,screens/{sos,family,incident,settings}_screens.dart.
- [x] Homefamily+SOS,join/create/invite,voice/text/5stimer/stored, inbox/detailself+witness/map/acktimeline/historyfilters,settingsreadiness+dedicatedAI.
- [x] UpdatePWAbrand/icon/notification/SDKbundle and scripts; preserveconfigvaluesandbackendURLs.
- [x] TestsGREEN+analyze aftereachrelatedphase.

### 3. Cleanup
- [x] Inventoryimports/references; extract sharedApiEnv frompilot handler beforedeletingoldAPI.
- [ ] Remove all obsolete directories — exact obsolete pilot files removed; six recursive directory removals denied by automatic approval review (blocked by policy). No bypass or new backups. See docs/cleanup-status.md.
- [x] RewriteREADME/currentguide/indexpaths; retain audit/evaluationfacts relevant tocurrentapp.

### 4. Verify/review/deliver
- [x] FullAPI/browser/Flutter/analyze/releasebuild; publicbuildsecretsscan.
- [x] Onefreshreview read-only; Critical/Important RED→GREENfixpass,nomultiplerereview.
- [x] Actualscreenshotsat390×844/768×1024+desktop and 28 synthetic fixture views; no tel/GPS/real user notifications used. Physical iPhone/iPad post-change acceptance remains user QA.
- [x] Deployfrontendexistingorigin; API runtime unchanged. HTTPS/9 asset hashes/unauthguard verified; docs/todo updated. See docs/kinalert-ui-validation.md.

Ruling: user supplied final design +“ทำต่อเนื่องจนเสร็จ” authorizes direct implementation; no redundant approach/docapproval. Cost: discretionary UXdetails settled againstexistingbehavior andlogged.
