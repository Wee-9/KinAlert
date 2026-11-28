# KinAlert local model experiments

The currently selected annotation workflow uses **one reviewer**. Slim forms are in `.tools/ml-runs/2026-11-02/single-review/`; fill the four `reviewer_1_*` fields and set `review_status=single_reviewed`. The importer and trainer preserve the single-review provenance and protocol counts, without claiming two-reviewer adjudication. See [the Thai instructions and exact import command](../docs/kinalert-single-review-th.md). Dual-review commands below remain available as an alternative.

These scripts train small CPU research baselines using only the bundled Python runtime and NumPy. They do not import or call the live app, Firebase, Groq, or a network service.

## Re-run the preparation and training

From the repository root in PowerShell:

```powershell
& 'C:\Users\ADMINS\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe' -m ml.kinalert.train --xlsum-dir .tools/datasets/xlsum-thai --output-dir .tools/ml-runs/2026-11-02
```

The XL-Sum Thai split files must exist locally. Preparation checks their expected counts, fields, BBC Thai HTTPS URLs, and unique IDs before training. It records SHA256 hashes but cannot authenticate the missing original archive checksum.

The run creates four local JSON model artifacts, a JSON dataset manifest, a human-review CSV, held-out predictions, and a metrics report beneath `.tools/ml-runs/2026-11-02/`. `.tools/` is ignored by Git; the 98.7 MB news split files and these weights are not published with source. XL-Sum is restricted to non-commercial research under CC BY-NC-SA 4.0; ask the rights holder/review the license before redistributing a dataset derivative or using it commercially.

To regenerate only the dataset and annotation materials (without training), run `python -m ml.kinalert.prepare --xlsum-dir .tools/datasets/xlsum-thai --output-dir .tools/ml-runs/2026-11-02`. It produces a 144-row blind queue from 72 existing scenario groups and a 228-slot template. Currently 85 slots contain AI-authored fictional drafts (review/edit before labeling), with 143 blank; there are 157 candidate scenario groups including the original 72, but human-reviewed rows are still zero. At least 78 distinct new groups are needed to reach 150 after review. The template writer preserves existing content if preparation is repeated. See [the human review workflow](../docs/kinalert-human-review-workflow.md). Keep `human-review-queue-v0.2.csv`, which contains provisional labels, hidden from reviewers until independent annotation is complete.

After two reviewers have completed the blind queue and the new-scenario template, `python -m ml.kinalert.reviewed_data --blind-queue <path> --authoring-template <path> --output-dir .tools/ml-runs/2026-11-02/human-reviewed` validates and exports only agreed/adjudicated human rows to group-isolated JSONL. Pending and unresolved rows are counted but excluded; exact source quotes, label catalog values, duplicate IDs/text across groups, and group-level label consistency are checked. This is an **ingestion/export step**, not model training or a replacement-ready claim. Currently the actual review inputs still contain zero human-reviewed rows.

Once that output contains enough reviewed rows in all three splits, run `python -m ml.kinalert.train_reviewed --dataset-jsonl .tools/ml-runs/2026-11-02/human-reviewed/kinalert-human-reviewed-v0.1.jsonl --output-dir .tools/ml-runs/2026-11-02/human-reviewed-models`. It verifies the companion manifest and data hash, excludes `unclear` rows from agency routing, and writes three separately named human-reviewed artifacts plus `human-training-report.json`. This CLI refuses an empty dataset. Do not run it on test fixtures; the current generated dataset is empty and not trainable.

## What is trained

- `kinalert-router-synthetic-v0.2.json`: multilabel medical/police/fire recommendation from the reporter role and incident text.
- `kinalert-family-summary-synthetic-v0.2.json`: selects one source passage for family viewing.
- `kinalert-family-help-synthetic-v0.2.json`: selects a passage containing the reporter's request for help.
- `xlsum-thai-extractive-weak-v0.1.json`: separate news-domain sentence selector trained against lexical-overlap weak labels. It is not a KinAlert model or an emergency dataset.

All artifacts store the learned IDF/coefficients/thresholds and a checksum. Thresholds are selected on validation only. Test metrics are reported once. The KinAlert examples are synthetic, provisional, and unreviewed; groups are separated but common presentation templates overlap. The news reference alignment is weak and can miss abstractive paraphrases. Neither score validates real incident handling, clinical or dispatch advice, or production use.

KinAlert v0.2 includes paired line-break and single-line synthetic variants in each scenario group. Family inference ranks deduplicated 120/80/40-codepoint overlapping windows, tuned/evaluated as one selected passage per report. Exact source offsets are retained. Current inline family-summary metrics are poor; do not use this selector for live family alerts. `ml/kinalert/inference.py` reloads the JSON artifacts locally. No user-facing app is wired to these experimental weights.
