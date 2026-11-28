import csv
import json
import tempfile
import unittest
from pathlib import Path

from ml.kinalert.reviewed_data import load_reviewed_annotations, prepare_reviewed_dataset
from ml.kinalert.prepare import write_scenario_template


BLIND_FIELDS = [
    "review_item_id", "scenario_group", "reporter_role", "incident_text", "example_shape",
    "reviewer_1_agencies", "reviewer_2_agencies", "adjudicated_agencies",
    "reviewer_1_uncertainty", "reviewer_2_uncertainty", "adjudicated_uncertainty",
    "reviewer_1_summary_quotes", "reviewer_2_summary_quotes", "adjudicated_summary_quotes",
    "reviewer_1_requested_help_quotes", "reviewer_2_requested_help_quotes",
    "adjudicated_requested_help_quotes", "review_status", "reviewer_notes",
]
TEMPLATE_FIELDS = [
    "scenario_id", "reporter_role", "incident_text", "author_notes",
    "reviewer_1_agencies", "reviewer_2_agencies", "adjudicated_agencies",
    "reviewer_1_uncertainty", "reviewer_2_uncertainty", "adjudicated_uncertainty",
    "reviewer_1_summary_quotes", "reviewer_2_summary_quotes", "adjudicated_summary_quotes",
    "reviewer_1_requested_help_quotes", "reviewer_2_requested_help_quotes",
    "adjudicated_requested_help_quotes", "review_status", "reviewer_notes",
]


def _annotation(prefix, value):
    return {f"{prefix}_{name}": value for name in (
        "agencies", "uncertainty", "summary_quotes", "requested_help_quotes")}


def _blind_row(group="case-001", suffix="request", status="agreed"):
    text = "ผู้พบเหตุ: รถชน มีคนเจ็บ ขอให้โทรกลับ"
    labels = _annotation("reviewer_1", '["medical"]')
    labels.update(_annotation("reviewer_2", '["medical"]'))
    labels.update(_annotation("adjudicated", '["medical"]'))
    for prefix in ("reviewer_1", "reviewer_2", "adjudicated"):
        labels[f"{prefix}_uncertainty"] = "clear"
        labels[f"{prefix}_summary_quotes"] = json.dumps(["รถชน มีคนเจ็บ"], ensure_ascii=False)
        labels[f"{prefix}_requested_help_quotes"] = json.dumps(["ขอให้โทรกลับ"], ensure_ascii=False)
    return {
        "review_item_id": f"blind-{group}-{suffix}", "scenario_group": group,
        "reporter_role": "witness", "incident_text": text, "example_shape": "single-line-synthetic",
        **labels, "review_status": status, "reviewer_notes": "",
    }


def _write_csv(path, fields, rows):
    with path.open("w", encoding="utf-8-sig", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)


class ReviewedDataTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.blind = self.root / "blind.csv"
        self.authored = self.root / "authored.csv"

    def tearDown(self):
        self.temp.cleanup()

    def write_blind(self, rows):
        _write_csv(self.blind, BLIND_FIELDS, rows)

    def write_empty_template(self):
        _write_csv(self.authored, TEMPLATE_FIELDS, [])

    def test_accepts_agreed_exact_source_annotations(self):
        self.write_blind([_blind_row()])
        self.write_empty_template()

        rows, stats = load_reviewed_annotations(self.blind, self.authored)

        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0]["agency_ids"], ["medical"])
        self.assertEqual(rows[0]["summary_spans"][0]["text"], "รถชน มีคนเจ็บ")
        self.assertEqual(rows[0]["requested_help_spans"][0]["text"], "ขอให้โทรกลับ")
        self.assertEqual(rows[0]["review_status"], "human_verified")
        self.assertEqual(stats["accepted_rows"], 1)

    def test_single_reviewer_accepts_slim_form_without_second_or_final_columns(self):
        fields = [k for k in BLIND_FIELDS if not k.startswith(("reviewer_2_", "adjudicated_"))]
        row = {k: v for k, v in _blind_row(status="single_reviewed").items() if k in fields}
        _write_csv(self.blind, fields, [row])
        self.write_empty_template()
        rows, _ = load_reviewed_annotations(self.blind, self.authored)
        self.assertEqual(rows[0]["agency_ids"], ["medical"])
        self.assertEqual(rows[0]["source"], "human_single_reviewed")
        self.assertEqual(rows[0]["reviewer_count"], 1)
        self.assertEqual(rows[0]["review_outcome"], "single_reviewed")

    def test_single_reviewer_missing_label_is_rejected(self):
        row = _blind_row(status="single_reviewed")
        row["reviewer_1_agencies"] = ""
        self.write_blind([row])
        self.write_empty_template()
        with self.assertRaisesRegex(ValueError, "invalid_json_array"):
            load_reviewed_annotations(self.blind, self.authored)

    def test_excludes_pending_and_domain_review_rows(self):
        self.write_blind([
            _blind_row("pending", status="pending_independent_review"),
            _blind_row("disputed", status="needs_domain_review"),
        ])
        self.write_empty_template()

        rows, stats = load_reviewed_annotations(self.blind, self.authored)

        self.assertEqual(rows, [])
        self.assertEqual(stats["excluded_pending"], 1)
        self.assertEqual(stats["excluded_needs_domain_review"], 1)

    def test_rejects_agreed_reviewer_disagreement(self):
        row = _blind_row()
        row["reviewer_2_agencies"] = '["fire"]'
        self.write_blind([row])
        self.write_empty_template()

        with self.assertRaisesRegex(ValueError, "agreed_reviewers_disagree"):
            load_reviewed_annotations(self.blind, self.authored)

    def test_rejects_quote_not_present_in_source(self):
        row = _blind_row()
        for prefix in ("reviewer_1", "reviewer_2", "adjudicated"):
            row[f"{prefix}_summary_quotes"] = json.dumps(["ผู้ป่วยหมดสติ"], ensure_ascii=False)
        self.write_blind([row])
        self.write_empty_template()

        with self.assertRaisesRegex(ValueError, "quote_not_in_source"):
            load_reviewed_annotations(self.blind, self.authored)

    def test_rejects_agency_outside_supported_catalog(self):
        row = _blind_row()
        for prefix in ("reviewer_1", "reviewer_2", "adjudicated"):
            row[f"{prefix}_agencies"] = '["ambulance"]'
        self.write_blind([row])
        self.write_empty_template()

        with self.assertRaisesRegex(ValueError, "invalid_agency_label"):
            load_reviewed_annotations(self.blind, self.authored)

    def test_rejects_duplicate_finalized_ids(self):
        first = _blind_row("case-001")
        second = _blind_row("case-002")
        second["review_item_id"] = first["review_item_id"]
        self.write_blind([first, second])
        self.write_empty_template()

        with self.assertRaisesRegex(ValueError, "duplicate_finalized_id"):
            load_reviewed_annotations(self.blind, self.authored)

    def test_rejects_conflicting_agency_labels_inside_one_group(self):
        first = _blind_row("case-001", suffix="first")
        second = _blind_row("case-001", suffix="second")
        for prefix in ("reviewer_1", "reviewer_2", "adjudicated"):
            second[f"{prefix}_agencies"] = '["fire"]'
        self.write_blind([first, second])
        self.write_empty_template()

        with self.assertRaisesRegex(ValueError, "scenario_group_agency_labels_disagree"):
            load_reviewed_annotations(self.blind, self.authored)

    def test_regenerating_template_preserves_existing_content_and_annotations(self):
        fields = ["scenario_id", "reporter_role", "incident_text", "reviewer_1_agencies", "review_status"]
        write_scenario_template(self.authored, fields, row_count=3)
        with self.authored.open("r", encoding="utf-8-sig", newline="") as stream:
            rows = list(csv.DictReader(stream))
        rows[0].update({"reporter_role": "witness", "incident_text": "ข้อความที่ผู้ใช้เขียนไว้",
                        "reviewer_1_agencies": '["medical"]', "review_status": "agreed"})
        rows.append({"scenario_id": "new-004", "reporter_role": "self", "incident_text": "สถานการณ์เพิ่มเติม",
                     "reviewer_1_agencies": "", "review_status": "not_started"})
        _write_csv(self.authored, fields, rows)

        write_scenario_template(self.authored, fields, row_count=3)

        with self.authored.open("r", encoding="utf-8-sig", newline="") as stream:
            saved = {row["scenario_id"]: row for row in csv.DictReader(stream)}
        self.assertEqual(saved["new-001"]["incident_text"], "ข้อความที่ผู้ใช้เขียนไว้")
        self.assertEqual(saved["new-001"]["reviewer_1_agencies"], '["medical"]')
        self.assertEqual(saved["new-001"]["review_status"], "agreed")
        self.assertEqual(saved["new-004"]["incident_text"], "สถานการณ์เพิ่มเติม")

    def test_splits_groups_deterministically_and_exports_hashes(self):
        rows = []
        for index in range(12):
            row = _blind_row(f"case-{index:03}")
            row["incident_text"] = f"ผู้พบเหตุ: รถชน {index} มีคนเจ็บ ขอให้โทรกลับ"
            for prefix in ("reviewer_1", "reviewer_2", "adjudicated"):
                quote = f"รถชน {index} มีคนเจ็บ"
                row[f"{prefix}_summary_quotes"] = json.dumps([quote], ensure_ascii=False)
            rows.append(row)
            # Each pair shares one scenario group and must remain in one split.
            pair = _blind_row(f"case-{index:03}", suffix="no-request")
            pair["incident_text"] = f"ผู้พบเหตุ: รถชน {index} มีคนเจ็บ"
            for prefix in ("reviewer_1", "reviewer_2", "adjudicated"):
                pair[f"{prefix}_summary_quotes"] = json.dumps([f"รถชน {index} มีคนเจ็บ"], ensure_ascii=False)
                pair[f"{prefix}_requested_help_quotes"] = "[]"
            rows.append(pair)
        self.write_blind(rows)
        self.write_empty_template()

        output = self.root / "output"
        manifest = prepare_reviewed_dataset(self.blind, self.authored, output)
        first_jsonl = (output / "kinalert-human-reviewed-v0.1.jsonl").read_bytes()
        second_output = self.root / "output-second"
        second = prepare_reviewed_dataset(self.blind, self.authored, second_output)

        by_group = {}
        exported = [json.loads(line) for line in first_jsonl.decode("utf-8").splitlines()]
        for row in exported:
            by_group.setdefault(row["scenario_group"], set()).add(row["split"])
        self.assertTrue(all(len(splits) == 1 for splits in by_group.values()))
        self.assertEqual(first_jsonl, (second_output / "kinalert-human-reviewed-v0.1.jsonl").read_bytes())
        self.assertEqual(manifest["split_groups"], second["split_groups"])
        self.assertFalse(manifest["replacement_ready"])
        self.assertEqual(manifest["human_reviewed_rows"], 24)


if __name__ == "__main__":
    unittest.main()
