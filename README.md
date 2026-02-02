A decentralized autonomous organization (DAO) for shared startup funding pools built on the Stacks blockchain using Clarity smart contracts.

## Overview

VentureDAO enables groups of investors to pool their resources and collectively invest in promising startups and ventures. The platform provides a transparent, trustless mechanism for proposal submission, voting, and fund distribution.

## Key Features

### Funding Pools
- Multiple investment pools with different investment strategies
- Minimum contribution requirements
- Automatic fund collection and management
- Transparent pool balances and member tracking

### Proposal System
- Startup founders can submit investment proposals
- Detailed proposal information including funding amount, equity percentage, and project description
- Time-based proposal lifecycle management
- Automated proposal status tracking

### Voting Mechanism
- Democratic voting system for pool members
- Voting power proportional to contribution amount
- Configurable voting periods and quorum requirements
- Transparent vote tallying and results

### Fund Distribution
- Automatic fund release upon successful proposal approval
- Multi-signature-like security through collective voting
- Failed proposal fund returns to pool
- Complete audit trail of all transactions

## Smart Contract Architecture

The system consists of a single comprehensive smart contract (`venture-dao.clar`) that handles:

- **Pool Management**: Creation and management of investment pools
- **Member Management**: Tracking contributors and their stakes
- **Proposal Lifecycle**: From submission to execution
- **Voting Logic**: Democratic decision-making process
- **Fund Operations**: Secure handling of STX tokens

## Core Functions

### Pool Operations
- `create-pool`: Initialize new investment pools
- `join-pool`: Contribute funds to existing pools
- `get-pool-info`: Retrieve pool statistics and member information

### Proposal Management
- `submit-proposal`: Submit investment proposals to specific pools
- `get-proposal`: Retrieve detailed proposal information
- `execute-proposal`: Release funds for approved proposals

### Voting System
- `cast-vote`: Vote on active proposals
- `get-vote-results`: Check current voting status
- `check-quorum`: Verify if voting requirements are met

## Security Features

- **Access Control**: Only pool members can vote on proposals
- **Time Locks**: Proposals have defined voting periods
- **Quorum Requirements**: Minimum participation thresholds
- **Fail-Safe Mechanisms**: Automatic fund returns for failed proposals

## Getting Started

### Prerequisites
- Stacks wallet with STX tokens
- Access to Stacks blockchain (testnet/mainnet)

### Deployment
1. Deploy the `venture-dao.clar` contract to Stacks blockchain
2. Initialize investment pools using `create-pool`
3. Begin accepting contributions and proposals

### Usage Flow
1. **Investors**: Join pools by contributing STX tokens
2. **Founders**: Submit proposals with funding requests
3. **Pool Members**: Vote on submitted proposals
4. **System**: Automatically executes approved proposals

## Configuration

The contract includes configurable parameters:
- Minimum pool contribution amounts
- Voting period duration
- Quorum percentage requirements
- Maximum proposal funding limits

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Token Standard**: STX native tokens
- **Development Framework**: Clarinet

## Testing

Run the test suite with:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For questions and support, please open an issue in the GitHub repository.