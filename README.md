# LendingSafe

A decentralized protection pool smart contract for the Stacks blockchain that safeguards lenders and borrowers in decentralized lending markets from smart contract vulnerabilities and liquidation failures.

## Overview

LendingSafe creates a community-driven insurance mechanism where users pool their STX tokens to collectively protect against losses from smart contract exploits, bugs, and liquidation failures in DeFi lending protocols. Members contribute to the pool and can submit claims when they experience covered losses, which are reviewed and approved by trusted validators.

## Features

- **Community Protection Pool**: Collective fund managed by smart contract to cover losses
- **Flexible Contributions**: Members can join with minimum 1 STX and add more funds anytime
- **Claim System**: Structured process for submitting and processing protection claims
- **Validator Network**: Trusted parties review and approve/reject claims
- **Member Withdrawals**: Withdraw contributions when pool is unlocked
- **Pool Management**: Owner can lock/unlock pool during emergencies
- **Transparent Tracking**: Full visibility of contributions, claims, and pool statistics
- **Multi-Validator Support**: Decentralized claim approval process

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Minimum Contribution**: 1,000,000 microSTX (1 STX)
- **Token**: STX (native Stacks token)

### Contract Architecture

The contract maintains three primary data structures:

1. **Member Contributions Map**: Tracks each member's contribution amount, join date, and total claims received
2. **Claims Map**: Records all submitted claims with status, amounts, and timestamps
3. **Validators Map**: Maintains list of authorized validators who can approve claims

### Data Variables

- `total-pool-balance`: Aggregate STX held in the protection pool
- `total-claims-paid`: Cumulative amount paid out for approved claims
- `claim-counter`: Incremental ID for claim tracking
- `pool-locked`: Emergency lock status preventing joins/withdrawals

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js v16 or higher
- Stacks wallet for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/LendingSafe.git
cd LendingSafe
```

2. Install dependencies:
```bash
cd LendingSafe_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

## Usage Examples

### Joining the Protection Pool

Members join by contributing STX to the pool:

```clarity
;; Join with 10 STX (10,000,000 microSTX)
(contract-call? .LendingSafe join-pool u10000000)
```

### Submitting a Claim

Pool members can submit claims for covered losses:

```clarity
;; Submit claim for 5 STX due to liquidation failure
(contract-call? .LendingSafe submit-claim u5000000 "Liquidation failure on Protocol X")
```

### Approving Claims (Validators Only)

Validators review and approve legitimate claims:

```clarity
;; Approve claim with ID 1
(contract-call? .LendingSafe approve-claim u1)
```

### Rejecting Claims (Validators Only)

Validators can reject invalid or fraudulent claims:

```clarity
;; Reject claim with ID 2
(contract-call? .LendingSafe reject-claim u2)
```

### Withdrawing Funds

Members can withdraw their contributions when the pool is unlocked:

```clarity
;; Withdraw 3 STX
(contract-call? .LendingSafe withdraw u3000000)
```

### Querying Pool Information

Read-only functions provide pool statistics:

```clarity
;; Get total pool balance
(contract-call? .LendingSafe get-pool-balance)

;; Get member contribution details
(contract-call? .LendingSafe get-member-contribution 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get comprehensive pool statistics
(contract-call? .LendingSafe get-pool-stats)

;; Get specific claim details
(contract-call? .LendingSafe get-claim u1)
```

## Contract Functions Documentation

### Public Functions

#### `initialize()`
Initializes the contract and sets the deployer as the first validator.
- **Access**: Owner only
- **Returns**: `(ok bool)`

#### `join-pool(amount uint)`
Allows users to join the protection pool by contributing STX.
- **Parameters**:
  - `amount`: Amount in microSTX (minimum 1,000,000)
- **Returns**: `(ok bool)`
- **Errors**:
  - `err-pool-locked`: Pool is currently locked
  - `err-invalid-amount`: Amount below minimum contribution

#### `submit-claim(amount uint, reason string-ascii)`
Submits a protection claim for review.
- **Parameters**:
  - `amount`: Claim amount in microSTX
  - `reason`: Description of the loss (max 256 characters)
- **Returns**: `(ok uint)` - Claim ID
- **Errors**:
  - `err-not-member`: Sender is not a pool member
  - `err-invalid-amount`: Invalid claim amount
  - `err-insufficient-balance`: Pool lacks sufficient funds

#### `approve-claim(claim-id uint)`
Approves and processes a pending claim.
- **Access**: Validators only
- **Parameters**: `claim-id`: ID of claim to approve
- **Returns**: `(ok bool)`
- **Errors**:
  - `err-unauthorized`: Caller is not a validator
  - `err-claim-not-found`: Invalid claim ID
  - `err-claim-already-processed`: Claim already approved/rejected

