# Laundry-Basket-To-Chair-Migration-Tracker

Documents clean clothes' journey from basket to 'the chair' to worn again.

## Overview

The Laundry-Basket-To-Chair-Migration-Tracker is a blockchain-based smart contract system built on Stacks that humorously tracks the lifecycle of clean laundry. This system acknowledges the universal truth that clean clothes often migrate from the laundry basket to "the chair" before eventually being worn again.

## Features

### Core Contracts

#### 1. Folding Procrastination Heatmap
Visualizes weekly cycle of 'I'll fold it tomorrow' promises with:
- Daily procrastination tracking
- Weekly pattern analysis
- Promise-to-action ratio metrics
- Streak counting for consecutive days of procrastination
- Visual heatmap data generation

#### 2. Wrinkle Acceptance Threshold Calculator
Determines at what point ironing becomes optional through:
- Wrinkle severity assessment
- Garment type categorization
- Event importance weighting
- Time-based wrinkle accumulation
- Personalized threshold calculations

## Architecture

This project uses Clarity smart contracts on the Stacks blockchain to create an immutable, transparent record of laundry habits. Each contract operates independently with its own data structures and logic.

## Smart Contract Details

### Data Structures
- User profiles with procrastination patterns
- Garment tracking with timestamps
- Heatmap data for visualization
- Threshold metrics per user

### Key Functions
- Track laundry events
- Calculate procrastination scores
- Determine wrinkle acceptability
- Generate pattern reports
- Update user preferences

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Laundry-Basket-To-Chair-Migration-Tracker

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Development

```bash
# Create new contract
clarinet contract new <contract-name>

# Open Clarinet console
clarinet console

# Deploy locally
clarinet integrate
```

## Usage

The smart contracts allow users to:

1. **Log Laundry Events**: Record when clothes move from basket to chair
2. **Track Procrastination**: Monitor how long items sit before folding
3. **Assess Wrinkles**: Determine if ironing is truly necessary
4. **View Patterns**: Analyze personal laundry habits over time
5. **Set Thresholds**: Customize wrinkle acceptance levels

## Contract Interactions

### Folding Procrastination Heatmap
```clarity
;; Log a procrastination event
(contract-call? .folding-procrastination-heatmap log-procrastination u7)

;; Get weekly heatmap
(contract-call? .folding-procrastination-heatmap get-weekly-heatmap)
```

### Wrinkle Acceptance Threshold
```clarity
;; Calculate threshold
(contract-call? .wrinkle-acceptance-threshold-calculator calculate-threshold garment-type event-importance)

;; Check if ironing needed
(contract-call? .wrinkle-acceptance-threshold-calculator needs-ironing? wrinkle-score)
```

## Testing

Run the test suite:
```bash
clarinet test
```

Tests cover:
- Contract initialization
- Data validation
- Function logic
- Error handling
- Edge cases

## Deployment

### Testnet
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Project Structure

```
Laundry-Basket-To-Chair-Migration-Tracker/
├── contracts/
│   ├── folding-procrastination-heatmap.clar
│   └── wrinkle-acceptance-threshold-calculator.clar
├── tests/
│   ├── folding-procrastination-heatmap.test.ts
│   └── wrinkle-acceptance-threshold-calculator.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - feel free to use this code for your own laundry tracking needs.

## Acknowledgments

- Built with Clarity and Clarinet
- Inspired by the universal experience of "the chair"
- Dedicated to everyone who has ever said "I'll fold it tomorrow"

## Support

For issues, questions, or suggestions, please open an issue on GitHub.

---

*Remember: The chair is not a wardrobe, but it's also not not a wardrobe.*
