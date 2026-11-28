"""Prepare reproducible, privacy-safe research data for KinAlert models."""
import csv
import hashlib
import json
from pathlib import Path
from urllib.parse import urlparse

from .data import build_dataset, validate_records

EXPECTED_XLSUM = {"train": 6616, "validation": 826, "test": 826}
XLSUM_FILES = {"train": "thai_train.jsonl", "validation": "thai_val.jsonl", "test": "thai_test.jsonl"}
REQUIRED_XLSUM = ("id", "url", "title", "text", "summary")


def sha256_file(path):
    digest = hashlib.sha256()
    with Path(path).open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def load_xlsum(directory):
    """Stream-validate local official split JSONL without executing dataset code."""
    root = Path(directory)
    rows = {}
    files = {}
    all_ids = set()
    for split, filename in XLSUM_FILES.items():
        path = root / filename
        if not path.is_file():
            raise FileNotFoundError(f"missing_xlsum_split:{path}")
        parsed = []
        with path.open("r", encoding="utf-8") as stream:
            for line_number, line in enumerate(stream, 1):
                try:
                    row = json.loads(line)
                except json.JSONDecodeError as error:
                    raise ValueError(f"invalid_json:{filename}:{line_number}") from error
                if not isinstance(row, dict) or any(not isinstance(row.get(key), str) or not row[key].strip() for key in REQUIRED_XLSUM):
                    raise ValueError(f"invalid_xlsum_record:{filename}:{line_number}")
                parsed_url = urlparse(row["url"])
                if parsed_url.scheme != "https" or parsed_url.hostname not in {"www.bbc.com", "bbc.com"} or not parsed_url.path.startswith("/thai/"):
                    raise ValueError(f"unexpected_source_url:{filename}:{line_number}")
                if row["id"] in all_ids:
                    raise ValueError(f"duplicate_xlsum_id:{row['id']}")
                all_ids.add(row["id"])
                parsed.append(row)
        if len(parsed) != EXPECTED_XLSUM[split]:
            raise ValueError(f"unexpected_xlsum_count:{split}:{len(parsed)}")
        rows[split] = parsed
        files[split] = {
            "filename": filename,
            "rows": len(parsed),
            "bytes": path.stat().st_size,
            "sha256": sha256_file(path),
        }
    return rows, {
        "source": "https://huggingface.co/datasets/csebuetnlp/xlsum",
        "publisher_repository": "https://github.com/csebuetnlp/xl-sum",
        "upstream_archive": "https://huggingface.co/datasets/csebuetnlp/xlsum/resolve/main/data/thai_XLSum_v2.0.tar.bz2",
        "source_version": "Thai XLSum v2.0 (local split files; archive checksum unavailable)",
        "license": "CC BY-NC-SA 4.0; non-commercial research use only",
        "publisher_expected_splits": EXPECTED_XLSUM,
        "observed_splits": {key: len(value) for key, value in rows.items()},
        "files": files,
        "archive_checksum_verified": False,
        "validation": "UTF-8 JSONL, required fields, HTTPS BBC Thai URLs, exact publisher split counts, unique IDs across splits",
    }


def write_jsonl(path, rows):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="\n") as stream:
        for row in rows:
            stream.write(json.dumps(row, ensure_ascii=False, sort_keys=True) + "\n")
    return {"path": str(path), "rows": len(rows), "sha256": sha256_file(path), "bytes": path.stat().st_size}


