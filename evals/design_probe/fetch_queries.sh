#!/usr/bin/env bash
# The exact queries behind design_probe/p02_amiodarone_af/dossier.json.
#
# This is not part of the skill. It exists so the probe's query log is
# reproducible: re-run it and you can check every record ID the dossier cites.
# Responses drift, so a later run may not match. That is the point of logging
# executed_at.
set -euo pipefail
OUT="${1:?usage: fetch_queries.sh <output-dir>}"
UA="nam-dossier-design-probe/0.1"
mkdir -p "$OUT"

# Q001 — PubChem: identity by name.
curl -sS -A "$UA" -o "$OUT/Q001_pubchem_props.json" \
  "https://pubchem.ncbi.nlm.nih.gov/rest/pug/compound/name/amiodarone/property/MolecularFormula,CanonicalSMILES,InChIKey,MolecularWeight/JSON"

# Q002 — ChEMBL: molecule search. Returned HTML with HTTP 500 on 2026-11-30.
curl -sS -A "$UA" -H 'Accept: application/json' -o "$OUT/Q002_chembl_search.json" \
  "https://www.ebi.ac.uk/chembl/api/data/molecule/search?q=amiodarone&format=json&limit=3" || true

# Q003 — ChEMBL: molecule by ID. Also HTTP 500.
curl -sS -A "$UA" -H 'Accept: application/json' -o "$OUT/Q003_chembl_byid.json" \
  "https://www.ebi.ac.uk/chembl/api/data/molecule/CHEMBL633.json" || true

# Q004 — openFDA: labels by generic name.
curl -sS -A "$UA" -o "$OUT/Q004_openfda_search.json" \
  'https://api.fda.gov/drug/label.json?search=openfda.generic_name:"amiodarone+hydrochloride"&limit=3'

# Q005 — openFDA: the single label the dossier cites.
curl -sS -A "$UA" -o "$OUT/Q005_openfda_setid.json" \
  'https://api.fda.gov/drug/label.json?search=set_id:"02f4a736-63ed-4ad4-a1f1-b21a71e928bd"&limit=1'

# ---------------------------------------------------------------------------
# Second pass, 2026-12-01: Steps 2 and 3, once ChEMBL was reachable again.
# ---------------------------------------------------------------------------
CHEMBL="https://www.ebi.ac.uk/chembl/api/data"

# Service status. Worth running first: it distinguishes a ChEMBL outage from a
# bad request, and it names the release the other answers come from.
curl -sS -A "$UA" -o "$OUT/chembl_status.json" "$CHEMBL/status.json"

# Q006, Q007 — the two requests that returned HTTP 500 on 2026-11-30, unchanged.
curl -sS -A "$UA" -o "$OUT/Q006_chembl_byid.json" "$CHEMBL/molecule/CHEMBL633.json"
curl -sS -A "$UA" -o "$OUT/Q007_chembl_search.json" \
  "$CHEMBL/molecule/search?q=amiodarone&format=json&limit=10"

# Q008, Q009 — mechanism on the parent (returns 0) and on the salt (returns 1).
# The pair is the point: see the README.
curl -sS -A "$UA" -o "$OUT/Q008_chembl_mech_parent.json" \
  "$CHEMBL/mechanism.json?molecule_chembl_id=CHEMBL633"
curl -sS -A "$UA" -o "$OUT/Q009_chembl_mech_salt.json" \
  "$CHEMBL/mechanism.json?molecule_chembl_id=CHEMBL1083993"

# Q010 — off-target activities at the pChEMBL >= 6 threshold from SKILL.md.
curl -sS -A "$UA" -o "$OUT/Q010_chembl_activity.json" \
  "$CHEMBL/activity.json?molecule_chembl_id=CHEMBL633&pchembl_value__gte=6&limit=200"

# Q011 — UniProt: reviewed human KCNH2.
curl -sS -A "$UA" -o "$OUT/Q011_uniprot.json" \
  'https://rest.uniprot.org/uniprotkb/search?query=gene:KCNH2+AND+organism_id:9606+AND+reviewed:true&fields=accession,id,protein_name,gene_names,cc_tissue_specificity,cc_disease&format=json'

# Q012, Q013, Q014 — the GTEx sequence, in order. Q012 returns HTTP 200 with
# zero rows; Q013 supplies the gencodeId GTEx itself uses; Q014 is the same
# query as Q012 plus datasetId, and returns 54 tissues. Run all three: the
# empty answer is the finding.
curl -sS -A "$UA" -o "$OUT/Q012_gtex_no_dataset.json" \
  "https://gtexportal.org/api/v2/expression/medianGeneExpression?gencodeId=ENSG00000055118&format=json"
curl -sS -A "$UA" -o "$OUT/Q013_gtex_gene.json" \
  "https://gtexportal.org/api/v2/reference/gene?geneId=KCNH2&format=json"
curl -sS -A "$UA" -o "$OUT/Q014_gtex_v8.json" \
  "https://gtexportal.org/api/v2/expression/medianGeneExpression?gencodeId=ENSG00000055118.14&datasetId=gtex_v8&format=json"

# Q015 — STRING at the 0.700 cutoff. Read the per-channel scores, not the total.
curl -sS -A "$UA" -o "$OUT/Q015_string.json" \
  "https://string-db.org/api/json/network?identifiers=KCNH2&species=9606&required_score=700"

# Q016 — Open Targets: KCNH2 safety liabilities.
curl -sS -A "$UA" -H 'Content-Type: application/json' -o "$OUT/Q016_opentargets.json" \
  --data-binary '{"query":"{ target(ensemblId: \"ENSG00000055118\") { approvedSymbol safetyLiabilities { event eventId effects { direction dosing } biosamples { tissueLabel cellLabel } datasource literature } } }"}' \
  "https://api.platform.opentargets.org/api/v4/graphql"

# Q017 — Human Protein Atlas. Returns KCNE2 as well as KCNH2; filter on the
# returned gene symbol.
curl -sS -A "$UA" -o "$OUT/Q017_hpa.json" \
  "https://www.proteinatlas.org/api/search_download.php?search=KCNH2&format=json&columns=g,gs,eg,relih,relmh,scal,ab&compress=no"

# Q018 — PubMed. Counts and PMIDs only; nothing here is evidence of content.
curl -sS -A "$UA" -o "$OUT/Q018_pubmed.json" \
  "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=pubmed&retmode=json&retmax=10&term=KCNH2%5BTitle%2FAbstract%5D+AND+amiodarone%5BTitle%2FAbstract%5D"

# Q019 — BindingDB on the axis2 path: HTTP 404 with an HTML body. Kept because
# the failure is logged in the dossier.
curl -sS -A "$UA" -o "$OUT/Q019_bindingdb_axis2.json" \
  "https://bindingdb.org/axis2/services/BDBService/getLigandsByUniprots?uniprot=Q12809&code=0&response=application/json" || true

# Q020 — BindingDB on the /rest/ path, which works. ~6 MB; the five amiodarone
# records are under monomerid 18957, and no units field is returned.
curl -sSL -A "$UA" -o "$OUT/Q020_bindingdb_rest.json" \
  "https://bindingdb.org/rest/getLigandsByUniprots?uniprot=Q12809&code=0&response=application/json"

echo "wrote responses to $OUT"
