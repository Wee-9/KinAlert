# KinAlert Local Model Training Implementation Plan

> Execute inline under executing-plans; user explicitly requested dataset acquisition, preparation and training. One final fresh read-only review; no per-task agents. Current checkout retained by user preference; .git writes/escalations unavailable in this session.

**Goal:** Prepare reproducible Thai routing and extractive-family-summary datasets and actually train/evaluate/export local research models, with truthful provenance and limits.
**Architecture:** data-only XL-Sum importer plus separately versioned synthetic KinAlert scenario groups; train/validation/test groups isolated; character TF-IDF and learned logistic models for multilabel routing and passage/request selection; original source spans only. Use installed CPU numerical libraries if dependency downloads are blocked. Portable artifacts/local inference, never silently deploy unreviewed synthetic models.
**Spec:** docs/model-training-roadmap.md, docs/dataset-shortlist.md and user's instruction to download XL-Sum Thai and start both training tasks.

## Constraints and rulings

- Source XL-Sum data remains CC BY-NC-SA4 research material with source/hash/splits preserved; synthetic KinAlert rows labelled synthetic/provisional/pending human review, not human gold.
- Thai XL-Sum JSONL split files were already present locally before this training run. Their expected counts/schema/BBC Thai URLs/unique IDs were verified and file SHA256 values recorded; the original tarball checksum was unavailable, so file provenance is not cryptographically anchored to the publisher. No network workaround or escalation is permitted.
- No fabricated XL-Sum download/use, human review, pretrained/fine-tuned transformer, live integration or real-world accuracy. No real incidents/PII/provider calls or production changes.
- Shared text normalization/span units and artifact version must be tested. Abstention/empty recommendations never imply safety. Research prototype only.

## Tasks

1. [x] Acquisition/provenance: reuse locally available XL-Sum data-only JSONL; stream-validate expected splits/schema/URLs/IDs, hash files, record license and checksum limitation.
2. [x] Dataset: annotation guide/schema; reproducible synthetic scenario groups and paired summary/request spans; deterministic splits; validate exact duplicates/group leakage and emit a human-review queue.
3. [x] Learning: fit a character-hashed TF-IDF/regularized logistic multilabel router plus extractive summary/request selectors using NumPy (available offline); validation-only thresholds; source-substring guarantee.
4. [x] Actual training/evaluation: frozen config; use all official XL-Sum train/validation/test splits for a separate weakly-supervised extractive baseline, and fixed KinAlert group splits for the own-domain baseline; preserve metrics, predictions, hashes, manifests, and review queue. Weak news labels are not KinAlert gold.
5. [x] Export/use: artifact integrity reload and local Python inference with source-span checks; no app integration, provider calls, or production behavior change.
6. [x] Whole-change verification/review: offline data invariants, requested training/evaluation, 4-artifact reload/source-span smoke, prediction export, and final read-only review completed; reviewer finding on single-line speech was fixed and re-reviewed; Thai combining-mark window edges manually checked. No generic test suite was run (not requested); app/API/production remain untouched. Results and remaining human-data/device/parity work are recorded in docs/ml-training-results.md and todo.md.

## Review focus

- Template/source-group overlap or labels leaked through hidden features can inflate results; preserve honest group provenance and identify challenge-set limits.
- Unknown/negation/time/witness roles cannot become false safety/invented facts; source passage selection retains original display and ambiguity flags.
- Local models must learn weights, not echo labels or route via training-only annotations; no ML claims for deterministic template formatting.
- Archive imports must not write outside workspace, execute code, load pickle, or flatten official splits incorrectly.
- Metrics must count abstentions/failures and compare fixed baselines; never retune on heldout test or equate synthetic scores to clinical/device validation.

Expected verification completed: streamed dataset schema/count/source/ID checks and per-file SHA256 recorded; actual fit/evaluation completed; four JSON artifacts reload with valid internal checksums and preserve exact source spans in local inference. JavaScript/TypeScript parity is not yet implemented. No Python unittest suite or JS parity suite was run (not requested); app/API behavior remains unchanged. Results: docs/ml-training-results.md and .tools/ml-runs/2026-11-02/.