def write_scenario_template(path, fieldnames, *, row_count=228):
    """Create template slots without overwriting any content already authored by people."""
    path = Path(path)
    existing = {}
    output_fields = list(fieldnames)
    if path.is_file():
        with path.open("r", encoding="utf-8-sig", newline="") as stream:
            reader = csv.DictReader(stream)
            if not reader.fieldnames or "scenario_id" not in reader.fieldnames:
                raise ValueError("invalid_existing_scenario_template_header")
            output_fields = list(dict.fromkeys([*fieldnames, *reader.fieldnames]))
            for line_number, row in enumerate(reader, start=2):
                scenario_id = (row.get("scenario_id") or "").strip()
                if not scenario_id:
                    raise ValueError(f"missing_existing_scenario_id:{line_number}")
                if scenario_id in existing:
                    raise ValueError("duplicate_existing_scenario_id:" + scenario_id)
                existing[scenario_id] = {key: value or "" for key, value in row.items() if key is not None}

    rows = []
    for number in range(1, row_count + 1):
        scenario_id = f"new-{number:03d}"
        row = {key: "" for key in output_fields}
        row.update({"scenario_id": scenario_id, "review_status": "not_started"})
        row.update(existing.pop(scenario_id, {}))
        rows.append(row)
    # Keep additional unique IDs that reviewers may have added beyond the original slots.
    rows.extend(existing[key] | {field: "" for field in output_fields if field not in existing[key]}
                for key in sorted(existing))

    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8-sig", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=output_fields)
        writer.writeheader()
        writer.writerows(rows)
    label_fields = [field for field in output_fields if field.startswith(("reviewer_", "adjudicated_"))]
    filled = sum(bool(row.get("incident_text", "").strip()) for row in rows)
    return {"rows": len(rows), "filled_scenario_rows": filled,
            "blank_scenario_rows": len(rows) - filled,
            "has_existing_annotations": any(bool(row.get(field, "").strip()) for row in rows for field in label_fields)}


