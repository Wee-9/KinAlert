# KinAlert local model baseline — 2 November 2026

## Scope

Ran a local CPU experiment from existing project sources. No live Firebase/Groq/API/app call, real incident data, family data, or production model switch. All KinAlert targets were generated from assistant-authored synthetic scenario seeds. **Human-reviewed KinAlert rows: 0.**

## Data and run

- XL-Sum Thai v2 local JSONL: 8,268 rows (train 6,616; validation 826; test 826), 98,701,971 bytes. Required fields, HTTPS BBC Thai URL domain/path, expected split counts, and globally unique IDs passed. Individual split SHA256 hashes are recorded in `.tools/ml-runs/2026-11-02/dataset-manifest.json`. The original tarball/checksum was unavailable, so the split files were not cryptographically authenticated against the upstream archive.
- KinAlert dataset v0.2: 3,456 synthetic variants grouped into 72 scenario groups; train 2,112, validation 672, test 672. Each scenario has a line-break and inline-text rendering kept in the same split. Local annotation materials include a 144-row blind queue (two examples per group, no provisional labels or split information) and a 228-slot template. It now contains 85 AI-authored fictional draft scenarios and 143 blank slots; with the existing 72, that is 157 candidate groups awaiting independent review. Human-reviewed labels remain at 0. See [the human review workflow](kinalert-human-review-workflow.md).
- Runtime: Python 3.12.14, NumPy 2.3.5, CPU. The XL-Sum fit took 416.496 seconds. Final KinAlert v0.2 fit/data preparation took 31.9 seconds; the complete refresh including prediction export took 69.296 seconds. RTX 2050 was not used; PyTorch/scikit-learn were not installed and no package was added.
- Features: deterministic hashed Thai character n-gram TF-IDF (2–5 grams, 1,024 dimensions), L2 logistic regression. IDF was fit on each task's train split only. Thresholds were selected on validation only. Seeds are fixed at `20261102`.

## Held-out results

| Model/task | Held-out result | Interpretation |
|---|---:|---|
| Medical/police/fire multilabel routing | micro P 0.880 / R 0.833 / F1 0.856; exact set 0.714 | Synthetic-only labels; fire recall 0.625 (90 false negatives of 240). Not safe to recommend or dispatch from. |
| Family summary passage selector | report-level P 0.327 / R 0.317 / F1 0.322 | The inline-text subset F1 is 0.248; line-break subset F1 is 0.393. Low performance even on synthetic scenarios; not ready for family use. |
| Family requested-help passage selector | report-level P 0.953 / R 0.649 / F1 0.772 | Inline-text subset F1 is 0.437; line-break subset F1 is 1.000. The format gap shows the remaining template/domain weakness; not ready for live alerts. |
| XL-Sum Thai sentence selector | candidate P 0.164 / R 0.999 / F1 0.282; article top-1 weak-label hit 0.283 | The label is the first 12 sentences' highest character-overlap match to the reference. It is weak supervision; this baseline performs poorly as a ranker and is not a KinAlert or family-summary model. |

The reported news weak-label coverage is 100% for each official split under the first-12-candidate rule. Coverage means a non-zero character overlap exists; it does **not** mean the chosen sentence is a faithful human-annotated summary. The low news precision and top-1 rate are reasons to keep this model as a benchmark artifact only.

## Artifacts and checks

Four learned JSON artifacts, metrics, 2,170 compact held-out prediction records, dataset manifest, and annotation materials are stored locally under `.tools/ml-runs/2026-11-02/`. `.tools/` is ignored by Git so the large news dataset and experimental weights are not automatically published. The prediction file keeps synthetic scenario labels and source offsets; it does not copy XL-Sum article text. `ml/kinalert/inference.py` reloads the models and returns summary/help passages only as exact spans from the original input.

Ran `python -m ml.kinalert.validate_artifacts`: all 4 artifact internal checksums loaded successfully; the sample route labels were in the supported catalog; the single-line sample (121 input code points) produced 40/30-codepoint summary/help spans that exactly match the source. This is an artifact/interface smoke check, not model-quality validation or a general software test suite.

## Decision and next work

Do not replace Groq or connect these weights to the app. The family summary baseline is low (report-level F1 0.322), and routing still misses 90/240 synthetic fire labels. The authoring template now has 85 AI-authored draft scenarios; reviewers must independently check/edit them before they count toward the 150-group target. A fail-closed importer is available to export only agreed/adjudicated annotations and produce deterministic group-level splits; it does not train a model. The actual review inputs still contain 0 human-reviewed rows. Independently annotate the existing groups and collect/adjudicate 150–300 human-reviewed KinAlert cases for training/validation; keep a fresh, group-isolated human-reviewed test set. Add difficult negatives, negation, time, witness, speech recognition errors, multi-agency events, and insufficient/ambiguous reports. Re-run error analysis, especially missed fire cases, with labels agreed by a qualified domain reviewer. For summaries, independently annotate required source spans and explicit requests; evaluate negation/actor/time fidelity and human usefulness. Only after those results should a device/browser parity and hosting feasibility plan be considered.

XL-Sum is published with non-commercial share-alike terms, so retain attribution and review the license before redistributing data derivatives or using a model commercially. See [the dataset authors' repository](https://github.com/csebuetnlp/xl-sum) and [dataset card](https://huggingface.co/datasets/csebuetnlp/xlsum).

## Human-data ingestion status — 2 November 2026

The user subsequently selected single-person annotation. The importer/trainer now also accept `single_reviewed`, use reviewer_1 labels, and retain `human_single_reviewed` provenance with reviewer count 1. Manifests/reports record protocol counts; mixed/single training artifacts do not claim independent adjudication. Slim forms contain 144 original blind rows and 85 new draft rows; all 229 remain pending and no human model was trained. The focused Python suite passes 29 tests. See [the current Thai single-review guide](kinalert-single-review-th.md).

Added `ml.kinalert.reviewed_data` to admit only completed `agreed`/`adjudicated` rows, verify the two-reviewer outcome, agency catalog, uncertainty (`clear|unclear`), and exact source quotes, then create deterministic group-level splits and a hash manifest. Added `ml.kinalert.train_reviewed` to validate that export and train distinct human-version router/summary/request artifacts; unclear rows are excluded from router fitting. The real local review fields still have **0 human-reviewed rows** (372 pending/not-started rows excluded from the reviewed queue/template). The exporter creates an empty reviewed dataset and the trainer correctly refuses to fit; no fixture labels were used for training. The 85 new AI-authored drafts are not human evidence. These tools do not integrate a model or establish Groq replacement readiness. See [the human review workflow](kinalert-human-review-workflow.md).
