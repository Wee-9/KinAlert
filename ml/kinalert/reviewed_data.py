"""Validate single- or dual-review KinAlert CSVs and export group-isolated JSONL."""
import argparse
import csv
import hashlib
import json
import unicodedata
from collections import Counter, defaultdict
from pathlib import Path

from .data import LABELS

BLIND_FIELDS = {
    "review_item_id", "scenario_group", "reporter_role", "incident_text",
    "reviewer_1_agencies", "reviewer_2_agencies", "adjudicated_agencies",
    "reviewer_1_uncertainty", "reviewer_2_uncertainty", "adjudicated_uncertainty",
    "reviewer_1_summary_quotes", "reviewer_2_summary_quotes", "adjudicated_summary_quotes",
    "reviewer_1_requested_help_quotes", "reviewer_2_requested_help_quotes",
    "adjudicated_requested_help_quotes", "review_status",
}
AUTHOR_FIELDS = {
    "scenario_id", "reporter_role", "incident_text",
    "reviewer_1_agencies", "reviewer_2_agencies", "adjudicated_agencies",
    "reviewer_1_uncertainty", "reviewer_2_uncertainty", "adjudicated_uncertainty",
    "reviewer_1_summary_quotes", "reviewer_2_summary_quotes", "adjudicated_summary_quotes",
    "reviewer_1_requested_help_quotes", "reviewer_2_requested_help_quotes",
    "adjudicated_requested_help_quotes", "review_status",
}
PENDING_STATUSES = {"pending_independent_review", "not_started"}
FINAL_STATUSES = {"agreed", "adjudicated", "single_reviewed"}
EXCLUDED_STATUSES = {"needs_domain_review"}
UNCERTAINTY_VALUES = {"clear", "unclear"}
SPLIT_RATIOS = {"train": 0.70, "validation": 0.15, "test": 0.15}


def _sha256(path):
    digest = hashlib.sha256()
    with Path(path).open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _read_csv(path, required_fields):
    with Path(path).open("r", encoding="utf-8-sig", newline="") as stream:
        reader = csv.DictReader(stream)
        missing = required_fields - set(reader.fieldnames or [])
        if missing:
            raise ValueError("missing_csv_fields:" + ",".join(sorted(missing)))
        return list(reader)


def _json_array(value, field, *, allowed=None):
    try:
        parsed = json.loads(value)
    except (TypeError, json.JSONDecodeError) as error:
        raise ValueError("invalid_json_array:" + field) from error
    if not isinstance(parsed, list) or any(not isinstance(item, str) or not item for item in parsed):
        raise ValueError("invalid_json_array:" + field)
    if len(set(parsed)) != len(parsed):
        raise ValueError("duplicate_array_value:" + field)
    if allowed is not None and any(item not in allowed for item in parsed):
        raise ValueError("invalid_agency_label")
    return parsed


def _review_values(row, prefix, text):
    agencies = _json_array(row.get(prefix + "_agencies", ""), prefix + "_agencies", allowed=LABELS)
    uncertainty = row.get(prefix + "_uncertainty", "").strip()
    if uncertainty not in UNCERTAINTY_VALUES:
        raise ValueError("invalid_uncertainty:" + prefix)
    summary_quotes = _json_array(row.get(prefix + "_summary_quotes", ""), prefix + "_summary_quotes")
    help_quotes = _json_array(row.get(prefix + "_requested_help_quotes", ""), prefix + "_requested_help_quotes")
    return {
        "agency_ids": [label for label in LABELS if label in agencies],
        "uncertainty": uncertainty,
        "summary_quotes": sorted(summary_quotes),
        "requested_help_quotes": sorted(help_quotes),
        "summary_spans": _quote_spans(text, summary_quotes),
        "requested_help_spans": _quote_spans(text, help_quotes),
    }


def _quote_spans(text, quotes):
    spans = set()
    for quote in quotes:
        start = text.find(quote)
        if start < 0:
            raise ValueError("quote_not_in_source")
        while start >= 0:
            spans.add((start, start + len(quote), quote))
            start = text.find(quote, start + 1)
    return [{"start": start, "end": end, "text": quote}
            for start, end, quote in sorted(spans)]


def _normalized_text(text):
    return " ".join(unicodedata.normalize("NFC", text).casefold().split())


