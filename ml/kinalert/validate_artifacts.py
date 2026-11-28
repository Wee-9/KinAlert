"""Reload trained JSON weights and verify local inference/source-span invariants."""
import argparse
import json
from pathlib import Path

from .data import build_dataset, multi_granularity_candidates
from .inference import load_artifact, predict_agencies, predict_family_summary, predict_xlsum_selector


def validate(output_directory, xlsum_directory):
    output = Path(output_directory)
    paths = {
        "router": output / "kinalert-router-synthetic-v0.2.json",
        "summary": output / "kinalert-family-summary-synthetic-v0.2.json",
        "help": output / "kinalert-family-help-synthetic-v0.2.json",
        "xlsum": output / "xlsum-thai-extractive-weak-v0.1.json",
    }
    artifacts = {key: load_artifact(path) for key, path in paths.items()}
    rows = build_dataset()
    sample = next(row for row in rows if row["split"] == "test" and row["presentation_variant"] == "inline" and row["summary_spans"] and row["requested_help_spans"])
    route = predict_agencies(artifacts["router"], sample["text"], sample["reporter_role"])
    family = predict_family_summary(artifacts["summary"], artifacts["help"], sample["text"], sample["reporter_role"])
    with (Path(xlsum_directory) / "thai_test.jsonl").open("r", encoding="utf-8") as stream:
        article = json.loads(stream.readline())
    xlsum = predict_xlsum_selector(artifacts["xlsum"], article["text"])
    source_spans_valid = all(not item or article_text[item["start"]:item["end"]] == item["text"]
                             for article_text, item in [(sample["text"], family["summary"]),
                                                        (sample["text"], family["requested_help"]),
                                                        (article["text"], xlsum)])
    if not source_spans_valid:
        raise ValueError("model_output_not_exact_source_substring")
    if set(route["recommendations"]) - {"medical", "police", "fire"}:
        raise ValueError("unknown_agency_label")
    result = {
        "artifact_hashes_verified": {key: artifact["sha256"] for key, artifact in artifacts.items()},
        "loaded_artifact_count": len(artifacts),
        "route_prediction": route,
        "family_prediction": family,
        "family_input_shape": {"presentation_variant": sample["presentation_variant"],
                                "input_characters": len(sample["text"]),
                                "candidate_window_count": len(multi_granularity_candidates(sample["text"])),
                                "summary_characters": len(family["summary"]["text"]) if family["summary"] else None,
                                "help_characters": len(family["requested_help"]["text"]) if family["requested_help"] else None},
        "xlsum_prediction": xlsum,
        "source_spans_exact_substrings": source_spans_valid,
        "limitations": "Single synthetic/news smoke example for reload and interface invariants; not a performance evaluation. See training-report.json for grouped held-out evaluation.",
    }
    result_path = output / "inference-validation.json"
    result_path.write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", default=".tools/ml-runs/2026-11-02")
    parser.add_argument("--xlsum-dir", default=".tools/datasets/xlsum-thai")
    args = parser.parse_args()
    result = validate(args.output_dir, args.xlsum_dir)
    print(json.dumps({"loaded_artifact_count": result["loaded_artifact_count"],
                      "source_spans_exact_substrings": result["source_spans_exact_substrings"],
                      "artifacts": result["artifact_hashes_verified"]}, ensure_ascii=False))


if __name__ == "__main__":
    main()
