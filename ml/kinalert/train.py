"""Train local research baselines; never touches app backends or incident accounts."""
import argparse
import collections
import datetime
import json
import math
import platform
import time
from pathlib import Path

import numpy as np

from .data import LABELS, multi_granularity_candidates, passage_candidates
from .features import HashedTfidf, role_text, sentence_overlap_f1
from .learner import (best_threshold, binary_metrics, export_binary_model,
                      export_multilabel_model, fit_logistic, fit_multilabel,
                      sigmoid)
from .prepare import prepare

MAX_XLSUM_CANDIDATES = 12
FEATURES = 1024
SEED = 20261102


def _json(path, value):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2, allow_nan=False) + "\n", encoding="utf-8")


def _hash(path):
    from .prepare import sha256_file
    return sha256_file(path)


def _probabilities(matrix, model):
    values = sigmoid(matrix @ model["weights"] + model["bias"])
    return values[:, None] if values.ndim == 1 else values


def _multi_metrics(truth, scores, labels, thresholds):
    truth = np.asarray(truth, dtype=bool)
    scores = np.asarray(scores, dtype=np.float64)
    prediction = np.column_stack([scores[:, i] >= thresholds[label] for i, label in enumerate(labels)])
    per_label = {label: binary_metrics(truth[:, i], prediction[:, i]) for i, label in enumerate(labels)}
    all_metrics = binary_metrics(truth.reshape(-1), prediction.reshape(-1))
    exact = float(np.mean(np.all(truth == prediction, axis=1))) if len(truth) else 0.0
    none = np.zeros_like(truth, dtype=bool)
    baseline = {"exact_match_accuracy": float(np.mean(np.all(truth == none, axis=1))) if len(truth) else 0.0,
                "micro": binary_metrics(truth.reshape(-1), none.reshape(-1))}
    return {"per_label": per_label, "micro": all_metrics, "exact_match_accuracy": exact,
            "predict_no_agencies_baseline": baseline,
            "abstain_all_rate": float(np.mean(np.sum(prediction, axis=1) == 0)) if len(truth) else 0.0}


def _route_input(row):
    return role_text(row["text"], row["reporter_role"])


def _fit_router(rows, output, *, artifact_version="synthetic-v0.2",
                training_data="assistant-authored KinAlert synthetic scenarios",
                review_status="all labels pending human review",
                evaluation_note="Synthetic scenario groups are held out but presentation templates remain shared; never interpret an empty recommendation as safety or validated dispatch advice."):
    labels = LABELS
    by_split = {key: [row for row in rows if row["split"] == key] for key in ["train", "validation", "test"]}
    vectorizer = HashedTfidf(FEATURES).fit([_route_input(row) for row in by_split["train"]])
    x_train = vectorizer.transform([_route_input(row) for row in by_split["train"]])
    x_val = vectorizer.transform([_route_input(row) for row in by_split["validation"]])
    x_test = vectorizer.transform([_route_input(row) for row in by_split["test"]])
    y_train = np.asarray([[int(label in row["agency_ids"]) for label in labels] for row in by_split["train"]], dtype=np.float32)
    y_val = np.asarray([[int(label in row["agency_ids"]) for label in labels] for row in by_split["validation"]], dtype=np.float32)
    y_test = np.asarray([[int(label in row["agency_ids"]) for label in labels] for row in by_split["test"]], dtype=np.float32)
    model = fit_multilabel(x_train, y_train, x_val, y_val)
    val_scores = _probabilities(x_val, model)
    thresholds, threshold_metrics = {}, {}
    for index, label in enumerate(labels):
        thresholds[label], threshold_metrics[label] = best_threshold(y_val[:, index], val_scores[:, index])
    test_scores = _probabilities(x_test, model)
    metrics = {
        "task": f"KinAlert multilabel agency recommendation ({review_status})",
        "split_rows": {key: len(value) for key, value in by_split.items()},
        "training": {k: model[k] for k in ["best_epoch", "epochs_run", "validation_loss", "regularization", "learning_rate"]},
        "validation_thresholds": thresholds,
        "validation_threshold_metrics": threshold_metrics,
        "test": _multi_metrics(y_test, test_scores, labels, thresholds),
        "note": evaluation_note,
    }
    artifact_name = f"kinalert-router-{artifact_version}"
    artifact_path = output / (artifact_name + ".json")
    artifact = export_multilabel_model(artifact_path, name=artifact_name, vectorizer=vectorizer,
                                       labels=labels, model=model, thresholds=thresholds,
                                       metadata={"training_data": training_data,
                                                 "review_status": review_status,
                                                 "train_split_rows": len(by_split["train"]), "seed": SEED,
                                                 "feature_inputs": ["reporter_role", "original incident text"],
                                                 "excluded_inputs": ["agency_ids", "tags", "seed_fact", "GPS", "family data"]})
    return metrics, artifact, by_split, (x_train, x_val, x_test, y_train, y_val, y_test)


