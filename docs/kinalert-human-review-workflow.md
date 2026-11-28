# KinAlert human review workflow — draft v0.2

**วิธีที่เลือกใช้อยู่ตอนนี้: ตรวจคนเดียว** ตามคำขอล่าสุด ใช้ [คู่มือภาษาไทยสำหรับตรวจคนเดียว](kinalert-single-review-th.md) และ CSV แบบย่อใน `.tools/ml-runs/2026-11-02/single-review/` กรอกเฉพาะ reviewer_1 สี่ช่องแล้วใช้สถานะ `single_reviewed` ระบบจะบันทึกเป็นการตรวจคนเดียวและไม่อ้างความเห็นพ้องของสองคน

ขั้นตอนสองผู้ตรวจด้านล่างเป็นทางเลือกเดิม หากเลือกคนเดียวไม่ต้องกรอก reviewer_2 หรือ adjudicated

## Files

- `human-review-blind-queue-v0.2.csv`: 144 rows from 72 existing synthetic scenario groups. Each group has one single-line example without an explicit help request and one with a request. The CSV hides the provisional labels and existing train/validation/test split.
- `human-scenario-authoring-template-v0.2.csv`: 228 scenario slots (`new-001`–`new-228`); 85 AI-authored fictional draft scenarios are filled and marked in `author_notes`, and 143 slots remain blank. All 228 rows are still unreviewed until people complete annotation.
- `human-review-queue-v0.2.csv`: existing provisional-label reference. Do **not** show this to reviewers before independent annotation; consult it only during later adjudication.

The 144 blind-queue rows are examples, not 144 independent scenarios. The scenario-group ID identifies the two related examples. The existing pool has 72 independent groups plus 85 AI-authored draft groups (157 candidate groups total). Reviewers must check that a draft is understandable and distinct, edit or replace it if needed, and only then annotate it. Draft text is not a human label or training evidence. At least 78 distinct new groups are needed to reach 150; use more of the 228-row template if needed, up to 300 total groups.

## Annotation procedure

1. Use fictional role-play descriptions only. Do not copy actual emergency reports or add real names, phone numbers, precise addresses, or other personal information. The new `new-001`–`new-085` examples were drafted by AI; review/edit them before labeling.
2. Two reviewers independently fill their own columns before comparing answers. Keep the existing provisional-label reference hidden during this step.
3. For agencies, enter a JSON list with zero, one, or multiple IDs, for example `[]`, `["medical"]`, or `["medical","fire"]`. `[]` means the reviewer clearly sees no current agency recommendation. For unclear or insufficient information, set the separate uncertainty field to `unclear` and explain briefly; do not use `[]` as a synonym for “unknown” or “safe”.
4. For family summaries and requests, enter a JSON list of exact quotes copied from that row's `incident_text`. Preserve negation, who is affected, timing, and whether the reporter is a witness. Use `[]` for no explicit request. Do not rewrite or infer facts.
5. After both reviewers finish, compare disagreements and fill the adjudicated columns. Record the status as `agreed`, `adjudicated`, or `needs_domain_review`; do not force agreement on an uncertain case.
6. Count accepted, distinct scenarios by unique `scenario_id`, not by the number of paraphrases or CSV rows. Keep versions of the same event in one scenario group and one eventual dataset split. AI-authored text counts only after reviewers independently check it and finish its labels.

For all three annotation targets, fill both reviewers' fields and the adjudicated fields. Use `clear` or `unclear` in the uncertainty fields. `agreed` requires both reviewers and the final fields to match exactly after JSON list ordering is normalized; use `adjudicated` when the reviewers differed and a final decision has been entered. Rows marked `pending_independent_review`, `not_started`, or `needs_domain_review` are excluded from the training dataset. An `unclear` label stays explicit and must not be converted into a negative agency label.

## Build the reviewed dataset

After saving the completed CSVs, run from the repository root in PowerShell:

```powershell
& 'C:\Users\ADMINS\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe' -m ml.kinalert.reviewed_data --blind-queue .tools/ml-runs/2026-11-02/human-review-blind-queue-v0.2.csv --authoring-template .tools/ml-runs/2026-11-02/human-scenario-authoring-template-v0.2.csv --output-dir .tools/ml-runs/2026-11-02/human-reviewed
```

The command validates agreement, catalog IDs, uncertainty values, and exact quote substrings; assigns each scenario group wholly to one deterministic train/validation/test split; and writes `kinalert-human-reviewed-v0.1.jsonl` with `human-reviewed-manifest.json`. The manifest reports source hashes, excluded rows, and per-label group support. It always sets `replacement_ready` to `false`; this export alone does not train a model or establish that either AI task can replace Groq.

After the manifest reports adequate rows in all three splits, the separate human trainer can be run with `python -m ml.kinalert.train_reviewed --dataset-jsonl .tools/ml-runs/2026-11-02/human-reviewed/kinalert-human-reviewed-v0.1.jsonl --output-dir .tools/ml-runs/2026-11-02/human-reviewed-models`. It refuses empty/unverified inputs, drops `unclear` examples from agency-routing training, and writes a research report with `replacement_ready=false`. Its artifacts are not connected to the app.

## After annotation

- Confirm all annotation fields are complete or explicitly marked `unclear`/`needs_domain_review` before training.
- Review per-label support and difficult cases. Ensure medical, police, fire, multi-agency, no-recommendation, witness, negation, past/hypothetical, and insufficient-information cases are represented.
- Create fresh group-level train/validation/test splits after annotation. Keep human-reviewed test groups sealed while choosing features, thresholds, or model settings.
- Do not call the current synthetic model results human accuracy. Do not connect experimental weights to the app until the human-reviewed evaluation and device/app checks are satisfactory.

## Field format

Agency and quote columns use JSON arrays, even when there is only one item. Leave a reviewer column blank until that reviewer has assessed the row; use `[]` only after explicitly deciding there are no applicable labels/quotes. The form omits a split column so reviewers cannot see which future model split an example may join.
