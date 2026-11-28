import json
import hashlib
import tempfile
import unittest
from pathlib import Path

from ml.kinalert.train_reviewed import load_human_reviewed_jsonl, run_reviewed_training, router_rows
from ml.kinalert.train import _fit_family_selectors, _fit_router


def _record(group, split, agencies, uncertainty="clear"):
    text = f"เหตุทดสอบ {group} เกิดเหตุ {','.join(agencies) or 'ทั่วไป'}"
    quote = f"เกิดเหตุ {','.join(agencies) or 'ทั่วไป'}"
    start = text.index(quote)
    return {
        "id": f"row-{group}", "scenario_group": group, "reporter_role": "self",
        "text": text, "agency_ids": agencies,
        "summary_spans": [{"start": start, "end": start + len(quote), "text": quote}],
        "requested_help_spans": [], "uncertainty": uncertainty,
        "source": "human_adjudicated", "review_status": "human_verified",
        "review_outcome": "agreed", "split": split,
    }


def _write_rows(path, rows):
    path.write_text("".join(json.dumps(row, ensure_ascii=False) + "\n" for row in rows), encoding="utf-8")


class ReviewedTrainingTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.dataset = self.root / "reviewed.jsonl"

    def tearDown(self):
        self.temp.cleanup()

    def test_rejects_non_human_provenance(self):
        row = _record("one", "train", ["medical"])
        row["source"] = "synthetic_programmatic"
        _write_rows(self.dataset, [row])

        with self.assertRaisesRegex(ValueError, "not_human_reviewed"):
            load_human_reviewed_jsonl(self.dataset)

    def test_single_review_training_preserves_protocol_in_artifacts_and_report(self):
        rows = []
        for split in ("train", "validation", "test"):
            for index, labels in enumerate([["medical"], ["police"], ["fire"], []]):
                row = _record(f"{split}-{index}", split, labels)
                row.update(source="human_single_reviewed", review_outcome="single_reviewed", reviewer_count=1)
                rows.append(row)
        self._write_valid(rows)
        report = run_reviewed_training(self.dataset, self.root / "single-models")
        self.assertEqual(report["review_protocol_rows"], {"single_reviewed": 12})
        artifact = json.loads((self.root / "single-models/kinalert-router-human-v0.1.json").read_text(encoding="utf-8"))
        self.assertIn("single reviewer", artifact["metadata"]["review_status"])
        self.assertNotIn("adjudicated", artifact["metadata"]["review_status"])
        self.assertFalse(report["replacement_ready"])

    def test_single_review_source_requires_matching_outcome_and_count(self):
        row = _record("one", "train", ["medical"])
        row.update(source="human_single_reviewed", review_outcome="agreed", reviewer_count=2)
        _write_rows(self.dataset, [row])
        with self.assertRaisesRegex(ValueError, "review_protocol_mismatch"):
            load_human_reviewed_jsonl(self.dataset)

    def test_rejects_malformed_jsonl(self):
        self.dataset.write_text("{broken json}\n", encoding="utf-8")

        with self.assertRaisesRegex(ValueError, "invalid_jsonl"):
            load_human_reviewed_jsonl(self.dataset)

    def test_rejects_duplicate_ids(self):
        first = _record("one", "train", ["medical"])
        second = _record("two", "train", ["police"])
        second["id"] = first["id"]
        _write_rows(self.dataset, [first, second])

        with self.assertRaisesRegex(ValueError, "invalid_or_duplicate_id"):
            load_human_reviewed_jsonl(self.dataset)

    def test_rejects_group_split_leakage(self):
        first = _record("same", "train", ["medical"])
        second = _record("same", "test", ["medical"])
        second["id"] += "-second"
        _write_rows(self.dataset, [first, second])

        with self.assertRaisesRegex(ValueError, "group_leakage"):
            load_human_reviewed_jsonl(self.dataset)

    def test_rejects_source_span_mismatch(self):
        row = _record("one", "train", ["medical"])
        row["summary_spans"][0]["text"] = "ไม่ใช่ข้อความต้นฉบับ"
        _write_rows(self.dataset, [row])

        with self.assertRaisesRegex(ValueError, "invalid_source_span"):
            load_human_reviewed_jsonl(self.dataset)

    def test_unclear_rows_are_not_router_negatives(self):
        rows = [_record(f"clear-{split}", split, ["medical"])
                for split in ("train", "validation", "test")]
        rows += [_record(f"unclear-{split}", split, [], "unclear")
                 for split in ("train", "validation", "test")]
        self._write_valid(rows)

        loaded, _ = load_human_reviewed_jsonl(self.dataset)
        filtered, counts = router_rows(loaded)

        self.assertEqual(len(filtered), 3)
        self.assertEqual(counts, {"train": 1, "validation": 1, "test": 1})
        self.assertTrue(all(row["uncertainty"] == "clear" for row in filtered))

    def test_empty_dataset_cannot_train(self):
        self.dataset.write_text("", encoding="utf-8")

        with self.assertRaisesRegex(ValueError, "no_human_reviewed_rows"):
            run_reviewed_training(self.dataset, self.root / "models")

    def test_writes_separate_human_artifacts_from_fixture_training(self):
        rows = []
        agencies = [["medical"], ["police"], ["fire"], []]
        for split in ("train", "validation", "test"):
            for index, labels in enumerate(agencies):
                rows.append(_record(f"{split}-{index}", split, labels))
        rows.extend(_record(f"unclear-{split}", split, [], "unclear")
                    for split in ("train", "validation", "test"))
        self._write_valid(rows)
        output = self.root / "models"

        report = run_reviewed_training(self.dataset, output)

        expected = ["kinalert-router-human-v0.1.json",
                    "kinalert-family-summary-human-v0.1.json",
                    "kinalert-family-help-human-v0.1.json"]
        self.assertTrue(all((output / name).is_file() for name in expected))
        self.assertFalse((output / "kinalert-router-synthetic-v0.2.json").exists())
        self.assertEqual(report["human_reviewed_rows"], len(rows))
        self.assertEqual(report["router_unclear_rows_excluded"], {"train": 1, "validation": 1, "test": 1})
        self.assertFalse(report["replacement_ready"])
        router = json.loads((output / expected[0]).read_text(encoding="utf-8"))
        self.assertEqual(router["metadata"]["review_status"], "human verified and adjudicated")
        self.assertEqual(router["metadata"]["training_data"], "human-reviewed KinAlert scenarios")

    def test_existing_trainers_keep_synthetic_default_artifact_names(self):
        rows = []
        agencies = [["medical"], ["police"], ["fire"], []]
        for split in ("train", "validation", "test"):
            for index, labels in enumerate(agencies):
                rows.append(_record(f"{split}-{index}", split, labels))
        output = self.root / "synthetic-default-fixture-only"
        output.mkdir()

        router_metrics, router_artifact, _, _ = _fit_router(rows, output)
        family_reports, family_artifacts, _ = _fit_family_selectors(rows, output)

        self.assertEqual(router_artifact["model_name"], "kinalert-router-synthetic-v0.2")
        self.assertEqual(router_artifact["metadata"]["training_data"], "assistant-authored KinAlert synthetic scenarios")
        self.assertEqual(set(family_artifacts), {"summary", "requested_help"})
        self.assertEqual(family_artifacts["summary"]["model_name"], "kinalert-family-summary-synthetic-v0.2")
        self.assertTrue(router_metrics["task"].endswith("all labels pending human review)"))
        self.assertIn("summary", family_reports)

    def _write_valid(self, rows):
        _write_rows(self.dataset, rows)
        manifest = {
            "dataset_version": "kinalert-human-reviewed-v0.1",
            "rows": len(rows),
            "human_reviewed_rows": len(rows),
            "scenario_groups": len({row["scenario_group"] for row in rows}),
            "split_groups": {split: len({row["scenario_group"] for row in rows if row["split"] == split})
                             for split in ("train", "validation", "test")},
            "replacement_ready": False,
            "jsonl": {"sha256": hashlib.sha256(self.dataset.read_bytes()).hexdigest()},
        }
        self.dataset.with_name("human-reviewed-manifest.json").write_text(
            json.dumps(manifest), encoding="utf-8")


if __name__ == "__main__":
    unittest.main()
