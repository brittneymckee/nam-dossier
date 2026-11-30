# Connector notes

One section per data source the workflow uses. Each says what the source can support,
what it cannot, and which stable IDs belong in a query log entry's
`returned_record_ids`.

Tool names differ between deployments, so the skill logs the exact tool name it
called rather than a name from this file.

**TODO (owner): fill in each section below.** The headings and the questions under
them are the structure; the answers should come from your own use of each connector,
since the fields a deployment exposes vary. Until a section is filled in, the skill
still logs queries against that source, but it has no guidance on how to read them.

Bullets marked **Observed** are different: they record behaviour actually seen in a
dated run against the live API, with the probe query that saw it, so they can be
re-checked. They are facts about what came back, not judgements about what the source
can support — the judgement bullets are still yours. PubChem, ChEMBL and the openFDA
label endpoint have observations from the `evals/design_probe` run on 2026-11-30;
GTEx, Human Protein Atlas, Open Targets, STRING, PubMed, BindingDB and the openFDA
adverse-event endpoint have none, because that probe never queried them.

The general lesson from the ones that were queried: **field names and document
structure drift, and a response is not shaped the way the request implies.** Read
what came back rather than what you asked for.

For each connector, write:

1. **Use for** — the questions in the workflow this source can answer.
2. **Record IDs** — the stable identifier to log per returned record.
3. **Cannot support** — the inferences this source does *not* license. This is the
   most valuable part of each section. A measurement is not the thing a reader will
   assume it is: transcript abundance is not protein abundance, a curated interaction
   is not a toxicological finding, a spontaneous report is not an incidence rate, and
   an approved drug's label is not evidence about a different molecule.
4. **Gotchas** — organism and assay-type fields to check, units, thresholds to state
   explicitly, data-quality or reliability flags the source itself publishes.

---

## PubChem

*Step 1, identity.*

- Use for: TODO
- Record IDs: TODO
- Cannot support: TODO
- Gotchas: TODO
- **Observed** (2026-11-30, design probe Q001, PUG REST property endpoint):
  a request for `CanonicalSMILES` came back as a field named
  `ConnectivitySMILES`. **Do not assume a response field is named after the
  property you asked for.** Read the returned key, record the value under the name
  the response actually used, and log the discrepancy in the query note. A dossier
  that silently relabels a field has stopped being traceable.

## ChEMBL

*Step 1, identity and mechanism. Step 3, off-target activities. Step 4, class members.*

- Use for: TODO
- Record IDs: TODO
- Cannot support: TODO
- Gotchas: TODO — note at minimum which fields record organism and assay type, and
  which activity types are comparable to each other.
- **Observed** (2026-11-30, design probe Q002 and Q003): both the molecule search
  endpoint and a direct molecule-by-ID lookup returned **HTTP 500 with an HTML
  error page body**, not JSON. A JSON parse of that body fails with a decode error
  at character 0, which is easy to misread as an empty result.
  - Check the status code and the content type before parsing. An HTML body from a
    JSON endpoint is an `error`, never an `empty`.
  - ChEMBL being down removes Step 3 entirely: no off-target or secondary
    pharmacology at all, and no curated mechanism for Step 2. Every liability that
    depended on it becomes `not_assessed`, and the memo's Limitations must say that
    Step 3 did not run. The probe's dossier shows what that looks like.

## UniProt

*Step 1, target identity.*

- Use for: TODO
- Record IDs: TODO
- Cannot support: TODO
- Gotchas: TODO

## GTEx

*Step 2, normal-tissue expression.*

- Use for: TODO
- Record IDs: TODO
- Cannot support: TODO
- Gotchas: TODO

## Human Protein Atlas

*Step 2, protein-level and cell-type-level expression.*

- Use for: TODO
- Record IDs: TODO
- Cannot support: TODO
- Gotchas: TODO — note the reliability or validation flags HPA publishes alongside a
  result, and how the skill should report a low-reliability one.

