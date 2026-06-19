# Data Sources Reference

## On-Chain Data (Primary Sources)

### Solana RPC (Standard)

Base URL: User's configured RPC endpoint (Helius, QuickNode, Triton, etc.)

#### Key Methods for Risk Assessment

| Method | Use Case |
|--------|----------|
| `getAccountInfo` | Read program data, authority keys, account state |
| `getProgramAccounts` | Find all accounts owned by a program |
| `getTokenLargestAccounts` | LP concentration, holder distribution |
| `getTokenSupply` | Current supply for dilution analysis |
| `getSignaturesForAddress` | Transaction history, upgrade detection |
| `getParsedTransaction` | Decoded instruction analysis |
| `getMultipleAccounts` | Batch reads for efficiency |

#### Usage Pattern

```typescript
import { Connection, PublicKey } from '@solana/web3.js';

const connection = new Connection(process.env.HELIUS_RPC_URL || 'https://api.mainnet-beta.solana.com');

// Always use confirmed commitment for risk analysis
const config = { commitment: 'confirmed' };
```

### Helius Enhanced API

Provides enriched data beyond standard RPC.

#### DAS (Digital Asset Standard) API

```typescript
// Get token metadata + authorities + extensions
const response = await fetch(HELIUS_RPC_URL, {
  method: 'POST',
  body: JSON.stringify({
    jsonrpc: '2.0',
    id: 1,
    method: 'getAsset',
    params: { id: mintAddress }
  })
});
// Returns: authorities, ownership, supply, compression info, extensions
```

#### Enhanced Transaction History

```typescript
// Parse transactions with human-readable descriptions
const response = await fetch(
  `https://api.helius.xyz/v0/addresses/${address}/transactions?api-key=${API_KEY}`
);
// Returns: enriched transaction data with type labels
```

#### Token Holder Data

```typescript
// Get all holders of a token with balances
const response = await fetch(HELIUS_RPC_URL, {
  method: 'POST',
  body: JSON.stringify({
    jsonrpc: '2.0',
    id: 1,
    method: 'getTokenAccounts',
    params: {
      mint: mintAddress,
      limit: 100,
      // Returns paginated holder list
    }
  })
});
```

### SPL Token Program Data

Direct account parsing for token-level risk:

```typescript
import { getMint, getAccount } from '@solana/spl-token';

// Mint info — authority, supply, decimals
const mint = await getMint(connection, mintAddress);

// Token-2022 extensions
import { getExtensionTypes, getMintLen } from '@solana/spl-token';
// Parse extensions from mint account data
```

### Program Account Analysis

For checking upgrade authority and program state:

```typescript
// BPFLoaderUpgradeable program data layout
const BPF_LOADER = new PublicKey('BPFLoaderUpgradeab1e11111111111111111111111');

// Program account → points to ProgramData account
// ProgramData account → contains upgrade_authority_address
```

## DEX-Specific Data

### Orca Whirlpools

```typescript
// Pool state
const ORCA_WHIRLPOOL_PROGRAM = new PublicKey('whirLbMiicVdio4qvUfM5KAg6Ct8VwpYzGff3uctyCc');

// Key accounts:
// - Whirlpool: pool configuration + current state
// - TickArray: liquidity distribution at specific price ranges
// - Position: individual LP positions
```

### Raydium

```typescript
// AMM v4
const RAYDIUM_AMM = new PublicKey('675kPX9MHTjS2zt1qfr1NYHuzeLXfQM9H24wFSUt1Mp8');

// CLMM
const RAYDIUM_CLMM = new PublicKey('CAMMCzo5YL8w4VFF8KVHr7wifgkn2PkFWZn3A2PGFEM8');

// Key accounts:
// - AmmInfo: pool configuration, reserves, fees
// - PoolState (CLMM): tick data, liquidity, protocol fees
```

### Meteora DLMM

```typescript
const METEORA_DLMM = new PublicKey('LBUZKhRxPF3XUpBCjp4YzTKgLccjZhTSDM9YuVaPwxo');

// Key accounts:
// - LbPair: bin configuration, active bin, fees
// - BinArray: liquidity distribution per bin
// - Position: individual LP positions with bin ranges
```

### Jupiter Aggregator

```typescript
// Price API (for reference pricing)
// GET https://price.jup.ag/v6/price?ids={token_mints}

// Quote API (for depth estimation)
// GET https://quote-api.jup.ag/v6/quote?inputMint=X&outputMint=Y&amount=Z
// Use increasing amounts to estimate depth/slippage curve
```

## Oracle Data

### Pyth Network

```typescript
const PYTH_PROGRAM = new PublicKey('FsJ3A3u2vn5cTVofAjvy6y5kwABJAqYWpe4975bi2epH');

// Price feed accounts contain:
// - Price + confidence interval
// - Exponential moving average price
// - Status (trading, halted, unknown)
// - Last update slot
```

### Switchboard

```typescript
const SWITCHBOARD_V2 = new PublicKey('SW1TCH7qEPTdLsDHRgPuMQjbQxKdH2aBStViMFnt64f');

// Aggregator accounts contain:
// - Latest result + confidence
// - Min/max results from oracle network
// - Update interval configuration
```

## Verification Sources

### Program Verification

| Source | URL Pattern | Data |
|--------|-----------|------|
| Solana Explorer | explorer.solana.com/address/{id} | Verified source, IDL |
| Solscan | solscan.io/account/{id} | Program details, txn history |
| Anchor Registry | anchor.so | On-chain IDL verification |

### Audit Reports

| Firm | Known For |
|------|-----------|
| OtterSec | Major Solana protocols |
| Neodyme | Solana-native security |
| Trail of Bits | Cross-chain expertise |
| Halborn | Comprehensive audits |
| Sec3 (Autocrat) | Automated + manual |
| MadShield | Solana focused |

Check for audit reports on:
- Protocol's documentation/website
- GitHub repositories (usually in `/audits` or `/docs` folder)
- Auditor websites

## Rate Limits & Best Practices

### RPC Call Efficiency

- **Batch requests** with `getMultipleAccounts` instead of individual calls
- **Cache authority data** — upgrade authorities change infrequently
- **Use websockets** for monitoring (subscription vs polling)
- **Respect rate limits** — Helius free tier: 50 req/s, paid: higher

### Fallback Strategy

```
Priority:
1. Helius Enhanced RPC (richest data)
2. Standard Solana RPC (any provider)
3. Public RPC endpoints (rate-limited, last resort)
```

### Data Freshness

| Data Type | Acceptable Age |
|-----------|---------------|
| Token authorities | 1 hour (rarely changes) |
| Pool reserves | Real-time (changes every block) |
| LP distribution | 5 minutes |
| Program upgrade authority | 1 hour |
| Oracle prices | Current slot only |
| Transaction history | Real-time |

## Error Handling

When data sources fail:

1. **RPC timeout** → Retry once with backoff, then report as "data unavailable"
2. **Account not found** → May be closed; flag as "account does not exist"
3. **Parsing error** → Program may have been upgraded; flag as "unknown format"
4. **Rate limited** → Queue and retry; never skip critical checks

Never assume safety from data absence. "Could not verify authority" ≠ "authority is safe."
