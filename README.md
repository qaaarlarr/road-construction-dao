
A decentralized autonomous organization for citizen-funded road construction projects. This smart contract system allows residents to collectively fund infrastructure improvements, track construction milestones, and ensure contractor accountability through transparent blockchain governance.

## Overview

The Road Construction DAO enables communities to:
- Propose and vote on road construction projects
- Pool funds from multiple residents
- Monitor contractor progress through milestone-based releases
- Enforce accountability with refund mechanisms
- Maintain transparent financial records on-chain

## Core Features

### Project Proposal System
Community members can submit road construction proposals with detailed specifications including location, estimated costs, timeline, and required materials. Each proposal undergoes a voting period where residents can support or reject the initiative.

### Crowdfunding Mechanism
Residents contribute STX tokens to approved projects. The contract holds all funds in escrow until milestones are met. Contributors receive proportional voting rights and can request refunds if projects fail to meet deadlines.

### Milestone-Based Payment
Contractors must complete predefined milestones to receive payment. Each milestone requires photographic evidence, measurements, and resident verification before funds are released. This ensures accountability and quality control.

### Voting and Governance
Token holders vote on proposals, milestone completions, and contractor disputes. Voting power is proportional to contribution amount, ensuring those with financial stake have appropriate influence.

### Contractor Management
Contractors register with the DAO, submit bids for projects, and must maintain performance bonds. Poor performance results in bond forfeiture and reputation damage.

## Contract Architecture

- **road-construction-dao.clar**: Main contract handling proposals, funding, milestones, voting, and contractor management

## Data Structures

### Projects
Each project contains location details, cost estimates, funding status, milestone definitions, contractor information, and timeline data.

### Milestones
Milestones track completion percentage, verification status, payment amounts, and evidence submission timestamps.

### Contributors
Records track individual contributions, voting power, refund eligibility, and participation history.

### Contractors
Contractor profiles include performance history, bond amounts, current project assignments, and reputation scores.

## Installation

```bash
git clone <repository-url>
cd road-construction-dao
npm install
```

## Testing

```bash
clarinet check
clarinet test
```

## Deployment

```bash
clarinet deploy --testnet
```

## Usage Examples

### Creating a Proposal
Residents submit proposals with construction details and cost estimates. The community votes during a specified period.

### Contributing Funds
Once approved, residents contribute STX to the project pool. Contributions are held in escrow until milestone completion.

### Verifying Milestones
Contractors submit evidence of completed work. Residents vote to verify quality before releasing payment.

### Requesting Refunds
If projects fail or miss deadlines, contributors can request proportional refunds of unspent funds.

## Security Considerations

- All funds held in contract escrow
- Multi-signature milestone verification
- Time-locked refund mechanisms
- Contractor performance bonds
- Emergency pause functionality

## Future Enhancements

- Multi-project portfolio management
- Dynamic milestone adjustment voting
- Contractor insurance integration
- Material supply chain tracking
- Maintenance fund allocation

## License

MIT License
