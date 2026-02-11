
## Overview

The Cooperative Taxi Booking Platform is built on the Stacks blockchain using Clarity smart contracts. It provides a trustless, transparent system for:

- Driver registration and membership management
- Ride booking and completion tracking
- Democratic voting on platform decisions
- Automatic profit distribution among cooperative members
- Reputation system for drivers
- Platform treasury management

## Core Features

### Driver Cooperative Membership
- Drivers can apply to join the cooperative
- Existing members vote on new applications
- Members must stake STX tokens as commitment
- Ownership shares are distributed based on contribution and tenure

### Ride Management
- Passengers can request rides with pickup/dropoff details
- Available drivers can accept ride requests
- Ride completion triggers payment distribution
- Automatic rating system for quality assurance

### Democratic Governance
- Members propose changes to platform parameters
- One-member-one-vote system for fair decision making
- Proposals include fee adjustments, policy changes, and fund allocation
- Transparent voting records on-chain

### Revenue Distribution
- Platform fees are collected in a shared treasury
- Periodic dividend distribution to all active members
- Distribution weighted by participation and reputation
- Emergency fund for member support

### Reputation System
- Performance tracking based on completed rides
- Rating accumulation from passengers
- Reputation affects voting weight and dividend share
- Penalties for low performance or violations

## Technical Architecture

### Data Structures
- Member profiles with stake, shares, and reputation
- Ride records with status tracking
- Governance proposals and voting records
- Treasury balances and distribution history

### Key Functions
- Membership application and approval workflow
- Ride lifecycle management (request → accept → complete → rate)
- Proposal creation and voting mechanisms
- Dividend calculation and distribution
- Emergency procedures and dispute resolution

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for testing

### Installation

```bash
# Clone or navigate to project directory
cd cooperative-taxi-platform

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Configuration

The project includes configuration files for different networks:
- `settings/Devnet.toml` - Local development
- `settings/Testnet.toml` - Stacks testnet
- `settings/Mainnet.toml` - Production deployment

## Contract Structure

The main contract (`taxi-cooperative.clar`) implements:

1. **Membership Management**: Join, leave, stake management
2. **Ride Operations**: Request, accept, complete, cancel
3. **Governance**: Propose, vote, execute decisions
4. **Financial Operations**: Fee collection, distribution, withdrawals
5. **Reputation & Quality**: Rating system, performance metrics

## Usage Examples

### For Drivers
1. Apply for membership with required stake
2. Wait for cooperative approval
3. Accept ride requests from passengers
4. Complete rides and receive payment
5. Participate in governance voting
6. Receive periodic dividend distributions

### For Passengers
1. Submit ride request with details
2. Wait for driver acceptance
3. Complete ride
4. Rate driver performance
5. Payment automatically processed

### For the Cooperative
1. Members vote on new driver applications
2. Propose and vote on policy changes
3. Monitor treasury and approve distributions
4. Handle disputes and violations
5. Adjust platform parameters collectively

## Security Considerations

- All funds are held in the contract treasury
- Multi-signature requirements for large withdrawals
- Time-locked governance changes
- Reputation penalties for malicious behavior
- Emergency pause functionality for critical issues

## Development

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## License

This project is open source and available for cooperative taxi platforms globally.

## Support

For questions, issues, or contributions, please refer to the project documentation in the `/docs` directory.
