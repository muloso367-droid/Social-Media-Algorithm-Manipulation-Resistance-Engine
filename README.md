# Social Media Algorithm Manipulation Resistance Engine

## Overview

The **Social Media Algorithm Manipulation Resistance Engine** is a blockchain-based system designed to track and analyze the effectiveness of user resistance against manipulative social media algorithms. This project provides transparency into how platforms override user preferences and measure the psychological impact of targeted content delivery.

## Problem Statement

Social media platforms employ sophisticated algorithms that often:
- Ignore user feedback (e.g., "Not Interested" buttons)
- Prioritize engagement over user well-being
- Create psychological profiles for targeted manipulation
- Show content designed to provoke emotional responses

## Solution

This project implements two core smart contracts on the Stacks blockchain:

### 1. Not-Interested-Button-Futility-Calculator Contract
Measures the complete ineffectiveness of telling algorithms you don't want to see certain content.

**Key Features:**
- Track user feedback submissions
- Measure algorithm compliance rates
- Generate futility scores based on content persistence
- Store historical data for trend analysis

### 2. Targeted-Ad-Psychological-Profile-Accuracy-Meter Contract
Evaluates how disturbingly precise advertising algorithms are at predicting impulse purchase vulnerabilities.

**Key Features:**
- Assess advertising targeting accuracy
- Track user vulnerability patterns
- Calculate psychological manipulation scores
- Provide resistance recommendations

## Technical Architecture

### Smart Contracts
- **Language**: Clarity (Stacks blockchain)
- **Platform**: Stacks 2.0
- **Development Framework**: Clarinet

### Data Structures
- User interaction tracking
- Algorithm response monitoring
- Statistical analysis functions
- Privacy-preserving data aggregation

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v14 or higher)
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository:
```bash
git clone https://github.com/muloso367-droid/Social-Media-Algorithm-Manipulation-Resistance-Engine.git
cd Social-Media-Algorithm-Manipulation-Resistance-Engine
```

2. Install dependencies:
```bash
npm install
```

3. Run tests:
```bash
clarinet test
```

4. Check contract syntax:
```bash
clarinet check
```

### Deployment

1. Configure your deployment settings in `settings/Devnet.toml`
2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

## Contract Functions

### Not-Interested-Button-Futility-Calculator
- `submit-feedback`: Record user feedback on unwanted content
- `track-algorithm-response`: Monitor platform's response to feedback
- `calculate-futility-score`: Compute effectiveness of user resistance
- `get-user-stats`: Retrieve individual user statistics

### Targeted-Ad-Psychological-Profile-Accuracy-Meter
- `record-ad-interaction`: Log advertising interactions
- `assess-targeting-accuracy`: Evaluate prediction accuracy
- `calculate-vulnerability-score`: Measure psychological susceptibility
- `generate-resistance-report`: Provide personalized recommendations

## Data Privacy

This system is designed with privacy as a core principle:
- User data is anonymized and hashed
- Only statistical aggregations are publicly available
- Individual behavioral patterns remain confidential
- Users maintain full control over their data

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## Testing

The project includes comprehensive tests for all contract functions:

```bash
# Run all tests
clarinet test

# Run specific test
clarinet test tests/futility-calculator_test.ts

# Check contract syntax
clarinet check
```

## Roadmap

- **Phase 1**: Core contract implementation and testing
- **Phase 2**: Web interface for user interaction
- **Phase 3**: Integration with popular social media platforms
- **Phase 4**: Advanced ML algorithms for pattern recognition
- **Phase 5**: Decentralized governance and community-driven features

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Built on the Stacks blockchain platform
- Inspired by the need for algorithmic transparency
- Dedicated to users fighting against manipulative content systems

## Contact

For questions and support, please open an issue in the GitHub repository.

---

*"Resistance is not futile, but measuring its effectiveness reveals the true scale of the challenge."*