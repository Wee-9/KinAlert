"""Small deterministic character n-gram TF-IDF features using NumPy only."""
import hashlib
import math
import re
import unicodedata
from collections import Counter

import numpy as np


def normalize_text(text):
    return " ".join(unicodedata.normalize("NFC", str(text)).casefold().split())


def char_ngram_counts(text, minimum=2, maximum=5):
    value = normalize_text(text)
    counts = Counter()
    for start in range(len(value)):
        for size in range(minimum, maximum + 1):
            end = start + size
            if end <= len(value):
                gram = value[start:end]
                if not gram.isspace():
                    counts[gram] += 1
    return counts


class HashedTfidf:
    def __init__(self, dimensions=1024, minimum=2, maximum=5):
        self.dimensions = int(dimensions)
        self.minimum = int(minimum)
        self.maximum = int(maximum)
        self.idf = None

    def _index(self, gram):
        digest = hashlib.blake2b(gram.encode("utf-8"), digest_size=4).digest()
        return int.from_bytes(digest, "little") % self.dimensions

    def fit(self, texts):
        document_frequency = np.zeros(self.dimensions, dtype=np.float64)
        count = 0
        for text in texts:
            count += 1
            for gram in char_ngram_counts(text, self.minimum, self.maximum):
                document_frequency[self._index(gram)] += 1
        if count == 0:
            raise ValueError("cannot_fit_empty_corpus")
        # Hash collisions can make df exceed N; clipping keeps IDF positive and finite.
        document_frequency = np.minimum(document_frequency, count)
        self.idf = (np.log((1.0 + count) / (1.0 + document_frequency)) + 1.0).astype(np.float32)
        return self

    def transform(self, texts):
        if self.idf is None:
            raise ValueError("vectorizer_not_fitted")
        matrix = np.zeros((len(texts), self.dimensions), dtype=np.float32)
        for row_index, text in enumerate(texts):
            hashed_counts = Counter()
            for gram, count in char_ngram_counts(text, self.minimum, self.maximum).items():
                hashed_counts[self._index(gram)] += count
            if not hashed_counts:
                continue
            indexes = np.fromiter(hashed_counts.keys(), dtype=np.int32)
            values = np.fromiter((1.0 + math.log(c) for c in hashed_counts.values()), dtype=np.float32)
            values *= self.idf[indexes]
            norm = float(np.linalg.norm(values))
            if norm:
                matrix[row_index, indexes] = values / norm
        return matrix

    def export(self):
        if self.idf is None:
            raise ValueError("vectorizer_not_fitted")
        return {"kind": "char-hashed-tfidf", "dimensions": self.dimensions,
                "ngram_min": self.minimum, "ngram_max": self.maximum,
                "hash": "blake2b-32-little-endian-mod-dimensions", "normalization": "NFC+casefold+collapse-whitespace",
                "idf": self.idf.tolist()}

    @classmethod
    def load(cls, payload):
        result = cls(payload["dimensions"], payload["ngram_min"], payload["ngram_max"])
        if payload.get("kind") != "char-hashed-tfidf" or len(payload["idf"]) != result.dimensions:
            raise ValueError("invalid_vectorizer_artifact")
        result.idf = np.asarray(payload["idf"], dtype=np.float32)
        return result


def role_text(text, role):
    if role not in {"self", "witness"}:
        raise ValueError("invalid_reporter_role")
    return f"ผู้แจ้ง:{role}\n{normalize_text(text)}"


def sentence_overlap_f1(candidate, reference):
    """Character n-gram overlap proxy for weak XL-Sum alignment, never gold labels."""
    left = set(char_ngram_counts(candidate, 2, 4))
    right = set(char_ngram_counts(reference, 2, 4))
    if not left or not right:
        return 0.0
    overlap = len(left & right)
    precision, recall = overlap / len(left), overlap / len(right)
    return 2 * precision * recall / (precision + recall) if precision + recall else 0.0
