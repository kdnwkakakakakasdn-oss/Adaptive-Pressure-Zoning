# Adaptive Pressure Zoning

A blockchain-based water distribution management system that implements dynamic pressure zoning to reduce bursts and leaks across water networks.

## Overview

Adaptive Pressure Zoning is a decentralized platform built on the Stacks blockchain using Clarity smart contracts. The system enables transparent governance and equitable revenue sharing for water infrastructure optimization initiatives.

## Problem Statement

Water distribution networks face significant challenges:
- **Non-Revenue Water (NRW)**: Water losses from leaks, bursts, and theft
- **Infrastructure Stress**: High pressure causing pipe failures and system damage
- **Operational Inefficiency**: Suboptimal pressure setpoints across zones
- **Stakeholder Alignment**: Difficulty coordinating maintenance priorities and sharing benefits

## Solution

This project provides a decentralized framework for:
- **Democratic Governance**: Community voting on pressure setpoints and maintenance priorities
- **Transparent Revenue Sharing**: Automated distribution of savings from reduced NRW
- **Immutable Record-Keeping**: On-chain tracking of all decisions and financial flows
- **Incentive Alignment**: Fair compensation for stakeholders contributing to water conservation

## Smart Contracts

### zone-governance.clar
Manages the democratic governance of pressure zone operations:
- **Proposal Creation**: Submit proposals for setpoint adjustments and maintenance priorities
- **Voting Mechanism**: Token-weighted voting system for stakeholder participation
- **Proposal Execution**: Automatic implementation of approved changes
- **Delegation**: Allow stakeholders to delegate voting power
- **Governance Parameters**: Configurable quorum, voting periods, and approval thresholds

### savings-sharing.clar
Handles revenue distribution based on water savings performance:
- **Revenue Tracking**: Monitor savings from reduced non-revenue water
- **Benefit Distribution**: Proportional allocation based on contribution metrics
- **Claim Mechanism**: Stakeholders can claim their share of savings
- **Performance Metrics**: Track zone-level water conservation achievements
- **Transparency**: Complete audit trail of all revenue flows

## Key Features

### Decentralized Governance
- Token-based voting rights for all stakeholders
- Transparent proposal lifecycle from submission to execution
- Protection against governance attacks through time locks and quorum requirements

### Automated Revenue Sharing
- Smart contract-enforced distribution rules
- Real-time tracking of savings and contributions
- No intermediaries or manual intervention required

### Accountability & Transparency
- All governance decisions recorded immutably on-chain
- Public visibility of revenue flows and distributions
- Auditable history of system performance

## Technical Architecture

### Blockchain Layer
- **Platform**: Stacks Blockchain
- **Smart Contract Language**: Clarity
- **Consensus**: Proof of Transfer (PoX)

### Contract Design Principles
- No cross-contract calls for security and simplicity
- Read-only functions for efficient data queries
- Comprehensive error handling and validation
- Event emissions for off-chain monitoring

## Use Cases

### Municipal Water Utilities
- Engage citizens in infrastructure decisions
- Share efficiency gains with community stakeholders
- Build public trust through transparency

### Private Water Operators
- Incentivize leak reduction across service areas
- Fairly compensate field teams for maintenance work
- Demonstrate ROI to investors and regulators

### Water Conservation Districts
- Coordinate multi-stakeholder resource management
- Allocate conservation incentives based on measurable outcomes
- Create data-driven policy frameworks

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity and Stacks blockchain
- Node.js and npm (for testing)

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Adaptive-Pressure-Zoning

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Testing

```bash
# Run all tests
clarinet test

# Run specific contract tests
clarinet test --filter zone-governance
clarinet test --filter savings-sharing
```

### Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Contract Interaction

### Zone Governance

```clarity
;; Create a proposal
(contract-call? .zone-governance create-proposal 
  "Reduce Zone-A pressure to 45 PSI" 
  u1000)

;; Vote on a proposal
(contract-call? .zone-governance vote u1 true)

;; Execute approved proposal
(contract-call? .zone-governance execute-proposal u1)
```

### Savings Sharing

```clarity
;; Register stakeholder
(contract-call? .savings-sharing register-stakeholder)

;; Record water savings
(contract-call? .savings-sharing record-savings u1 u50000)

;; Claim earned rewards
(contract-call? .savings-sharing claim-rewards)
```

## Security Considerations

- All contracts audited for common vulnerabilities
- Input validation on all public functions
- Protection against reentrancy attacks through checks-effects-interactions pattern
- Time-locks on critical governance operations
- Rate limiting on proposal creation

## Roadmap

- **Phase 1**: Core contract deployment and testing (Current)
- **Phase 2**: Integration with IoT pressure sensors
- **Phase 3**: Machine learning for optimal setpoint recommendations
- **Phase 4**: Multi-utility network expansion
- **Phase 5**: Cross-chain interoperability for water credit trading

## Contributing

Contributions are welcome! Please submit issues and pull requests following our contribution guidelines.

## License

MIT License - see LICENSE file for details

## Support

For questions and support:
- Open an issue on GitHub
- Join our community Discord
- Email: support@adaptivepressurezoning.io

## Acknowledgments

Built with Clarity and Stacks blockchain technology for a more sustainable water future.

---

*Dynamic pressure zoning to reduce bursts and leaks across networks.*
