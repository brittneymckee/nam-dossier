# Design probe

**This is not a skill output, and not an eval run.** It is one dossier assembled by
hand against the live public APIs, to find out whether the design survives contact
with real data before more content is written against it.

## What it is and isn't

| | |
|---|---|
| Data | **Real.** Live PubChem and openFDA responses, 2026-11-30. Every record ID is genuine and re-checkable. |
| Author | **Not the skill.** Claude followed SKILL.md deliberately rather than being triggered by it. |
| Tests | Whether the schema is fillable, whether the query-log discipline is practical, whether the endpoint/SOC axes survive real label text, whether the harness scores a real dossier. |
| Does NOT test | Whether the skill works. That needs the real connectors and an unprompted run. |

Kept out of `evals/runs/`, which is for genuine recorded skill outputs. The three
identical `run_*.json` copies exist only so the harness's 3-run path can be
exercised; they are not independent runs, which is why consistency reads 100% and
means nothing here.

## Reproducing

```bash
./evals/design_probe/fetch_queries.sh /tmp/probe-raw
```

That re-runs the five logged queries so you can check the cited record IDs. Live
responses drift, so a later run may differ — which is why each log entry carries
`executed_at`.

Scoring it, with the amiodarone key temporarily forced to `verified: true`:

```bash
python evals/run_eval.py --runs-dir evals/design_probe --case p02_amiodarone_af
```

## What the probe found

**The design held up.** Schema validated clean under `--strict-schema`. All 14
liabilities filled without strain, all five mandatory endpoints present, three of the
four statuses used naturally, and all six `target_organ_toxicity` entries took
distinct SOCs. Recall against the draft key: 100%.

Five things worth keeping:

1. **One real bug in the citation check.** A claim reporting that ChEMBL was
   unreachable cites only failed queries — and the `empty_support` rule flagged it as
   unsupported. But reporting a gap is exactly what the hard rules demand, so the
   check was penalising honesty. Fixed by adding `about_query_outcome` to the claim
   schema, which exempts claims whose *subject* is the query outcome. The fixture
   still catches genuinely unsupported claims, which are unmarked.

2. **The review pile caught a stale answer key.** It surfaced
   `safety_pharm_cardiovascular`, `reproductive_developmental` and `carcinogenicity`
   — all three sitting in the key's `unscored_notes` saying "no code exists yet".
   Codes now exist, after the three-axis split. The key is behind the taxonomy, and
   the harness said so without being told.

   *Acted on:* all three were promoted to `expected_liabilities` in
   `p02_amiodarone_af.yaml`, with quotes from the label the probe read. The review
   pile is now empty for this case.

3. **The organ axis earned itself.** Six findings share
   `target_organ_toxicity`, separated only by SOC. On the old single-axis taxonomy
   they would have collapsed into one code, or needed six invented ones.

4. **`evidence_against_risk` works as intended.** Label section 13.1 reports three
   named mutagenicity assays negative — real positive evidence against a genotoxic
   mechanism, cited to a record, and still not phrased as "safe". The key lists
   `genotoxicity` under `absent_liabilities`, and this correctly scored as 0 false
   alarms rather than a miss.

5. **Field names and label numbering drift.** PubChem returned
   `ConnectivitySMILES` for a `CanonicalSMILES` request. openFDA's field is
   `warnings_and_cautions`, not `warnings_and_precautions`. 48 labels matched a
   generic-name search, only one of the three fetched carried a boxed warning, and
   the one used is a brand (Pacerone). Section numbers appear twice per label — once
   in a cross-reference index, once as body headings — with different meanings.
   `references/connectors.md` should record all of this.

## Why the 100% recall means almost nothing

Read the number with this in mind: **the answer key and the dossier were derived from
the same reading of the same label, by the same author, in the same sitting.** Three
of the key's eleven expectations were added *because* the probe flagged them. So 100%
recall here measures self-consistency, not skill quality.

It is still worth having, because a number *below* 100% would have meant the schema
or the matching logic was broken. It is a smoke test, not a result. The first
meaningful recall figure needs a key the owner verified independently, scored against
a dossier the skill produced on its own.

The same applies to consistency at 100%: the three `run_*.json` files are identical
copies, not independent runs.

## What it did not cover

Steps 2 and 3 of the workflow never ran. ChEMBL returned HTTP 500 twice, so there is
no off-target or secondary-pharmacology content at all, and GTEx, HPA, Open Targets,
STRING, PubMed and BindingDB were not queried. So the probe says nothing about
whether target-level risk reasoning works. It does, accidentally, exercise the
`not_assessed` path and the Limitations discipline.

Every NAM plan item has `method_specified: false`, because `nam_catalog.md` is still
unfilled. The plan states the decision each liability needs and says the method is
not specified — which is the designed behaviour, not a failure, but it means the
NAM-first half of the skill is untested.
