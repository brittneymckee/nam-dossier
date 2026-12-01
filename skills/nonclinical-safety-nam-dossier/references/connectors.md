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
can support — the judgement bullets are still yours. PubChem and the openFDA label
endpoint have observations from the `evals/design_probe` run of 2026-11-30; ChEMBL,
UniProt, GTEx, Human Protein Atlas, Open Targets, STRING, PubMed and BindingDB from
the second pass of 2026-12-01. Only the openFDA adverse-event endpoint has none,
because neither pass queried it.

Two general lessons from the ones that were queried:

- **Field names and document structure drift, and a response is not shaped the way
  the request implies.** Read what came back rather than what you asked for.
- **HTTP 200 does not mean "the data is not there".** Three different endpoints
  returned a well-formed, empty, successful response to a query that was simply
  missing a parameter or aimed at the wrong record. An empty result is only
  `no_evidence_found` once you have established that the query was capable of
  returning something.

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
  - The same two requests succeeded on 2026-12-01 (probe Q006 and Q007), so this was
    a transient service outage, not a bad request. `status.json` is the cheap way to
    tell the two apart: it reports `status` and `chembl_db_version`, and it answered
    `UP` for ChEMBL_37 on the retry. **Check it before concluding anything about a
    ChEMBL failure**, and record the version, since the data behind a query id
    changes between releases.
  - While ChEMBL is unreachable, Step 3 cannot run at all: no off-target or
    secondary pharmacology, and no curated mechanism for Step 2. Every liability
    that depended on it becomes `not_assessed`, and the memo's Limitations must say
    that Step 3 did not run. The first probe pass shows what that looks like.
- **Observed** (2026-12-01, probe Q006 to Q010). Four things:
  1. **The curated mechanism can sit on the salt, not the parent.**
     `mechanism.json?molecule_chembl_id=CHEMBL633` (amiodarone, the parent)
     returned `total_count` 0 — a clean, successful, empty response. The same query
     on the salt CHEMBL1083993 returned the one mechanism record there is. Activity
     data, meanwhile, is on the parent. **Query both and log both**, or a run
     silently loses either the mechanism or the activities depending on which
     identifier it happened to resolve. `molecule_hierarchy.parent_chembl_id` is
     how you find the pair.
  2. **The mechanism field is not a pharmacology summary.** The single curated
     mechanism for amiodarone is `HERG blocker`. Its class III antiarrhythmic
     action — the reason the drug exists — is not in there. Do not present this
     field as the compound's pharmacology, and do not treat the target it names as
     the only on-target candidate.
  3. **`target_pref_name` can be the literal string `Unchecked`,** with
     `target_organism` null, while `assay_description` names the target in prose.
     11 of 40 returned activity records were like this, covering DRUGMATRIX L-type
     calcium channel, sigma-2 and sodium channel site 2. Do not drop these records
     and do not promote the description to a structured target. Log them, cite them
     as the unidentified-target records they are, and say so.
  4. **One compound and one target give a wide potency range.** hERG came back at
     IC50 30 nM (functional patch clamp), IC50 1000 nM (binding) and AC50 540 nM
     (functional) in the same result set. Report the range with the assay type for
     each. Picking one value, averaging them, or carrying "the" IC50 forward is the
     kind of invented precision hard rule 3 forbids.

## UniProt

*Step 1, target identity.*

- Use for: TODO
- Record IDs: TODO
- Cannot support: TODO
- Gotchas: TODO
- **Observed** (2026-12-01, probe Q011): a reviewed-only search
  (`reviewed:true AND organism_id:9606`) for a gene symbol returned exactly one
  entry, which is what makes it usable for identity. The `cc_disease` comments are
  the most valuable field for Step 2: for KCNH2 they name Long QT syndrome 2 and
  Short QT syndrome 1, giving a **human genetic phenotype for loss of target
  function** — the strongest form of on-target risk evidence available without an
  animal, and citable to a record. `cc_tissue_specificity` is a curator's prose
  summary, not a measurement, so cite it as such and get numbers from GTEx or HPA.

