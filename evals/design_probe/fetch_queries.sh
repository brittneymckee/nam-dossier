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

echo "wrote responses to $OUT"
