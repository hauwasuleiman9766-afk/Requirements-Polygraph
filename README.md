# Requirements-Polygraph

> Detects when 'MVP' secretly means 'Version 4'.

## Overview

Requirements-Polygraph is a blockchain-based system designed to decode stakeholder communication and establish clear, testable acceptance criteria. This smart contract suite addresses the common challenge of ambiguous project requirements by providing transparent, immutable tracking of requirement interpretations and acceptance criteria.

## Problem Statement

In software development, requirements often suffer from:
- Vague language that obscures true complexity ("nice-to-have" features becoming critical)
- Misalignment between stated scope and actual expectations ("MVP" expanding to full production)
- Lack of clear, testable acceptance criteria
- Poor tracking of requirement evolution and stakeholder intent

## Solution

Requirements-Polygraph provides two core smart contracts that work together to bring clarity and accountability to requirements management:

1. **Stakeholder Subtext Decoder**: Translates ambiguous stakeholder language into clear, actionable requirements
2. **Acceptance Criteria Literalizer**: Pins down vague wishes into concrete, testable acceptance criteria

## Contracts

### 1. stakeholder-subtext-decoder

This contract decodes stakeholder communication patterns and maintains a registry of common phrases with their actual implications.

**Key Features:**
- Register and track ambiguous phrases with their decoded meanings
- Maintain urgency levels for different requirement types
- Track interpretation history for accountability
- Support for stakeholder verification and consensus

### 2. acceptance-criteria-literalizer

This contract converts abstract requirements into specific, testable acceptance criteria with clear completion conditions.

**Key Features:**
- Create structured acceptance criteria from requirement inputs
- Link criteria to specific requirements for traceability
- Track verification status and test results
- Maintain audit trail of criteria evolution

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet Test Framework

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v14 or higher)
- Git

### Installation

```bash
git clone https://github.com/hauwasuleiman9766-afk/Requirements-Polygraph.git
cd Requirements-Polygraph
npm install
```

### Running Tests

```bash
clarinet test
```

### Contract Verification

```bash
clarinet check
```

## Project Structure

```
Requirements-Polygraph/
├── contracts/
│   ├── stakeholder-subtext-decoder.clar
│   └── acceptance-criteria-literalizer.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Use Cases

### For Product Managers
- Document stakeholder communication patterns
- Build consensus around requirement interpretations
- Create audit trails for scope decisions

### For Development Teams
- Access clear, testable acceptance criteria
- Reduce ambiguity in implementation targets
- Track requirement changes over time

### For QA Teams
- Reference specific, verifiable acceptance criteria
- Validate completeness of implementation
- Report against established success metrics

## Benefits

- **Transparency**: All requirement interpretations stored on-chain
- **Accountability**: Immutable record of stakeholder inputs and agreed criteria
- **Clarity**: Structured approach to converting vague requirements into testable specifications
- **Collaboration**: Shared source of truth for all project stakeholders

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT

## Contact

Project maintained by the Requirements-Polygraph team.

---

*Because "quick and easy" should never be taken at face value.*
