# KinAlert 78 New Scenario Groups Plan

> **For agentic workers:** Use the existing human-review and reviewed-data pipeline. This is a fictional-data authoring task; labels remain blank.

**Goal:** Add at least 78 distinct, fictional Thai scenario texts so the review pool has at least 150 independent scenario groups alongside the original 72.

**Approach:** Fill the existing 228-row authoring CSV at `new-001` through `new-078` with `reporter_role` and `incident_text` only. Keep reviewer and label fields empty and status `not_started`; never use the assistant-authored examples as human labels. Cover clear events, multi-agency facts, witness/self reports, negation, past/hypothetical reports, ambiguity, and realistic speech-recognition noise. A before-write regression test protects already authored/reviewed rows when data preparation is repeated.

**Files:** `ml/kinalert/prepare.py`, focused Python tests, `.tools/ml-runs/2026-11-02/human-scenario-authoring-template-v0.2.csv`, `docs/kinalert-human-review-workflow.md`, `docs/ml-training-results.md`, `todo.md`.

**Acceptance:** 85 distinct new scenario IDs (`new-001`–`new-085`), seven above the minimum; no exact normalized duplicate versus each other or the existing 72; no reviewer/agency/summary/request labels filled; all remain `not_started`; repeat preparation preserves filled content and accurately records 85 filled/143 blank rows; no model training or Groq/app changes.

## Steps

- [x] Add a failing test for repeat generation preserving existing authored text and annotation cells.
- [x] Implement a merge writer for the fixed template IDs that retains existing field values and any additional unique IDs; update manifest counts from the written template.
- [x] Run the focused test to green.
- [x] Fill at least 78 fictional scenarios, balanced across self/witness and difficult/negative/multi-label/ambiguous event forms; leave every target label blank.
- [x] Check exact/normalized uniqueness against the 72 existing scenario groups and within the new rows; check template field/status invariants.
- [x] Regenerate safely, verify manifest/hash, run all Python tests, and record zero human-reviewed labels and the remaining independent-review step.
