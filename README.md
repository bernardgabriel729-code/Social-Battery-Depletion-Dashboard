# Social Battery Depletion Dashboard

Real-time monitoring of energy levels during 'quick catch-ups' that span hours.

## Overview

The Social Battery Depletion Dashboard is a blockchain-based system built with Clarity smart contracts on the Stacks blockchain. This project provides innovative tools to track and quantify the social energy expenditure during prolonged social interactions.

## Features

The system comprises two smart contracts that work together to monitor different aspects of social fatigue:

### 1. Exit Strategy Rehearsal Timer
Counts how many times you glance at your watch per minute during social interactions. This contract:
- Tracks watch glance frequency per user
- Records timestamps of glance events
- Calculates average glances per minute over time
- Provides historical data for pattern analysis
- Allows users to set personal baseline thresholds

### 2. Small Talk Entropy Maximizer
Tracks conversational loops about weather and traffic. This contract:
- Records recurring conversation topics
- Identifies repetitive discussion patterns
- Measures entropy levels of conversations
- Tracks duration of small talk episodes
- Provides insights into conversational diversity

## Architecture

This project uses:
- **Clarity**: Smart contract language for Stacks blockchain
- **Clarinet**: Development environment for Clarity contracts
- **Stacks Blockchain**: Layer 1 blockchain that settles on Bitcoin

## Smart Contracts

### exit-strategy-rehearsal-timer.clar
Manages watch glance tracking with the following key functions:
- Recording glance events with timestamps
- Calculating glance rates per minute
- Querying historical glance data
- Setting and updating user thresholds

### small-talk-entropy-maximizer.clar
Manages conversational loop tracking with functions for:
- Logging conversation topics and patterns
- Computing entropy scores
- Recording topic repetition counts
- Analyzing conversation quality metrics

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Git installed
- Node.js (for testing framework)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/bernardgabriel729-code/Social-Battery-Depletion-Dashboard.git
cd Social-Battery-Depletion-Dashboard
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

## Usage

### Testing Contracts

Run the test suite:
```bash
npm test
```

### Deploying Contracts

1. Configure your deployment settings in `settings/Devnet.toml`, `settings/Testnet.toml`, or `settings/Mainnet.toml`

2. Deploy to devnet:
```bash
clarinet integrate
```

3. Deploy to testnet/mainnet:
```bash
clarinet deploy
```

## Contract Interactions

### Recording a Watch Glance
```clarity
(contract-call? .exit-strategy-rehearsal-timer record-glance)
```

### Recording a Conversation Topic
```clarity
(contract-call? .small-talk-entropy-maximizer log-topic u1 "weather")
```

### Query Glance Statistics
```clarity
(contract-call? .exit-strategy-rehearsal-timer get-glance-stats tx-sender)
```

### Check Conversation Entropy
```clarity
(contract-call? .small-talk-entropy-maximizer calculate-entropy tx-sender)
```

## Data Structures

### Exit Strategy Timer
- **Glance Events**: Maps user addresses to glance counts and timestamps
- **Rate Calculations**: Stores per-minute averages
- **User Thresholds**: Customizable alert levels

### Small Talk Maximizer
- **Topic Registry**: Tracks all recorded topics
- **Repetition Counter**: Counts topic occurrences
- **Entropy Scores**: Calculated diversity metrics
- **Session Data**: Time-bounded conversation records

## Development

### Project Structure
```
Social-Battery-Depletion-Dashboard/
├── contracts/
│   ├── exit-strategy-rehearsal-timer.clar
│   └── small-talk-entropy-maximizer.clar
├── tests/
│   ├── exit-strategy-rehearsal-timer.test.ts
│   └── small-talk-entropy-maximizer.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Adding New Features

1. Create a new branch:
```bash
git checkout -b feature/your-feature-name
```

2. Make your changes to the contracts

3. Test thoroughly:
```bash
clarinet check
npm test
```

4. Submit a pull request

## Security Considerations

- All contract functions include proper access controls
- User data is stored securely on-chain
- No cross-contract dependencies to minimize attack surface
- Input validation on all public functions

## Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Make your changes with tests
4. Submit a pull request with clear description

## License

MIT License - See LICENSE file for details

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Submit a pull request
- Contact: bernardgabriel729-code@users.noreply.github.com

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.

---

**Note**: This project is designed for monitoring social interaction patterns and should be used responsibly and ethically.
