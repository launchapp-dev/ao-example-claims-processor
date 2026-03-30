# Claims Processor — Example Plan

## Overview

Insurance claims processing pipeline that handles end-to-end claim lifecycle: document intake, detail extraction, policy coverage verification, damage assessment, fraud detection, settlement calculation, supervisor approval routing, and policyholder correspondence generation.

This example showcases AO's strength in complex decision routing, multi-agent collaboration, manual approval gates, and command phases — making it a flagship example for regulated, high-stakes business processes.

---

## Agents

| Agent ID | Model | Role |
|---|---|---|
| `intake-agent` | `claude-haiku-4-5` | Fast intake — extracts structured claim data from documents (claim type, dates, amounts, parties) |
| `coverage-verifier` | `claude-sonnet-4-6` | Verifies policy coverage — checks claim against policy terms, identifies exclusions, confirms eligibility |
| `damage-assessor` | `claude-sonnet-4-6` | Assesses damage — evaluates claim evidence, estimates repair/replacement costs, documents findings |
| `fraud-detector` | `claude-opus-4-6` | Detects fraud indicators — analyzes claim patterns, cross-references history, flags anomalies (highest-capability model for nuanced judgment) |
| `settlement-calculator` | `claude-sonnet-4-6` | Calculates settlement — applies policy terms, deductibles, depreciation, coverage limits to produce final amount |
| `correspondence-writer` | `claude-haiku-4-5` | Generates policyholder letters — approval notices, denial explanations, request-for-info letters |

### Model Rationale
- **Haiku** for intake and correspondence: high-volume, structured tasks that benefit from speed
- **Sonnet** for coverage, damage, and settlement: analytical tasks requiring solid reasoning
- **Opus** for fraud detection: highest-stakes decision requiring nuanced pattern recognition

---

## Phase Pipeline

| # | Phase ID | Mode | Agent | Purpose |
|---|---|---|---|---|
| 1 | `ingest-documents` | command | — | Run document processing script to normalize claim files into standard format |
| 2 | `extract-claim-details` | agent | `intake-agent` | Extract structured claim data: claimant info, incident details, claimed amount, supporting documents |
| 3 | `verify-coverage` | agent | `coverage-verifier` | Check claim against policy — confirm active coverage, applicable limits, exclusions |
| 4 | `assess-damage` | agent | `damage-assessor` | Evaluate evidence, estimate costs, document assessment findings |
| 5 | `detect-fraud` | agent | `fraud-detector` | Analyze for fraud indicators — returns verdict: `clear` / `suspicious` / `flagged` |
| 6 | `calculate-settlement` | agent | `settlement-calculator` | Compute settlement amount based on assessment, coverage, deductibles |
| 7 | `supervisor-review` | manual | — | Manual approval gate — supervisor reviews high-value or flagged claims |
| 8 | `generate-correspondence` | agent | `correspondence-writer` | Generate policyholder letter (approval with amount, denial with explanation, or investigation notice) |

### Decision Contracts

**`detect-fraud` phase** — decision contract:
- `verdict`: `clear` | `suspicious` | `flagged`
- `reasoning`: explanation of fraud indicators found or absence thereof
- Routing:
  - `clear` → advance to `calculate-settlement`
  - `suspicious` → advance to `calculate-settlement` (with flag for supervisor)
  - `flagged` → rework back to `assess-damage` for deeper investigation (max 2 rework attempts)

**`supervisor-review` phase** — decision contract:
- `verdict`: `approve` | `deny` | `rework`
- `reasoning`: supervisor's decision rationale
- Routing:
  - `approve` → advance to `generate-correspondence`
  - `deny` → advance to `generate-correspondence` (denial letter)
  - `rework` → back to `assess-damage` for reassessment

---

## Workflows

### 1. `process-claim` (default workflow)
Full claim processing pipeline — all 8 phases in sequence with decision routing.

**Post-success:** merge via squash, create PR, auto-merge, cleanup worktree.

### 2. `quick-review` (expedited)
For low-value, straightforward claims — skips fraud detection and supervisor review:
1. `ingest-documents`
2. `extract-claim-details`
3. `verify-coverage`
4. `assess-damage`
5. `calculate-settlement`
6. `generate-correspondence`

### 3. `reopen-claim`
For reopened/appealed claims — starts from damage reassessment:
1. `assess-damage`
2. `detect-fraud`
3. `calculate-settlement`
4. `supervisor-review`
5. `generate-correspondence`

