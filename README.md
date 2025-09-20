# LaborChain

LaborChain is a transparent voting system for union officer elections and collective bargaining approvals built on the Stacks blockchain. This smart contract enables secure, decentralized voting for union activities while maintaining transparency and member privacy.

## Features

- **Union Officer Elections**: Conduct transparent elections with multiple candidates
- **Collective Bargaining Votes**: Yes/No voting for collective bargaining agreements
- **Member Management**: Add and remove union members with administrative controls
- **Vote Integrity**: Prevents double voting and ensures only union members can participate
- **Time-bounded Voting**: Configurable voting periods with automatic closure
- **Real-time Results**: Live vote counting and result tracking
- **Access Control**: Admin-only functions for creating votes and managing membership

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.0
- **Epoch**: 2.5
- **Contract Version**: 1.0.0

## Project Structure

```
LaborChain/
├── README.md
└── LaborChain_contract/
    ├── contracts/
    │   └── LaborChain.clar         # Main smart contract
    ├── tests/
    │   └── LaborChain.test.ts      # Test suite
    ├── settings/
    │   ├── Devnet.toml            # Development network settings
    │   ├── Testnet.toml           # Testnet settings
    │   └── Mainnet.toml           # Mainnet settings
    ├── Clarinet.toml              # Project configuration
    ├── package.json               # Node.js dependencies
    ├── tsconfig.json              # TypeScript configuration
    └── vitest.config.js           # Test configuration
```

## Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) - Stacks smart contract development tool
- Node.js (v16 or higher)
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd LaborChain
```

2. Navigate to the contract directory:
```bash
cd LaborChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Administrative Functions

#### Add Union Member
```clarity
(contract-call? .LaborChain add-union-member 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Create Election Vote
```clarity
(contract-call? .LaborChain create-vote
  "Union President Election 2024"
  "Annual election for union president position"
  "election"
  u1440) ;; 1440 blocks (approximately 10 days)
```

#### Add Candidate to Election
```clarity
(contract-call? .LaborChain add-candidate
  u1                           ;; vote-id
  u1                           ;; candidate-id
  "Jane Doe"                   ;; candidate name
  "Experienced labor advocate") ;; candidate description
```

#### Create Bargaining Vote
```clarity
(contract-call? .LaborChain create-vote
  "2024 Wage Agreement"
  "Approve the proposed 5% wage increase for all members"
  "bargaining"
  u720) ;; 720 blocks (approximately 5 days)
```

### Member Functions

#### Vote for Candidate (Election)
```clarity
(contract-call? .LaborChain vote-for-candidate u1 u1) ;; vote-id: 1, candidate-id: 1
```

#### Vote on Bargaining Agreement
```clarity
(contract-call? .LaborChain vote-bargaining u2 true) ;; vote-id: 2, vote: yes
```

### Query Functions

#### Get Vote Information
```clarity
(contract-call? .LaborChain get-vote u1)
```

#### Get Election Results
```clarity
(contract-call? .LaborChain get-candidate u1 u1) ;; vote-id: 1, candidate-id: 1
```

#### Get Bargaining Results
```clarity
(contract-call? .LaborChain get-bargaining-results u2)
```

#### Check if Member Has Voted
```clarity
(contract-call? .LaborChain has-voted 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u1)
```

## Contract Functions Documentation

### Administrative Functions

| Function | Parameters | Description | Access |
|----------|------------|-------------|---------|
| `add-union-member` | `member: principal` | Add a new union member | Owner only |
| `remove-union-member` | `member: principal` | Remove a union member | Owner only |
| `create-vote` | `title`, `description`, `vote-type`, `duration-blocks` | Create a new vote | Owner only |
| `add-candidate` | `vote-id`, `candidate-id`, `name`, `description` | Add candidate to election | Owner only |
| `close-vote` | `vote-id` | Manually close a vote | Owner only |

### Voting Functions

| Function | Parameters | Description | Access |
|----------|------------|-------------|---------|
| `vote-for-candidate` | `vote-id`, `candidate-id` | Vote for a candidate in election | Members only |
| `vote-bargaining` | `vote-id`, `vote-yes` | Vote yes/no on bargaining agreement | Members only |

### Read-Only Functions

| Function | Parameters | Return Type | Description |
|----------|------------|-------------|-------------|
| `get-vote` | `vote-id` | Vote info | Get vote details |
| `get-candidate` | `vote-id`, `candidate-id` | Candidate info | Get candidate details and vote count |
| `get-bargaining-results` | `vote-id` | Results | Get yes/no vote counts |
| `has-voted` | `voter`, `vote-id` | Boolean | Check if member has voted |
| `get-member-vote` | `voter`, `vote-id` | Vote choice | Get member's vote choice |
| `is-union-member` | `member` | Boolean | Check union membership status |
| `get-vote-counter` | - | Number | Get current vote counter |
| `get-contract-owner` | - | Principal | Get contract owner address |

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | `ERR-NOT-AUTHORIZED` | Caller not authorized for this action |
| 101 | `ERR-INVALID-VOTE` | Invalid vote type or operation |
| 102 | `ERR-VOTING-CLOSED` | Voting period has ended |
| 103 | `ERR-ALREADY-VOTED` | Member has already voted |
| 104 | `ERR-VOTE-NOT-FOUND` | Vote ID does not exist |
| 105 | `ERR-NOT-UNION-MEMBER` | Caller is not a union member |
| 106 | `ERR-INVALID-CANDIDATE` | Candidate does not exist |

## Development

### Running Tests

```bash
npm test
```

### Linting and Code Quality

```bash
clarinet check
```

### Local Development

Start a local Clarinet console:
```bash
clarinet console
```

## Deployment Guide

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Ensure thorough testing on testnet
3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Security Notes

### Access Control
- Only the contract owner (deployer) can create votes and manage union membership
- Members can only vote once per vote
- Voting is restricted to registered union members only

### Vote Integrity
- Double voting is prevented through the `member-votes` map
- Vote periods are enforced through block height validation
- Votes can be manually closed by the contract owner

### Best Practices
- Regularly audit union membership
- Set appropriate voting durations for different types of votes
- Monitor vote participation and results
- Consider implementing vote result challenges or appeals process

### Recommendations
- Test thoroughly on devnet and testnet before mainnet deployment
- Implement additional governance mechanisms for contract upgrades
- Consider multi-signature requirements for administrative functions
- Regular security audits recommended for production use

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## Support

For questions, issues, or contributions, please open an issue on the project repository.