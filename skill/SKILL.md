# DeFi Risk Monitor — Skill Hub

Route to the appropriate skill file based on the task at hand.

## Routing Table

| Task | Skill File | When to Load |
|------|-----------|--------------|
| Score a protocol's overall risk | [risk-scoring.md](./risk-scoring.md) | User asks for risk score, protocol evaluation, safety check |
| Detect rug-pull patterns | [rug-patterns.md](./rug-patterns.md) | User asks about token safety, scam detection, rug check |
| Assess liquidity risk | [liquidity-risk.md](./liquidity-risk.md) | User asks about pool depth, slippage, LP concentration |
| Monitor authority changes | [authority-monitor.md](./authority-monitor.md) | User asks about upgrade authority, multisig, governance |
| Map cross-protocol risks | [cross-protocol.md](./cross-protocol.md) | User asks about dependencies, contagion, systemic risk |
| Reference data sources | [data-sources.md](./data-sources.md) | Need to fetch on-chain data, API references |
| Format reports | [report-templates.md](./report-templates.md) | Generating final output for user |

## Agent Routing

| Scenario | Agent | Deploy When |
|----------|-------|-------------|
| Full protocol assessment | `risk-analyst` | Comprehensive evaluation needed |
| Token/program safety | `rug-detector` | Quick safety check on specific token |
| Pool/liquidity analysis | `liquidity-monitor` | Evaluating LP positions or pool health |

## Quick Decision Tree

```
User request
├── "Is this token/protocol safe?" → rug-patterns.md + risk-scoring.md
├── "Should I provide liquidity?" → liquidity-risk.md
├── "Can this program be upgraded?" → authority-monitor.md
├── "What depends on protocol X?" → cross-protocol.md
├── "Give me a full risk report" → risk-analyst agent (loads all)
└── "Check this pool" → liquidity-monitor agent
```

## Loading Priority

1. Always load `risk-scoring.md` for any risk-related query (it's the scoring framework)
2. Load specific skill files based on the query type
3. Load `data-sources.md` when you need to fetch on-chain data
4. Load `report-templates.md` only when generating final output