def _candidate_rows(rows):
    expanded = {key: [] for key in ["train", "validation", "test"]}
    for row in rows:
        spans = row["summary_spans"]
        help_spans = row["requested_help_spans"]
        candidates = multi_granularity_candidates(row["text"])

        def shortest_containing(source_spans):
            selected = set()
            for span in source_spans:
                matches = [item for item in candidates
                           if item["start"] <= span["start"] and item["end"] >= span["end"]]
                if matches:
                    best = min(matches, key=lambda item: (item["end"] - item["start"], item["start"]))
                    selected.add((best["start"], best["end"]))
            return selected

        summary_targets = shortest_containing(spans)
        help_targets = shortest_containing(help_spans)
        for candidate in candidates:
            key = (candidate["start"], candidate["end"])
            is_summary = key in summary_targets
            is_help = key in help_targets
            expanded[row["split"]].append({"text": role_text(candidate["text"], row["reporter_role"]),
                                            "start": candidate["start"], "end": candidate["end"],
                                            "passage": candidate["text"], "row_id": row["id"],
                                            "scenario_group": row["scenario_group"],
                                            "presentation_variant": row.get("presentation_variant", "linebreak"),
                                            "summary": int(is_summary), "requested_help": int(is_help)})
    return expanded


def _selector_metrics(y_true, scores, threshold):
    result = binary_metrics(y_true, scores >= threshold)
    result["threshold"] = float(threshold)
    result["predict_none_baseline"] = binary_metrics(y_true, np.zeros(len(y_true), dtype=bool))
    return result


def _grouped_selector_metrics(rows, scores, field, threshold):
    grouped = collections.defaultdict(list)
    for row, score in zip(rows, scores):
        grouped[row["row_id"]].append((float(score), bool(row[field])))
    gold = sum(any(target for _, target in values) for values in grouped.values())
    selected = 0
    true_positive = 0
    for values in grouped.values():
        top_score, top_target = max(values, key=lambda item: item[0])
        if top_score >= threshold:
            selected += 1
            if top_target:
                true_positive += 1
    false_positive = selected - true_positive
    false_negative = gold - true_positive
    precision = true_positive / selected if selected else 0.0
    recall = true_positive / gold if gold else 0.0
    f1 = 2 * precision * recall / (precision + recall) if precision + recall else 0.0
    return {"unit": "one selected passage per original synthetic report", "reports": len(grouped),
            "gold_reports_with_target": gold, "reports_with_selection": selected,
            "correct_selected_passage": true_positive, "incorrect_selected_passage": false_positive,
            "missed_target_report": false_negative, "abstention_rate": (len(grouped) - selected) / len(grouped) if grouped else 1.0,
            "precision": precision, "recall": recall, "f1": f1,
            "predict_none_baseline": {"precision": 0.0, "recall": 0.0, "f1": 0.0,
                                      "abstention_rate": 1.0}}


def _best_grouped_threshold(rows, scores, field):
    by_report = collections.defaultdict(list)
    for row, score in zip(rows, scores):
        by_report[row["row_id"]].append(float(score))
    candidates = np.unique(np.asarray([0.0, 1.0] + [max(values) for values in by_report.values()], dtype=np.float64))
    best = None
    for threshold in candidates:
        metrics = _grouped_selector_metrics(rows, scores, field, float(threshold))
        key = (metrics["f1"], float(threshold))
        if best is None or key > best[0]:
            best = (key, metrics)
    return best[0][1], best[1]


