"""Train local KinAlert models from the human-reviewed dataset export only."""
import argparse
import json
from collections import Counter
from pathlib import Path

from .data import LABELS
from .prepare import sha256_file
from .train import _fit_family_selectors, _fit_router, _json

SPLITS = {"train", "validation", "test"}


def load_human_reviewed_jsonl(path):
    """Load reviewed rows and reject provenance, label, span, or split corruption."""
    source = Path(path)
    rows = []
    seen_ids = set()
    groups = {}
    for line_number, line in enumerate(source.read_text(encoding="utf-8").splitlines(), start=1):
        try:
            row = json.loads(line)
        except json.JSONDecodeError as error:
            raise ValueError(f"invalid_jsonl:{line_number}") from error
        if (not isinstance(row, dict) or row.get("source") not in {"human_adjudicated", "human_single_reviewed"}
                or row.get("review_status") != "human_verified"):
            raise ValueError(f"not_human_reviewed:{line_number}")
        if row["source"] == "human_single_reviewed":
            if (row.get("review_outcome") != "single_reviewed" or type(row.get("reviewer_count")) is not int
                    or row["reviewer_count"] != 1):
                raise ValueError(f"review_protocol_mismatch:{line_number}")
        elif row.get("review_outcome") not in {"agreed", "adjudicated"} or row.get("reviewer_count", 2) != 2:
            raise ValueError(f"review_protocol_mismatch:{line_number}")
        if not isinstance(row.get("id"), str) or not row["id"] or row["id"] in seen_ids:
            raise ValueError(f"invalid_or_duplicate_id:{line_number}")
        seen_ids.add(row["id"])
        if not isinstance(row.get("reporter_role"), str) or row["reporter_role"] not in {"self", "witness"}:
            raise ValueError(f"invalid_reporter_role:{line_number}")
        text = row.get("text")
        group = row.get("scenario_group")
        split = row.get("split")
        if (not isinstance(text, str) or not text.strip() or not isinstance(group, str) or not group
                or not isinstance(split, str) or split not in SPLITS):
            raise ValueError(f"invalid_row_fields:{line_number}")
        if not isinstance(row.get("uncertainty"), str) or row["uncertainty"] not in {"clear", "unclear"}:
            raise ValueError(f"invalid_uncertainty:{line_number}")
        agencies = row.get("agency_ids")
        if (not isinstance(agencies, list) or any(label not in LABELS for label in agencies)
                or len(agencies) != len(set(agencies))):
            raise ValueError(f"invalid_agency_labels:{line_number}")
        if group in groups and (groups[group]["split"] != split or groups[group]["agencies"] != agencies):
            raise ValueError(f"group_leakage_or_label_conflict:{line_number}")
        if group in groups and set(groups[group]["agencies"]) != set(agencies):
            raise ValueError(f"group_label_conflict:{line_number}")
        groups[group] = {"split": split, "agencies": agencies}
        for field in ("summary_spans", "requested_help_spans"):
            spans = row.get(field)
            if not isinstance(spans, list):
                raise ValueError(f"invalid_spans:{field}:{line_number}")
            for span in spans:
                if (not isinstance(span, dict) or type(span.get("start")) is not int
                        or type(span.get("end")) is not int or not isinstance(span.get("text"), str)
                        or not (0 <= span["start"] < span["end"] <= len(text))
                        or text[span["start"]:span["end"]] != span["text"]):
                    raise ValueError(f"invalid_source_span:{field}:{line_number}")
        rows.append(row)
    if not rows:
        raise ValueError("no_human_reviewed_rows")
    return rows, {"rows": len(rows), "groups": len(groups),
                  "split_rows": {split: sum(row["split"] == split for row in rows) for split in sorted(SPLITS)},
                  "split_groups": {split: len({row["scenario_group"] for row in rows if row["split"] == split})
                                   for split in sorted(SPLITS)}}


def router_rows(rows):
    """Exclude unclear agency cases rather than training them as no-agency negatives."""
    filtered = [row for row in rows if row["uncertainty"] == "clear"]
    counts = {split: sum(row["uncertainty"] == "unclear" and row["split"] == split for row in rows)
              for split in sorted(SPLITS)}
    missing = [split for split in sorted(SPLITS) if not any(row["split"] == split for row in filtered)]
    if missing:
        raise ValueError("no_clear_router_rows_for_split:" + ",".join(missing))
    return filtered, counts


