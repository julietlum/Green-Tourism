# Eco-Tourism Impact Tracking Smart Contract

## Overview

This smart contract provides a comprehensive system for tracking environmental impact of eco-tourism activities, rewarding sustainable practices, and maintaining transparent records on the Stacks blockchain. The contract enables eco-tourism operators to register their services, allows tourists to book activities, tracks environmental metrics, and distributes rewards based on sustainability practices.

## Features

- **Operator Registration & Verification**: Tourism operators can register and get verified with certification levels
- **Activity Management**: Create and manage eco-tourism activities with detailed environmental parameters
- **Booking System**: Secure booking and payment system for tourism activities
- **Impact Tracking**: Comprehensive environmental impact metrics tracking
- **Verification System**: Third-party verification of environmental claims
- **Reward System**: Token-based rewards for sustainable practices
- **Carbon Offset Market**: Purchase carbon offsets directly through the contract
- **Transparent Records**: All activities and impacts recorded immutably on blockchain

## Contract Architecture

### Key Data Structures

#### Operators
- Principal address and contact information
- Certification level (1-5 stars)
- Verification status
- Sustainability score (0-100)
- Activity statistics

#### Activities
- Operator details and activity information
- Environmental parameters (carbon footprint, conservation contribution)
- Participant capacity and pricing
- Duration and location data
- Verification status

#### Participations
- Tourist booking records
- Sustainability ratings and reviews
- Carbon offset calculations
- Reward earnings
- Completion status

#### Impact Metrics
- Carbon offset tracking
- Waste reduction measurements
- Conservation fund contributions
- Biodiversity and community impact scores
- Water and energy efficiency metrics

## Getting Started

### Prerequisites

- Stacks wallet with STX tokens
- Clarity development environment
- Basic understanding of blockchain transactions

### Deployment

1. Deploy the contract to Stacks blockchain
2. Initialize with contract owner address
3. Set initial parameters (verification scores, carbon offset prices)

## Usage Guide

### For Tourism Operators

#### 1. Register as Operator
```clarity
(contract-call? .eco-tourism register-operator "Operator Name" "Location")
```

#### 2. Create Activity
```clarity
(contract-call? .eco-tourism create-activity 
    "Activity Name"
    "Detailed description"
    "Location" 
    "activity-type"
    max-participants
    price-in-stx
    duration-days
    carbon-footprint-kg
    conservation-percentage
    start-date
    end-date)
```

### For Tourists

#### 1. Book Activity
```clarity
(contract-call? .eco-tourism book-activity activity-id)
```

#### 2. Submit Review After Activity
```clarity
(contract-call? .eco-tourism submit-activity-review 
    participation-id 
    rating-1-to-5 
    "Review text")
```

#### 3. Purchase Carbon Offsets
```clarity
(contract-call? .eco-tourism purchase-carbon-offset kg-co2)
```

#### 4. Claim Rewards
```clarity
(contract-call? .eco-tourism claim-rewards)
```

### For Verifiers (Contract Owner)

#### 1. Verify Operator
```clarity
(contract-call? .eco-tourism verify-operator operator-id certification-level)
```

#### 2. Verify Activity Impact
```clarity
(contract-call? .eco-tourism verify-activity-impact 
    activity-id
    carbon-verified
    impact-verified
    verification-score
    "Documentation"
    "Verification notes")
```

## Read-Only Functions

### Get Information
- `get-operator`: Retrieve operator details
- `get-activity`: Get activity information
- `get-participation`: View participation records
- `get-impact-metrics`: Check environmental impact data
- `get-verification`: View verification status
- `get-user-rewards`: Check user reward balance
- `get-contract-info`: Get contract configuration

### Calculate Impact
- `calculate-activity-impact`: Compute total environmental impact of an activity

## Economic Model

### Pricing Structure
- Activities priced in STX tokens
- Percentage of price goes to conservation fund
- Carbon offset price: 10 STX per kg CO2 (configurable)

### Reward System
- Sustainability bonus based on activity metrics
- Rating bonus from participant reviews
- Carbon offset rewards for environmental contributions
- Referral rewards system

### Conservation Fund
- Percentage of activity prices
- Carbon offset purchases
- Used for reward distribution
- Managed by contract

## Environmental Impact Tracking

### Metrics Monitored
- Carbon footprint per participant
- Total carbon offset achieved
- Waste reduction measurements
- Conservation fund contributions
- Biodiversity impact scores
- Community benefit assessments
- Water conservation data
- Renewable energy usage

### Verification Process
- Third-party impact verification
- Documentation requirements
- Scoring system (0-100)
- Minimum verification thresholds
- Transparent verification records

## Security Features

### Access Control
- Contract owner privileges
- Operator verification requirements
- Participant authentication
- Activity status checks

### Error Handling
- Comprehensive error codes
- Input validation
- Balance checks
- Status verification
- Capacity limits

### Emergency Features
- Contract pause functionality
- Emergency withdrawal (owner only)
- Activity cancellation capabilities

## Error Codes

| Code | Description |
|------|-------------|
| 100 | Unauthorized access |
| 101 | Resource not found |
| 102 | Resource already exists |
| 103 | Invalid amount |
| 104 | Insufficient balance |
| 105 | Invalid parameters |
| 106 | Activity closed |
| 107 | Invalid rating |
| 108 | Verification required |
| 109 | Already participated |
| 110 | Capacity exceeded |
| 111 | Invalid string |
| 112 | Invalid ID |

## Configuration Parameters

### Adjustable Settings
- Minimum verification score (default: 70)
- Carbon offset price (default: 10 STX/kg)
- Contract pause status
- Operator certification levels

### Limits and Constraints
- Maximum string lengths for inputs
- Participant capacity limits
- Carbon footprint reasonable limits
- Conservation contribution percentages
- Activity duration restrictions

## Integration Guide

### Frontend Integration
- Use Stacks.js for wallet connections
- Implement activity browsing interface
- Build booking and payment flows
- Create impact dashboard
- Develop reward tracking system

### API Endpoints
- Read-only functions for data retrieval
- Transaction building for user actions
- Event monitoring for updates
- Reward calculation utilities