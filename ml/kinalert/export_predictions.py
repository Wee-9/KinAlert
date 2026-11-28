"""Export compact held-out predictions without copying XL-Sum article text."""
import hashlib
import json
from pathlib import Path

import numpy as np

from .data import LABELS, build_dataset, multi_granularity_candidates, passage_candidates
from .features import sentence_overlap_f1
from .inference import load_artifact, predict_agencies, predict_family_summary, score_texts


def _write_jsonl(path, rows):
    digest = hashlib.sha256()
    count = 0
    with Path(path).open("wb") as stream:
        for row in rows:
            line = (json.dumps(row, ensure_ascii=False, sort_keys=True) + "\n").encode("utf-8")
            stream.write(line)
            digest.update(line)
            count += 1
    return {"path": str(path), "rows": count, "sha256": digest.hexdigest(), "bytes": Path(path).stat().st_size}


def export_predictions(output_directory, xlsum_directory):
    output = Path(output_directory)
    router = load_artifact(output / "kinalert-router-synthetic-v0.2.json")
    summary = load_artifact(output / "kinalert-family-summary-synthetic-v0.2.json")
    help_model = load_artifact(output / "kinalert-family-help-synthetic-v0.2.json")
    xlsum = load_artifact(output / "xlsum-thai-extractive-weak-v0.1.json")
    predictions = []

    for row in build_dataset():
        if row["split"] != "test":
            continue
        route = predict_agencies(router, row["text"], row["reporter_role"])
        family = predict_family_summary(summary, help_model, row["text"], row["reporter_role"])
        predictions.append({"task": "routing", "id": row["id"], "scenario_group": row["scenario_group"],
                            "presentation_variant": row["presentation_variant"],
                            "gold_labels": row["agency_ids"], "predicted_labels": route["recommendations"],
                            "scores": route["scores"], "synthetic": True})
        predictions.append({"task": "family_selection", "id": row["id"], "scenario_group": row["scenario_group"],
                            "presentation_variant": row["presentation_variant"], "source_characters": len(row["text"]),
                            "gold_summary_spans": [{"start": span["start"], "end": span["end"]} for span in row["summary_spans"]],
                            "gold_requested_help_spans": [{"start": span["start"], "end": span["end"]} for span in row["requested_help_spans"]],
                            "selected_summary": {key: family["summary"][key] for key in ["start", "end", "score"]} if family["summary"] else None,
                            "selected_requested_help": {key: family["requested_help"][key] for key in ["start", "end", "score"]} if family["requested_help"] else None,
                            "synthetic": True})

    test_path = Path(xlsum_directory) / "thai_test.jsonl"
    with test_path.open("r", encoding="utf-8") as stream:
        for line in stream:
            article = json.loads(line)
            candidates = passage_candidates(article["text"])[:12]
            if not candidates:
                continue
            overlaps = [sentence_overlap_f1(candidate["text"], article["summary"]) for candidate in candidates]
            weak_target = int(np.argmax(overlaps)) if max(overlaps) > 0 else None
            scores = score_texts(xlsum, [candidate["text"] for candidate in candidates]).reshape(-1)
            best = int(np.argmax(scores))
            selected = best if float(scores[best]) >= float(xlsum["threshold"]) else None
            predictions.append({"task": "xlsum_weak_sentence_selection", "article_id": article["id"],
                                "weak_target_candidate": weak_target,
                                "weak_target_span": {"start": candidates[weak_target]["start"], "end": candidates[weak_target]["end"]} if weak_target is not None else None,
                                "selected_candidate": selected,
                                "selected_span": {"start": candidates[selected]["start"], "end": candidates[selected]["end"]} if selected is not None else None,
                                "selected_score": float(scores[selected]) if selected is not None else float(scores[best]),
                                "top1_matches_weak_target": selected == weak_target if selected is not None and weak_target is not None else False,
                                "label_type": "lexical_weak_alignment_not_human_gold", "source_text_included": False})

    result = _write_jsonl(output / "evaluation-predictions-v0.2.jsonl", predictions)
    report_path = output / "training-report.json"
    report = json.loads(report_path.read_text(encoding="utf-8"))
    report["evaluation_predictions"] = {**result, "contains_xlsum_article_text": False,
                                        "split": "test only", "types": ["routing", "family_selection", "xlsum_weak_sentence_selection"]}
    report_path.write_text(json.dumps(report, ensure_ascii=False, indent=2, allow_nan=False) + "\n", encoding="utf-8")
    return report["evaluation_predictions"]


def main():
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", default=".tools/ml-runs/2026-11-02")
    parser.add_argument("--xlsum-dir", default=".tools/datasets/xlsum-thai")
    args = parser.parse_args()
    print(json.dumps(export_predictions(args.output_dir, args.xlsum_dir), ensure_ascii=False))


if __name__ == "__main__":
    main()