def _fit_family_selectors(rows, output, *, artifact_version="synthetic-v0.2",
                          training_data="assistant-authored KinAlert synthetic scenarios",
                          review_status="all targets pending human review",
                          evaluation_note="Targets are compact exact source spans in synthetic human-review-pending examples; groups are separate but templates remain shared."):
    candidates = _candidate_rows(rows)
    train, val, test = (candidates[key] for key in ["train", "validation", "test"])
    vectorizer = HashedTfidf(FEATURES).fit([row["text"] for row in train])
    matrices = {"train": vectorizer.transform([row["text"] for row in train]),
                "validation": vectorizer.transform([row["text"] for row in val]),
                "test": vectorizer.transform([row["text"] for row in test])}
    reports, artifacts = {}, {}
    for field, model_base in [("summary", "kinalert-family-summary"),
                              ("requested_help", "kinalert-family-help")]:
        model_name = f"{model_base}-{artifact_version}"
        labels = {key: np.asarray([row[field] for row in candidates[key]], dtype=np.float32) for key in candidates}
        model = fit_logistic(matrices["train"], labels["train"], matrices["validation"], labels["validation"])
        val_scores = _probabilities(matrices["validation"], model)[:, 0]
        threshold, val_metric = _best_grouped_threshold(val, val_scores, field)
        test_scores = _probabilities(matrices["test"], model)[:, 0]
        test_by_format = {}
        for variant in ["linebreak", "inline"]:
            indexes = [index for index, row in enumerate(test) if row["presentation_variant"] == variant]
            test_by_format[variant] = _grouped_selector_metrics([test[index] for index in indexes],
                                                                  test_scores[indexes], field, threshold)
        report = {"task": field, "candidate_counts": {key: len(candidates[key]) for key in candidates},
                  "positive_spans": {key: int(labels[key].sum()) for key in labels},
                  "training": {k: model[k] for k in ["best_epoch", "epochs_run", "validation_loss", "regularization", "learning_rate"]},
                  "validation_threshold": threshold,
                  "validation": val_metric,
                  "validation_candidate_level": _selector_metrics(labels["validation"], val_scores, threshold),
                  "test": _grouped_selector_metrics(test, test_scores, field, threshold),
                  "test_by_presentation_variant": test_by_format,
                  "test_candidate_level": _selector_metrics(labels["test"], test_scores, threshold),
                  "note": "Threshold is tuned on validation using the same one-passage-per-report rule as inference. " + evaluation_note}
        artifact_path = output / (model_name + ".json")
        artifact = export_binary_model(artifact_path, name=model_name, vectorizer=vectorizer,
                                       model=model, threshold=threshold,
                                       metadata={"training_data": training_data,
                                                 "review_status": review_status,
                                                 "seed": SEED, "input": "original source passage and reporter role",
                                                 "output": "binary extractive selection; exact source substring only"})
        reports[field], artifacts[field] = report, artifact
    return reports, artifacts, candidates


def _article_candidate_set(article):
    candidates = passage_candidates(article["text"])[:MAX_XLSUM_CANDIDATES]
    scores = [sentence_overlap_f1(item["text"], article["summary"]) for item in candidates]
    scored = [(score, index, candidates[index]) for index, score in enumerate(scores)]
    if not scored:
        return []
    best = max(scored, key=lambda value: (value[0], -value[1]))
    if best[0] <= 0:
        return []
    return [{"text": item["text"], "start": item["start"], "end": item["end"],
             "positive": int(index == best[1]), "weak_overlap_f1": scores[index],
             "article_id": article["id"]}
            for index, item in enumerate(candidates)]


def _build_xlsum_rows(articles):
    output = []
    eligible = 0
    for article in articles:
        selected = _article_candidate_set(article)
        if selected:
            eligible += 1
            output.extend(selected)
    return output, {"articles": len(articles), "weakly_aligned_articles": eligible,
                    "coverage": eligible / len(articles) if articles else 0.0,
                    "candidate_cap_first_sentences": MAX_XLSUM_CANDIDATES}


