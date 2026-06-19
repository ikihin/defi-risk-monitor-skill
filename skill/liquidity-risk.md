# Liquidity Risk Assessment

## Core Metrics

### 1. Total Value Locked (TVL)

The baseline measure of pool health. Higher TVL generally means more depth, but concentration matters more than raw size.

| TVL Range | Baseline Assessment |
|-----------|-------------------|
| >$50M | Deep liquidity, institutional grade |
| $10M–$50M | Strong liquidity, moderate slippage for large trades |
| $1M–$10M | Adequate for most retail activity |
| $100K–$1M | Thin liquidity, significant slippage risk |
| <$100K | Extremely thin, any meaningful trade moves price significantly |

### 2. Depth Ratio

**Definition:** Maximum trade size that results in ≤2% slippage, as a percentage of TVL.

```
Depth Ratio = (Max trade at 2% slippage) / TVL × 100
```

| Depth Ratio | Assessment |
|-------------|-----------|
| >10% | Excellent depth |
| 5–10% | Good depth |
| 2–5% | Moderate, watch for large trades |
| <2% | Poor depth, concentrated liquidity |

### 3. LP Concentration (Herfindahl Index)

How concentrated is the liquidity provision?

```typescript
// Fetch LP token holders
const lpHolders = await connection.getTokenLargestAccounts(lpMint);
const totalLP = lpHolders.value.reduce((sum, h) => sum + BigInt(h.amount), 0n);

// Calculate Herfindahl index (sum of squared market shares)
let hhi = 0;
for (const holder of lpHolders.value) {
  const share = Number(BigInt(holder.amount) * 10000n / totalLP) / 10000;
  hhi += share * share;
}
// HHI ranges 0–1. >0.25 = highly concentrated
```

| HHI | Assessment |
|-----|-----------|
| <0.10 | Well distributed |
| 0.10–0.25 | Moderate concentration |
| 0.25–0.50 | High concentration — whale exit risk |
| >0.50 | Critical — single LP controls majority |

### 4. Volume/TVL Ratio

Indicates organic usage vs parked liquidity.

| Ratio (24h) | Assessment |
|-------------|-----------|
| >0.5 | Very high activity (or wash trading — investigate) |
| 0.1–0.5 | Healthy organic volume |
| 0.01–0.1 | Low but present |
| <0.01 | Near-zero activity — dead pool or purely speculative |

## Pool Type Analysis

### Constant Product (x*y=k) — Raydium v1, Orca Standard

**Risk characteristics:**
- Slippage increases quadratically with trade size
- Full-range liquidity = capital inefficient but predictable
- Impermanent loss is a function of price ratio change

**Key checks:**
- Reserve balance ratio (should be near 50/50 in value)
- LP token distribution
- Fee tier relative to volatility

### Concentrated Liquidity (CLMM) — Orca Whirlpools, Raydium CLMM

**Risk characteristics:**
- Liquidity concentrated in ranges — can be zero outside range
- Impermanent loss amplified within range
- Position goes 100% to one asset at range boundaries

**Key checks:**
- Active liquidity at current price (not total TVL)
- Range distribution — is liquidity concentrated in a narrow band?
- Out-of-range positions (dead liquidity that doesn't help depth)
- Tick spacing and fee tier

```typescript
// For Orca Whirlpools — check liquidity at current tick
// Active liquidity matters more than total TVL in CLMM
const whirlpool = await fetcher.getPool(poolAddress);
const currentTick = whirlpool.tickCurrentIndex;
// Fetch tick arrays around current price
// Sum liquidity that spans the current tick
```

### Dynamic Liquidity (DLMM) — Meteora

**Risk characteristics:**
- Bin-based, discrete price points
- Liquidity can be 100% in a single bin
- Highly capital efficient but fragile if poorly distributed

**Key checks:**
- Active bin liquidity
- Distribution across bins near current price
- Single-LP dominance in active bins

## Withdrawal Simulation

Estimate what happens if a large LP removes liquidity:

```
Impact Assessment:
1. Identify top LP holder's position size
2. Calculate pool state after removal:
   - New TVL = Current TVL - LP's share
   - New depth at 2% slippage
   - New effective spread
3. If top LP removal causes >50% depth reduction → HIGH RISK
```

### Scenario Analysis

| Scenario | Risk Level |
|----------|-----------|
| Top LP exits, depth drops <20% | LOW |
| Top LP exits, depth drops 20–50% | MODERATE |
| Top LP exits, depth drops >50% | HIGH |
| Top LP exits, pool becomes unusable | CRITICAL |

## DEX-Specific Data Sources

### Raydium
- Pool accounts: Standard AMM and CLMM pools
- LP mint for tracking liquidity distribution
- OpenBook market for order book depth

### Orca Whirlpools
- Whirlpool account for pool state
- TickArray accounts for liquidity distribution
- Position accounts for individual LP positions

### Meteora DLMM
- LB Pair account for pool configuration
- Bin arrays for liquidity distribution
- Position accounts for LP positions

### Jupiter
- Aggregator routes show cross-DEX depth
- Use Jupiter price API for reference pricing
- Route quality indicates available liquidity paths

## Liquidity Risk Report Format

```
## Liquidity Assessment: [Pool Name]

**Pool:** [Token A] / [Token B] on [DEX]
**Type:** [Constant Product / CLMM / DLMM]
**Risk Level:** [LOW / MODERATE / HIGH / CRITICAL]

### Key Metrics
| Metric | Value | Assessment |
|--------|-------|-----------|
| TVL | $X | [rating] |
| Active Liquidity | $X | [at current price for CLMM] |
| Depth Ratio | X% | [rating] |
| LP Concentration (HHI) | X.XX | [rating] |
| 24h Volume/TVL | X.XX | [rating] |
| Top LP Share | X% | [rating] |

### Withdrawal Simulation
- Top LP removal impact: [X% depth reduction]
- Estimated slippage for $10K trade after removal: [X%]

### Findings
[Specific risks identified]

### Recommendation
[Action items]
```

## Cross-Pool Liquidity

When a token has liquidity across multiple pools:

1. Map all pools containing the token (Raydium, Orca, Meteora, etc.)
2. Sum total available liquidity across all venues
3. Check if Jupiter routes through multiple pools (indicates good aggregated depth)
4. Identify if one pool dominates (single point of failure)

**Diversified liquidity is healthier** — if one pool is exploited or drained, others provide exit paths.
