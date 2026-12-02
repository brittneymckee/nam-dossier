# NAM catalog

A menu of new approach methods per liability, used by Step 6 of the workflow to turn
each identified risk into a proposed experiment.

**The catalog itself is `nam_catalog.yaml`.** That file is the single source of truth
and the only one the skill and the harness read. This file explains how it is built,
how to review it, and why it is shaped the way it is. Keep the two in step.

## Current state: a skeleton under review

`nam_catalog.yaml` has an entry for all 12 endpoint codes in
`liability_taxonomy.yaml`, plus organ-specific blocks for `target_organ_toxicity`:
16 entries and 52 candidate methods. Eight entries — `safety_pharm_respiratory`,
`carcinogenicity`, `reproductive_developmental` and all five
`target_organ_toxicity` blocks — have been through a first review pass and carry a
`coverage_note`; the rest are as first written.

**None of it is reviewed, and the skill treats it that way.** Every method carries
`review_status: candidate_unreviewed`, and an unreviewed method counts as no method:
a dossier built today still emits `method_specified: false` and still says the method
is not specified. Nothing reaches a memo as a recommendation until a toxicologist
sets `review_status: owner_reviewed` on the specific method.

That is what makes it safe to have written anything at all. This file previously said
assay selection must come from a toxicologist rather than a model's recall, and that
is still true. The skeleton does not work around it — it makes the review cheap by
laying out the structure and the reasoning, while the unreviewed state keeps the
contents out of any output.

### What was written, and what was not

| Field | State | Why |
|---|---|---|
| `decision_question` | Written | The question the liability poses. Reviewable as prose. |
| `measures` | Written | What the assay physically reports. |
| `informs` | Written | Which decision the result moves, and in which direction. |
| `limits` | **Written at length** | What a negative result does *not* establish. The field this file calls easy to leave thin. |
| `animal_study_triggers` | **Written at length** | Where in vivo work is still expected. The other field easy to leave thin. |
| `method`, `tier` | Candidate only | Families of assay, not protocols. Keep, rename or delete each one. |
| Concentrations, durations, acceptance criteria, positive controls | **Absent** | Inventing these would breach hard rule 3. Each entry carries `parameters_todo` instead. |
| Performance figures | **Absent** | No assay is described as validated, qualified or accepted. Where standing is evolving, `limits` says so. |
| Guideline designations | **Absent** | See below. |

## Why no entry names an ICH or OECD number

`guidelines.md` requires that a dossier cite a guideline by the `id` of an entry in
that file, and that the skill never restate a designation from memory. That file has
no entries yet.

So every `guideline_ref` in the catalog carries `guideline_id: null` plus
`document_needed` — a prose description of the document that has to be looked up.
When you add the entry to `guidelines.md`, its `id` goes here and `document_needed`
stays as the record of why it was wanted.

This is deliberate and not an oversight. A wrong designation in a safety document is
worse than an absent one, and hard rule 4 means no reference in this repo is ever
marked verified anyway. The catalog describes the document; you supply the number.

## Reviewing an entry

Work one endpoint at a time. For each method:

1. **Keep, rename or delete.** Is this current practice for this liability, or merely
   historically common? Delete freely — a shorter reviewed catalog beats a long
   unreviewed one. Set `review_status: rejected` with a reason rather than deleting
   outright if the candidate is one someone would otherwise propose again.
2. **Check `measures` describes a physical quantity**, not a conclusion.
3. **Check `informs` names a decision**, and says which direction each result moves
   it. "Informs cardiac risk" is not a decision; "narrow margin justifies the next
   tier" is.
4. **Attack `limits`.** This is the field that keeps hard rule 2 intact at the
   planning stage, and the one most worth your time. A negative NAM yields
   `no_evidence_found` for the thing the assay measured, which is always narrower
   than the liability. If `limits` does not state that gap precisely, the memo will
   overclaim.
5. **Fill `parameters_todo`**, then set `review_status: owner_reviewed`.

Then review `animal_study_triggers` for the entry as a whole, and set
`owner_reviewed: true` on the entry.

### Where the skeleton is most likely to be wrong

Worth looking at these first, because they are the judgement calls rather than the
structure:

- **`safety_pharm_respiratory` — reworked once already, and still unreviewed.** The
  first draft proposed airway epithelial assays, which measure injury rather than
  ventilation and so answered a different question from the endpoint. They were moved
  out (the `target_organ_toxicity` lung block already had them) and the entry was
  rebuilt around the three mechanisms by which a systemic drug acutely impairs
  ventilation: central drive, neuromuscular transmission and airway tone. Its
  `coverage_note` records that the three have **wildly uneven** NAM coverage —
  bronchoconstriction has a functional assay, neuromuscular has a target-level assay
  only, and central respiratory depression has nothing but an off-target flag. Check
  that the contraction assays are the right families, and that the candour about
  central drive is pitched right.
- **`carcinogenicity` — reworked once already, and still unreviewed.** The strong
  claim survived review: hazard identification here is not a NAM-first endpoint. But
  the first draft merged three questions with different answers, and its
  `coverage_note` now keeps them apart — whether an assessment is *required* (a
  documentary judgement, often dispositive, and the only step that can close the
  endpoint); whether a hazard *exists* (not addressable in vitro); and whether a
  rodent tumour finding is *human-relevant* (genuinely addressable, and where NAMs
  earn their place). Check the asymmetry written into the genotoxicity input — a
  genotoxic positive generally *removes* the need for a bioassay rather than
  triggering one — and decide whether the in vitro cell transformation assay belongs
  at all, given its use is in chemicals rather than pharmaceuticals.
