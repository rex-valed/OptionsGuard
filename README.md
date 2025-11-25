# OptionsGuard

Mutual insurance for decentralized options platform users covering smart contract failures in option creation, execution, and settlement.

## Overview

OptionsGuard is a community-governed mutual insurance protocol built on the Stacks blockchain that provides coverage against smart contract failures in decentralized options platforms. Users pool premiums together to create a shared insurance fund, submit claims when failures occur, and vote collectively on claim validity through a decentralized governance mechanism.

## Features

- **Mutual Insurance Pool**: Community-funded insurance pool where premiums are collected and claims are paid from shared resources
- **Flexible Coverage**: Users can purchase coverage up to 100 STX with customizable coverage amounts
- **Three Claim Types**: Coverage for failures in option creation, execution, and settlement processes
- **Decentralized Governance**: Community voting system where insured members vote on claim validity
- **Time-Based Coverage**: Insurance policies are valid for approximately 30 days (4,320 blocks)
- **Transparent Premium Calculation**: Fixed 2% premium rate based on desired coverage amount
- **Threshold-Based Approval**: Claims require 60% approval from at least 5 voters to be processed
- **Real-Time Pool Tracking**: Monitor total pool balance and active policies

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 3.0
- **Epoch**: Latest

### Key Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Coverage Duration | 4,320 blocks | Approximately 30 days |
| Minimum Premium | 1 STX | Minimum premium payment required |
| Maximum Coverage | 100 STX | Maximum coverage amount per policy |
| Premium Rate | 2% | Percentage of coverage amount |
| Approval Threshold | 60% | Percentage of votes needed for claim approval |
| Minimum Voters | 5 | Minimum votes required to process a claim |

### Claim Types

1. **CLAIM_TYPE_CREATION (1)**: Failures during option contract creation
2. **CLAIM_TYPE_EXECUTION (2)**: Failures during option execution
3. **CLAIM_TYPE_SETTLEMENT (3)**: Failures during option settlement

### Claim Status Values

1. **STATUS_PENDING (1)**: Claim submitted and awaiting votes
2. **STATUS_APPROVED (2)**: Claim approved by community vote
3. **STATUS_REJECTED (3)**: Claim rejected by community vote
4. **STATUS_PAID (4)**: Approved claim has been paid out

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for mainnet/testnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd OptionsGuard
```

2. Navigate to the contract directory:
```bash
cd OptionsGuard_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Purchase Insurance Coverage

Purchase 50 STX worth of coverage (requires 1 STX premium):

```clarity
(contract-call? .OptionsGuard purchase-coverage u50000000)
```

The premium is automatically calculated as 2% of the coverage amount (1 STX for 50 STX coverage).

### Submit a Claim

Submit a claim for an execution failure:

```clarity
(contract-call? .OptionsGuard submit-claim
    u2  ;; CLAIM_TYPE_EXECUTION
    u10000000  ;; 10 STX claim amount
    "Option execution failed due to contract error at block 12345")
```

### Vote on a Claim

Vote to approve a claim:

```clarity
(contract-call? .OptionsGuard vote-on-claim
    u1  ;; claim-id
    true)  ;; approve = true, reject = false
```

### Process a Claim

After sufficient votes are collected, process the claim:

```clarity
(contract-call? .OptionsGuard process-claim u1)
```

### Query Functions

Check your coverage status:

```clarity
(contract-call? .OptionsGuard get-coverage-status tx-sender)
```

Get total pool balance:

```clarity
(contract-call? .OptionsGuard get-pool-balance)
```

Check if an address is covered:

