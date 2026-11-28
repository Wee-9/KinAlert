"""Regularized logistic learners and transparent threshold/metric utilities."""
import hashlib

import numpy as np


def sigmoid(values):
    values = np.clip(values, -30.0, 30.0)
    return 1.0 / (1.0 + np.exp(-values))


def binary_metrics(y_true, y_pred):
    truth = np.asarray(y_true, dtype=bool)
    predicted = np.asarray(y_pred, dtype=bool)
    tp = int(np.sum(truth & predicted))
    fp = int(np.sum(~truth & predicted))
    fn = int(np.sum(truth & ~predicted))
    precision = tp / (tp + fp) if tp + fp else 0.0
    recall = tp / (tp + fn) if tp + fn else 0.0
    f1 = 2 * precision * recall / (precision + recall) if precision + recall else 0.0
    return {"support": int(np.sum(truth)), "predicted_positive": int(np.sum(predicted)),
            "true_positive": tp, "false_positive": fp, "false_negative": fn,
            "precision": precision, "recall": recall, "f1": f1}


def best_threshold(y_true, scores):
    y = np.asarray(y_true, dtype=bool)
    values = np.asarray(scores, dtype=np.float64)
    candidates = np.unique(np.concatenate(([0.0, 1.0], values)))
    best = (float("-inf"), 1.0, None)
    for threshold in candidates:
        metrics = binary_metrics(y, values >= threshold)
        # Higher threshold wins exact F1 ties, reducing unsupported recommendations.
        key = (metrics["f1"], float(threshold))
        if key > best[:2]:
            best = (key[0], key[1], metrics)
    return best[1], best[2]


def _loss(y, scores, weights, regularization):
    probabilities = sigmoid(scores)
    epsilon = 1e-7
    cross_entropy = -np.mean(y * np.log(probabilities + epsilon) + (1.0 - y) * np.log(1.0 - probabilities + epsilon))
    return float(cross_entropy + 0.5 * regularization * np.sum(weights * weights))


def fit_logistic(X_train, y_train, X_validation, y_validation, *, learning_rate=0.35, regularization=0.01, max_epochs=80, patience=10):
    """Full-batch L2 logistic regression with epoch selection on validation only."""
    X = np.asarray(X_train, dtype=np.float32)
    y = np.asarray(y_train, dtype=np.float32).reshape(-1, 1)
    V = np.asarray(X_validation, dtype=np.float32)
    vy = np.asarray(y_validation, dtype=np.float32).reshape(-1, 1)
    if len(X) == 0 or len(V) == 0 or len(X) != len(y) or len(V) != len(vy):
        raise ValueError("invalid_training_or_validation_shapes")
    weights = np.zeros((X.shape[1], 1), dtype=np.float32)
    bias = np.zeros(1, dtype=np.float32)
    best_loss, best_weights, best_bias, best_epoch, stale = float("inf"), None, None, 0, 0
    for epoch in range(1, max_epochs + 1):
        probabilities = sigmoid(X @ weights + bias)
        error = probabilities - y
        grad_w = (X.T @ error) / len(X) + regularization * weights
        grad_b = np.mean(error, axis=0)
        weights -= learning_rate * grad_w
        bias -= learning_rate * grad_b
        validation_loss = _loss(vy, V @ weights + bias, weights, regularization)
        if validation_loss < best_loss - 1e-7:
            best_loss, best_weights, best_bias, best_epoch, stale = validation_loss, weights.copy(), bias.copy(), epoch, 0
        else:
            stale += 1
            if stale >= patience:
                break
    if best_weights is None:
        raise RuntimeError("training_did_not_produce_model")
    return {"weights": best_weights[:, 0], "bias": float(best_bias[0]), "best_epoch": best_epoch,
            "validation_loss": best_loss, "epochs_run": epoch, "regularization": regularization,
            "learning_rate": learning_rate, "max_epochs": max_epochs, "patience": patience}


def fit_multilabel(X_train, Y_train, X_validation, Y_validation, *, learning_rate=0.35, regularization=0.01, max_epochs=80, patience=10):
    X = np.asarray(X_train, dtype=np.float32)
    Y = np.asarray(Y_train, dtype=np.float32)
    V = np.asarray(X_validation, dtype=np.float32)
    VY = np.asarray(Y_validation, dtype=np.float32)
    if X.ndim != 2 or Y.ndim != 2 or V.ndim != 2 or VY.ndim != 2 or X.shape[1] != V.shape[1] or X.shape[0] != Y.shape[0] or V.shape[0] != VY.shape[0] or X.shape[1] == 0 or V.shape[0] == 0:
        raise ValueError("invalid_multilabel_shapes")
    weights = np.zeros((X.shape[1], Y.shape[1]), dtype=np.float32)
    bias = np.zeros(Y.shape[1], dtype=np.float32)
    best_loss, best_weights, best_bias, best_epoch, stale = float("inf"), None, None, 0, 0
    for epoch in range(1, max_epochs + 1):
        probabilities = sigmoid(X @ weights + bias)
        error = probabilities - Y
        weights -= learning_rate * ((X.T @ error) / len(X) + regularization * weights)
        bias -= learning_rate * np.mean(error, axis=0)
        validation_loss = _loss(VY, V @ weights + bias, weights, regularization)
        if validation_loss < best_loss - 1e-7:
            best_loss, best_weights, best_bias, best_epoch, stale = validation_loss, weights.copy(), bias.copy(), epoch, 0
        else:
            stale += 1
            if stale >= patience:
                break
    if best_weights is None:
        raise RuntimeError("multilabel_training_did_not_produce_model")
    return {"weights": best_weights, "bias": best_bias, "best_epoch": best_epoch,
            "validation_loss": best_loss, "epochs_run": epoch, "regularization": regularization,
            "learning_rate": learning_rate, "max_epochs": max_epochs, "patience": patience}


def artifact_hash(payload):
    canonical = __import__("json").dumps(payload, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode("utf-8")
    return hashlib.sha256(canonical).hexdigest()


def export_binary_model(path, *, name, vectorizer, model, threshold, metadata):
    import json
    payload = {
        "schema_version": 1,
        "model_name": name,
        "model_kind": "l2-logistic-regression",
        "vectorizer": vectorizer.export(),
        "weights": model["weights"].tolist(),
        "bias": model["bias"],
        "threshold": float(threshold),
        "metadata": metadata,
    }
    payload["sha256"] = artifact_hash(payload)
    with open(path, "w", encoding="utf-8", newline="\n") as stream:
        json.dump(payload, stream, ensure_ascii=False, separators=(",", ":"))
        stream.write("\n")
    return payload


def export_multilabel_model(path, *, name, vectorizer, labels, model, thresholds, metadata):
    import json
    payload = {
        "schema_version": 1,
        "model_name": name,
        "model_kind": "l2-logistic-regression-multilabel",
        "labels": list(labels),
        "vectorizer": vectorizer.export(),
        "weights": model["weights"].tolist(),
        "bias": model["bias"].tolist(),
        "thresholds": {key: float(value) for key, value in thresholds.items()},
        "metadata": metadata,
    }
    payload["sha256"] = artifact_hash(payload)
    with open(path, "w", encoding="utf-8", newline="\n") as stream:
        json.dump(payload, stream, ensure_ascii=False, separators=(",", ":"))
        stream.write("\n")
    return payload
