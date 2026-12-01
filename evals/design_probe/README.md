# Design probe

**This is not a skill output, and not an eval run.** It is one dossier assembled by
hand against the live public APIs, to find out whether the design survives contact
with real data before more content is written against it.

## What it is and isn't

It was run in two passes. The first (2026-11-30) covered Steps 1 and 4 — identity and
label-derived class signals. ChEMBL was down that day, so the second pass
(2026-12-01) went back and did Steps 2 and 3, target-level risk and off-target
signals. The dossier in this directory is the combined result: queries Q001–Q005 are
the first pass, Q006–Q020 the second.

| | |
|---|---|
| Data | **Real.** Live PubChem, openFDA, ChEMBL, UniProt, GTEx, HPA, Open Targets, STRING, PubMed and BindingDB responses, 2026-11-30 and 2026-12-01. Every record ID is genuine and re-checkable. |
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

That re-runs all twenty logged queries, both passes, so you can check the cited
record IDs. Live responses drift, so a later run may differ — which is why each log
entry carries `executed_at`. Two of the calls are *meant* to fail or come back empty
(Q012's GTEx query without a `datasetId`, and Q019's BindingDB path); they are in the
script because the empty answer is the finding. Q020 downloads about 6 MB.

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

## What the second pass found

Steps 2 and 3 ran on 2026-12-01. ChEMBL's HTTP 500s of the day before turned out to
be a transient outage: the same two requests succeeded unchanged, and `status.json`
reported ChEMBL_37 `UP`. Nothing about how the repo calls ChEMBL was wrong.

The off-target and target-level half of the workflow produced four findings that
matter more than the first pass's, because they are failure modes that **look like
success**:

1. **A successful, empty response is the most dangerous thing an API returns.**
   Three separate endpoints did it. GTEx's median-expression endpoint returned HTTP
   200 with zero rows until `datasetId=gtex_v8` was supplied — including for the
   exact version-suffixed gencodeId that GTEx's *own* reference endpoint hands you,
   and `gtex_v10` returned zero rows where v8 returned 54 tissues. A run that
   omitted the parameter would have written "no expression data found for KCNH2"
   about a gene sitting at 85 TPM in pituitary. ChEMBL's mechanism endpoint returned
   `total_count` 0 for the parent molecule while the record existed on the salt. In
   both cases the honest-looking output is a **false `no_evidence_found`** — the
   precise failure hard rule 2 exists to prevent, arriving through the one door the
   rule did not cover.

   *Acted on:* hard rule 2 in SKILL.md now says an empty result earns
   `no_evidence_found` only once you have established the query could have returned
   something, and that otherwise the status is `not_assessed`.

2. **The salt and the parent hold different data.** ChEMBL curates amiodarone's
   mechanism of action only on the salt (CHEMBL1083993) while the activity records
   sit on the parent (CHEMBL633). Resolve one and stop, and you silently lose either
   the mechanism or the 40 activities. This is the PR's open salt-versus-parent
   question, answered: query both.

   *Acted on:* Step 1 now requires both records and a logged query against each.

3. **Measured potency does not come as a number.** hERG came back at IC50 30 nM
   (functional patch clamp), IC50 1000 nM (binding) and AC50 540 nM from ChEMBL, and
   30 / 1000 / 10000 / 10000 / 10000 from five BindingDB publications — a 333-fold
   spread for one compound against one target. BindingDB also returns **no units
   field at all**, so SKILL.md's instruction to report "the value, units and the ID
   exactly as returned" was literally unfollowable. Reporting the range with each
   assay type, and recording that the source did not state units, is the only
   defensible output.

   *Acted on:* Step 3 now asks for the spread rather than a value, forbids
   selecting or averaging one, and says to record a field the source did not return
   as not stated.

4. **The three axes behaved differently from each other.** The endpoint axis worked.
   The organ axis worked. **The mechanism axis could not be populated at all**: Open
   Targets names AOP-Wiki as the source of two KCNH2 safety entries and returns
   `eventId: null` for both, so even for hERG — about as well-characterised an AOP as
   exists — no AOP identifier was available. `aop_ids` is optional in the taxonomy,
   which is the only reason this is a gap and not a blocker. Finding a source of
   stable AOP IDs is open work.