## Open Targets

*Step 2, known target safety information and genetic associations.*

- Use for: TODO
- Record IDs: TODO
- Cannot support: TODO
- Gotchas: TODO — note that entries aggregate underlying sources, and say whether the
  skill should cite the aggregate or the underlying record.

## STRING

*Step 2, pathway and partner context.*

- Use for: TODO
- Record IDs: TODO — include the confidence cutoff used, not just the IDs.
- Cannot support: TODO
- Gotchas: TODO — note which evidence channels you consider weak, and whether the
  skill may use this source for anything beyond generating a hypothesis.

## PubMed

*Step 2 and Step 4, literature.*

- Use for: TODO
- Record IDs: PMID.
- Cannot support: TODO
- Gotchas: TODO — note whether the skill has full text or abstracts only, and how to
  bound a claim to the species, dose and model actually studied.

## BindingDB

*Step 3, measured affinities.*

- Use for: TODO
- Record IDs: TODO
- Cannot support: TODO
- Gotchas: TODO — note how to handle units, and whether any unit conversion is
  allowed (if it is, the dossier must show the conversion).

## openFDA — drug labels

*Step 4, class signals.*

- Use for: TODO
- Record IDs: TODO — include the label section name alongside the identifier.
- Cannot support: TODO
- Gotchas: TODO
- **Observed** (2026-11-30, design probe Q004 and Q005, `/drug/label.json`). Four
  things, all of which will bite a dossier that assumes otherwise:
  1. **One drug is many labels.** A search for generic name
     `"amiodarone hydrochloride"` matched **48** results. Their `effective_time`
     values differ, and so do the sections they carry: only one of the first three
     had a `boxed_warning` at all. **Pin one `set_id` and cite it for every label
     claim.** Mixing labels silently mixes section numbering.
  2. **A generic-name search returns brand labels.** The label used in the probe is
     Pacerone. If the dossier means the generic, resolving that is part of Step 1,
     not an afterthought.
  3. **The field is `warnings_and_cautions`.** Not `warnings_and_precautions` —
     even though the label's own prose cross-references "Warnings and Precautions
     (5.3)". The field name and the document's internal wording disagree.
  4. **Section numbers appear twice per label and disagree.** Inside
     `warnings_and_cautions` there is a cross-reference index near the top *and*
     the body headings. The probe saw `5.5` as "Visual Impairment" in the heading
     sequence and as "Thyroid Abnormalities" in the cross-reference list. Record
     which one a quote came from, or the locator is worse than useless — it points
     confidently at the wrong thing.
- **Useful sections observed on one label**, for orientation only (presence varies):
  `boxed_warning`, `warnings_and_cautions`, `nonclinical_toxicology`,
  `carcinogenesis_and_mutagenesis_and_impairment_of_fertility`, `adverse_reactions`,
  `drug_interactions`, `mechanism_of_action`, `pharmacodynamics`, `pregnancy`.
  `nonclinical_toxicology` 13.1 carried the genotoxicity, carcinogenicity and
  fertility findings, so it is worth reading before concluding anything about those
  three endpoints.

## openFDA — adverse event reports

*Step 4, optional class signals.*

- Use for: TODO
- Record IDs: TODO
- Cannot support: TODO — be explicit here about what a spontaneous reporting system
  cannot tell you.
- Gotchas: TODO

---

## When a connector is unavailable or a query fails

This part is fixed, and is not a TODO:

- Log the attempt with `status: "error"` and the error text in `note`. A failed query
  is still a query log entry.
- Any liability that depended only on that source becomes `not_assessed`, never
  `no_evidence_found`. The difference is the whole point: one means nothing was
  found, the other means nobody looked.
- Add a line to the memo's Limitations naming the missing source and the questions it
  would have answered.
- Do not fill the gap from background knowledge. See SKILL.md hard rule 1.
