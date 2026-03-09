
## Overview

This smart contract creates a transparent and automated recycling ecosystem where:
- Users deposit plastic waste at verified collection centers
- Collection centers validate and record deposits on-chain
- Users earn recyclable tokens based on the weight and type of plastic deposited
- The system tracks total recycling metrics and participant contributions
- Collection centers are registered and managed by program administrators

## Core Features

### User Operations
- **Register as Participant**: Join the recycling program and start earning rewards
- **View Balance**: Check accumulated recyclable tokens
- **Transfer Tokens**: Send tokens to other registered participants
- **Redeem Rewards**: Exchange tokens for incentives at participating merchants

### Collection Center Operations
- **Record Deposits**: Log verified plastic waste deposits with weight and type
- **Issue Tokens**: Automatically calculate and distribute tokens based on deposit value
- **Track Statistics**: Monitor total plastic collected and transactions processed

### Administrator Operations
- **Register Centers**: Add new verified collection centers to the network
- **Deactivate Centers**: Remove non-compliant centers from the program
- **Update Rates**: Adjust token rewards per kilogram for different plastic types
- **Monitor System**: Access program-wide recycling statistics and metrics

## Plastic Categories

The system supports five plastic types with distinct reward rates:

1. **PET (Type 1)**: Clear bottles and containers
2. **HDPE (Type 2)**: Milk jugs, detergent bottles
3. **PVC (Type 3)**: Pipes and vinyl products
4. **LDPE (Type 4)**: Plastic bags and wraps
5. **PP (Type 5)**: Food containers and bottle caps

## Token Economics

- Tokens are minted upon verified deposit confirmation
- Reward rates are adjustable based on market demand and recycling costs
- All transactions are recorded immutably on the blockchain
- Token balances can be redeemed at partner merchants or exchanged

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment

### Installation

```bash
clarinet check
clarinet test
```

### Deployment

Deploy to devnet:
```bash
clarinet integrate
```

Deploy to testnet/mainnet by configuring your settings files in the `settings/` directory.

## Contract Architecture

The contract maintains several critical data structures:

- **Participants**: User registry with token balances and deposit history
- **Collection Centers**: Verified locations authorized to record deposits
- **Deposit Records**: Complete history of all plastic waste transactions
- **Plastic Type Rates**: Current token reward per kilogram by plastic category
- **System Statistics**: Aggregate metrics for the entire program

## Security Features

- Only registered centers can record deposits
- Administrators must authorize all center registrations
- All state changes emit transaction receipts
- Balance checks prevent unauthorized transfers
- Center deactivation prevents fraudulent deposits

## Usage Examples

### Register a New Participant
```clarity
(contract-call? .plastic-waste-recycling register-participant)
```

### Record a Deposit (Collection Center Only)
```clarity
(contract-call? .plastic-waste-recycling record-deposit participant-address u5000 u1)
```

### Transfer Tokens
```clarity
(contract-call? .plastic-waste-recycling transfer-tokens recipient-address u100)
```

## License

MIT License