def _fit_xlsum_selector(news, output):
    sets, coverage = {}, {}
    for split in ["train", "validation", "test"]:
        sets[split], coverage[split] = _build_xlsum_rows(news[split])
    train, val, test = (sets[key] for key in ["train", "validation", "test"])
    if not train or not val or not test:
        raise ValueError("xlsum_weak_alignment_insufficient_examples")
    vectorizer = HashedTfidf(FEATURES).fit([row["text"] for row in train])
    x_train = vectorizer.transform([row["text"] for row in train])
    x_val = vectorizer.transform([row["text"] for row in val])
    x_test = vectorizer.transform([row["text"] for row in test])
    y_train = np.asarray([row["positive"] for row in train], dtype=np.float32)
    y_val = np.asarray([row["positive"] for row in val], dtype=np.float32)
    y_test = np.asarray([row["positive"] for row in test], dtype=np.float32)
    model = fit_logistic(x_train, y_train, x_val, y_val, learning_rate=0.25, regularization=0.02, max_epochs=40, patience=6)
    val_scores = _probabilities(x_val, model)[:, 0]
    threshold, val_metric = best_threshold(y_val, val_scores)
    test_scores = _probabilities(x_test, model)[:, 0]
    test_metrics = _selector_metrics(y_test, test_scores, threshold)
    by_article = collections.defaultdict(list)
    for row, score in zip(test, test_scores):
        by_article[row["article_id"]].append((float(score), row))
    top1 = [max(items, key=lambda pair: pair[0])[1]["positive"] for items in by_article.values()]
    abstained = sum(not any(float(score) >= threshold for score, _ in items) for items in by_article.values())
    report = {
        "task": "Thai XL-Sum extractive sentence selector (weak labels)",
        "license": "CC BY-NC-SA 4.0; non-commercial research use only",
        "article_coverage_by_official_split": coverage,
        "candidate_rows": {key: len(sets[key]) for key in sets},
        "positive_candidates": {key: sum(row["positive"] for row in sets[key]) for key in sets},
        "training": {k: model[k] for k in ["best_epoch", "epochs_run", "validation_loss", "regularization", "learning_rate"]},
        "validation_threshold": threshold,
        "validation": _selector_metrics(y_val, val_scores, threshold),
        "test_candidate_metrics": test_metrics,
        "test_article_top1_weak_label_hit_rate": float(np.mean(top1)) if top1 else 0.0,
        "test_article_abstention_rate": abstained / len(by_article) if by_article else 1.0,
        "note": "Weak target is the first-12-sentence candidate with highest character n-gram overlap with the BBC reference summary. This is not a human label, not a factual/clinical metric, and not a KinAlert family-summary model. Test metrics measure agreement with this proxy only.",
    }
    artifact_path = output / "xlsum-thai-extractive-weak-v0.1.json"
    artifact = export_binary_model(artifact_path, name="xlsum-thai-extractive-weak-v0.1", vectorizer=vectorizer,
                                   model=model, threshold=threshold,
                                   metadata={"training_data": "XL-Sum Thai v2.0 local official train split", "license": "CC BY-NC-SA 4.0", "commercial_use": False,
                                             "target": "weak lexical-alignment label from reference summaries", "seed": SEED})
    return report, artifact


