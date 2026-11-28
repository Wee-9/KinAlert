# Human-Reviewed KinAlert Data Pipeline Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Convert completed independent human annotations into a validated, reproducible KinAlert dataset without mixing synthetic provisional labels into human gold.

**Architecture:** A focused Python module reads the blind review and new-scenario CSVs, admits only agreed/adjudicated rows, validates label JSON and exact source quotes, then assigns deterministic scenario-group splits before writing local JSONL and a manifest. Unreviewed and disputed rows remain excluded and are counted in the manifest.

**Tech Stack:** Python 3.12 standard library (`csv`, `json`, `hashlib`, `argparse`, `unittest`) and existing NumPy training environment; no package additions or network services.

**Spec:** `docs/model-training-roadmap.md` sections 2–5 and 8; `docs/kinalert-label-guide.md`; `docs/kinalert-human-review-workflow.md`.

## Global Constraints

- Provisional synthetic labels and test fixtures must never be represented as human-reviewed gold.
- Only completed rows in status `agreed` or `adjudicated` may enter the dataset; unresolved or pending rows are excluded.
- Every quote annotation must be an exact substring of that row's incident text; offsets use Python Unicode code points.
- Every paraphrase/rendering in one scenario group must be assigned to one split.
- The held-out split is not used for fitting, threshold selection, or model selection.
- The current application, Groq provider, Firebase, and deployments remain unchanged in this phase.

## Review Focus

- Wrong or missing reviewer fields could turn a blank label into a negative target; reject incomplete finalized rows.
- Disagreement could be silently learned as fact; exclude `needs_domain_review` and require explicit adjudication.
- A quote may not be copied exactly or may refer to another row; reject a non-source span.
- Variants of a report could leak between splits; assign by group before emitting rows.
- Small or imbalanced data may produce unusable test support; report per-label group support and do not claim replacement readiness.

## Files and Responsibilities

- Create `ml/kinalert/reviewed_data.py`: CSV loading, adjudication checks, span conversion, deterministic grouped splitting, JSONL/manifest output, CLI.
- Create `ml/tests/test_reviewed_data.py`: focused standard-library unit tests using temporary fixture CSVs; fixtures are never exported to a real model run.
- Modify `docs/kinalert-human-review-workflow.md`: required values and how to run/interpret the importer.
- Modify `ml/README.md` and `docs/ml-training-results.md`: distinguish importer readiness from actual human labels/training.
- Modify `todo.md`: record this phase and verified evidence.

## Tasks

### Task 1: Parse and validate completed annotations

**Files:** Create `ml/kinalert/reviewed_data.py`; create `ml/tests/test_reviewed_data.py`.

- [x] Write tests that accept complete agreed/adjudicated rows, reject malformed/non-catalog agency IDs, reject a summary/request quote not found in the source, exclude pending and `needs_domain_review`, and reject `agreed` rows whose reviewer labels disagree.
- [x] Run the focused test module and confirm each failure is due to the missing importer behavior.
- [x] Implement `load_reviewed_annotations(blind_queue_path, authoring_template_path)` returning `(rows, stats)`. Parse JSON arrays strictly; require reporter role `self|witness`; require final adjudicated values and reviewer values; for `agreed`, require normalized reviewer fields to equal the adjudicated values; for `adjudicated`, accept the explicit final fields. Validate exact quote spans and emit `source=human_reviewed`, `review_status=human_verified`.
- [x] Re-run the focused test module; retain pending/disputed counts in `stats`.

### Task 2: Split by scenario group and export

**Files:** Modify `ml/kinalert/reviewed_data.py`; extend `ml/tests/test_reviewed_data.py`.

- [x] Write tests that the same scenario group never crosses splits, a fixed seed gives identical assignments, split counts are complete, and duplicate finalized IDs fail.
- [x] Implement deterministic split assignment from unique groups before row expansion, using a 70/15/15 target and a stable hash-based order; report observed per-agency/per-split group support without claiming adequacy.
- [x] Implement `prepare_reviewed_dataset(blind_queue_path, authoring_template_path, output_dir, seed=20261102)` to write `kinalert-human-reviewed-v0.1.jsonl` and `human-reviewed-manifest.json`; include inputs' SHA256, accepted/excluded counts, scenario group/split support, label guide version, no real user data claim, and a clear `replacement_ready=false` until independent test gates exist.
- [x] Re-run the focused test module and validate the JSONL/manifest are deterministic on fixtures.

### Task 3: Document handoff and gate

**Files:** Modify `docs/kinalert-human-review-workflow.md`, `ml/README.md`, `docs/ml-training-results.md`, `todo.md`.

- [x] Document the importer command, accepted `review_status` values, JSON array format, uncertainty values (`clear|unclear`), and what gets excluded.
- [x] State that current local inputs still have 0 human-reviewed rows; do not run training with synthetic fixture annotations.
- [x] Verify file links, focused tests, manifest hashes, and `git diff --check`; record any remaining blocker.

## Completion Gate

This pipeline phase is complete only when validated fixture cases pass and manifests prove deterministic grouped splits. Replacing Groq is a separate future gate: it requires real independently reviewed data, sealed human-held-out evaluations meeting pre-agreed per-task criteria, runtime parity/latency checks, own-only behavior with no Groq request/key, and iPhone/iPad end-to-end verification. No such replacement claim is allowed from fixtures or current synthetic scores.
