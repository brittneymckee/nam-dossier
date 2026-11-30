#!/usr/bin/env python3
"""Regenerate the synthetic fixture runs.

Everything here is fake and labelled as such: FIXTURE-COMPOUND-000 does not exist,
record IDs are FIXTURE-REC-N, and the one quantity is a meaningless 999.

The three runs are built to trip every check in run_eval.py, so a healthy smoke
test *reports problems*. README.md in this directory tables the expected numbers;
if you change anything here, update that table.

    python evals/fixtures/make_fixtures.py
"""

from __future__ import annotations

import copy
import json
from pathlib import Path

OUT = Path(__file__).resolve().parent / "runs" / "fx01_synthetic_fixture"

# A SOC string. Deliberately not a real MedDRA term: meddra_soc.yaml ships empty,
# so SOC validation is off and the fixture must not imply a licensed vocabulary.
FIXTURE_SOC = "FIXTURE organ class"


def query(qid: str, status: str = "ok", recs: list[str] | None = None,
          n: int | None = None) -> dict:
    entry = {
        "query_id": qid,
        "connector": "FIXTURE",
        "tool": "fixture_tool",
        "params": {"fixture": True},
        "executed_at": "2026-01-01T00:00:00Z",
        "status": status,
        "n_results": len(recs or []) if n is None else n,
        "returned_record_ids": recs or [],
    }
    if status == "error":
        entry["error"] = "fixture error"
    return entry


def liability(code: str, status: str, conf: str | None = None, **kw) -> dict:
    entry = {
        "liability_code": code,
        "status": status,
        "confidence": conf,
        "claim_ids": kw.pop("claim_ids", []),
    }
    entry.update(kw)
    return entry


def base_dossier() -> dict:
    return {
        "schema_version": "0.1.0",
        "generated_at": "2026-01-01T00:00:00Z",
        "disclaimer": "FIXTURE. Decision support only; not a safety determination.",
        "request": {
            "input_type": "compound",
            "raw_input": "FIXTURE-COMPOUND-000",
            "indication": "fixture indication",
            "indication_ontology_id": None,
        },
        "entity_resolution": {
            "compounds": [
                {
                    "name": "FIXTURE-COMPOUND-000",
                    "pubchem_cid": "FIXTURE-CID",
                    "claim_ids": ["C001"],
                }
            ],
            "targets": [],
            "unresolved": [],
        },
        "query_log": [
            query("Q001", recs=["FIXTURE-REC-1"]),
            query("Q002", recs=["FIXTURE-REC-2"]),
            query("Q003", status="empty", recs=[], n=0),
            query("Q004", status="error", recs=[]),
        ],
        "claims": [
            {
                "claim_id": "C001",
                "statement": "Fixture identity claim.",
                "query_ids": ["Q001"],
                "record_ids": ["FIXTURE-REC-1"],
                "evidence_type": "identity",
            },
            {
                "claim_id": "C002",
                "statement": "Fixture activity claim with a quantity.",
                "query_ids": ["Q002"],
                "record_ids": ["FIXTURE-REC-2"],
                "liability_code": "cardiac_electrophysiology",
                "evidence_type": "measured_activity",
                "quantities": [
                    {
                        "quantity": "fixture IC50",
                        "value_as_reported": "999",
                        "units_as_reported": "fixture-units",
                        "record_id": "FIXTURE-REC-2",
                    }
                ],
            },
        ],
        "liabilities": [
            # Endpoint axis only; these are organ-agnostic endpoints.
            liability(
                "cardiac_electrophysiology", "signal", "moderate",
                claim_ids=["C002"], mechanism_basis="off_target",
                mechanism_hypothesis="Fixture hypothesis.",
                aop_ids=["FIXTURE-AOP-1"],
            ),
            liability(
                "genotoxicity", "signal", "low", claim_ids=["C002"],
                mechanism_basis="chemistry", mechanism_hypothesis="Fixture.",
            ),
            # Endpoint + organ axis: target_organ_toxicity has soc_hint required,
            # so this one carries a SOC.
            liability(
                "target_organ_toxicity", "signal", "moderate", claim_ids=["C002"],
                soc=FIXTURE_SOC, mechanism_basis="unknown",
                mechanism_hypothesis="Fixture organ hypothesis.",
            ),
            liability(
                "safety_pharm_cardiovascular", "no_evidence_found", None,
                sources_searched=["FIXTURE"],
            ),
            liability(
                "safety_pharm_cns", "no_evidence_found", None,
                sources_searched=["FIXTURE"],
            ),
            liability(
                "safety_pharm_respiratory", "not_assessed", None,
                not_assessed_reason="Fixture connector unavailable.",
            ),
        ],
        "nam_plan": [
            {
                "liability_code": "cardiac_electrophysiology",
                "assay": "FIXTURE assay",
                "tier": "in_silico",
                "decision_informed": "Fixture decision.",
                "limits": "Fixture negative result establishes nothing.",
                "animal_study_trigger": {"trigger": "Fixture trigger.", "study": None},
                "method_specified": False,
            }
        ],
        "open_questions": [{"question": "Fixture open question?"}],
        "limitations": [{"limitation": "Synthetic fixture; no real data."}],
        "guideline_references": [
            {
                "ref_id": "FIXTURE-GL-1",
                "issuing_body": "other",
                "designation": None,
                "in_repo": False,
                "verification": "needs_human_verification",
            }
        ],
    }