## GTEx

*Step 2, normal-tissue expression.*

- Use for: TODO
- Record IDs: TODO
- Cannot support: TODO
- Gotchas: TODO
- **Observed** (2026-12-01, probe Q012 to Q014). **This one is dangerous, read it
  before using the connector.**
  1. **`datasetId` is required in practice, and omitting it returns success with
     nothing in it.** `medianGeneExpression?gencodeId=ENSG00000055118` returned
     HTTP 200, `data: []`, `totalNumberOfItems: 0`. Adding
     `datasetId=gtex_v8` to the identical query returned 54 tissues. A dossier
     that omitted the parameter would have logged an `empty` and written "no
     expression data found for KCNH2" about a gene expressed at 85 TPM in
     pituitary. That is a false `no_evidence_found` produced by a missing
     parameter, and it is exactly the failure hard rule 2 exists to prevent.
  2. **`gtex_v10` returned 0 rows where `gtex_v8` returned 54**, for the same
     gencodeId on the same day. Log the `datasetId` you used; a result is not
     comparable across datasets, and the newer one is not necessarily populated.
  3. **GTEx's own reference endpoint hands back an ID its expression endpoint
     rejects.** `reference/gene?geneId=KCNH2` gives
     `gencodeId: ENSG00000055118.14`. Fed straight back without a `datasetId`,
     that exact string still returns 0 rows. Resolving the ID correctly is not
     enough to tell you a query is sound.
  4. **Highest expression is not where the toxicity is.** KCNH2 RNA medians ran
     pituitary 85.3 > sigmoid colon 75.2 > cerebellum 71.0 > heart atrial
     appendage 36.9 TPM, while the liability everyone cares about is cardiac. Bulk
     tissue RNA ranking is not a ranking of risk, and saying "highest expression in
     X, so X is the organ at risk" does not follow.

## Human Protein Atlas

*Step 2, protein-level and cell-type-level expression.*

- Use for: TODO
- Record IDs: TODO
- Cannot support: TODO
- Gotchas: TODO — note the reliability or validation flags HPA publishes alongside a
  result, and how the skill should report a low-reliability one.
- **Observed** (2026-12-01, probe Q017). Two things, and they compound:
  1. **A single-gene search returns related genes too.** `search=KCNH2` returned
     two rows: KCNH2 and KCNE2. **Filter on the returned gene symbol**, or on the
     Ensembl ID, before using anything.
  2. **The target may simply have no protein data, and the neighbour may have
     plenty.** The KCNH2 row came back with `Antibody` null and
     `Reliability (IH)` null; the KCNE2 row has two antibodies and `Enhanced`
     reliability. Taken together with (1), the careless failure mode is to inherit
     another gene's validated IHC and attribute it to the target. The honest
     reading for KCNH2 is `no_evidence_found` at protein level — no antibody
     exists here, which says nothing about whether the protein is present — and so
     a GTEx RNA signal for this target cannot be upgraded to protein.

## Open Targets

*Step 2, known target safety information and genetic associations.*

- Use for: TODO
- Record IDs: TODO
- Cannot support: TODO
- Gotchas: TODO — note that entries aggregate underlying sources, and say whether the
  skill should cite the aggregate or the underlying record.
- **Observed** (2026-12-01, probe Q016): `safetyLiabilities` returned 5 entries for
  KCNH2, each with its own `datasource` — ToxCast, AOP-Wiki, ClinPGx and a
  literature curation (Bowes et al. 2012). They are not interchangeable, so cite the
  `datasource` with the event.
  - **Only one entry carried an `eventId`** (`HP_0001657`, a Human Phenotype
    Ontology term, on the Bowes entry, which also had the only populated
    `biosamples` and `effects`). Richness varies per entry; do not assume a field
    that is populated once is populated generally.
  - **The two AOP-Wiki-sourced entries had `eventId` null.** So this query names
    AOP-Wiki as a source but yields no AOP identifier, and the taxonomy's `aop_ids`
    axis cannot be filled from it — even for hERG, where the AOP is well known.
    Finding a source of stable AOP IDs is still open work.
  - **Event strings are free text and can be malformed.** One read
    `Torsades de Point`, truncated. Never match on these strings; carry them as
    quoted source text.

