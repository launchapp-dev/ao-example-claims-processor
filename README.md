# Claims Processor

End-to-end insurance claims pipeline — intake, coverage verification, fraud detection, settlement calculation, supervisor approval, and policyholder correspondence.

## What This Does

Automates the full lifecycle of an insurance claim using six specialized AI agents. Demonstrates AO's decision routing, manual approval gates, command phases, and multi-model pipelines in a high-stakes regulated business context.

## Workflow Diagram

```
[Claim Filed]
      │
      ▼
┌─────────────────┐
│ ingest-documents │  (command phase — bash script)
│ Normalize files  │
└────────┬────────┘
         │
         ▼
┌─────────────────────┐
│ extract-claim-details│  intake-agent (Haiku)
│ Structure claim data │
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│   verify-coverage   │  coverage-verifier (Sonnet)
│ Check policy terms  │
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│   assess-damage     │◄─────────────────────────┐
│ Evaluate evidence   │  damage-assessor (Sonnet) │
└──────────┬──────────┘                           │
           │                                      │ rework
           ▼                                      │
┌─────────────────────┐                           │
│   detect-fraud      │  fraud-detector (Opus)    │
│                     │──────────────────────────►│ (flagged)
│  clear / suspicious │
│      / flagged      │
└──────────┬──────────┘
           │ clear or suspicious
           ▼
┌─────────────────────┐
│ calculate-settlement│  settlement-calculator (Sonnet)
│ Apply policy math   │
└──────────┬──────────┘
           │
           │ (if >$25k, suspicious fraud, or coverage dispute)
           ▼
┌─────────────────────┐
│  supervisor-review  │  ◄── MANUAL GATE (human-in-the-loop)
│  approve/deny/rework│──────────────────────────► rework → assess-damage
└──────────┬──────────┘
           │ approve or deny
           ▼
┌─────────────────────┐
│generate-correspondence│  correspondence-writer (Haiku)
│  Letter to claimant │
└─────────────────────┘
```

## Quick Start

```bash
cd examples/claims-processor
ao daemon start

# Run a full claim (auto collision, mid-value — straightforward)
ao queue enqueue \
  --title "CLM-2024-001" \
  --description "Auto rear-end collision, Marcus Williams" \
  --workflow-ref process-claim

# Watch it process
ao daemon stream --pretty

# Check outputs
ls output/CLM-2024-001/
```

## Workflows

| Workflow | Use Case | Phases |
|---|---|---|
| `process-claim` | Standard full pipeline | All 8 phases |
| `quick-review` | Low-value, simple claims | Skips fraud detection + supervisor |
| `reopen-claim` | Appeals and reopened claims | Starts from damage reassessment |

## Agents

| Agent | Model | Role |
|---|---|---|
| `intake-agent` | claude-haiku-4-5 | Rapidly extracts structured data from claim documents |
| `coverage-verifier` | claude-sonnet-4-6 | Verifies policy coverage, limits, and exclusions |
| `damage-assessor` | claude-sonnet-4-6 | Evaluates evidence and produces defensible cost estimates |
| `fraud-detector` | claude-opus-4-6 | Pattern-matches fraud indicators across all claim data |
| `settlement-calculator` | claude-sonnet-4-6 | Applies policy math: limits, deductibles, depreciation |
| `correspondence-writer` | claude-haiku-4-5 | Generates approval/denial/investigation letters |

## Sample Claims

| Claim | Type | Amount | Scenario |
|---|---|---|---|
| `claim-001.json` | Auto | $18,750 | Rear-end collision, straightforward |
| `claim-002.json` | Property | $87,450 | Freeze pipe water damage, high-value |
| `claim-003.json` | Health | $42,800 | Appendectomy with fraud indicators |

## Decision Routing

```
Fraud Detection:
  clear      → calculate-settlement
  suspicious → calculate-settlement (supervisor review flagged)
  flagged    → assess-damage (rework, max 2x)

Supervisor Review:
  approve → generate-correspondence (approval letter)
  deny    → generate-correspondence (denial letter)
  rework  → assess-damage (rework, max 2x)
```

## Output Structure

Each claim produces a full audit trail under `output/<claim_id>/`:

```
output/CLM-2024-001/
├── raw-claim.json               # Ingested, timestamped claim
├── ingest-status.json           # Ingestion confirmation
├── extraction.json              # Structured claim data
├── coverage-verification.json   # Policy coverage determination
├── damage-assessment.json       # Itemized damage evaluation
├── fraud-assessment.json        # Fraud analysis + risk score
├── settlement-calculation.json  # Settlement math breakdown
├── supervisor-decision.json     # Supervisor verdict (if triggered)
├── correspondence.md            # Final policyholder letter
└── final-summary.json           # Processing summary
```

## AO Features Demonstrated

| Feature | How It's Used |
|---|---|
| **Decision contracts** | Fraud detection (3-way verdict), supervisor review (3-way verdict) |
| **Manual approval gates** | Supervisor review — human-in-the-loop for high-value/flagged claims |
| **Command phases** | `ingest-documents` runs bash script before agent processing |
| **Multi-agent pipeline** | 6 specialized agents with distinct responsibilities |
| **Multi-model routing** | Haiku (speed) → Sonnet (analysis) → Opus (judgment) → Haiku (output) |
| **Rework loops** | Fraud flagged → reassessment; supervisor denial → reassessment |
| **Multiple workflows** | Full processing, quick review, reopen/appeal — same phases, different paths |
| **Post-success automation** | Squash PR creation and auto-merge on workflow completion |
| **Output file chaining** | Each agent reads prior agents' JSON outputs — structured handoff |

## Requirements

- AO daemon installed and running
- No external API keys required (uses Claude models via AO)
- Python 3 — for the ingest script
- MCP servers (auto-installed by npx):
  - `@modelcontextprotocol/server-filesystem`
  - `@modelcontextprotocol/server-sequential-thinking`

## Customization

**Add a new claim type** — add a policy file to `data/policies/` and update coverage-verifier's directive to load it.

**Adjust fraud thresholds** — edit the fraud-detector system prompt's risk score boundaries (currently: clear <0.3, suspicious 0.3–0.6, flagged >0.6).

**Change supervisor review triggers** — edit the `calculate-settlement` directive's trigger conditions ($25k threshold, fraud score cutoffs).

**Add a new workflow** — define new phase sequences in `workflows.yaml` using existing phases.
