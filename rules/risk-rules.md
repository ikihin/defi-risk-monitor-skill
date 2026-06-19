# Risk Analysis Rules

## Hard Rules (Never Violate)

1. **Never claim "safe"** — Use "low risk" with specific conditions stated
2. **Never omit CRITICAL findings** — They must appear first in any output
3. **Never assume from absence** — "Cannot verify" ≠ "verified safe"
4. **Never trust cached data for authorities** — Always verify on-chain state
5. **Never continue with incomplete data** — Two-Strike Rule applies
6. **Never provide financial advice** — State risks and let user decide

## Scoring Rules

- Apply the scoring model consistently — do not adjust weights per-assessment
- Every score requires a confidence level (HIGH/MEDIUM/LOW)
- Penalties are additive and can push score below factor minimums
- Factor scores cannot exceed their maximum (authority max = 25, etc.)
- Zero is a valid score — do not avoid it when warranted

## Evidence Rules

- Every finding must link to on-chain evidence (address or tx signature)
- Distinguish between verified facts and inferences
- State data freshness (slot number or timestamp of last verification)
- If using third-party data (explorer, API), note the source

## Reporting Rules

- Critical findings first, always
- Use the templates from `skill/report-templates.md`
- Include Key Addresses section in every full report
- End with a clear, actionable recommendation
- For quick checks, use the compact format — don't force a full report

## Context Rules

- Mint authority on a stablecoin/wrapped token = expected, not a red flag
- Freeze authority on a regulated token = possible compliance, note context
- Upgrade authority on young protocol = normal if timelocked
- High concentration in early-stage token with published vesting = context-dependent
- Always ask: "Is there a legitimate reason for this?" before flagging
