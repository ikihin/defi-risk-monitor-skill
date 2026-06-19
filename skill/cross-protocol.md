# Cross-Protocol Risk & Contagion

## Why Cross-Protocol Risk Matters

Solana DeFi is highly composable. A single transaction can:
- Swap on Jupiter → which routes through Orca and Raydium
- Deposit into Kamino → which manages positions on Orca Whirlpools
- Borrow on MarginFi → which uses Pyth oracles for pricing

When one layer fails, everything built on top is affected. Understanding the dependency graph is essential for risk assessment.

## Dependency Graph Analysis

### Layer Model

```
Layer 4: Aggregators & Frontends
         (Jupiter, Birdeye, Step Finance)
              ↓
Layer 3: Strategy Protocols
         (Kamino, Tulip, Francium)
              ↓
Layer 2: Core DeFi Primitives
         (Orca, Raydium, Drift, MarginFi, Solend)
              ↓
Layer 1: Infrastructure
         (Pyth, Switchboard, SPL Token, Token-2022)
              ↓
Layer 0: Solana Runtime
         (BPF Loader, System Program, Rent)
```

**Risk flows downward:** A failure at Layer 1 affects all layers above. A failure at Layer 3 is contained to its users.

### Mapping Dependencies

For any protocol, identify:

1. **Oracle dependencies** — Which price feeds does it consume?
2. **Liquidity dependencies** — Where does it source/route liquidity?
3. **Collateral dependencies** — What tokens does it accept as collateral?
4. **Program dependencies** — Which CPIs does it make?
5. **Governance dependencies** — Are any parameters controlled externally?

## Oracle Risk

### Single Oracle Failure

**Scenario:** Protocol uses only Pyth for pricing. Pyth feed goes stale or reports wrong price.

**Impact:**
- Lending protocols: Incorrect liquidations or failure to liquidate
- DEXs: Arbitrage opportunities at protocol's expense
- Vaults: Incorrect NAV calculations

**Mitigation indicators:**
- Multiple oracle sources with fallback logic
- Staleness checks (reject prices older than N seconds)
- Deviation checks (reject prices that differ >X% from TWAP)
- Circuit breakers (pause protocol if oracle behaves erratically)

### Oracle Assessment

```
For each oracle dependency:
1. Which oracle provider? (Pyth, Switchboard, custom)
2. Is there a fallback oracle?
3. What's the staleness threshold?
4. What happens when the oracle fails? (Pause? Use last price? Revert?)
5. Can the oracle be manipulated via flash loans?
```

## Contagion Scenarios

### Scenario 1: Stablecoin Depeg

**Trigger:** Major stablecoin (USDC, USDT) loses peg temporarily or permanently.

**Impact chain:**
1. Lending protocols: Collateral value drops, cascading liquidations
2. AMM pools: Arbitrageurs drain the "good" side of pools
3. Yield vaults: NAV drops, potential bank run
4. Derivatives: Funding rates spike, position liquidations

**Assessment checklist:**
- What % of protocol's TVL is in a single stablecoin?
- Does the protocol treat stablecoins as $1.00 (hardcoded) or use oracle?
- Can governance pause the protocol during depeg?
- Is there bad debt socialization mechanism?

### Scenario 2: Major Protocol Exploit

**Trigger:** Core DeFi primitive (e.g., major lending protocol) is exploited.

**Impact chain:**
1. Direct: Protocol's users lose funds
2. Indirect: Tokens built on protocol's receipts (deposit tokens) become worthless
3. Systemic: Protocols that accepted those receipt tokens as collateral face bad debt
4. Contagion: Panic withdrawals across unaffected protocols (bank run)

**Assessment checklist:**
- Which protocols accept this protocol's receipt tokens?
- What's the maximum exposure (debt ceiling, collateral cap)?
- Are there isolation pools or cross-collateral?
- How quickly can governance respond (timelock)?

### Scenario 3: Oracle Manipulation

**Trigger:** Low-liquidity oracle feed is manipulated via flash loan or market manipulation.

**Impact chain:**
1. Attacker borrows/lends at manipulated price
2. Protocol accrues bad debt
3. Other users' collateral may be incorrectly liquidated
4. Protocol token value drops → further liquidation cascades

### Scenario 4: Liquidity Cascade

**Trigger:** Large holder exits a position, dropping pool liquidity significantly.

**Impact chain:**
1. Slippage increases for all trades in that pool
2. Arbitrage routes shift, may leave tokens temporarily illiquid
3. Protocols using that pool for swaps see higher execution costs
4. Stop-losses and liquidations execute at worse prices → cascade

## Dependency Mapping Approach

### Step 1: Identify Direct Dependencies

For the target protocol, find:
```
1. CPI targets — which programs does it call?
   → Check IDL or decompiled instructions
2. Account inputs — which external accounts does it read?
   → Oracle accounts, pool state accounts, token accounts
3. Token dependencies — which tokens does it interact with?
   → Collateral tokens, LP tokens, receipt tokens
```

### Step 2: Assess Dependency Criticality

For each dependency:

| Question | High Criticality Answer |
|----------|----------------------|
| Can the protocol function if this dependency fails? | No |
| Is there a fallback mechanism? | No |
| Does this dependency have its own risk factors? | Yes |
| Is the dependency upgradeable? | Yes |
| How quickly can the team respond to dependency failure? | Slowly (>24h) |

### Step 3: Calculate Compound Risk

```
Protocol Risk = Own Risk × Π(1 + Dependency Risk × Criticality Weight)
```

A protocol that scores 80/100 individually but depends critically on a protocol scoring 40/100 has an effective risk much lower than 80.

## Common Solana DeFi Dependencies

| Protocol Type | Typically Depends On |
|--------------|---------------------|
| Lending (MarginFi, Kamino Lend) | Pyth/Switchboard oracles, SPL Token |
| DEX (Orca, Raydium) | SPL Token, OpenBook (optional) |
| Yield Vault (Kamino, Tulip) | Underlying DEX pools, oracles |
| Perps (Drift, Zeta) | Pyth oracle, keeper network |
| LST (Marinade, Jito) | Stake program, validator set |
| Aggregator (Jupiter) | All DEXs (routes through them) |

## Cross-Protocol Risk Report Format

```
## Cross-Protocol Risk Map: [Protocol Name]

### Dependency Graph
[Text representation of dependency tree]

### Critical Dependencies
| Dependency | Type | Criticality | Their Risk Score | Fallback? |
|-----------|------|-------------|-----------------|-----------|
| [name] | [oracle/liquidity/collateral] | [HIGH/MED/LOW] | [score] | [yes/no] |

### Contagion Scenarios
| Scenario | Probability | Impact | Mitigation |
|----------|------------|--------|-----------|
| [scenario] | [L/M/H] | [description] | [existing mitigation] |

### Compound Risk Assessment
- Individual protocol score: [X/100]
- Dependency-adjusted score: [Y/100]
- Primary risk driver: [which dependency contributes most risk]

### Recommendation
[How to manage cross-protocol exposure]
```