def prepare(xlsum_directory, output_directory):
    output = Path(output_directory)
    output.mkdir(parents=True, exist_ok=True)
    news, news_manifest = load_xlsum(xlsum_directory)

    kin_rows = build_dataset()
    kin_stats = validate_records(kin_rows)
    kin_file = write_jsonl(output / "kinalert-synthetic-v0.2.jsonl", kin_rows)

    review_groups = {}
    blind_review_examples = {}
    for row in kin_rows:
        review_groups.setdefault(row["scenario_group"], row)
        if row.get("presentation_variant") == "inline":
            has_request = bool(row["requested_help_spans"])
            blind_review_examples.setdefault((row["scenario_group"], has_request), row)
    review_path = output / "human-review-queue-v0.2.csv"
    with review_path.open("w", encoding="utf-8-sig", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=["scenario_group", "split", "reporter_role", "incident_text", "provisional_agency_ids", "provisional_summary_spans", "provisional_requested_help_spans", "review_status", "reviewer_notes"])
        writer.writeheader()
        for row in review_groups.values():
            writer.writerow({
                "scenario_group": row["scenario_group"],
                "split": row["split"],
                "reporter_role": row["reporter_role"],
                "incident_text": row["seed_fact"],
                "provisional_agency_ids": ",".join(row["agency_ids"]),
                "provisional_summary_spans": json.dumps(row["summary_spans"], ensure_ascii=False),
                "provisional_requested_help_spans": json.dumps(row["requested_help_spans"], ensure_ascii=False),
                "review_status": "pending_human_review",
                "reviewer_notes": "",
            })

    blind_review_path = output / "human-review-blind-queue-v0.2.csv"
    blind_fields = [
        "review_item_id", "scenario_group", "reporter_role", "incident_text", "example_shape",
        "reviewer_1_agencies", "reviewer_2_agencies", "adjudicated_agencies",
        "reviewer_1_uncertainty", "reviewer_2_uncertainty", "adjudicated_uncertainty",
        "reviewer_1_summary_quotes", "reviewer_2_summary_quotes", "adjudicated_summary_quotes",
        "reviewer_1_requested_help_quotes", "reviewer_2_requested_help_quotes", "adjudicated_requested_help_quotes",
        "review_status", "reviewer_notes",
    ]
    with blind_review_path.open("w", encoding="utf-8-sig", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=blind_fields)
        writer.writeheader()
        for (group, has_request), row in sorted(blind_review_examples.items()):
            writer.writerow({
                "review_item_id": f"blind-{group}-{'request' if has_request else 'no-request'}",
                "scenario_group": group,
                "reporter_role": row["reporter_role"],
                "incident_text": row["text"],
                "example_shape": "single-line-synthetic",
                "review_status": "pending_independent_review",
            })

    template_path = output / "human-scenario-authoring-template-v0.2.csv"
    template_fields = [
        "scenario_id", "reporter_role", "incident_text", "author_notes",
        "reviewer_1_agencies", "reviewer_2_agencies", "adjudicated_agencies",
        "reviewer_1_uncertainty", "reviewer_2_uncertainty", "adjudicated_uncertainty",
        "reviewer_1_summary_quotes", "reviewer_2_summary_quotes", "adjudicated_summary_quotes",
        "reviewer_1_requested_help_quotes", "reviewer_2_requested_help_quotes", "adjudicated_requested_help_quotes",
        "review_status", "reviewer_notes",
    ]
    template_stats = write_scenario_template(template_path, template_fields, row_count=228)

    manifest = {
        "created_by": "ml.kinalert.prepare",
        "kinalert": {
            **kin_stats,
            "labels": ["medical", "police", "fire"],
            "provenance": "assistant-authored synthetic scenarios only; all labels provisional; no real incident/person data",
            "file": kin_file,
            "human_review_queue": {"path": str(blind_review_path), "rows": len(blind_review_examples),
                                   "unique_scenario_groups": len(review_groups), "labels_hidden": True,
                                   "per_group": "one inline case without explicit help request and one with a request"},
            "provisional_review_reference": {"path": str(review_path), "rows": len(review_groups),
                                              "contains_provisional_labels": True, "do_not_use_for_blind_annotation": True},
            "new_scenario_template": {"path": str(template_path), **template_stats,
                                      "candidate_groups_total_with_existing": len(review_groups) + template_stats["filled_scenario_rows"],
                                      "minimum_additional_drafts_to_150_candidates": max(0, 150 - len(review_groups) - template_stats["filled_scenario_rows"]),
                                      "labels_prefilled": False},
        },
        "xlsum": news_manifest,
        "xl_sum_language_use": "separate weakly-supervised Thai news sentence selector; do not use as emergency routing or family-summary gold data",
    }
    manifest_path = output / "dataset-manifest.json"
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    report_path = output / "training-report.json"
    if report_path.is_file():
        # Synchronize provenance only; no training metrics or artifacts are changed.
        report = json.loads(report_path.read_text(encoding="utf-8"))
        report["dataset_manifest_sha256"] = sha256_file(manifest_path)
        report["human_review_materials"] = {
            "blind_queue": {"path": str(blind_review_path), "rows": len(blind_review_examples),
                            "unique_scenario_groups": len(review_groups), "sha256": sha256_file(blind_review_path),
                            "provisional_labels_included": False},
            "new_scenario_template": {"path": str(template_path), **template_stats,
                                      "sha256": sha256_file(template_path), "labels_prefilled": False},
            "provisional_reference": {"path": str(review_path), "rows": len(review_groups),
                                       "provisional_labels_included": True},
            "human_reviewed_rows": 0,
        }
        report_path.write_text(json.dumps(report, ensure_ascii=False, indent=2, allow_nan=False) + "\n", encoding="utf-8")
    return manifest, news, kin_rows


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--xlsum-dir", default=".tools/datasets/xlsum-thai")
    parser.add_argument("--output-dir", default=".tools/ml-runs/2026-11-02")
    args = parser.parse_args()
    manifest, _, _ = prepare(args.xlsum_dir, args.output_dir)
    print(json.dumps({"kinalert_rows": manifest["kinalert"]["rows"],
                      "scenario_groups": manifest["kinalert"]["groups"],
                      "blind_queue": manifest["kinalert"]["human_review_queue"],
                      "new_scenario_template": manifest["kinalert"]["new_scenario_template"]}, ensure_ascii=False))
