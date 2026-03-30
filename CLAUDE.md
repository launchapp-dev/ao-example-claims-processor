# Claims Processor — Agent Context

## What This Project Does

This is an insurance claims processing pipeline. It takes incoming claim documents and routes them through a multi-agent workflow: intake, coverage verification, damage assessment, fraud detection, settlement calculation, supervisor review (when required), and policyholder correspondence.

## Directory Layout

```
claims-processor/
├── .ao/workflows/          # AO workflow definitions
├── data/
│   ├── sample-claims/      # Input: claim JSON files (claim-001.json, etc.)
│   └── policies/           # Policy terms by type (auto, property, health)
├── output/                 # Created at runtime — one subdirectory per claim_id
│   └── CLM-YYYY-NNN/
│       ├── raw-claim.json           (ingest phase)
│       ├── ingest-status.json       (ingest phase)
│       ├── extraction.json          (intake-agent)
│       ├── coverage-verification.json (coverage-verifier)
│       ├── damage-assessment.json   (damage-assessor)
│       ├── fraud-assessment.json    (fraud-detector)
│       ├── settlement-calculation.json (settlement-calculator)
│       ├── supervisor-decision.json (manual gate)
│       ├── correspondence.md        (correspondence-writer)
│       └── final-summary.json       (correspondence-writer)
├── scripts/
│   └── ingest.sh           # Document normalization script
└── templates/              # Letter templates for correspondence
    ├── approval-letter.md
    ├── denial-letter.md
    ├── investigation-notice.md
    └── request-for-info.md
```

## Agents and Their Roles

| Agent | Model | Reads From | Writes To |
|---|---|---|---|
| `intake-agent` | Haiku | `data/sample-claims/` | `output/<id>/extraction.json` |
| `coverage-verifier` | Sonnet | `extraction.json`, `data/policies/` | `coverage-verification.json` |
| `damage-assessor` | Sonnet | `extraction.json`, `coverage-verification.json` | `damage-assessment.json` |
| `fraud-detector` | Opus | All prior outputs | `fraud-assessment.json` |
| `settlement-calculator` | Sonnet | All prior outputs | `settlement-calculation.json` |
| `correspondence-writer` | Haiku | `supervisor-decision.json` or `settlement-calculation.json` | `correspondence.md`, `final-summary.json` |

## Decision Points

### Fraud Detection Verdict
- `clear` → proceed to settlement
- `suspicious` → proceed to settlement (enhanced supervisor review triggered)
- `flagged` → rework back to `assess-damage` (max 2 attempts)

### Supervisor Review Verdict
- `approve` → generate approval correspondence
- `deny` → generate denial correspondence
- `rework` → rework back to `assess-damage` (max 2 attempts)

Supervisor review is triggered automatically when settlement >$25k, fraud score ≥0.3, or coverage disputed.

## Key Data Formats

### Claim ID Format
`CLM-YYYY-NNN` (e.g., CLM-2024-001)

### Output File Chain
Each agent reads from prior agents' output files. The chain must be preserved in order. Do not skip writing output files — the next agent depends on them.

## Policy Files
- `policy-auto-standard.json` — for incident type "auto"
- `policy-property-premium.json` — for incident type "property"
- `policy-health-basic.json` — for incident type "health"

## Running the Pipeline

```bash
# Full pipeline (all 8 phases)
ao queue enqueue --title "CLM-2024-001" --description "Auto collision claim" --workflow-ref process-claim

# Quick review (expedited, low-value claims)
ao queue enqueue --title "CLM-2024-001" --description "Quick auto claim" --workflow-ref quick-review

# Reopen/appeal
ao queue enqueue --title "CLM-2024-001" --description "Appeal of prior denial" --workflow-ref reopen-claim
```
