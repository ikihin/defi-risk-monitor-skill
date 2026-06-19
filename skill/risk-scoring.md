# Risk Scoring Methodology

## Multi-Factor Weighted Model

Score range: 0–100 (higher = safer)

### Factor Weights

| Factor | Weight | Key Indicators |
|--------|--------|---------------|
| Authority Risk | 25% | Upgrade authority type, multisig threshold, timelock duration |
| Token Risk | 20% | Mint authority, freeze authority, top holder concentration |
| Liquidity Risk | 20% | TVL, pool depth ratio, withdrawal capacity |
| Code Risk | 15% | Verified source, audit count, program age, IDL availability |
| Operational Risk | 10% | Team identity, incident history, response time |
| Ecosystem Risk | 10% | Oracle dependencies, composability depth, single points of failure |

### Score Interpretation

| Range | Label | Action |
|-------|-------|--------|
| 0–25 | CRITICAL | Do not interact. Flag to user immediately. |
| 26–50 | HIGH | Extreme caution. Require explicit user acknowledgment. |
| 51–75 | MODERATE | Proceed with active monitoring. Set alerts. |
| 76–100 | LOW | Standard precautions. Periodic review sufficient. |

## Authority Risk (25%)

### Scoring Rubric

| Condition | Score Impact |
|-----------|-------------|
| No upgrade authority (immutable) | +25 |
| Upgrade authority = multisig (3/5+) with timelock (>48h) | +20 |
| Upgrade authority = multisig (2/3+) no timelock | +12 |
| Upgrade authority = single key with timelock | +8 |
| Upgrade authority = single EOA, no timelock | +2 |
| Upgrade authority unknown or unverifiable | 0 |

### How to Check

```typescript
import { Connection, PublicKey } from '@solana/web3.js';

// Fetch program account to check upgrade authority
const programInfo = await connection.getAccountInfo(new PublicKey(programId));
const programData = PublicKey.findProgramAddressSync(
  [programInfo.owner.toBuffer()],
  new PublicKey('BPFLoaderUpgradeab1e11111111111111111111111')
);
const programDataAccount = await connection.getAccountInfo(programData[0]);
// Bytes 13-44 contain the upgrade authority (or null if immutable)
const upgradeAuthority = programDataAccount.data.slice(13, 45);
```

### Multisig Verification

Check if authority is a Squads v4 multisig:
```typescript
// Squads v4 program
const SQUADS_V4 = new PublicKey('SQDS4ep65T869zMMBKyuUq6aD6EgTu8psMjkvj52pCf');

// Derive multisig PDA
const [multisigPda] = PublicKey.findProgramAddressSync(
  [Buffer.from('squad'), createKey.toBuffer(), Buffer.from('multisig')],
  SQUADS_V4
);
const multisigAccount = await connection.getAccountInfo(multisigPda);
// Parse threshold and members from account data
```

## Token Risk (20%)

### Scoring Rubric

| Condition | Score Impact |
|-----------|-------------|
| Mint authority revoked AND freeze authority revoked | +20 |
| Mint authority revoked, freeze authority active | +14 |
| Mint authority active but multisig-controlled | +10 |
| Mint authority = single EOA | +4 |
| Top 10 holders own >80% supply | -5 penalty |
| Top holder owns >50% supply | -10 penalty |
| Token created <7 days ago | -3 penalty |

### How to Check

```typescript
import { getMint } from '@solana/spl-token';

const mintInfo = await getMint(connection, new PublicKey(tokenMint));
const mintAuthorityRevoked = mintInfo.mintAuthority === null;
const freezeAuthorityRevoked = mintInfo.freezeAuthority === null;
const supply = mintInfo.supply;
```

### Token-2022 Extensions Check

```typescript
// Check for dangerous extensions
const extensionsToFlag = [
  'TransferFeeConfig',      // Can extract fees from transfers
  'ConfidentialTransfer',   // Hides amounts (not inherently bad but reduces transparency)
  'TransferHook',           // Can block/redirect transfers
  'PermanentDelegate',      // Can move tokens without owner consent — CRITICAL
  'NonTransferable',        // Soulbound (contextual)
];
```

**PermanentDelegate = automatic CRITICAL flag.** This extension allows a designated authority to transfer or burn any holder's tokens without consent.

## Liquidity Risk (20%)

### Scoring Rubric

| Condition | Score Impact |
|-----------|-------------|
| TVL > $10M with balanced reserves | +20 |
| TVL $1M–$10M, <20% concentration in top LP | +16 |
| TVL $100K–$1M, reasonable depth | +10 |
| TVL < $100K | +4 |
| Single LP holds >50% of pool | -8 penalty |
| 24h volume < 1% of TVL | -3 penalty |

### Key Metrics

- **Depth Ratio**: How much can be withdrawn without >2% slippage
- **Concentration Risk**: Top LP holder % of total liquidity
- **Volume/TVL Ratio**: Indicator of organic activity vs parked liquidity
- **Reserve Balance**: For AMMs, deviation from target ratio

## Code Risk (15%)

### Scoring Rubric

| Condition | Score Impact |
|-----------|-------------|
| Verified source on Solana Explorer + multiple audits | +15 |
| Verified source + 1 audit from reputable firm | +12 |
| Verified source, no audit, program >6 months old | +8 |
| Unverified source but well-known team | +5 |
| Unverified source, unknown team | +2 |
| Closed source, no audit, <30 days old | 0 |

### Verification Steps

1. Check if program is verified on Solana Explorer / Solscan
2. Look for Anchor IDL on-chain (indicates structured, parseable code)
3. Check program deploy date (older = more battle-tested)
4. Search for audit reports (OtterSec, Neodyme, Trail of Bits, Halborn, Sec3)

## Operational Risk (10%)

### Scoring Rubric

| Condition | Score Impact |
|-----------|-------------|
| Doxxed team + >1 year track record + no incidents | +10 |
| Doxxed team + minor incidents properly handled | +7 |
| Pseudonymous team + long track record | +5 |
| Anonymous team, no track record | +2 |
| Previous exploit with poor response | 0 |

## Ecosystem Risk (10%)

### Scoring Rubric

| Condition | Score Impact |
|-----------|-------------|
| No external oracle dependency, self-contained | +10 |
| Uses Pyth/Switchboard with fallback mechanism | +8 |
| Single oracle dependency, no fallback | +5 |
| Depends on other upgradeable protocols | +3 |
| Deep composability stack (>3 protocol layers) | +2 |

## Confidence Level

Every score must include a confidence level:

| Level | Criteria |
|-------|----------|
| HIGH | All 6 factors scored with on-chain verification |
| MEDIUM | 4-5 factors scored, some inferred from public data |
| LOW | <4 factors scored, significant data gaps |

Always report confidence level. A score of 80 with LOW confidence is less useful than a score of 60 with HIGH confidence.

## Aggregation

```
Final Score = Σ (factor_score × weight) + Σ penalties
Clamped to [0, 100]
```

Report each factor individually AND the aggregate. Users need to know which specific dimension drives the risk.