def _load_rows(path, required_fields, identifier_field, source_kind, stats):
    result = []
    # Slim single-review forms omit the unused second-review and adjudication columns.
    required_fields = {key for key in required_fields if not key.startswith(("reviewer_2_", "adjudicated_"))}
    for row_number, source_row in enumerate(_read_csv(path, required_fields), start=2):
        status = source_row.get("review_status", "").strip()
        if status in PENDING_STATUSES:
            stats["excluded_pending"] += 1
            continue
        if status in EXCLUDED_STATUSES:
            stats["excluded_needs_domain_review"] += 1
            continue
        if status not in FINAL_STATUSES:
            raise ValueError(f"invalid_review_status:{source_kind}:{row_number}:{status}")

        row_id = source_row.get(identifier_field, "").strip()
        group = (source_row.get("scenario_group", "").strip() if source_kind == "blind" else row_id)
        text = source_row.get("incident_text", "").strip()
        role = source_row.get("reporter_role", "").strip()
        if not row_id or not group or not text:
            raise ValueError(f"missing_finalized_row_field:{source_kind}:{row_number}")
        if role not in {"self", "witness"}:
            raise ValueError(f"invalid_reporter_role:{source_kind}:{row_number}")

        reviewer_1 = _review_values(source_row, "reviewer_1", text)
        if status == "single_reviewed":
            final = reviewer_1
        else:
            reviewer_2 = _review_values(source_row, "reviewer_2", text)
            final = _review_values(source_row, "adjudicated", text)
            if status == "agreed" and reviewer_1 != reviewer_2:
                raise ValueError("agreed_reviewers_disagree:" + row_id)
            if status == "agreed" and reviewer_1 != final:
                raise ValueError("agreed_adjudication_disagrees:" + row_id)

        result.append({
            "id": row_id,
            "scenario_group": group,
            "reporter_role": role,
            "text": text,
            "agency_ids": final["agency_ids"],
            "summary_spans": final["summary_spans"],
            "requested_help_spans": final["requested_help_spans"],
            "uncertainty": final["uncertainty"],
            "source": "human_single_reviewed" if status == "single_reviewed" else "human_adjudicated",
            "reviewer_count": 1 if status == "single_reviewed" else 2,
            "review_status": "human_verified",
            "review_outcome": status,
        })
    return result


def load_reviewed_annotations(blind_queue_path, authoring_template_path):
    """Return only finalized human annotations and transparent exclusion counts."""
    stats = Counter()
    rows = _load_rows(blind_queue_path, BLIND_FIELDS, "review_item_id", "blind", stats)
    rows.extend(_load_rows(authoring_template_path, AUTHOR_FIELDS, "scenario_id", "authoring", stats))

    seen_ids = set()
    seen_text = {}
    group_labels = {}
    for row in rows:
        if row["id"] in seen_ids:
            raise ValueError("duplicate_finalized_id:" + row["id"])
        seen_ids.add(row["id"])
        text_key = _normalized_text(row["text"])
        previous_group = seen_text.get(text_key)
        if previous_group is not None and previous_group != row["scenario_group"]:
            raise ValueError("duplicate_text_across_scenario_groups")
        seen_text[text_key] = row["scenario_group"]
        signature = tuple(row["agency_ids"])
        prior_signature = group_labels.setdefault(row["scenario_group"], signature)
        if prior_signature != signature:
            raise ValueError("scenario_group_agency_labels_disagree:" + row["scenario_group"])

    stats["accepted_rows"] = len(rows)
    stats["accepted_groups"] = len({row["scenario_group"] for row in rows})
    stats["excluded_pending"] += 0
    stats["excluded_needs_domain_review"] += 0
    return rows, dict(stats)


def _bucket_counts(size):
    if size <= 0:
        return {"train": 0, "validation": 0, "test": 0}
    train = max(1, int(size * SPLIT_RATIOS["train"]))
    validation = max(1, int(size * SPLIT_RATIOS["validation"])) if size >= 2 else 0
    test = size - train - validation
    if size >= 3 and test < 1:
        train -= 1
        test = 1
    return {"train": train, "validation": validation, "test": test}


