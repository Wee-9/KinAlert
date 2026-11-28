"""Offline inference for exported KinAlert research artifacts."""
import json
from pathlib import Path

import numpy as np

from .data import multi_granularity_candidates, passage_candidates
from .features import HashedTfidf, role_text
from .learner import artifact_hash, sigmoid


def load_artifact(path):
    payload = json.loads(Path(path).read_text(encoding="utf-8"))
    declared_hash = payload.pop("sha256", None)
    if not declared_hash or artifact_hash(payload) != declared_hash:
        raise ValueError("artifact_checksum_mismatch")
    payload["sha256"] = declared_hash
    payload["_vectorizer"] = HashedTfidf.load(payload["vectorizer"])
    return payload


def score_texts(artifact, texts):
    matrix = artifact["_vectorizer"].transform(texts)
    weights = np.asarray(artifact["weights"], dtype=np.float32)
    bias = np.asarray(artifact["bias"], dtype=np.float32)
    return sigmoid(matrix @ weights + bias)


def predict_agencies(artifact, text, reporter_role):
    if artifact.get("model_kind") != "l2-logistic-regression-multilabel":
        raise ValueError("wrong_artifact_kind")
    scores = score_texts(artifact, [role_text(text, reporter_role)])[0]
    return {"recommendations": [label for index, label in enumerate(artifact["labels"])
                                if float(scores[index]) >= float(artifact["thresholds"][label])],
            "scores": {label: float(scores[index]) for index, label in enumerate(artifact["labels"])},
            "source": "local_research_model", "uncertain": not bool(np.any(scores >= np.asarray([artifact["thresholds"][label] for label in artifact["labels"]])))}


def _select_one(artifact, candidates, reporter_role=None):
    if not candidates:
        return None
    texts = [role_text(row["text"], reporter_role) if reporter_role is not None else row["text"]
             for row in candidates]
    scores = score_texts(artifact, texts).reshape(-1)
    index = int(np.argmax(scores))
    if float(scores[index]) < float(artifact["threshold"]):
        return None
    candidate = candidates[index]
    return {"start": candidate["start"], "end": candidate["end"],
            "text": candidate["text"], "score": float(scores[index]),
            "source": "original_incident_substring"}


def predict_family_summary(summary_artifact, help_artifact, text, reporter_role):
    candidates = multi_granularity_candidates(text)
    selected_summary = _select_one(summary_artifact, candidates, reporter_role)
    selected_help = _select_one(help_artifact, candidates, reporter_role)
    for selected in [selected_summary, selected_help]:
        if selected and text[selected["start"]:selected["end"]] != selected["text"]:
            raise ValueError("non_source_summary_span")
    return {"summary": selected_summary, "requested_help": selected_help,
            "source": "local_research_model", "original_text_retained": True}


def predict_xlsum_selector(artifact, text):
    candidates = passage_candidates(text)
    result = _select_one(artifact, candidates)
    if result and text[result["start"]:result["end"]] != result["text"]:
        raise ValueError("non_source_summary_span")
    return result
