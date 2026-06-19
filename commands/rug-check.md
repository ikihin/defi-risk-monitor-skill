# /rug-check Command

Run rug-pull pattern detection on a token or program.

## Usage

```
/rug-check <target>
```

Where `<target>` is:
- A token mint address
- A program ID
- A token name/ticker (will attempt resolution)

## Workflow

### Phase 1: Resolution

1. Resolve target to mint address
2. Determine token program (SPL Token vs Token-2022)
3. Find associated pools and programs

### Phase 2: Authority Scan

1. **Mint Authority Check**
   ```
   getMint(connection, mintAddress)
   → mintAuthority === null ? SAFE : CHECK_FURTHER
   ```
2. **Freeze Authority Check**
   ```
   → freezeAuthority === null ? SAFE : FLAG
   ```
3. **Program Upgrade Authority** (if token has an associated program)
   ```
   → Read ProgramData account
   → upgradeAuthority === null ? IMMUTABLE : CHECK_MULTISIG
   ```

### Phase 3: Extension Scan (Token-2022 only)

Check for dangerous extensions:
- `PermanentDelegate` → **CRITICAL** (can steal any holder's tokens)
- `TransferHook` → **HIGH** if hook program is upgradeable
- `TransferFeeConfig` → **MEDIUM** (can extract value from transfers)
- `ConfidentialTransfer` → **LOW** (reduces transparency)
- `NonTransferable` → **INFO** (soulbound, contextual)

### Phase 4: Distribution Analysis

1. Fetch top 20 token holders
2. Calculate:
   - Top 10 concentration percentage
   - Top holder percentage
   - Whether creator still holds significant supply
3. Flag if top 10 > 80% or top 1 > 50%

### Phase 5: Liquidity Lock Check

1. Find LP tokens for the token's primary pool
2. Check LP mint's largest holders
3. Verify if LP tokens are:
   - Burned (sent to null address) → SAFE
   - Locked in timelock program → SAFE (check expiry)
   - Held by creator wallet → FLAG
   - Unknown wallet → INVESTIGATE

### Phase 6: Timeline Analysis

1. Check token creation date
2. Check when liquidity was first added
3. Check if program was recently upgraded
4. Flag suspicious timing patterns:
   - Token created + LP added + upgrade all within same day

### Phase 7: Verdict

Apply pattern matching from `skill/rug-patterns.md`:
- Any single CRITICAL pattern → **CRITICAL** verdict
- Multiple HIGH patterns → **HIGH RISK** verdict
- Only MEDIUM/LOW patterns → **CAUTION** verdict
- No patterns detected → **SAFE** (with caveats)

### Phase 8: Report

Generate Rug-Pull Check Report (see `skill/report-templates.md`).

## Quick Mode

If user just wants a fast yes/no:
```
[TOKEN]: [VERDICT] | Mint: [revoked/active] | Freeze: [revoked/active] | Top10: [%] | LP: [status]
```

## Error Handling

- Cannot resolve token → ask for mint address
- Mint account not found → "Token does not exist on-chain"
- Data fetch fails → report what was checked, flag gaps