```clarity
(contract-call? .OptionsGuard is-covered 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

View claim details:

```clarity
(contract-call? .OptionsGuard get-claim u1)
```

## Contract Functions Documentation

### Public Functions

#### `purchase-coverage`
```clarity
(define-public (purchase-coverage (coverage-amount uint)))
```
Purchases insurance coverage by paying a premium (2% of coverage amount).

**Parameters:**
- `coverage-amount`: Desired coverage amount in microSTX (1-100 STX)

**Returns:** `(ok true)` on success

**Errors:**
- `ERR_INVALID_COVERAGE_AMOUNT`: Coverage amount out of valid range
- `ERR_INVALID_AMOUNT`: Premium below minimum threshold

#### `submit-claim`
```clarity
(define-public (submit-claim (claim-type uint) (amount uint) (description (string-ascii 256))))
```
Submits an insurance claim for a smart contract failure.

**Parameters:**
- `claim-type`: Type of failure (1=creation, 2=execution, 3=settlement)
- `amount`: Claim amount in microSTX (must not exceed coverage)
- `description`: Description of the failure (max 256 characters)

**Returns:** `(ok claim-id)` with the new claim ID

**Errors:**
- `ERR_NOT_INSURED`: Caller doesn't have active coverage
- `ERR_COVERAGE_EXPIRED`: Coverage period has ended
- `ERR_INVALID_CLAIM_TYPE`: Invalid claim type provided
- `ERR_INVALID_AMOUNT`: Claim amount invalid or exceeds coverage

#### `vote-on-claim`
```clarity
(define-public (vote-on-claim (claim-id uint) (approve bool)))
```
Casts a vote on a pending claim. Only insured members can vote.

**Parameters:**
- `claim-id`: ID of the claim to vote on
- `approve`: true to approve, false to reject

**Returns:** `(ok true)` on success

**Errors:**
- `ERR_CLAIM_NOT_FOUND`: Claim ID doesn't exist
- `ERR_NOT_INSURED`: Voter doesn't have active coverage
- `ERR_VOTING_ENDED`: Claim is no longer pending
- `ERR_ALREADY_VOTED`: Voter has already voted on this claim

#### `process-claim`
```clarity
(define-public (process-claim (claim-id uint)))
```
Processes a claim after voting period. Requires minimum 5 votes and 60% approval.

**Parameters:**
- `claim-id`: ID of the claim to process

**Returns:** `(ok true)` if approved, `(ok false)` if rejected

**Errors:**
- `ERR_CLAIM_NOT_FOUND`: Claim ID doesn't exist
- `ERR_CLAIM_ALREADY_PROCESSED`: Claim already processed
- `ERR_VOTING_ENDED`: Insufficient votes to process
- `ERR_INSUFFICIENT_POOL`: Pool lacks funds to pay claim

#### `set-minimum-premium`
```clarity
(define-public (set-minimum-premium (new-minimum uint)))
```
Admin function to adjust the minimum premium requirement.

**Parameters:**
- `new-minimum`: New minimum premium in microSTX

**Authorization:** Contract owner only

#### `set-maximum-coverage`
```clarity
(define-public (set-maximum-coverage (new-maximum uint)))
```
Admin function to adjust the maximum coverage limit.

**Parameters:**
- `new-maximum`: New maximum coverage in microSTX

**Authorization:** Contract owner only

### Read-Only Functions

#### `get-coverage`
```clarity
(define-read-only (get-coverage (user principal)))
```
Returns full coverage details for a user.

#### `get-claim`
```clarity
(define-read-only (get-claim (claim-id uint)))
```
Returns complete claim information including votes.

#### `get-pool-balance`
```clarity
(define-read-only (get-pool-balance))
```
Returns current total pool balance.

#### `get-total-claims`
```clarity
(define-read-only (get-total-claims))
```
Returns total number of claims submitted.

#### `is-covered`
```clarity
(define-read-only (is-covered (user principal)))
```
Checks if a user has active, valid coverage.

#### `get-coverage-status`
```clarity
(define-read-only (get-coverage-status (user principal)))
```
Returns detailed coverage status including blocks remaining.

#### `get-vote`
```clarity
(define-read-only (get-vote (claim-id uint) (voter principal)))
```
Returns vote information for a specific voter on a claim.

#### `get-minimum-premium`
```clarity
(define-read-only (get-minimum-premium))
```
Returns current minimum premium requirement.

#### `get-maximum-coverage`
```clarity
(define-read-only (get-maximum-coverage))
```
Returns current maximum coverage limit.

## Deployment Guide

### Testnet Deployment

1. Configure your Clarinet project:
```bash
clarinet integrate
```

2. Deploy to testnet using Clarinet:
```bash
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Create a mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

