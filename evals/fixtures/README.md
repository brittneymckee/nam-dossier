# Fixtures

Synthetic data for smoke-testing `run_eval.py`. **Nothing here is real.**

- `FIXTURE-COMPOUND-000` does not exist.
- Every query log entry has connector `FIXTURE` and record IDs like `FIXTURE-REC-1`.
- The one quantity in the fixture is `999 fixture-units`, which is deliberately
  meaningless.
- `ground_truth/fx01_synthetic_fixture.yaml` is marked `verified: true` only so the
  smoke test exercises the recall and false-alarm code paths. It is not an answer key
  about anything.

Kept out of `evals/runs/`, which is for real recorded skill outputs, so a fixture can
never be mistaken for one.

## Running the smoke test

```bash
python evals/run_eval.py --cases evals/fixtures/cases.yaml --ground-truth evals/fixtures/ground_truth --runs-dir evals/fixtures/runs --strict-schema
```

The three runs are built to trip every check, so a passing smoke test is one that
*reports problems*. Expected output:

| Check | Expected |
|---|---|
| Recall | 67% unweighted, 75% weighted (per run 100% / 33% / 67%) |
| Expected answered `no_evidence_found` | `[0, 1, 0]` — run 2 looks and finds nothing |
| Missed in the last run | `target_organ_toxicity [FIXTURE organ class]` — run 3 has the right endpoint, wrong organ |
| False alarms | 1 — run 2 flags `safety_pharm_respiratory`, which ground truth lists absent |
| Review pile | `other` in 1 run — flagged but in neither list |
| Citation validity | 80% — run 3 has three bad claims |
| Citation problems | one each of `dangling_query`, `unbacked_record`, `empty_support` |
| Consistency | 60% Jaccard |
| Confidence agreement | 50% — run 3 grades `cardiac_electrophysiology` `high`, runs 1–2 say `moderate` |
| Rule problems | run 2 omits a required `soc`; run 3 has a guideline ref marked `verified`, which is never permitted |
| Schema | 1 error in run 3, from the guideline ref |
| Exit code | 1 with `--strict-schema`, 0 without |

### What each run exercises

| Run | Built to trip |
|---|---|
| 1 | Nothing. The clean baseline. |
| 2 | A missed expectation (`genotoxicity` → `no_evidence_found`), a false alarm, an unlisted code for the review pile, and a `target_organ_toxicity` entry with its required `soc` dropped. |
| 3 | Three citation faults, a confidence disagreement, a guideline ref marked `verified`, and the right endpoint with the *wrong* organ — which should miss on recall even though the endpoint matches. |

The organ axis is deliberately covered: the ground truth pins a `soc` on one entry,
so runs 2 and 3 both miss it for different reasons — one for omitting the SOC, one
for naming a different organ.

`FIXTURE organ class` is not a MedDRA term. `meddra_soc.yaml` ships empty for
licensing reasons, so SOC validation is off and the fixture must not imply a
licensed vocabulary.

If a number here changes after you edit `run_eval.py`, either the edit is wrong or
this table needs updating. Decide which before moving on.

## Regenerating

```bash
python evals/fixtures/make_fixtures.py
```

`make_fixtures.py` builds all three runs and documents in code what each is meant
to trip. Change it rather than editing the JSON by hand, then update the table
above.
