A decentralized platform where community members validate and endorse each other's skills using reputation tokens. This system allows professionals to build verifiable skill portfolios backed by peer endorsements.

## Overview

The Skill Endorsement Platform enables users to:
- Register professional skills in various categories
- Endorse others' skills with reputation tokens
- Build credibility through peer validation
- Track endorsement history and reputation scores
- Manage skill portfolios with transparent verification

## Core Features

### Skill Registration
- Users can register skills with detailed descriptions
- Each skill has a category, proficiency level, and verification status
- Skills are timestamped and permanently recorded

### Reputation Token System
- Users earn reputation tokens through platform participation
- Tokens can be used to endorse others' skills
- Endorsements carry weight based on endorser's reputation
- Token economics prevent spam and encourage quality endorsements

### Endorsement Mechanism
- Peer-to-peer skill validation
- Reputation-weighted endorsements
- Transparent endorsement history
- Time-locked endorsement records

### Portfolio Management
- View all registered skills
- Track received endorsements
- Monitor reputation scores
- Query skill verification status

## Smart Contract Architecture

### Data Structures

**Skills Registry**: Maps skill IDs to skill details including owner, category, description, and endorsement count

**Endorsements Ledger**: Tracks all endorsements with endorser, endorsee, skill, tokens staked, and timestamp

**Reputation Balances**: Manages reputation token balances for all users

**User Skill Portfolios**: Links users to their registered skills

### Key Functions

- `register-skill`: Create new skill entries
- `endorse-skill`: Validate someone's skill with reputation tokens
- `claim-reputation`: Earn initial reputation tokens
- `withdraw-endorsement`: Reclaim tokens from past endorsements
- `get-skill-details`: Query skill information
- `get-user-reputation`: Check reputation balance
- `get-endorsement-history`: View endorsement records

## Usage

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for transactions

### Setup
```bash
clarinet console
```

### Register a Skill
```clarity
(contract-call? .skill-endorsement-platform register-skill 
  "Full-Stack Development" 
  "Web Development" 
  u5)
```

### Endorse a Skill
```clarity
(contract-call? .skill-endorsement-platform endorse-skill 
  u1 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM 
  u10)
```

### Check Reputation
```clarity
(contract-call? .skill-endorsement-platform get-user-reputation tx-sender)
```

## Project Structure

```
skill-endorsement-platform/
├── contracts/
│   └── skill-endorsement-platform.clar
├── tests/
│   └── skill-endorsement-platform.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Security Considerations

- Reputation tokens are non-transferable between users
- Endorsements are time-locked to prevent manipulation
- Skill ownership is immutable once registered
- All transactions are publicly auditable

## Testing

Run tests with:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

## License

MIT License