def _split_groups(rows, seed):
    groups = defaultdict(list)
    for row in rows:
        groups[row["scenario_group"]].append(row)
    by_signature = defaultdict(list)
    for group, group_rows in groups.items():
        signature = tuple(group_rows[0]["agency_ids"])
        by_signature[signature].append(group)

    assignment = {}
    for signature, group_ids in sorted(by_signature.items(), key=lambda item: item[0]):
        ordered = sorted(group_ids, key=lambda group: hashlib.sha256(
            f"{seed}|{','.join(signature)}|{group}".encode("utf-8")).hexdigest())
        counts = _bucket_counts(len(ordered))
        cursor = 0
        for split in ("train", "validation", "test"):
            for group in ordered[cursor:cursor + counts[split]]:
                assignment[group] = split
            cursor += counts[split]
    return assignment


def _support(rows):
    groups_by_split = {split: defaultdict(list) for split in SPLIT_RATIOS}
    for row in rows:
        groups_by_split[row["split"]][row["scenario_group"]] = row["agency_ids"]
    result = {}
    for split, groups in groups_by_split.items():
        result[split] = {
            "groups": len(groups),
            "agency_positive_groups": {label: sum(label in labels for labels in groups.values()) for label in LABELS},
            "agency_negative_groups": {label: sum(label not in labels for labels in groups.values()) for label in LABELS},
            "unclear_groups": sum(any(row["uncertainty"] == "unclear" for row in rows
                                      if row["split"] == split and row["scenario_group"] == group)
                                  for group in groups),
        }
    return result


def prepare_reviewed_dataset(blind_queue_path, authoring_template_path, output_dir, *, seed=20261102):
    rows, stats = load_reviewed_annotations(blind_queue_path, authoring_template_path)
    assignment = _split_groups(rows, seed)
    for row in rows:
        row["split"] = assignment[row["scenario_group"]]
    rows.sort(key=lambda row: (row["scenario_group"], row["id"]))

    output = Path(output_dir)
    output.mkdir(parents=True, exist_ok=True)
    jsonl_path = output / "kinalert-human-reviewed-v0.1.jsonl"
    with jsonl_path.open("w", encoding="utf-8", newline="\n") as stream:
        for row in rows:
            stream.write(json.dumps(row, ensure_ascii=False, sort_keys=True) + "\n")

    split_groups = {split: len({row["scenario_group"] for row in rows if row["split"] == split})
                    for split in SPLIT_RATIOS}
    manifest = {
        "dataset_version": "kinalert-human-reviewed-v0.1",
        "created_by": "ml.kinalert.reviewed_data",
        "seed": seed,
        "source_files": {
            "blind_queue": {"path": str(blind_queue_path), "sha256": _sha256(blind_queue_path)},
            "authoring_template": {"path": str(authoring_template_path), "sha256": _sha256(authoring_template_path)},
        },
        "rows": len(rows),
        "human_reviewed_rows": len(rows),
        "review_protocol_rows": dict(Counter(row["review_outcome"] for row in rows)),
        "scenario_groups": len(assignment),
        "split_groups": split_groups,
        "split_rows": {split: sum(row["split"] == split for row in rows) for split in SPLIT_RATIOS},
        "split_group_support": _support(rows),
        "excluded_rows": {key: stats.get(key, 0) for key in ["excluded_pending", "excluded_needs_domain_review"]},
        "label_guide": "docs/kinalert-label-guide.md",
        "uncertainty_policy": "clear and unclear retained as separate annotation; unclear must not be treated as negative evidence",
        "jsonl": {"path": str(jsonl_path), "sha256": _sha256(jsonl_path)},
        "replacement_ready": False,
        "replacement_gate": "requires sealed human-held-out evaluation, parity, runtime and device QA; this manifest is not a readiness claim",
    }
    manifest_path = output / "human-reviewed-manifest.json"
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    return manifest


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--blind-queue", default=".tools/ml-runs/2026-11-02/human-review-blind-queue-v0.2.csv")
    parser.add_argument("--authoring-template", default=".tools/ml-runs/2026-11-02/human-scenario-authoring-template-v0.2.csv")
    parser.add_argument("--output-dir", default=".tools/ml-runs/2026-11-02/human-reviewed")
    parser.add_argument("--seed", type=int, default=20261102)
    args = parser.parse_args()
    manifest = prepare_reviewed_dataset(args.blind_queue, args.authoring_template, args.output_dir, seed=args.seed)
    print(json.dumps({key: manifest[key] for key in ["rows", "scenario_groups", "split_groups", "excluded_rows", "replacement_ready"]}, ensure_ascii=False))


if __name__ == "__main__":
    main()
