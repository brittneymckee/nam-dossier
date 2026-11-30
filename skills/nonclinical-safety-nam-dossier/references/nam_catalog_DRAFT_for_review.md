# NAM catalog: DRAFT for toxicologist review

**Status: not wired into the skill.** `nam_catalog.md` is still the live (unfilled) file.
Nothing here should be copied over until a toxicologist has reviewed it.

**Provenance warning.** The candidate method names and guideline identifiers below come
from a model's general recall, which `nam_catalog.md` says not to rely on. They are
starting points for review, not recommendations. Every guideline reference is
`needs_human_verification`. The fields that carry the judgement (`measures`, `informs`,
`limits`, `animal_study_triggers`) are intentionally left blank.

How to use: for each block, keep, rename or delete the candidates, then fill the blanks.
Then move the finished block into `nam_catalog.md` in the required shape.

**Remapped to the three-axis taxonomy (v0.2.0).** Headings are now endpoint codes
from `liability_taxonomy.yaml`, with the organ axis named where it carries the
content. Blocks still to write: `target_organ_toxicity` for a respiratory SOC
(chronic lung findings), a nervous-system SOC (peripheral neuropathy) and a skin SOC
(light-independent findings) — each distinct from the acute safety-pharmacology
endpoint it used to be lumped with.

Review checklist per entry:
- [ ] Candidate methods are current practice, not just historically common
- [ ] `limits` says what a negative result does NOT establish
- [ ] `animal_study_triggers` is candid about where in vivo data is still expected
- [ ] Guideline refs checked against the source documents

---

## cardiac_electrophysiology  (mandatory)

*Was `cv_qt_proarrhythmia`. The endpoint is deliberately broader than QT: it covers
proarrhythmic liability by any electrophysiological mechanism.*

| Tier | Candidate method (unreviewed) | Possible guideline ref (verify) |
|---|---|---|
| in_silico | Structure-based hERG / ion-channel prediction | |
| biochemical / cell_based | hERG patch-clamp; multi-ion-channel panel | ICH S7B; ICH E14/S7B Q&A |
| complex_in_vitro | hiPSC-cardiomyocyte electrophysiology (MEA); in silico proarrhythmia modelling | |

measures: ____  informs: ____  limits: ____
animal_study_triggers: ____

## safety_pharm_cardiovascular  (mandatory)

*Was `cv_hemodynamic`. ICH S7A acute cardiovascular function only; electrophysiology
has its own endpoint above.*

| Tier | Candidate method (unreviewed) | Possible guideline ref (verify) |
|---|---|---|
| in_silico | Target / off-target pharmacology review | |
| cell_based | Vascular and cardiac cell functional assays | ICH S7A |
| complex_in_vitro | Engineered heart tissue / vascular MPS | |

measures: ____  informs: ____  limits: ____
animal_study_triggers: ____ (reviewer: how far can NAMs inform blood pressure and heart rate at all?)

## safety_pharm_cns  (mandatory)

*Was `cns_neurotoxicity`. ICH S7A ACUTE CNS function only. Peripheral neuropathy from
chronic dosing is `target_organ_toxicity` with a nervous-system SOC — see the
target-organ block below, not here.*

| Tier | Candidate method (unreviewed) | Possible guideline ref (verify) |
|---|---|---|
| in_silico | Off-target CNS receptor / channel panel review | |
| cell_based | Neuronal network activity (MEA); neurite outgrowth | ICH S7A |
| complex_in_vitro | hiPSC neural organoids / 3D neural models | |

measures: ____  informs: ____  limits: ____
animal_study_triggers: ____

## safety_pharm_respiratory  (mandatory)

*Was `respiratory`. ICH S7A ACUTE respiratory function only. Interstitial or alveolar
findings from chronic dosing are `target_organ_toxicity` with a respiratory SOC —
different endpoint, different NAMs. This split is the main thing the three-axis
taxonomy bought, so keep the two blocks apart.*

| Tier | Candidate method (unreviewed) | Possible guideline ref (verify) |
|---|---|---|
| in_silico | Mechanism / target-based lung risk review | |
| cell_based | Airway epithelial cytotoxicity and barrier assays | ICH S7A |
| complex_in_vitro | Air-liquid-interface airway models; lung-on-chip | |

measures: ____  informs: ____  limits: ____
animal_study_triggers: ____

## genotoxicity  (mandatory)

| Tier | Candidate method (unreviewed) | Possible guideline ref (verify) |
|---|---|---|
| in_silico | (Q)SAR mutagenicity prediction, two complementary methods | ICH M7 |
| cell_based | Bacterial reverse mutation (Ames); in vitro micronucleus | ICH S2(R1); OECD 471, 487 |
| complex_in_vitro | 3D skin / liver models for genotoxicity | OECD 490 for mammalian cell gene mutation (verify) |

measures: ____  informs: ____  limits: ____
animal_study_triggers: ____ (reviewer: carcinogenicity scope pending taxonomy decision)

## target_organ_toxicity — hepatobiliary SOC

*Was the `hepatic` stub code, now an organ-axis value on `target_organ_toxicity`.*

| Tier | Candidate method (unreviewed) | Possible guideline ref (verify) |
|---|---|---|
| in_silico | Structural alert / reactive-metabolite review | |
| cell_based | Hepatocyte cytotoxicity; mitochondrial toxicity; bile-salt export pump inhibition | |
| complex_in_vitro | 3D hepatic spheroids / liver MPS | |

measures: ____  informs: ____  limits: ____
animal_study_triggers: ____

## target_organ_toxicity — eye SOC

*Was the `ocular` stub code.*

| Tier | Candidate method (unreviewed) | Possible guideline ref (verify) |
|---|---|---|
| in_silico | Target and off-target review for retinal / lens effects | |
| cell_based | Retinal and corneal cell assays | |
| complex_in_vitro | Reconstructed cornea / retinal organoids | |

measures: ____  informs: ____  limits: ____
animal_study_triggers: ____

## photosafety  (light-DEPENDENT only)

*Was `dermal_phototoxicity`. The suggested split is now structural: light-dependent
effects are ICH S10 photosafety; light-independent skin findings are
`target_organ_toxicity` with a skin SOC and need their own block.*

| Tier | Candidate method (unreviewed) | Possible guideline ref (verify) |
|---|---|---|
| in_silico | UV absorption and photoreactivity screen | ICH S10 (verify) |
| cell_based | In vitro 3T3 neutral red uptake phototoxicity | OECD 432 (verify) |
| complex_in_vitro | Reconstructed human epidermis phototoxicity | |

measures: ____  informs: ____  limits: ____
animal_study_triggers: ____

## target_organ_toxicity — endocrine SOC

*Was the proposed `endocrine_thyroid` code. No new endpoint needed: the organ axis
carries it.*

Candidates: to be proposed by reviewer.
