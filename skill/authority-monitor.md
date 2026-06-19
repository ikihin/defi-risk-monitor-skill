# Authority Monitor

## Why Authority Matters

On Solana, program upgrade authority is the single most powerful key in a protocol's security model. Whoever holds it can:

- Replace program logic entirely (drain all funds)
- Change fee structures
- Modify access controls
- Disable functionality

This makes authority management the #1 factor in protocol risk assessment.

## Authority Types

### Program Upgrade Authority

The key that can deploy new code to a program address.

**States:**
| State | Risk | Description |
|-------|------|-------------|
| Null (immutable) | Lowest | Program can never be changed |
| Multisig + Timelock | Low | Changes require N/M signers + waiting period |
| Multisig (no timelock) | Medium | Changes require N/M signers but execute immediately |
| Single key + Timelock | High | One person controls, but changes are delayed |
| Single EOA | Critical | One person can change instantly |

**Detection:**
```typescript
import { Connection, PublicKey } from '@solana/web3.js';

async function getUpgradeAuthority(connection: Connection, programId: PublicKey) {
  const programAccountInfo = await connection.getAccountInfo(programId);
  
  if (!programAccountInfo) return { error: 'Program not found' };
  
  // BPF Upgradeable Loader programs have a ProgramData account
  // The program account data contains the ProgramData address
  const programDataAddress = new PublicKey(
    programAccountInfo.data.slice(4, 36)
  );
  
  const programDataInfo = await connection.getAccountInfo(programDataAddress);
  if (!programDataInfo) return { error: 'ProgramData not found' };
  
  // ProgramData layout:
  // [0..4] - slot deployed
  // [4..5] - option flag for upgrade authority  
  // [5..37] - upgrade authority pubkey (if flag = 1)
  const hasAuthority = programDataInfo.data[4] === 1;
  
  if (!hasAuthority) {
    return { immutable: true, authority: null };
  }
  
  const authority = new PublicKey(programDataInfo.data.slice(5, 37));
  return { immutable: false, authority: authority.toBase58() };
}
```

### Token Mint Authority

Controls token supply inflation.

**Detection:** See `rug-patterns.md` — Pattern 1.

### Token Freeze Authority

Can freeze any token account.

**Detection:** See `rug-patterns.md` — Pattern 2.

### Pool Authority / Admin Keys

Protocol-specific admin capabilities (pause, set fees, withdraw reserves).

**Varies by protocol** — check program IDL for admin-gated instructions.

## Multisig Verification

### Squads v4 (Most Common on Solana)

```typescript
const SQUADS_V4 = new PublicKey('SQDS4ep65T869zMMBKyuUq6aD6EgTu8psMjkvj52pCf');

async function verifySquadsMultisig(connection: Connection, authority: PublicKey) {
  const accountInfo = await connection.getAccountInfo(authority);
  
  if (!accountInfo) return { isMultisig: false };
  if (!accountInfo.owner.equals(SQUADS_V4)) return { isMultisig: false };
  
  // Parse Squads v4 multisig account
  // Layout: discriminator(8) + createKey(32) + configAuthority(33) + 
  //         threshold(2) + timeLock(4) + transactionIndex(8) + 
  //         staleTransactionIndex(8) + rentCollector(33) + bump(1) + members(...)
  const data = accountInfo.data;
  const threshold = data.readUInt16LE(73);
  const timeLock = data.readUInt32LE(75);
  
  // Count members (each member = 32 bytes pubkey + 1 byte permissions)
  // Members start after the fixed fields
  const membersOffset = 127; // After fixed fields
  const memberSize = 33; // pubkey(32) + permissions(1)
  const remainingData = data.length - membersOffset;
  const memberCount = Math.floor(remainingData / memberSize);
  
  return {
    isMultisig: true,
    program: 'Squads v4',
    threshold,
    memberCount,
    timeLockSeconds: timeLock,
    hasTimelock: timeLock > 0,
  };
}
```