#### `reject-claim(claim-id uint)`
Rejects a pending claim.
- **Access**: Validators only
- **Parameters**: `claim-id`: ID of claim to reject
- **Returns**: `(ok bool)`
- **Errors**: Same as `approve-claim`

#### `add-validator(validator principal)`
Adds a new validator to the network.
- **Access**: Owner only
- **Parameters**: `validator`: Principal address of new validator
- **Returns**: `(ok bool)`

#### `remove-validator(validator principal)`
Removes a validator from the network.
- **Access**: Owner only
- **Parameters**: `validator`: Principal address to remove
- **Returns**: `(ok bool)`

#### `set-pool-locked(locked bool)`
Locks or unlocks the pool for emergency management.
- **Access**: Owner only
- **Parameters**: `locked`: True to lock, false to unlock
- **Returns**: `(ok bool)`

#### `withdraw(amount uint)`
Withdraws contribution from the pool.
- **Parameters**: `amount`: Amount to withdraw in microSTX
- **Returns**: `(ok bool)`
- **Errors**:
  - `err-pool-locked`: Pool is currently locked
  - `err-not-member`: Caller is not a member
  - `err-insufficient-balance`: Insufficient member balance

### Read-Only Functions

#### `get-member-contribution(member principal)`
Returns member's contribution details.
- **Returns**: Optional record with amount, joined-at, total-claims-received

#### `get-claim(claim-id uint)`
Returns details of a specific claim.
- **Returns**: Optional record with claim information

#### `get-pool-balance()`
Returns current total pool balance.
- **Returns**: `(ok uint)`

#### `get-total-claims-paid()`
Returns cumulative amount paid for all approved claims.
- **Returns**: `(ok uint)`

#### `get-claim-counter()`
Returns total number of claims submitted.
- **Returns**: `(ok uint)`

#### `is-validator(address principal)`
Checks if an address is an authorized validator.
- **Returns**: `bool`

#### `is-pool-locked()`
Returns current pool lock status.
- **Returns**: `(ok bool)`

#### `get-pool-stats()`
Returns comprehensive pool statistics.
- **Returns**: Record with total-balance, total-claims-paid, total-claims, is-locked

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-insufficient-balance | Insufficient balance for operation |
| u102 | err-invalid-amount | Invalid amount specified |
| u103 | err-claim-not-found | Claim ID does not exist |
| u104 | err-claim-already-processed | Claim already approved or rejected |
| u105 | err-unauthorized | Caller lacks required permissions |
| u106 | err-pool-locked | Pool is locked for deposits/withdrawals |
| u107 | err-already-member | User is already a pool member |
| u108 | err-not-member | User is not a pool member |

## Deployment Guide

### Testnet Deployment

1. Configure Clarinet for testnet:
```bash
clarinet integrate
```

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Initialize the contract:
```bash
clarinet contract call LendingSafe initialize --testnet
```

### Mainnet Deployment

1. Review and audit the contract thoroughly
2. Configure mainnet settings in `Clarinet.toml`
3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Initialize and configure validators:
```bash
# Initialize contract
clarinet contract call LendingSafe initialize --mainnet

# Add additional validators
clarinet contract call LendingSafe add-validator <validator-address> --mainnet
```

### Post-Deployment Configuration

1. Add trusted validators using `add-validator`
2. Consider setting up a multi-sig for owner functions
3. Monitor pool activity and claim submissions
4. Establish clear governance procedures for validator decisions

## Security Notes

### Best Practices

- **Validator Selection**: Choose reputable, independent validators with aligned incentives
- **Claim Review**: Validators should thoroughly investigate all claims before approval
- **Pool Lock**: Use pool lock feature only in emergencies (detected exploit, governance vote)
- **Member Due Diligence**: Members should verify covered protocols and claim criteria
- **Regular Audits**: Conduct periodic security audits of the contract and pool operations

### Known Considerations

- **Centralization Risk**: Contract owner has significant control (add/remove validators, lock pool)
- **Validator Collusion**: Multiple validators should be maintained to prevent collusion
- **Capital Requirements**: Pool must maintain sufficient liquidity to cover potential claims
- **Claim Verification**: Validators need off-chain data to verify claims accurately
- **Withdrawal Timing**: Members should be aware pool can be locked during investigations

### Recommended Governance

1. **Multi-Validator Consensus**: Require multiple validator approvals for large claims
2. **Transparent Process**: Document claim approval criteria publicly
3. **Member Voting**: Consider implementing member voting for major decisions
4. **Time Locks**: Add time delays for sensitive operations
5. **Emergency Procedures**: Establish clear protocols for pool locks and emergency responses

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/improvement`)
3. Write tests for new functionality
4. Ensure all tests pass (`npm test`)
5. Submit a pull request with detailed description

## License

This project is licensed under the ISC License.

## Support

For questions, issues, or support:
- Open an issue on GitHub
- Review existing documentation and tests
- Contact the development team

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Special thanks to the Stacks community and DeFi lending protocol developers.