Three smaller ones worth keeping: a single-gene HPA search returned a second row for
a *different* gene (KCNE2) which has validated antibodies where the target has none,
so careless matching inherits the neighbour's protein data; 8 of 10 STRING edges
above the 0.700 cutoff were carried by textmining alone, with experimental and
database channels at zero, because `required_score` filters the combined score and
not the evidence type; and 11 of 40 ChEMBL activity records carried
`target_pref_name: "Unchecked"` with the target named only in the assay prose.

### What the second pass changed in the dossier

`safety_pharm_cns` moved from `no_evidence_found` to `signal` at **low** confidence,
on sigma-1 binding at Ki 1–41 nM plus muscarinic, dopaminergic, adrenergic and
serotonergic affinities. `drug_interaction_liability` is new, on CYP2C9 inhibition at
7.9–63.1 nM. Both are binding and screening data with no functional endpoint and no
exposure context, which is why one is `low` and the other `moderate`.

**Both went to the harness's review pile rather than being scored**, since the key
neither expects nor excludes them — which is the behaviour that pile exists for. The
labelled thyroid finding also gained a candidate mechanism (T3 displacement from TRα
and TRβ at 600–650 nM), moving its `mechanism_basis` from `unknown` to `off_target`.

One thing the probe declined to do: 5-HT2B binding at Ki 587 nM is a textbook
valvulopathy flag, but the assay measures displacement and not direction. It is
recorded as a claim and an open question, with **no liability flagged**, because
calling it a signal would have meant inferring agonism from a binding number.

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

The second pass does not change this, and is slightly worse in one respect: recall
stayed at 100% because the two liabilities it added, `safety_pharm_cns` and
`drug_interaction_liability`, are not in the key at all, so they went to the review
pile and were not scored either way. **Recall did not move because nothing it
measures was tested.** The one honest signal in that run is the citation-validity
figure, which stayed at 100% across 36 claims and 20 queries — and that is a
structural check, not a check on whether the claims are true.

## What it did not cover

**Every NAM plan item still has `method_specified: false`,** because
`nam_catalog.md` is unfilled. All seven items state the decision the liability needs
and then say no method is specified. That is the designed behaviour rather than a
failure, but it means **the NAM-first half of the skill — the half the skill is named
after — remains completely untested.** Two passes against live APIs have tested the
evidence-gathering and the discipline around it, and nothing about the testing plan.

Narrower gaps, all recorded in the dossier's `limitations`:

- **Step 2 covered one target.** KCNH2 got the full treatment because it is the only
  target ChEMBL curates a mechanism for. The dozen-plus off-targets found in Step 3
  received no expression, genetic or pathway context at all.
- **PubMed was exercised only as a counter.** `esearch` returned 6 PMIDs; no abstract
  or full text was fetched, so no claim rests on a paper's content and the literature
  channel is effectively untested.
- **No exposure margin appears anywhere.** No cited free plasma or tissue
  concentration was retrieved, so every affinity in the dossier stands without a
  therapeutic comparator. This is correct behaviour under hard rule 3 and also means
  none of the potency numbers can be read as a risk level.
- **One threshold, unexamined.** Step 3's `pChEMBL >= 6` is taken from SKILL.md as
  given. Nothing below it was retrieved or looked at.
- **The openFDA adverse-event endpoint was never called** in either pass, so FAERS
  remains the one connector with no observations in `references/connectors.md`.
- **No protein-level expression evidence exists for KCNH2** — HPA has no antibody for
  it — so the expression picture is bulk-tissue RNA only.

The probe also found two places where the **schema** has nowhere to put something it
learned: there is no field for a target's Ensembl gene ID, and none for the basis of
a primary-target designation. Both currently survive as prose in `limitations`.
Changing the schema is a contract change under `CLAUDE.md`, so it was left alone
rather than decided here.