### Legacy Multisig (spl-token multisig)

```typescript
const SPL_TOKEN = new PublicKey('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA');

async function checkSPLMultisig(connection: Connection, authority: PublicKey) {
  const accountInfo = await connection.getAccountInfo(authority);
  if (!accountInfo || !accountInfo.owner.equals(SPL_TOKEN)) {
    return { isMultisig: false };
  }
  // SPL Token Multisig: m(1) + n(1) + is_initialized(1) + signers(11*32)
  const m = accountInfo.data[0]; // threshold
  const n = accountInfo.data[1]; // total signers
  return { isMultisig: true, program: 'SPL Token Multisig', threshold: m, memberCount: n };
}
```

## Timelock Detection

### Common Timelock Patterns

1. **Squads v4 built-in timelock** — Check `timeLock` field on multisig account
2. **Custom timelock programs** — Look for two-step upgrade pattern:
   - Transaction 1: Queue upgrade (stores new buffer + execution timestamp)
   - Transaction 2: Execute upgrade (only works after delay)

### Evaluating Timelock Duration

| Duration | Assessment |
|----------|-----------|
| >7 days | Excellent — community has time to review and exit |
| 48h–7 days | Good — enough for informed users to react |
| 24–48h | Minimal — tight window for response |
| <24h | Insufficient — effectively instant for most users |
| None | No protection — changes execute immediately |

## Monitoring Approach

### What to Watch

1. **Upgrade authority transfers** — Authority moving to a new key
2. **Program upgrades** — New code deployed
3. **Multisig member changes** — Signers added/removed
4. **Threshold changes** — M-of-N configuration modified
5. **Timelock modifications** — Delay period changed

### Transaction Pattern for Upgrade

When monitoring for program upgrades, look for transactions that:
- Invoke BPFLoaderUpgradeable (BPFLoaderUpgradeab1e11111111111111111111111)
- Use the `Upgrade` instruction
- Target the program's ProgramData account

```typescript
// Monitor recent transactions to the program
const sigs = await connection.getSignaturesForAddress(programId, { limit: 50 });

for (const sig of sigs) {
  const tx = await connection.getParsedTransaction(sig.signature);
  const instructions = tx?.transaction.message.instructions || [];
  
  for (const ix of instructions) {
    if ('parsed' in ix && ix.program === 'bpf-upgradeable-loader') {
      if (ix.parsed.type === 'upgrade') {
        // Program was upgraded!
        alert({
          type: 'PROGRAM_UPGRADE',
          program: programId.toBase58(),
          slot: tx.slot,
          signature: sig.signature,
          authority: ix.parsed.info.authority,
        });
      }
    }
  }
}
```

## Authority Assessment Report Format

```
## Authority Assessment: [Protocol Name]

### Program: [Program ID]
| Property | Value | Risk |
|----------|-------|------|
| Upgrade Authority | [address / IMMUTABLE] | [LOW/MED/HIGH/CRIT] |
| Authority Type | [Multisig/EOA/Governance] | — |
| Multisig Config | [M/N] or N/A | — |
| Timelock | [duration] or NONE | [assessment] |
| Last Upgrade | [date] or NEVER | — |

### Token: [Mint Address]
| Property | Value | Risk |
|----------|-------|------|
| Mint Authority | [address / REVOKED] | [assessment] |
| Freeze Authority | [address / REVOKED] | [assessment] |

### Governance Structure
[Description of how decisions are made — DAO, multisig, single entity]

### Recommendation
[Risk-adjusted advice]
```

## Known Good Patterns

For reference, well-secured Solana protocols typically have:

- **Marinade Finance** — DAO governance with timelock
- **Jupiter** — Multisig with community oversight
- **Drift Protocol** — Squads multisig with timelock
- **Orca** — Multisig with documented signers

These serve as benchmarks for what "good" looks like.
