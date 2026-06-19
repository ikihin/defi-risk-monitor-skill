# DeFi Risk Monitor Skill

A production-ready Claude Code skill that turns any coding agent into a DeFi risk analyst for Solana. Monitor protocol health, detect rug-pull patterns, assess liquidity risks, and score on-chain safety — all from your terminal.

## The Problem

Solana builders constantly interact with DeFi protocols — integrating swaps, providing liquidity, building on top of lending markets. But there's no systematic way to:

- **Score protocol risk** before integrating or deploying capital
- **Detect rug-pull patterns** (authority keys, mint authority, freeze authority, upgradeable programs)
- **Monitor liquidity health** of pools you depend on
- **Track upgrade authority changes** that could signal malicious upgrades
- **Assess cross-protocol contagion** when one protocol fails

Existing tools focus on token-level safety or code auditing. Nobody provides a real-time, protocol-level risk monitoring skill for the agent workflow.

## What It Does

### Core Capabilities

| Capability | Description |
|-----------|-------------|
| **Protocol Risk Score** | Multi-factor risk scoring (0-100) for any Solana DeFi protocol |
| **Rug-Pull Detection** | Pattern analysis: mint/freeze authority, upgrade authority, suspicious token distribution |
| **Liquidity Risk Assessment** | Pool depth analysis, concentration risk, withdrawal simulation |
| **Authority Monitor** | Track program upgrade authority, multisig changes, governance transitions |
| **Cross-Protocol Risk Map** | Dependency graph and contagion risk between integrated protocols |
| **Position Risk Alert** | Real-time risk assessment for active DeFi positions |

### Specialized Agents

- **risk-analyst** — Senior DeFi risk analyst for comprehensive protocol assessment
- **rug-detector** — Forensic investigator for scam/rug pattern detection
- **liquidity-monitor** — Liquidity depth and concentration risk specialist

### Commands

- `/risk-score` — Generate a full risk scorecard for a protocol or token
- `/rug-check` — Run rug-pull pattern detection on a token/program
- `/liquidity-check` — Assess liquidity depth and withdrawal risk for a pool

## Installation

### Quick Install

```bash
curl -fsSL https://raw.githubusercontent.com/ikihin/defi-risk-monitor-skill/main/install.sh | bash
```

### Manual Install

```bash
git clone https://github.com/ikihin/defi-risk-monitor-skill.git
cd defi-risk-monitor-skill
./install.sh
```

### As a Submodule (for Solana AI Kit)

```bash
cd your-project/.claude/skills/ext/
git submodule add https://github.com/ikihin/defi-risk-monitor-skill.git defi-risk-monitor
```

## Structure

```
defi-risk-monitor-skill/
├── CLAUDE.md              # Main skill configuration
├── README.md              # This file
├── LICENSE                # MIT
├── install.sh             # Automated installer
├── agents/                # Specialized agent personas
│   ├── risk-analyst.md
│   ├── rug-detector.md
│   └── liquidity-monitor.md
├── commands/              # Workflow commands
│   ├── risk-score.md
│   ├── rug-check.md
│   └── liquidity-check.md
├── rules/                 # Analysis constraints
│   └── risk-rules.md
└── skill/                 # Core knowledge (progressive loading)
    ├── SKILL.md           # Hub router
    ├── risk-scoring.md    # Risk scoring methodology
    ├── rug-patterns.md    # Rug-pull detection patterns
    ├── liquidity-risk.md  # Liquidity risk assessment
    ├── authority-monitor.md # Program authority tracking
    ├── cross-protocol.md  # Cross-protocol contagion
    ├── data-sources.md    # On-chain data APIs
    └── report-templates.md # Output templates
```

## Risk Scoring Methodology

The skill uses a multi-factor weighted scoring model:

| Factor | Weight | What It Measures |
|--------|--------|-----------------|
| Authority Risk | 25% | Upgrade authority, multisig, timelock |
| Token Risk | 20% | Mint/freeze authority, supply distribution |
| Liquidity Risk | 20% | Pool depth, concentration, withdrawal capacity |
| Code Risk | 15% | Verified source, audit status, program age |
| Operational Risk | 10% | Team doxxing, track record, incident history |
| Ecosystem Risk | 10% | Dependencies, oracle reliance, composability |

**Score Ranges:**
- 0-25: Critical risk — avoid interaction
- 26-50: High risk — extreme caution required
- 51-75: Moderate risk — proceed with monitoring
- 76-100: Low risk — standard precautions apply

## Data Sources

- **Helius DAS API** — Token metadata, ownership, program accounts
- **Solana RPC** — Account data, transaction history, program state
- **Anchor IDL** — Program interface analysis
- **On-chain metadata** — Authority keys, multisig configurations
- **DEX data** — Pool reserves, LP token distribution, volume

## Requirements

- Claude Code CLI
- Solana RPC endpoint (Helius recommended for enhanced APIs)
- Optional: Helius API key for enhanced token metadata

## License

MIT — see [LICENSE](./LICENSE)

## Credits

Built for the [Solana AI Kit](https://github.com/solanabr/solana-ai-kit) ecosystem.
