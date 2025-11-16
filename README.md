
A blockchain-based smart contract system for tracking and verifying government procurement contracts on the Stacks blockchain using Clarity.

## Overview

The Public Procurement Registry provides a transparent, immutable ledger for government procurement activities. This system allows government agencies to register procurement contracts, track their lifecycle, submit bids, award contracts, and maintain complete auditability of all transactions.

## Core Features

### Contract Registration
- Government agencies can register new procurement opportunities
- Each contract includes budget, description, category, and timeline
- Automatic status tracking from registration through completion

### Bidding System
- Vendors can submit competitive bids on open contracts
- Bid amounts and vendor information are recorded immutably
- Multiple bids per contract supported

### Award Management
- Authorized officials can award contracts to winning bidders
- Automatic status updates when contracts are awarded
- Winner information permanently recorded

### Milestone Tracking
- Track contract execution through defined milestones
- Record completion status and verification
- Maintain payment disbursement records

### Verification & Audit
- Independent auditors can verify contract execution
- Immutable audit trail of all activities
- Public transparency of procurement processes

### Document Management
- Store document hashes for procurement-related files
- Link supporting documentation to specific contracts
- Verify document authenticity through blockchain

## Data Structures

### Procurement Contract
- Unique contract ID
- Issuing agency principal
- Budget allocation
- Description and category
- Creation and deadline timestamps
- Current status (open, awarded, completed, cancelled)
- Awarded vendor (if applicable)

### Bid Submissions
- Bidder principal
- Bid amount
- Submission timestamp
- Associated contract ID

### Milestones
- Milestone description
- Completion status
- Verification status
- Payment amount

### Audit Records
- Auditor principal
- Audit findings
- Compliance status
- Timestamp

## Contract Status Flow

1. **open** - Contract is accepting bids
2. **awarded** - Contract has been awarded to a vendor
3. **completed** - Contract execution finished
4. **cancelled** - Contract terminated before completion

## Access Control

- **Contract Owner**: System administrator with elevated privileges
- **Government Agencies**: Can register and manage procurement contracts
- **Vendors**: Can submit bids on open contracts
- **Auditors**: Can verify and audit contract execution
- **Public**: Read-only access to all procurement data

## Usage

### Register a Procurement Contract
Government agencies register new opportunities with budget, description, category, and deadline.

### Submit a Bid
Vendors submit competitive bids including their proposed amount.

### Award Contract
Authorized officials award contracts to selected vendors, updating status automatically.

### Add Milestones
Track progress by adding milestones with completion and payment details.

### Verify Execution
Auditors verify contract execution and record findings.

### Link Documents
Attach document hashes to maintain verifiable records of supporting materials.

## Security Features

- Principal-based authentication
- Status-based operation restrictions
- Immutable record keeping
- Transparent audit trails
- Owner-level administrative controls

## Technical Stack

- **Language**: Clarity
- **Blockchain**: Stacks
- **Development Tool**: Clarinet
- **Testing**: Clarinet CLI

## Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Start local devnet
clarinet integrate
```

## Project Structure

```
public-procurement-registry/
├── contracts/           # Clarity smart contracts
├── tests/              # Contract tests
├── settings/           # Network configurations
├── docs/               # Documentation and GitHub files
├── Clarinet.toml       # Project configuration
└── package.json        # Node dependencies
```

## Benefits

- **Transparency**: All procurement activities visible on blockchain
- **Accountability**: Immutable audit trails prevent tampering
- **Efficiency**: Streamlined bidding and award processes
- **Trust**: Public verification of government spending
- **Compliance**: Built-in audit and verification mechanisms

## License

MIT