- **`reproductive_developmental` — reworked once already, and still unreviewed.** The
  first draft said flatly that the methods "do not replace any of it", which was an
  overcorrection: the current guidance revision does contemplate a **qualified**
  alternative assay substituting for one of the two species in the embryo-fetal
  study. The entry now splits by life stage, because coverage is wildly uneven —
  embryo-fetal has that narrow route into the package, fertility is poorly covered,
  and pre- and postnatal has essentially nothing. Check that the qualified-versus-
  screening distinction is drawn correctly, since it is the whole regulatory question
  for this endpoint, and that the deferral lever (timing tied to the enrolled
  population) is described accurately.
- **`target_organ_toxicity` — all five blocks reworked once, and still unreviewed.**
  The question flagged here previously was whether short-exposure assays earn their
  place at all, given the liability is chronic. They do, but not for the reason the
  first draft implied: read as hazard detection they are weak, and read as **margin
  construction** they are useful, since a cytotoxic concentration far above free
  exposure argues direct cytotoxicity is not the mechanism and one near it is a flag
  whatever the duration. The `informs` fields were rewritten accordingly rather than
  the methods deleted. Two gaps were upstream of everything else and are now filled:
  **which organ** is at risk is not given for this endpoint the way an assay is given
  for genotoxicity, so an organ-selection step reads the Step 2 and 3 output the
  workflow already has; and **free concentration** was the undefined denominator of
  every margin the entry reported. Check whether the organ-selection step belongs
  here or is really a workflow step, and whether protein binding belongs in a NAM
  catalog at all.
  - A route-of-exposure confusion recurs across the organ blocks and is the thing most
    worth checking. The reconstructed cornea and the skin irritation and sensitisation
    assays were all built for **contact** exposure, and these blocks are about
    systemic dosing. The skin entry is the sharpest case: its well-covered half
    answers a dermal contact question, which is usually not the question a
    systemically dosed compound poses, so a plan item citing the sensitisation route
    for a systemic liability has answered something else. The reconstructed cornea is
    flagged in-file as the candidate most likely to be rejected.
  - The liver, lung, eye and skin blocks each now carry a `coverage_note` separating
    sub-questions that were conflated. Check the claims that coverage ends entirely:
    idiosyncratic liver injury, immune-mediated pneumonitis, optic neuropathy, and the
    severe cutaneous reactions. Each is asserted as `not_assessed` territory, and each
    is a judgement the owner should confirm rather than inherit.
- **`photosafety`.** The gating decision is an absorption threshold that comes from
  guidance, and the entry refuses to name it. Check that the threshold, once you add
  it, lives in `guidelines.md` and not in the method description.
- **Tier assignment for the physical-chemistry methods.** Measured absorption in
  `photosafety` is physical chemistry, not modelling; it sits in `in_silico` for want
  of a better tier. The free-concentration method added to `target_organ_toxicity` is
  the same problem and sits in `biochemical` for the same reason. Two instances means
  this is a gap in the vocabulary rather than a one-off, so the tier list probably
  needs a fifth value for measurement that is neither a model nor an assay of
  biological response.

## Shape of an entry

```yaml
- liability_code: <code from liability_taxonomy.yaml>
  organ_hint: <plain organ word, target_organ_toxicity only; never a MedDRA term>
  soc: null
  owner_reviewed: false
  decision_question: <the question this liability poses>
  parameters_todo: <the numbers an expert must supply>
  scope_note: <optional: what belongs in a neighbouring entry instead>
  coverage_note: <optional: where coverage is uneven across the mechanisms
                  inside one endpoint, so a single conclusion would mislead>
  methods:
    - method: <assay family>
      tier: in_silico | biochemical | cell_based | complex_in_vitro
      review_status: candidate_unreviewed | owner_reviewed | rejected
      provenance: <where this candidate came from>
      measures: <the physical quantity or endpoint it reports>
      informs: <the decision this result would move, and in which direction>
      limits: <what a negative result does NOT establish>
  animal_study_triggers:
    - trigger: <result or regulatory need that would still call for in vivo work>
      study: <which study>
      guideline_refs:
        - guideline_id: null
          document_needed: <description of the document to look up>
          designation: null
          verification: needs_human_verification
```

Methods are ordered cheapest and most decision-relevant first: in silico, then
biochemical, then cell-based, then complex in vitro such as microphysiological
systems and organoids.

## The organ axis and MedDRA

`target_organ_toxicity` entries are keyed by `organ_hint`, a plain English organ word
— `liver`, `lung`, `eye`, `skin`. **`organ_hint` is not a MedDRA System Organ Class
and must never be set to one.** MedDRA is licensed and may not be redistributed, which
is why `meddra_soc.yaml` ships empty; see CLAUDE.md. `soc` is null throughout the
catalog. The dossier carries the SOC, and mapping an `organ_hint` to a SOC happens
wherever the licence position is settled.

A plan item for `target_organ_toxicity` must still carry the `soc` from the dossier,
because the taxonomy sets `soc_hint: required` for that endpoint.

## Notes for whoever fills this in

- Keep guideline references separate from method descriptions, so the verification
  state travels with the reference rather than with the assay.
- If a method's standing is contested or still evolving, record that in `limits`. A
  dossier that cites a method as settled when it isn't is worse than one that says
  the question is open.
- Prefer naming the endpoint over naming a vendor platform, so an entry stays usable
  when a lab switches suppliers.
- **Do not let the catalog imply animals are no longer needed.** Four entries say the
  opposite in as many words. `drug_interaction_liability` is the one place where the
  in vitro package genuinely carries the regulatory decision, and overstating the
  others would discredit that one.
