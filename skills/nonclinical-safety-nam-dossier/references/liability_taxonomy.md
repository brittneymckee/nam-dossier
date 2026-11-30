# Liability taxonomy

The machine-readable vocabulary is [`liability_taxonomy.yaml`](liability_taxonomy.yaml),
and it is the single source of truth. `dossier.json`, the eval ground truth and
`run_eval.py` all read from it.

This file holds the human notes that don't belong in the YAML.

## Three axes, three standards

A liability is described on three axes rather than one code. Each axis has a
different authority, which is why one code list never fitted:

| Axis | Field | Standard | Answers |
|---|---|---|---|
| Endpoint | `liability_code` | ICH S-series, M3(R2) | Which nonclinical programme settles this? |
| Organ | `soc` | MedDRA System Organ Class | Where does the effect land? |
| Mechanism | `aop_ids` | OECD AOP-Wiki (optional) | How does it come about? |

The endpoint axis is primary because it drives the NAM plan: you cannot map "liver"
to an assay, but you can map "repeat-dose target organ toxicity, hepatobiliary" to a
hepatocyte or liver-MPS model. The organ axis exists because FDA labels and FAERS are
MedDRA-coded, so it makes the eval ground truth traceable to its source. The
mechanism axis is optional and supports a hypothesis; an AOP ID is never evidence.

## Why this beats a single code list

The first version of this taxonomy mixed all three axes in one field, and the
amiodarone ground truth immediately exposed two scope questions that had no clean
answer:

- **"Worsened arrhythmia"** — did it belong under a QT code? Now: endpoint
  `cardiac_electrophysiology` (deliberately broader than QT, covering proarrhythmic
  liability by any electrophysiological mechanism), SOC `Cardiac disorders`.
- **Peripheral neuropathy** — it isn't central, so a CNS code was wrong, but it is
  neurological. Now: endpoint `target_organ_toxicity`, SOC for nervous system. The
  S7A CNS endpoint stays what it actually is — acute CNS function in safety
  pharmacology, not injury from repeated dosing.

A third distinction the old list could not express at all: amiodarone's **pulmonary
toxicity** is not the S7A respiratory endpoint. S7A respiratory is acute respiratory
function; interstitial lung findings are `target_organ_toxicity` with a respiratory
SOC. Those two call for entirely different studies, which is exactly the thing the
endpoint axis is supposed to decide.

## How to classify

1. **Pick the endpoint first.** Ask which nonclinical programme answers the
   question, not which organ is involved. Acute function at therapeutic exposure is
   safety pharmacology; injury from repeated dosing is `target_organ_toxicity`;
   light-dependent effects are `photosafety`.
2. **Set `soc` whenever an organ is implicated**, and always where the endpoint's
   `soc_hint` is `required`. `target_organ_toxicity` without a SOC says almost
   nothing.
3. **Add `aop_ids` only if a real AOP applies.** Leave it empty otherwise rather
   than reaching for a loose match.
4. One finding, one endpoint. If a finding genuinely spans two endpoints, list both
   and say why in `mechanism_hypothesis`.
5. `other` is a fallback, not a convenience. Recurring uses mean the endpoint axis
   is missing a code.

The axes record **what kind of risk is in question**. `status` and `confidence`
record how good the evidence is. Don't fold those into any axis.

## Mandatory endpoints

Endpoints with `mandatory: true` appear in every dossier's `liabilities` list even
when nothing was found, so a silent gap shows up as `no_evidence_found` or
`not_assessed` rather than simply being absent. These are the ICH S7A core battery
(cardiovascular, CNS, respiratory), S7B cardiac electrophysiology, and S2
genotoxicity. See SKILL.md Step 5.

## The organ axis ships empty

[`meddra_soc.yaml`](meddra_soc.yaml) is intentionally unpopulated. MedDRA is licensed
and its terms may not be redistributed, and this repo is public. That file explains
how to populate it locally and what to confirm with the MSSO first.

While it is empty, `soc` is accepted as free text and SOC validation is simply
unavailable. Nothing breaks.

## Verification

Every ICH designation in the YAML is unverified, including the revision suffixes.
ICH documents get revised and renumbered, and these were written from a model's
recall and a web search, not from ich.org. Hard rule 4 applies: check each one
before it reaches a deliverable.

## TODO (owner)

- [ ] Confirm every `ich_refs` designation and revision suffix against ich.org.
      `E14/S7B Q&A`, the `S1` sub-designations and `M12` are the least certain.
- [ ] Decide whether `immunotoxicity` covers hypersensitivity and severe cutaneous
      reactions, or whether those are `target_organ_toxicity` with a skin SOC.
- [ ] Decide whether `drug_interaction_liability` belongs in a safety liability
      taxonomy at all, or is a separate concern from organ and endpoint risk.
- [ ] Confirm with the MSSO what your MedDRA licence permits in a public repo, then
      populate or permanently empty `meddra_soc.yaml`.
- [ ] Decide whether to require `aop_ids` for any endpoint, or keep it fully
      optional.
- [ ] Optionally fill in `panel_targets` from the panel your testing lab runs. There
      is no standard panel to align to — published panels overlap only partially —
      so an empty list is a valid permanent answer.
- [ ] Write classification examples: a handful of real label findings and the
      endpoint plus SOC each should get.
