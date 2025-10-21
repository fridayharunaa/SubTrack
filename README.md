
## Overview

SubTrack is a blockchain-based transparency system built on Stacks that tracks the distribution of fertilizer subsidies to farmers. This system ensures accountability, prevents fraud, and provides complete transparency in the subsidy distribution process.

## Features

### Core Functionality
- **Farmer Registration**: Register farmers with their basic information and farm details
- **Subsidy Allocation**: Allocate fertilizer subsidies to registered farmers
- **Distribution Tracking**: Track the actual distribution of fertilizer to farmers
- **Transparency**: Public access to distribution records and statistics
- **Anti-Fraud**: Prevent double allocation and unauthorized distributions

### Key Components
- **Farmer Management**: Register and manage farmer profiles
- **Subsidy Management**: Create and track subsidy programs
- **Distribution Records**: Immutable records of fertilizer distributions
- **Verification System**: Verify distribution authenticity
- **Reporting**: Generate transparency reports and statistics

## Smart Contract Architecture

### Data Structures
- **Farmers**: Store farmer registration details, farm size, and eligibility status
- **Subsidies**: Track subsidy allocations with amounts and expiry dates
- **Distributions**: Record actual fertilizer distributions with timestamps
- **Program Stats**: Maintain overall program statistics and metrics

### Access Control
- **Administrators**: Can register farmers and allocate subsidies
- **Distributors**: Can record fertilizer distributions
- **Public**: Can view distribution records and statistics

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Node.js for testing framework

### Installation
```bash
git clone <repository-url>
cd SubTrack
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy --testnet
```

## Usage

### Register a Farmer
```clarity
(contract-call? .fertilizer-subsidy register-farmer 
    "John Doe" 
    "Farm123" 
    u1000 
    "Wheat, Corn")
```

### Allocate Subsidy
```clarity
(contract-call? .fertilizer-subsidy allocate-subsidy 
    'SP1ABC... 
    u500 
    u720) ;; 30 days validity
```

### Record Distribution
```clarity
(contract-call? .fertilizer-subsidy record-distribution 
    'SP1ABC... 
    u250 
    "Urea Fertilizer")
```

### View Farmer Details
```clarity
(contract-call? .fertilizer-subsidy get-farmer 'SP1ABC...)
```

## Benefits

### For Government
- **Transparency**: Complete visibility into subsidy distribution
- **Accountability**: Immutable records prevent manipulation
- **Efficiency**: Automated tracking reduces administrative overhead
- **Anti-Fraud**: Built-in mechanisms prevent double allocation

### For Farmers
- **Fair Access**: Transparent allocation process
- **Verification**: Proof of subsidy receipt
- **Tracking**: Real-time status of subsidies
- **Support**: Easy access to program information

### for Public
- **Transparency**: Open access to distribution statistics
- **Accountability**: Public audit trail of all transactions
- **Trust**: Blockchain-based immutable records

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Storage**: On-chain data maps
- **Testing**: Clarinet test framework
- **Frontend**: Web3 compatible

## License

MIT License

## Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## Contact

For questions and support, please open an issue in the repository.