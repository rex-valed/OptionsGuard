# OptionsGuard Smart Contract

## Overview
OptionsGuard is a mutual insurance smart contract for decentralized options platform users on the Stacks blockchain. It provides coverage for smart contract failures during option creation, execution, and settlement.

## Key Features

### 1. Insurance Coverage System
- Users purchase coverage by paying a premium (2% of coverage amount)
- Coverage is time-limited (approximately 30 days / 4,320 blocks)
- Minimum premium: 1 STX
- Maximum coverage: 100 STX
- Coverage tracks: amount, premium paid, start/end blocks, and active status

### 2. Claim Types
The contract covers three types of smart contract failures:
- **CLAIM_TYPE_CREATION (1)**: Failures during option creation
- **CLAIM_TYPE_EXECUTION (2)**: Failures during option execution
- **CLAIM_TYPE_SETTLEMENT (3)**: Failures during option settlement

### 3. Community Governance
- Claims are voted on by other insured users (one vote per policy holder)
- Minimum 5 voters required for claim processing
- 60% approval threshold for claim acceptance
- Prevents double voting and voting after claim is processed

### 4. Claim Lifecycle
1. **Submit Claim**: User submits claim with type, amount, and description
2. **Community Voting**: Insured users vote to approve or reject
3. **Process Claim**: After sufficient votes, claim is automatically approved/rejected
4. **Payout**: Approved claims receive STX from the insurance pool

### 5. Pool Management
- Premiums collected go into a shared insurance pool
- Pool balance tracked transparently on-chain
- Payouts deducted from pool balance
- Admin controls for adjusting minimum/maximum parameters

## Public Functions

### For Users
- `purchase-coverage(coverage-amount)` - Buy insurance coverage
- `submit-claim(claim-type, amount, description)` - File a claim
- `vote-on-claim(claim-id, approve)` - Vote on pending claims
- `process-claim(claim-id)` - Process a claim after voting

### For Admin
- `set-minimum-premium(new-minimum)` - Adjust minimum premium
- `set-maximum-coverage(new-maximum)` - Adjust maximum coverage

## Read-Only Functions
- `get-coverage(user)` - Get user's coverage details
- `get-claim(claim-id)` - Get claim details
- `get-pool-balance()` - Get total pool balance
- `get-total-claims()` - Get number of claims submitted
- `is-covered(user)` - Check if user has active coverage
- `get-vote(claim-id, voter)` - Get a voter's vote on a claim
- `get-coverage-status(user)` - Get detailed coverage status
- `get-minimum-premium()` - Get minimum premium requirement
- `get-maximum-coverage()` - Get maximum coverage allowed

## Error Codes
- `ERR_UNAUTHORIZED (100)` - Unauthorized access
- `ERR_INVALID_AMOUNT (101)` - Invalid amount provided
- `ERR_INSUFFICIENT_POOL (102)` - Pool has insufficient funds
- `ERR_CLAIM_NOT_FOUND (103)` - Claim does not exist
- `ERR_CLAIM_ALREADY_PROCESSED (104)` - Claim already processed
- `ERR_INVALID_CLAIM_TYPE (105)` - Invalid claim type
- `ERR_NOT_INSURED (106)` - User doesn't have coverage
- `ERR_COVERAGE_EXPIRED (107)` - Coverage has expired
- `ERR_ALREADY_VOTED (108)` - User already voted on claim
- `ERR_VOTING_ENDED (109)` - Voting period ended
- `ERR_INVALID_COVERAGE_AMOUNT (110)` - Coverage amount invalid

## Security Features
- Authorization checks for admin functions
- Coverage expiration validation
- Pool balance verification before payouts
- Double-voting prevention
- Active coverage requirement for voting
- Claim amount capped at coverage amount

## Usage Example

```clarity
;; User purchases 10 STX coverage (pays 0.2 STX premium)
(contract-call? .OptionsGuard purchase-coverage u10000000)

;; User submits a claim for 5 STX due to execution failure
(contract-call? .OptionsGuard submit-claim u2 u5000000 "Options execution failed due to contract bug")

;; Other users vote on the claim
(contract-call? .OptionsGuard vote-on-claim u1 true)

;; After sufficient votes, process the claim
(contract-call? .OptionsGuard process-claim u1)
```

## Compilation Status
✅ Contract compiles successfully with Clarinet
⚠️ Minor warnings about unchecked data (acceptable given validation logic)

## Next Steps
1. Write comprehensive unit tests
2. Test all claim scenarios
3. Test governance voting mechanism
4. Deploy to testnet for integration testing
5. Security audit before mainnet deployment
