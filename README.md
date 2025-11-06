# Commit Message Truth Analyzer

A Clarity smart contract system that analyzes git commit messages for honesty, scope creep, and temporal integrity. This project helps developers identify when "quick fix" commits might be hiding larger changes, and when "temporary" hacks have overstayed their welcome.

## Overview

The Commit Message Truth Analyzer consists of two primary smart contracts that work together to provide commit message analysis and scoring:

1. **wip-detector**: Flags "temporary" hacks and WIP commits that are older than expected
2. **hotfix-vs-heroics**: Distinguishes between actual emergency hotfixes and dramatic storytelling in commit messages

## Features

### WIP Detector Contract
- Tracks work-in-progress commits and their age
- Identifies stale temporary solutions
- Maintains historical records of WIP patterns
- Provides scoring based on commit age vs. repository age

### Hotfix vs Heroics Contract
- Analyzes "hotfix" and "urgent" commit messages
- Scores commit messages for authenticity vs. dramatization
- Tracks patterns of exaggerated commit descriptions
- Helps identify actual critical fixes from routine changes

## Use Cases

- **Code Review**: Automatically flag suspicious commit messages during PR reviews
- **Repository Health**: Track technical debt accumulation through WIP commits
- **Team Metrics**: Understand commit message patterns and improve commit hygiene
- **Accountability**: Identify scope creep hidden behind innocent-sounding commit messages

## Smart Contract Architecture

Both contracts are built using Clarity and designed to be:
- Independent (no cross-contract calls)
- Gas-efficient
- Easy to integrate with existing development workflows
- Transparent and auditable

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Node.js and npm (for testing)

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Commit-Message-Truth-Analyzer

# Run contract checks
clarinet check

# Run tests
npm test
```

## Contract Details

### Data Structures
Each contract maintains its own data maps for tracking:
- Commit metadata (timestamp, author, message hash)
- Scoring history
- Pattern analysis results

### Public Functions
Both contracts expose public functions for:
- Submitting commit data for analysis
- Querying analysis results
- Updating scoring parameters
- Retrieving historical metrics

## Development

This project uses:
- **Clarinet** for smart contract development and testing
- **Clarity** as the smart contract language
- **Vitest** for JavaScript testing

## License

MIT

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## Acknowledgments

Built with Clarity and Clarinet for transparent, verifiable commit analysis.