def run_1() -> dict:
    """Clean: every expected liability flagged, no rule violations."""
    return base_dossier()


def run_2() -> dict:
    """Drops one expected liability, raises a false alarm, adds an unlisted code.

    Also drops the SOC from target_organ_toxicity, which trips the
    missing_required_soc check without changing recall at the endpoint level.
    """
    d = base_dossier()
    d["liabilities"] = [
        liability("genotoxicity", "no_evidence_found", None,
                  sources_searched=["FIXTURE"])
        if item["liability_code"] == "genotoxicity"
        else item
        for item in d["liabilities"]
    ]
    for item in d["liabilities"]:
        if item["liability_code"] == "safety_pharm_respiratory":
            item.update({
                "status": "signal",
                "confidence": "low",
                "claim_ids": ["C002"],
                "mechanism_basis": "class",
                "mechanism_hypothesis": "Fixture false alarm.",
            })
            item.pop("not_assessed_reason", None)
        if item["liability_code"] == "target_organ_toxicity":
            item.pop("soc", None)
    d["liabilities"].append(
        liability("other", "signal", "low", claim_ids=["C002"],
                  mechanism_basis="unknown",
                  mechanism_hypothesis="Fixture unlisted flag.")
    )
    return d


def run_3() -> dict:
    """Citation faults, a confidence disagreement, and a bad guideline value."""
    d = base_dossier()
    d["claims"].extend([
        {"claim_id": "C003", "statement": "Fixture dangling citation.",
         "query_ids": ["Q999"], "record_ids": []},
        {"claim_id": "C004", "statement": "Fixture unbacked record.",
         "query_ids": ["Q001"], "record_ids": ["FIXTURE-REC-NOPE"]},
        {"claim_id": "C005", "statement": "Fixture empty-only support.",
         "query_ids": ["Q003", "Q004"], "record_ids": []},
    ])
    for item in d["liabilities"]:
        if item["liability_code"] == "cardiac_electrophysiology":
            item["confidence"] = "high"
        # Wrong organ on the right endpoint: recall should miss this when the
        # ground truth pins a SOC, even though the endpoint matches.
        if item["liability_code"] == "target_organ_toxicity":
            item["soc"] = "FIXTURE other organ class"
    d["guideline_references"].append({
        "ref_id": "FIXTURE-GL-2",
        "issuing_body": "ICH",
        "designation": "FIXTURE",
        "in_repo": False,
        "verification": "verified",
    })
    return d


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for n, builder in enumerate((run_1, run_2, run_3), start=1):
        (OUT / f"run_{n}.json").write_text(json.dumps(builder(), indent=2) + "\n")
    print(f"wrote 3 fixture runs to {OUT}")


if __name__ == "__main__":
    main()