## STRING

*Step 2, pathway and partner context.*

- Use for: TODO
- Record IDs: TODO — include the confidence cutoff used, not just the IDs.
- Cannot support: TODO
- Gotchas: TODO — note which evidence channels you consider weak, and whether the
  skill may use this source for anything beyond generating a hypothesis.
- **Observed** (2026-12-01, probe Q015): at `required_score=700`, 10 of the 27
  returned edges touched KCNH2 — and **8 of those 10 were carried almost entirely
  by the textmining channel**, with `tscore` 0.93 to 0.98 while `escore` and
  `dscore` were 0. Only the HSP90AA1 edge had real experimental support
  (`escore` 0.976).
  - `required_score` filters on the **combined** score, so it does not filter for
    evidence type at all. A 0.97 edge can mean "these two genes are co-mentioned in
    many papers" and nothing more.
  - Read the per-channel scores (`escore`, `dscore`, `tscore`, `nscore`, `fscore`,
    `pscore`, `ascore`) and say which channel an edge rests on. This is the
    concrete reason STRING edges are not toxicity evidence and may only generate a
    hypothesis.

## PubMed

*Step 2 and Step 4, literature.*

- Use for: TODO
- Record IDs: PMID.
- Cannot support: TODO
- Gotchas: TODO — note whether the skill has full text or abstracts only, and how to
  bound a claim to the species, dose and model actually studied.
- **Observed** (2026-12-01, probe Q018): `esearch` returns a count and a list of
  PMIDs and nothing else — no titles, no abstracts. **A count is not evidence.** A
  claim can cite an esearch only for the fact that N records exist for a query
  string; anything about what the papers say needs `efetch` or `esummary` and a
  separate logged query. Log the `querytranslation` the API returns, not just the
  term you sent: it shows how the term was actually expanded.

## BindingDB

*Step 3, measured affinities.*

- Use for: TODO
- Record IDs: TODO
- Cannot support: TODO
- Gotchas: TODO — note how to handle units, and whether any unit conversion is
  allowed (if it is, the dossier must show the conversion).
- **Observed** (2026-12-01, probe Q019 and Q020). Four things:
  1. **The service path matters.** `/axis2/services/BDBService/…` returned HTTP 404
     with an HTML body on both `bindingdb.org` and `www.bindingdb.org`; `/rest/…`
     on `bindingdb.org` returned JSON. Same lesson as the ChEMBL outage: an HTML
     body from a JSON endpoint is an `error`, and here it was a permanent one that
     a different path fixed.
  2. **No units are returned.** Records carry `affinity_type` (`IC50`) and
     `affinity` (`30`) and no units field at all. SKILL.md Step 3 asks for "the
     value, units and the ID exactly as returned" — the units cannot be supplied
     from this source, so the dossier must say the source did not state them
     rather than filling in the conventional nM. Any unit conversion is therefore
     out of the question here.
  3. **There is no per-measurement ID.** `monomerid` identifies the ligand, not the
     measurement, and the five amiodarone records against Q12809 all share
     `monomerid` 18957. Cite `monomerid` plus `pmid` to point at a single row.
  4. **Spread is larger than you will expect.** Those five records gave IC50 30,
     1000, 10000, 10000 and 10000 against the same target, from five different
     publications: a 333-fold range. One query returned 18767 records for the
     target, so filter to the ligand before drawing any conclusion, and report the
     spread rather than a value.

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
