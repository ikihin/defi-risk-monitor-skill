# Rug-Pull Detection Patterns

## Pattern Taxonomy

Rug-pull patterns on Solana fall into these categories:

1. **Token-Level Rugs** — Exploiting mint/freeze/delegate authority
2. **Liquidity Rugs** — Removing LP without warning
3. **Program Rugs** — Malicious upgrades via upgrade authority
4. **Social Rugs** — Abandonment after capital extraction

## Critical Red Flags (Automatic CRITICAL Rating)

Any single one of these = score the token/protocol as CRITICAL risk:

| Pattern | Detection Method |
|---------|-----------------|
| PermanentDelegate extension active | Check Token-2022 extensions on mint account |
| Mint authority active + single EOA + token <30 days | getMint() + account age check |
| >90% supply held by <3 wallets | getTokenLargestAccounts() |
| Program upgraded within last 24h + liquidity added same day | getSignaturesForAddress() timeline |
| LP tokens not locked or burned | Check LP mint authority + largest LP holders |

## Token-Level Rug Patterns

### Pattern 1: Unlimited Minting

**Indicators:**
- Mint authority is NOT null
- Mint authority is a single EOA (not multisig)
- Current supply significantly lower than max supply (or no max)

**Detection:**
```typescript
const mintInfo = await getMint(connection, mintAddress);

if (mintInfo.mintAuthority !== null) {
  // Check if authority is multisig
  const authorityInfo = await connection.getAccountInfo(mintInfo.mintAuthority);
  if (authorityInfo.owner.equals(SystemProgram.programId)) {
    // Single EOA — flag as HIGH RISK
    flag('MINT_AUTHORITY_EOA', mintInfo.mintAuthority.toBase58());
  }
}
```

**Risk:** Authority can inflate supply at any time, diluting holders to zero.

### Pattern 2: Freeze Authority Active

**Indicators:**
- Freeze authority is NOT null
- Combined with: anonymous team OR token age <30 days

**Detection:**
```typescript
if (mintInfo.freezeAuthority !== null) {
  flag('FREEZE_AUTHORITY_ACTIVE', mintInfo.freezeAuthority.toBase58());
}
```

**Risk:** Authority can freeze any account's tokens, preventing sells.

### Pattern 3: PermanentDelegate (Token-2022)

**Indicators:**
- Token uses Token-2022 program (TokenzQdBNbLqP5VEhdkAS6EPFLC1PHnBqCXEpPxuEb)
- PermanentDelegate extension is initialized

**Risk:** The delegate can transfer OR burn any holder's tokens at any time without consent. This is the most dangerous Token-2022 extension.

### Pattern 4: TransferHook Manipulation

**Indicators:**
- TransferHook extension active
- Hook program is upgradeable
- Hook program not verified/audited

**Risk:** Hook can be upgraded to block transfers (preventing sells) or redirect tokens.

### Pattern 5: Supply Concentration

**Indicators:**
- Top 10 accounts hold >80% of circulating supply
- Creator wallet holds >50%
- Large unlocked allocations with no vesting

**Detection:**
```typescript
const largestAccounts = await connection.getTokenLargestAccounts(mintAddress);
const totalSupply = mintInfo.supply;

let top10Pct = 0n;
for (const account of largestAccounts.value.slice(0, 10)) {
  top10Pct += account.amount;
}
const concentration = Number(top10Pct * 100n / totalSupply);

if (concentration > 80) {
  flag('HIGH_CONCENTRATION', `Top 10 hold ${concentration}%`);
}
```

## Liquidity Rug Patterns

### Pattern 6: Unlocked LP Tokens

**Indicators:**
- LP tokens held by creator wallet (not burned, not locked in timelock)
- No LP lock visible on-chain

**Detection approach:**
1. Find the pool's LP mint address
2. Get largest LP token holders
3. Check if they match the token creator
4. Verify no timelock program holds the LP tokens

**Common LP lock programs to check:**
- Streamflow: `strmRqUCoQUgGUFGeBe725jXg5CFUL4fGhipfBSUQkB4`
- Bonfida Vesting: `CChTq6PthWU82YZkbKTv5PCqEBaFY1ALkaAg6gQwbpwi`

### Pattern 7: Liquidity < Market Cap Ratio

**Indicators:**
- Market cap (supply × price) exceeds liquidity by >20x
- Means <5% of holders can exit at current price

**Risk:** Even without a deliberate rug, insufficient liquidity means most holders cannot exit.

### Pattern 8: Single-Pool Dependency

**Indicators:**
- Token only has liquidity in one pool
- Pool is on a single DEX
- No alternative exit paths

## Program Rug Patterns

### Pattern 9: Recent Program Upgrade

**Indicators:**
- Program was upgraded in the last 7 days
- Especially suspicious if: after liquidity was added, before a major unlock

**Detection:**
```typescript
const signatures = await connection.getSignaturesForAddress(
  new PublicKey(programId),
  { limit: 20 }
);
// Look for BPFLoaderUpgradeable deploy/upgrade instructions
// Check timestamp relative to liquidity events
```

### Pattern 10: Upgrade Authority Without Timelock

**Indicators:**
- Program has upgrade authority set
- Authority is not behind a timelock
- No governance mechanism visible

**Risk:** Program can be upgraded instantly to drain funds, change swap logic, or lock user tokens.

## Social Rug Indicators

### Pattern 11: Abandoned Project Signals

**Indicators:**
- No on-chain activity from team wallets in >30 days
- Social media accounts inactive
- Discord/Telegram shut down
- Documentation removed

### Pattern 12: Copy-Paste Token

**Indicators:**
- Token metadata identical or near-identical to established token
- Program is a known fork with minimal changes
- Website is a template with swapped names

## Risk Assessment Output

When reporting rug-pull findings, structure as:

```
## Rug-Pull Assessment: [Token/Protocol Name]

**Verdict:** [SAFE / CAUTION / HIGH RISK / CRITICAL]
**Confidence:** [HIGH / MEDIUM / LOW]

### Findings

| # | Pattern | Severity | Evidence |
|---|---------|----------|----------|
| 1 | [pattern name] | [CRITICAL/HIGH/MEDIUM/LOW] | [on-chain link] |

### Key Addresses
- Mint: [address]
- Mint Authority: [address or REVOKED]
- Freeze Authority: [address or REVOKED]
- Upgrade Authority: [address or IMMUTABLE]
- Top Holder: [address] ([%] of supply)

### Recommendation
[Actionable next step for the user]
```

## False Positive Awareness

Not every red flag is a rug. Context matters:

- **Mint authority active** on a stablecoin is expected (minting on deposit)
- **Freeze authority** on a regulated security token may be compliance requirement
- **Upgrade authority** on a protocol in active development is normal (check for timelock)
- **High concentration** in early-stage project with published vesting schedule is acceptable

Always check if there's a legitimate reason before flagging. Report the finding but note the context.
