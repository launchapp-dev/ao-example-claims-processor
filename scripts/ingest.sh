#!/usr/bin/env bash
# ingest.sh — Normalize and validate incoming claim documents
# Usage: bash scripts/ingest.sh [claim-id]
# If claim-id is omitted, processes all claims in data/sample-claims/

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CLAIMS_DIR="$PROJECT_ROOT/data/sample-claims"
OUTPUT_DIR="$PROJECT_ROOT/output"

log() { echo "[ingest] $(date -u +%Y-%m-%dT%H:%M:%SZ) $*"; }

# Validate claim JSON structure
validate_claim() {
  local file="$1"
  local required_fields=("claim_id" "claimant" "incident" "claimed_amount")

  for field in "${required_fields[@]}"; do
    if ! python3 -c "import json,sys; d=json.load(open('$file')); assert '$field' in d" 2>/dev/null; then
      log "ERROR: Missing required field '$field' in $file"
      return 1
    fi
  done
  return 0
}

# Process a single claim file
process_claim() {
  local claim_file="$1"
  local claim_id
  claim_id=$(python3 -c "import json; d=json.load(open('$claim_file')); print(d['claim_id'])")

  log "Processing claim: $claim_id from $claim_file"

  # Create output directory for this claim
  local claim_output="$OUTPUT_DIR/$claim_id"
  mkdir -p "$claim_output"

  # Validate structure
  if ! validate_claim "$claim_file"; then
    log "WARN: Claim $claim_id has validation issues — flagging for manual review"
    echo '{"status": "validation_failed", "claim_id": "'"$claim_id"'"}' > "$claim_output/ingest-status.json"
    return 0
  fi

  # Copy and timestamp the raw claim into output directory
  python3 - <<PYEOF
import json
from datetime import datetime, timezone

with open('$claim_file') as f:
    claim = json.load(f)

# Add ingestion metadata
claim['ingested_at'] = datetime.now(timezone.utc).isoformat()
claim['source_file'] = '$claim_file'
claim['status'] = 'ingested'

# Write to output directory
with open('$claim_output/raw-claim.json', 'w') as f:
    json.dump(claim, f, indent=2)

print(f"Ingested claim {claim['claim_id']} — amount: \${claim.get('claimed_amount', 0):,.2f} — type: {claim.get('incident', {}).get('type', 'unknown')}")
PYEOF

  echo '{"status": "ingested", "claim_id": "'"$claim_id"'", "timestamp": "'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'"}' \
    > "$claim_output/ingest-status.json"

  log "Claim $claim_id ingested successfully -> $claim_output/"
}

# Main
mkdir -p "$OUTPUT_DIR"

if [[ $# -ge 1 && "$1" != "" && "$1" != "claims-processor" ]]; then
  # Process specific claim by ID
  claim_file="$CLAIMS_DIR/claim-${1}.json"
  if [[ -f "$claim_file" ]]; then
    process_claim "$claim_file"
  else
    log "No specific claim file found for '$1', processing all claims"
    for f in "$CLAIMS_DIR"/*.json; do
      [[ -f "$f" ]] && process_claim "$f"
    done
  fi
else
  # Process all claims
  log "Processing all claims in $CLAIMS_DIR"
  count=0
  for f in "$CLAIMS_DIR"/*.json; do
    if [[ -f "$f" ]]; then
      process_claim "$f"
      ((count++))
    fi
  done
  log "Ingestion complete — $count claim(s) processed"
fi