def _verify_manifest(dataset_path, rows):
    dataset = Path(dataset_path)
    manifest_path = dataset.with_name("human-reviewed-manifest.json")
    if not manifest_path.is_file():
        raise ValueError("missing_human_reviewed_manifest")
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    if manifest.get("dataset_version") != "kinalert-human-reviewed-v0.1":
        raise ValueError("wrong_reviewed_dataset_version")
    if manifest.get("replacement_ready") is not False:
        raise ValueError("invalid_replacement_readiness_claim")
    if manifest.get("human_reviewed_rows") != len(rows):
        raise ValueError("reviewed_manifest_row_count_mismatch")
    if manifest.get("rows") != len(rows):
        raise ValueError("reviewed_manifest_row_count_mismatch")
    groups = {row["scenario_group"] for row in rows}
    if manifest.get("scenario_groups") != len(groups):
        raise ValueError("reviewed_manifest_group_count_mismatch")
    split_groups = {split: len({row["scenario_group"] for row in rows if row["split"] == split})
                    for split in sorted(SPLITS)}
    if manifest.get("split_groups") != split_groups:
        raise ValueError("reviewed_manifest_split_group_mismatch")
    declared_hash = (manifest.get("jsonl") or {}).get("sha256")
    if declared_hash != sha256_file(dataset):
        raise ValueError("reviewed_dataset_hash_mismatch")
    return manifest, manifest_path


def run_reviewed_training(dataset_jsonl, output_dir):
    """Train three research artifacts; never switch app providers or claim readiness."""
    rows, data_stats = load_human_reviewed_jsonl(dataset_jsonl)
    manifest, manifest_path = _verify_manifest(dataset_jsonl, rows)
    routing, unclear_counts = router_rows(rows)
    output = Path(output_dir)
    output.mkdir(parents=True, exist_ok=True)
    training_data = "human-reviewed KinAlert scenarios"
    protocols = dict(Counter(row["review_outcome"] for row in rows))
    has_single = "single_reviewed" in protocols
    status = ("human reviewed; single reviewer labels included, no independent agreement for those rows"
              if has_single else "human verified and adjudicated")
    router_report, router_artifact, _, _ = _fit_router(
        routing, output, artifact_version="human-v0.1", training_data=training_data,
        review_status=status,
        evaluation_note="Group-isolated human-reviewed rows; unclear-agency rows are excluded from routing and counted separately. Empty recommendations are not safety advice.")
    family_reports, family_artifacts, _ = _fit_family_selectors(
        rows, output, artifact_version="human-v0.1", training_data=training_data,
        review_status=status,
        evaluation_note="Human-reviewed exact source spans; scenario groups are held out between splits. " + status)

    artifacts = []
    for name in [router_artifact["model_name"], *[artifact["model_name"] for artifact in family_artifacts.values()]]:
        path = output / (name + ".json")
        artifacts.append({"path": str(path), "sha256": sha256_file(path), "bytes": path.stat().st_size})
    report = {
        "run_id": "kinalert-human-reviewed-v0.1",
        "dataset_version": manifest["dataset_version"],
        "dataset_jsonl_sha256": sha256_file(dataset_jsonl),
        "dataset_manifest_sha256": sha256_file(manifest_path),
        "human_reviewed_rows": data_stats["rows"],
        "review_protocol_rows": protocols,
        "scenario_groups": data_stats["groups"],
        "split_rows": data_stats["split_rows"],
        "split_groups": data_stats["split_groups"],
        "router_unclear_rows_excluded": unclear_counts,
        "router_train_rows": sum(row["split"] == "train" for row in routing),
        "router_validation_rows": sum(row["split"] == "validation" for row in routing),
        "router_test_rows": sum(row["split"] == "test" for row in routing),
        "router": router_report,
        "family_selectors": family_reports,
        "artifacts": artifacts,
        "replacement_ready": False,
        "limitations": [
            "Review protocol counts record single versus dual review; single-review rows provide no inter-reviewer agreement measurement.",
            "This local fit is research only; replacement readiness requires pre-agreed human-held-out gates and independent domain review.",
            "Rows marked unclear are excluded from agency routing so they cannot become no-agency negatives.",
            "Human-reviewed labels do not by themselves certify emergency triage, dispatch advice, or real-world safety.",
            "No app/API integration, Groq request, public model hosting, or provider switch was performed.",
        ],
    }
    _json(output / "human-training-report.json", report)
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dataset-jsonl", default=".tools/ml-runs/2026-11-02/human-reviewed/kinalert-human-reviewed-v0.1.jsonl")
    parser.add_argument("--output-dir", default=".tools/ml-runs/2026-11-02/human-reviewed-models")
    args = parser.parse_args()
    report = run_reviewed_training(args.dataset_jsonl, args.output_dir)
    print(json.dumps({"run_id": report["run_id"], "human_reviewed_rows": report["human_reviewed_rows"],
                      "scenario_groups": report["scenario_groups"], "replacement_ready": report["replacement_ready"]}, ensure_ascii=False))


if __name__ == "__main__":
    main()
