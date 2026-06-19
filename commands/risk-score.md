# /risk-score Command

Generate a comprehensive risk scorecard for a Solana protocol, token, or program.

## Usage

```
/risk-score <target>
```

Where `<target>` can be:
- A token mint address (e.g., `EPjFWdd5AufqSSqeM2qN1xzybapC8G4wEGGkZwyTDt1v`)
- A program ID (e.g., `whirLbMiicVdio4qvUfM5KAg6Ct8VwpYzGff3uctyCc`)
- A protocol name (e.g., "Orca", "Marinade", "Jupiter")

## Workflow

### Phase 1: Resolution

1. If target is a name, resolve to program ID(s) and token mint(s)
2. Identify the main program, governance token, and primary pools
3. Confirm target exists on-chain

### Phase 2: Authority Assessment (25% weight)

1. Fetch program account → extract ProgramData address
2. Read ProgramData → get upgrade authority
3. If authority exists:
   - Check if it's a Squads v4 multisig
   - Check if it's an SPL Token multisig
   - Check for timelock (Squads timeLock field)
4. Score according to `skill/risk-scoring.md` authority rubric

### Phase 3: Token Assessment (20% weight)

1. Fetch mint account → check mintAuthority, freezeAuthority
2. If Token-2022: check extensions (flag PermanentDelegate, TransferHook)
3. Get top token holders → calculate concentration
4. Check token age (first transaction on mint account)
5. Score according to token risk rubric

### Phase 4: Liquidity Assessment (20% weight)

1. Find all pools containing the token
2. For each pool: get TVL, LP distribution
3. Calculate aggregate metrics (total liquidity, HHI, depth)
4. Run withdrawal simulation for top LP
5. Score according to liquidity risk rubric

### Phase 5: Code Assessment (15% weight)

1. Check if program source is verified (Solana Explorer, Anchor IDL)
2. Search for audit reports
3. Check program deploy date
4. Score according to code risk rubric

### Phase 6: Operational Assessment (10% weight)

1. Research team (doxxed? track record?)
2. Check for past incidents
3. Score according to operational risk rubric

### Phase 7: Ecosystem Assessment (10% weight)

1. Identify oracle dependencies
2. Map protocol dependencies (CPIs)
3. Check for fallback mechanisms
4. Score according to ecosystem risk rubric

### Phase 8: Synthesis

1. Calculate weighted total score
2. Apply any penalties (concentration, age, etc.)
3. Determine confidence level
4. Generate Full Risk Scorecard report (see `skill/report-templates.md`)
5. Present findings with critical issues first

## Error Handling

- If target cannot be resolved → ask user to provide specific address
- If RPC calls fail twice → stop (Two-Strike Rule) and report what was assessed
- If program is unverified → still assess other factors, note code risk as "unverifiable"

## Example Output

See Full Risk Scorecard template in `skill/report-templates.md`.
