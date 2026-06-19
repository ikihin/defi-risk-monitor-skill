# /liquidity-check Command

Assess liquidity depth and withdrawal risk for a pool or token.

## Usage

```
/liquidity-check <target>
```

Where `<target>` is:
- A pool address (specific DEX pool)
- A token mint address (will find all pools)
- A token pair (e.g., "SOL/USDC on Orca")

## Workflow

### Phase 1: Pool Discovery

If target is a token mint:
1. Search for pools on major DEXs:
   - Orca Whirlpools (CLMM)
   - Raydium (AMM v4 + CLMM)
   - Meteora (DLMM)
2. List all pools with TVL
3. Identify primary pool (highest TVL)

If target is a pool address:
1. Determine DEX from pool program owner
2. Fetch pool state directly

### Phase 2: Pool State Analysis

For **Constant Product pools:**
```
1. Fetch pool account → extract reserves (tokenA, tokenB)
2. TVL = reserve_A_value + reserve_B_value
3. Reserve ratio = value_A / value_B (should be ~1.0)
4. Slippage(amount) = amount / (reserve + amount)
```

For **CLMM pools (Orca/Raydium):**
```
1. Fetch pool state → current tick, liquidity
2. Fetch tick arrays around current price
3. Active liquidity = sum of liquidity spanning current tick
4. Estimate depth per tick range
5. Note: total TVL ≠ active depth
```

For **DLMM pools (Meteora):**
```
1. Fetch LB Pair → active bin, bin step
2. Fetch bin arrays → liquidity per bin
3. Active liquidity = liquidity in active bin(s)
4. Distribution shape across bins
```

### Phase 3: LP Concentration

1. Find LP mint address for the pool
2. Fetch largest LP token holders (top 20)
3. Calculate:
   - HHI (Herfindahl-Hirschman Index)
   - Top LP holder percentage
   - Number of significant LPs (>1% each)

### Phase 4: Depth Estimation

Calculate estimated slippage at standard trade sizes:

| Trade Size | Method |
|-----------|--------|
| $1,000 | Direct calculation from reserves/ticks |
| $10,000 | Direct calculation |
| $50,000 | Direct calculation |
| $100,000 | Direct calculation or Jupiter quote |

For aggregated depth (across all pools):
- Use Jupiter quote API with increasing amounts
- This reflects real executable depth including routing

### Phase 5: Withdrawal Simulation

1. Identify top LP holder's share
2. Calculate pool state after top LP removal:
   - New TVL
   - New slippage at $10K
   - Depth reduction percentage
3. Assess impact severity

### Phase 6: Volume Analysis

1. Fetch recent transaction history for the pool
2. Estimate 24h volume (or use DEX APIs if available)
3. Calculate volume/TVL ratio
4. Flag anomalies (suspiciously high = wash trading, near-zero = dead)

### Phase 7: Cross-Pool Summary

If token has multiple pools:
1. Total addressable liquidity across all venues
2. Single-pool dependency check
3. Jupiter routing quality (does it use multiple pools?)

### Phase 8: Report

Generate Liquidity Check Report (see `skill/report-templates.md`).

## Quick Mode

```
[POOL]: $[TVL] | Depth: [ratio]% | Top LP: [%] | $10K slip: ~[%] | [VERDICT]
```

## Error Handling

- No pools found → "No liquidity pools found for this token"
- Pool account closed → "Pool no longer active"
- RPC timeout → Report what was fetched, note incomplete assessment
