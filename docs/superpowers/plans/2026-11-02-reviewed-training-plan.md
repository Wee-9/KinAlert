# Human-Reviewed KinAlert Training Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Train separate agency-routing and family passage/request models only from the validated human-reviewed JSONL produced by the reviewed-data importer.

**Architecture:** A new CLI validates the JSONL provenance, labels, source spans and group splits, then calls the existing NumPy trainers with a human-specific artifact version and metadata. Routing excludes `unclear` rows so they cannot become negative labels; summary and request passage selection remain separate tasks. Every report keeps `replacement_ready=false` until independent evaluation and runtime gates pass.

**Tech Stack:** Existing Python 3.12/NumPy implementation, JSONL/JSON artifacts, standard-library `unittest`.

**Spec:** `docs/model-training-roadmap.md`, `docs/kinalert-label-guide.md`, `docs/kinalert-human-review-workflow.md`, and `docs/superpowers/plans/2026-11-02-reviewed-data-pipeline.md`.

## Global Constraints

- Never train or evaluate human models with test fixtures or the synthetic provisional dataset.
- Reject non-human provenance, malformed JSONL, group leakage, duplicate IDs, invalid labels, and non-source spans.
- Exclude `uncertainty=unclear` from agency-router fitting and report its counts by split; do not relabel it as no agency.
- Fit model weights on train only, thresholds on validation only, and report test once.
- Keep family summary and requested-help extractors independent from agency routing.
- Do not call Groq, modify app/API runtime, or claim production readiness in this phase.

## Review Focus

- A forged `source`/`review_status` may pass the gate; enforce exact values per row and schema.
- Group split fields may be altered; reject one group spanning splits.
- Invalid/Unicode offsets may expose invented text; verify every span against original code-point slices.
- Unclear cases may be learned as negative routing labels; filter before fitting and report support.
- Empty/small splits may generate meaningless thresholds; fail closed on required split minimums and mark readiness false.

## Files and Responsibilities

- Create `ml/kinalert/train_reviewed.py`: reviewed JSONL validation, router uncertainty filter, training orchestration, report/CLI.
- Modify `ml/kinalert/train.py`: optional artifact version/training provenance parameters with existing synthetic defaults unchanged.
- Create `ml/tests/test_reviewed_training.py`: JSONL validation, uncertainty filtering, and human artifact naming tests using temporary fixtures.
- Modify `ml/README.md`, `docs/ml-training-results.md`, and `todo.md` to distinguish pipeline capability from actual human training.

## Tasks

### Task 1: Validate reviewed training input

**Interfaces:** `load_human_reviewed_jsonl(path) -> (rows, stats)` validates source, status, ID, split, group, agency IDs, uncertainty and exact source offsets. `router_rows(rows) -> (rows, counts)` drops only `unclear` rows and returns split counts.

- [x] Write tests for valid human rows, malformed JSON, wrong provenance, duplicate IDs, group leakage, non-source quote spans, and explicit unclear filtering.
- [x] Run tests and observe expected failure before implementation.
- [x] Implement strict validation and split-support checks in `train_reviewed.py`.
- [x] Re-run focused tests.

### Task 2: Version existing trainers without changing baseline defaults

**Interfaces:** `_fit_router(rows, output, *, artifact_version="synthetic-v0.2", training_data="assistant-authored KinAlert synthetic scenarios", review_status="all labels pending human review")`; `_fit_family_selectors` accepts the same metadata options. Default calls must retain current artifact names/metadata.

- [x] Add tests that invoke the router/selector with a small fixture and assert artifact names and metadata differ only under explicit human options.
- [x] Run the new test and confirm the missing options fail.
- [x] Add optional keyword parameters while preserving current synthetic defaults.
- [x] Re-run focused tests and all existing Python tests.

### Task 3: Add reviewed-model training CLI

**Interface:** `run_reviewed_training(dataset_jsonl, output_dir)` writes `kinalert-router-human-v0.1.json`, `kinalert-family-summary-human-v0.1.json`, `kinalert-family-help-human-v0.1.json`, and `human-training-report.json`.

- [x] Write tests for empty input refusal and split-specific unclear counts before calling fit functions.
- [x] Implement separate task training, validation-only threshold selection, held-out evaluation, artifact hashes, dataset provenance, and `replacement_ready=false`.
- [x] Run tests and inspect no fixture output appears under the real run directory.
- [x] Update docs and report the actual human-row count. Do not run training if it is zero.

## Completion Gate

This phase proves the training path can consume future adjudicated data. Actual training remains blocked until real human annotations exist. Groq replacement remains a later gate requiring adequate human-held-out support and criteria, Python/TypeScript parity, hosting budget, own-only/no-Groq request verification, family notification behavior, and iPhone/iPad end-to-end QA.