---

## MCP Servers

| Server | Purpose |
|---|---|
| `filesystem` | Read claim documents, write assessments, correspondence |
| `sequential-thinking` | Complex fraud analysis reasoning, coverage interpretation |

---

## Supporting Files

### Sample Data (`data/`)
- `data/sample-claims/claim-001.json` — Auto collision claim (straightforward, mid-value)
- `data/sample-claims/claim-002.json` — Property water damage claim (complex, high-value)
- `data/sample-claims/claim-003.json` — Suspicious medical claim (fraud indicators)
- `data/policies/policy-auto-standard.json` — Standard auto insurance policy
- `data/policies/policy-property-premium.json` — Premium property insurance policy
- `data/policies/policy-health-basic.json` — Basic health insurance policy

### Scripts (`scripts/`)
- `scripts/ingest.sh` — Document ingestion script (normalizes claim files, validates format)

### Templates (`templates/`)
- `templates/approval-letter.md` — Approval correspondence template
- `templates/denial-letter.md` — Denial correspondence template
- `templates/investigation-notice.md` — Investigation notice template
- `templates/request-for-info.md` — Request for additional information template

### Output (`output/`)
- Created at runtime — structured claim assessments, settlement calculations, correspondence

---

## Output Contracts

### Claim Extraction Output
```json
{
  "claim_id": "CLM-2024-001",
  "claimant": { "name": "", "policy_number": "", "contact": {} },
  "incident": { "date": "", "type": "", "description": "", "location": "" },
  "claimed_amount": 0,
  "supporting_documents": [],
  "priority": "standard|expedited|urgent"
}
```

### Fraud Assessment Output
```json
{
  "verdict": "clear|suspicious|flagged",
  "risk_score": 0.0,
  "indicators": [],
  "reasoning": "",
  "recommendation": ""
}
```

### Settlement Calculation Output
```json
{
  "claim_id": "",
  "covered_amount": 0,
  "deductible": 0,
  "depreciation": 0,
  "settlement_amount": 0,
  "breakdown": [],
  "notes": ""
}
```

---

## README Outline

1. **Header** — Insurance Claims Processor badge, one-line description
2. **What This Does** — overview of the pipeline with diagram
3. **Architecture** — agent roles, model choices, phase flow
4. **Quick Start** — `ao daemon start`, queue a claim, watch it process
5. **Workflows** — full processing, quick review, reopen claim
6. **Sample Claims** — description of test data included
7. **Decision Routing** — fraud detection verdicts, supervisor approval gates
8. **Output** — example settlement calculation, correspondence
9. **Customization** — how to add new claim types, modify policies, adjust thresholds

---

## Key AO Features Demonstrated

| Feature | How It's Used |
|---|---|
| **Decision contracts** | Fraud detection (clear/suspicious/flagged), supervisor review (approve/deny/rework) |
| **Manual approval gates** | Supervisor review phase — human-in-the-loop for high-value/flagged claims |
| **Command phases** | Document ingestion script runs before agent processing |
| **Multi-agent pipeline** | 6 specialized agents with different models |
| **Multi-model routing** | Haiku (speed) → Sonnet (analysis) → Opus (judgment) → Haiku (output) |
| **Phase routing / rework loops** | Fraud flagged → rework to reassessment; supervisor deny → rework |
| **Output contracts** | Structured JSON for claim data, fraud assessment, settlement |
| **Multiple workflows** | Full processing, quick review, reopen/appeal |
| **Post-success automation** | PR creation and auto-merge on completion |

---

## File Tree (Final)

```
examples/claims-processor/
├── .ao/
│   └── workflows/
│       ├── agents.yaml
│       ├── phases.yaml
│       ├── workflows.yaml
│       └── mcp-servers.yaml
├── data/
│   ├── sample-claims/
│   │   ├── claim-001.json
│   │   ├── claim-002.json
│   │   └── claim-003.json
│   └── policies/
│       ├── policy-auto-standard.json
│       ├── policy-property-premium.json
│       └── policy-health-basic.json
├── scripts/
│   └── ingest.sh
├── templates/
│   ├── approval-letter.md
│   ├── denial-letter.md
│   ├── investigation-notice.md
│   └── request-for-info.md
├── output/              (created at runtime)
├── CLAUDE.md
├── PLAN.md
└── README.md
```