def run_training(xlsum_directory, output_directory, *, kinalert_only=False):
    started = time.perf_counter()
    output = Path(output_directory)
    output.mkdir(parents=True, exist_ok=True)
    previous_report_path = output / "training-report.json"
    previous_report = json.loads(previous_report_path.read_text(encoding="utf-8")) if kinalert_only and previous_report_path.is_file() else None
    if kinalert_only:
        from .inference import load_artifact
        if previous_report is None:
            raise ValueError("kinalert_only_requires_previous_xlsum_training_report")
        load_artifact(output / "xlsum-thai-extractive-weak-v0.1.json")
    manifest, news, kin_rows = prepare(xlsum_directory, output)
    print(f"[prepare] KinAlert: {manifest['kinalert']['rows']} synthetic rows / {manifest['kinalert']['groups']} groups; XL-Sum: 8268 rows validated", flush=True)

    router_report, router_artifact, route_splits, _ = _fit_router(kin_rows, output)
    print(f"[train] Router held-out synthetic exact-set={router_report['test']['exact_match_accuracy']:.3f}", flush=True)
    family_reports, family_artifacts, family_candidates = _fit_family_selectors(kin_rows, output)
    print(f"[train] Family summary selector held-out F1={family_reports['summary']['test']['f1']:.3f}", flush=True)
    if kinalert_only:
        xlsum_report = previous_report["xlsum_selector"]
        print(f"[reuse] XL-Sum selector retained from {previous_report['run_id']}; XL-Sum data and weak-label logic unchanged", flush=True)
    else:
        xlsum_report, xlsum_artifact = _fit_xlsum_selector(news, output)
        print(f"[train] XL-Sum weak proxy held-out F1={xlsum_report['test_candidate_metrics']['f1']:.3f}", flush=True)

    from .prepare import sha256_file
    artifact_paths = [output / name for name in [
        "kinalert-router-synthetic-v0.2.json",
        "kinalert-family-summary-synthetic-v0.2.json",
        "kinalert-family-help-synthetic-v0.2.json",
        "xlsum-thai-extractive-weak-v0.1.json",
    ]]
    report = {
        "run_id": "2026-11-02-kinalert-refresh-v0.2" if kinalert_only else "2026-11-02-local-baseline-v0.2",
        "created_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "python": platform.python_version(), "numpy": np.__version__, "platform": platform.platform(),
        "seed": SEED, "feature_dimensions": FEATURES,
        "duration_seconds": round(time.perf_counter() - started, 3),
        "xlsum_artifact_reused_from_run": previous_report.get("run_id") if kinalert_only else None,
        "xlsum_artifact_original_training_run": (previous_report.get("xlsum_artifact_original_training_run") or
                                                  previous_report.get("xlsum_artifact_reused_from_run") or
                                                  previous_report.get("run_id")) if kinalert_only else None,
        "xlsum_artifact_original_run_duration_seconds": (previous_report.get("xlsum_artifact_original_run_duration_seconds") or
                                                          previous_report.get("duration_seconds")) if kinalert_only else None,
        "dataset_manifest_sha256": sha256_file(output / "dataset-manifest.json"),
        "router": router_report, "family_selectors": family_reports, "xlsum_selector": xlsum_report,
        "artifacts": [{"path": str(path), "sha256": sha256_file(path), "bytes": path.stat().st_size} for path in artifact_paths],
        "limitations": [
            "KinAlert labels are assistant-authored provisional policy examples; 0 rows human reviewed.",
            "KinAlert scenario-group test is synthetic and presentation templates overlap across splits.",
            "XL-Sum archive checksum is unavailable; local data passed expected split-count/schema/source checks and per-file hashes were recorded.",
            "XL-Sum target labels are lexical weak alignment to reference news summaries, not human sentence alignment.",
            "News and synthetic evaluation do not validate emergency triage, deployment, notification delivery, or real-world safety.",
            "No live app/backend integration, public model hosting, or production replacement of Groq was performed.",
        ],
    }
    report["training_and_dataset_seconds"] = report["duration_seconds"]
    _json(output / "training-report.json", report)
    from .export_predictions import export_predictions
    print("[evaluate] writing compact held-out predictions (news text excluded)", flush=True)
    report["evaluation_predictions"] = export_predictions(output, xlsum_directory)
    report["duration_seconds"] = round(time.perf_counter() - started, 3)
    _json(output / "training-report.json", report)
    print(f"[done] report={output / 'training-report.json'} duration={report['duration_seconds']}s", flush=True)
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--xlsum-dir", default=".tools/datasets/xlsum-thai")
    parser.add_argument("--output-dir", default=".tools/ml-runs/2026-11-02")
    parser.add_argument("--kinalert-only", action="store_true", help="retrain KinAlert models while reusing the already-trained, checksum-verified XL-Sum artifact")
    args = parser.parse_args()
    run_training(args.xlsum_dir, args.output_dir, kinalert_only=args.kinalert_only)


if __name__ == "__main__":
    main()
