
A blockchain-based solution for NGOs and humanitarian organizations to coordinate shared logistics equipment during relief operations. This system enables transparent tracking of equipment usage, rental payments, maintenance schedules, and equipment availability across multiple relief organizations.

## Overview

The Relief Equipment Rental System addresses the challenge of efficiently sharing expensive logistics equipment (generators, water purification units, medical equipment, vehicles, etc.) among NGOs working in disaster relief and humanitarian contexts. By leveraging blockchain technology, the system provides:

- **Transparent Equipment Registry**: All equipment details, ownership, and availability tracked on-chain
- **Automated Rental Management**: Smart contract-enforced rental agreements with payment tracking
- **Usage History**: Complete audit trail of equipment usage and condition reports
- **Payment Settlement**: Secure on-chain payment handling between organizations
- **Maintenance Tracking**: Schedule and record equipment maintenance activities
- **Equipment Rating System**: Organizations can rate equipment condition and reliability

## Core Features

### Equipment Management
- Register relief equipment with detailed specifications
- Update equipment status (available, rented, maintenance, retired)
- Track equipment location and current custodian
- Record equipment condition and maintenance history

### Rental Operations
- Create rental requests with specified duration and terms
- Approve or decline rental requests
- Automatic rental expiration and extension handling
- Security deposit management
- Late return penalty calculations

### Payment System
- Rental fee calculation based on equipment type and duration
- Security deposit holding and release
- Payment history tracking
- Support for both daily and hourly rental rates

### Maintenance Records
- Schedule preventive maintenance
- Log maintenance activities and repairs
- Track maintenance costs
- Equipment downtime recording

## Contract Architecture

The system is built as a single comprehensive Clarity smart contract that manages:

1. **Equipment Registry**: Stores all equipment data including specs, ownership, and status
2. **Rental Records**: Tracks active and historical rentals
3. **Payment Ledger**: Records all financial transactions
4. **Maintenance Logs**: Maintains equipment service history
5. **Organization Profiles**: Manages NGO memberships and ratings

## Use Cases

- **Disaster Response Coordination**: Multiple NGOs sharing generators and communication equipment at a disaster site
- **Medical Equipment Pooling**: Healthcare NGOs sharing mobile clinics and medical devices
- **Vehicle Fleet Sharing**: Transportation equipment rental among relief organizations
- **Water & Sanitation**: Shared use of water purification and sanitation equipment
- **Communications**: Satellite phones and radio equipment rental during emergencies

## Security Features

- Equipment ownership verification
- Rental authorization checks
- Payment escrow for security deposits
- Protection against double-booking
- Immutable audit trail

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
cd relief-equipment-rental
clarinet check
```

### Testing

```bash
clarinet test
```

## Project Structure

```
relief-equipment-rental/
├── contracts/
│   └── equipment-rental.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Technical Specifications

- **Language**: Clarity
- **Platform**: Stacks Blockchain
- **Development Tool**: Clarinet
- **Testing Framework**: Clarinet Test Suite

## Data Models

### Equipment
- Equipment ID
- Equipment type and specifications
- Owner organization
- Current status and location
- Rental rate and deposit requirements
- Condition rating
- Maintenance schedule

### Rental Agreement
- Rental ID
- Equipment reference
- Renting organization
- Start and end dates
- Payment terms
- Status tracking

### Payment Record
- Transaction ID
- Amount and type (rental fee, deposit, penalty)
- Payer and recipient
- Timestamp

## Future Enhancements

- Multi-equipment bundle rentals
- Insurance integration
- Real-time equipment tracking (IoT integration)
- Automated damage assessment
- Cross-organization reputation system

## License

MIT License

## Contact & Support

For questions and support, please open an issue in the project repository.
