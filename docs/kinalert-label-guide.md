# KinAlert training label guide (draft v0.1)

This guide defines labels for a research dataset and a human review queue. It does not certify emergency policy or replace current emergency numbers, dispatchers, or user judgment. All rows presently in the generated dataset are synthetic and pending human review.

## Routing labels

Each scenario can have zero, one, or multiple labels:

- `medical`: the described current event includes an injured, ill, unconscious, or otherwise medically endangered person who may need emergency medical help.
- `police`: the described current event includes an ongoing threat, violence, intrusion, theft, or other immediate public-safety event for which police contact may be appropriate.
- `fire`: the described current event includes an active fire, smoke/fire hazard, or immediate fire-service hazard.

Labels describe suggested contact options, not verified dispatch outcomes. Apply more than one label when distinct facts support each. Use zero labels only when the text clearly describes a past, hypothetical, denied, informational, or non-emergency situation. An unclear or underspecified report is not proof that the situation is safe; mark it for review/abstention rather than inventing a label. A bystander and a person reporting their own situation use the same incident-to-agency criteria. Keep `reporter_role` as a separately recorded input fact, not as the target to predict.

## Family summary and request spans

`summary_spans` identify verbatim source passages that preserve the event fact needed by the family. Do not infer diagnosis, intent, severity, actor identity, or certainty that the source does not say. Preserve negation, time, who is affected, and whether the reporter is a witness. Empty or unclear source text stays unchanged and is not repaired by the model.

`requested_help_spans` separately identify explicit requests made by the reporter (for example, asking someone to call back). An empty field means the text contains no explicit request; it does not mean family help is unnecessary. Do not label an inferred request.

Offsets in exported examples are Python Unicode code-point offsets into the exact original string. Browser/app integration must convert these safely for JavaScript UTF-16 indexing and verify that selected text is byte-for-byte/character-for-character a substring of the original before display.

## Review and evaluation

Single-review protocol is now supported and selected by the user: fill all four `reviewer_1_*` target fields and finalize with `single_reviewed`. The importer uses these values directly, emits `source=human_single_reviewed`, `reviewer_count=1`, and records protocol counts in the manifest/training report. Second-review and adjudicated fields are unnecessary for this protocol. This permits training with one annotator while documenting the absence of independent agreement measurement. See [the Thai single-review instructions](kinalert-single-review-th.md). The dual-review rules below apply only to `agreed`/`adjudicated` rows.

For human review CSVs, each reviewer and the adjudicated result must use an uncertainty value of `clear` or `unclear`. `unclear` is a separate annotation state; it is not the same as the agency list `[]`. The importer admits only rows finalized as `agreed` or `adjudicated`; `agreed` requires identical reviewer and adjudicated values. Unresolved rows remain excluded.

The CSV in the run directory contains one row per synthetic scenario group; labels and span annotations are explicitly provisional. Reviewers should independently annotate before seeing the provisional labels where practical, record `unclear` in notes rather than forcing a class, and adjudicate ambiguous or multi-agency scenarios with a second reviewer. Do not move examples or paraphrases of one scenario across train/validation/test groups.

The current held-out set contains generated scenarios only. Common text wrappers overlap between splits, so its metrics are an engineering smoke baseline, not a user study or real-world accuracy estimate. A later evaluation requires human-authored/reviewed examples, unseen event sources, grouped splits, error analysis, and separate review of false extra and missed recommendations.