5. Verify contract on Stacks Explorer

### Post-Deployment Configuration

After deployment, the contract owner should:

1. Set appropriate minimum premium if different from default (1 STX)
2. Set appropriate maximum coverage if different from default (100 STX)
3. Announce the contract address to potential users
4. Monitor pool balance and claim activities

## Security Notes

### Smart Contract Security

- **Immutable Logic**: Once deployed, contract logic cannot be changed
- **Premium Calculation**: Fixed 2% rate prevents manipulation
- **Authorization Checks**: Owner-only functions are protected with tx-sender validation
- **Reentrancy Protection**: Uses Clarity's built-in safety features
- **Integer Overflow**: Clarity prevents integer overflow automatically

### Governance Security

- **Voting Power**: Only active insurance holders can vote, preventing external manipulation
- **One Vote Per User**: Each user can only vote once per claim
- **Approval Threshold**: Requires 60% approval from minimum 5 voters
- **Time-Limited Coverage**: Prevents indefinite claim periods

### Economic Security

- **Pool Solvency**: Claims cannot exceed available pool balance
- **Coverage Limits**: Maximum coverage capped at 100 STX per policy
- **Premium Requirements**: Minimum premium ensures pool growth
- **Active Coverage Check**: Only active policies can submit claims

### Known Limitations

1. **No Claim Appeal**: Rejected claims cannot be resubmitted or appealed
2. **Fixed Premium Rate**: 2% rate cannot be adjusted without contract upgrade
3. **No Coverage Extension**: Policies must be repurchased after expiration
4. **No Partial Claims**: Cannot submit multiple claims for same coverage period
5. **Voting Period**: No explicit time limit for voting period, requires manual processing

### Best Practices

1. **Regular Monitoring**: Check coverage status before submitting claims
2. **Timely Voting**: Vote on claims promptly to ensure quick resolution
3. **Accurate Descriptions**: Provide detailed claim descriptions for informed voting
4. **Coverage Renewal**: Monitor coverage expiration and renew before it ends
5. **Pool Balance**: Check pool balance before submitting large claims

### Audit Recommendations

Before production use, consider:
- Professional smart contract audit
- Economic model review
- Governance mechanism testing
- Stress testing with multiple concurrent claims
- Pool depletion scenario analysis

## Error Codes Reference

| Code | Error | Description |
|------|-------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller not authorized for this action |
| u101 | ERR_INVALID_AMOUNT | Amount is invalid or out of range |
| u102 | ERR_INSUFFICIENT_POOL | Pool lacks funds to pay claim |
| u103 | ERR_CLAIM_NOT_FOUND | Claim ID does not exist |
| u104 | ERR_CLAIM_ALREADY_PROCESSED | Claim already processed |
| u105 | ERR_INVALID_CLAIM_TYPE | Invalid claim type specified |
| u106 | ERR_NOT_INSURED | User doesn't have active coverage |
| u107 | ERR_COVERAGE_EXPIRED | Coverage period has ended |
| u108 | ERR_ALREADY_VOTED | User already voted on this claim |
| u109 | ERR_VOTING_ENDED | Voting period ended or claim not pending |
| u110 | ERR_INVALID_COVERAGE_AMOUNT | Coverage amount out of valid range |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

This project is provided as-is for educational and development purposes. Review and audit thoroughly before any production use.

## Support

For questions, issues, or contributions:
- Open an issue in the repository
- Review existing documentation
- Check Clarity documentation at [clarity-lang.org](https://clarity-lang.org)

## Disclaimer

This smart contract provides insurance coverage through a mutual pool system. Users should:
- Understand the risks involved in DeFi insurance
- Verify contract code before use
- Not rely solely on this insurance for financial protection
- Conduct independent security audits before production deployment

The contract is provided "as is" without warranties of any kind.
