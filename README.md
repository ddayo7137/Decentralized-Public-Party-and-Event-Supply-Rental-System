# Decentralized Public Party and Event Supply Rental System

A comprehensive blockchain-based system for managing party and event equipment rentals, built on the Stacks blockchain using Clarity smart contracts.

## System Overview

This decentralized system consists of five interconnected smart contracts that manage the complete lifecycle of party and event equipment rentals:

### Core Contracts

1. **Event Rental Licensing Contract** (`event-rental-licensing.clar`)
    - Issues and manages rental business permits
    - Tracks licensing status and renewal dates
    - Handles licensing fees and compliance

2. **Equipment Safety Inspection Contract** (`equipment-safety-inspection.clar`)
    - Manages safety certifications for rental equipment
    - Tracks inspection schedules and results
    - Ensures compliance with safety standards

3. **Setup Service Coordination Contract** (`setup-service-coordination.clar`)
    - Coordinates delivery, setup, and pickup services
    - Manages service provider assignments
    - Tracks service completion and quality ratings

4. **Damage Deposit Management Contract** (`damage-deposit-management.clar`)
    - Handles security deposits for equipment rentals
    - Manages damage assessments and claims
    - Processes deposit returns and deductions

5. **Special Event Coordination Contract** (`special-event-coordination.clar`)
    - Coordinates equipment for large public events
    - Manages multi-vendor collaborations
    - Handles festival and special event logistics

## Key Features

- **Decentralized Licensing**: Automated permit issuance and renewal
- **Safety Compliance**: Blockchain-verified equipment inspections
- **Service Coordination**: Transparent service provider management
- **Deposit Protection**: Secure and fair deposit handling
- **Event Management**: Comprehensive special event coordination

## Contract Interactions

The contracts work together to provide a complete rental ecosystem:
- Licensing enables equipment rental operations
- Safety inspections ensure equipment compliance
- Service coordination manages logistics
- Deposit management protects all parties
- Special event coordination handles large-scale events

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for testing

### Installation

\`\`\`bash
git clone <repository-url>
cd party-rental-system
npm install
clarinet check
\`\`\`

### Testing

\`\`\`bash
npm test
\`\`\`

### Deployment

\`\`\`bash
clarinet deploy --testnet
\`\`\`

## Contract Functions

### Event Rental Licensing
- \`apply-for-license\`: Submit license application
- \`approve-license\`: Approve license application
- \`renew-license\`: Renew existing license
- \`revoke-license\`: Revoke license for violations

### Equipment Safety Inspection
- \`register-equipment\`: Register equipment for inspection
- \`schedule-inspection\`: Schedule safety inspection
- \`complete-inspection\`: Record inspection results
- \`update-safety-status\`: Update equipment safety status

### Setup Service Coordination
- \`register-service-provider\`: Register delivery/setup service
- \`request-service\`: Request setup/delivery service
- \`assign-service\`: Assign service to provider
- \`complete-service\`: Mark service as completed

### Damage Deposit Management
- \`create-deposit\`: Create security deposit
- \`assess-damage\`: Assess equipment damage
- \`process-claim\`: Process damage claim
- \`release-deposit\`: Release deposit back to renter

### Special Event Coordination
- \`register-event\`: Register special event
- \`coordinate-vendors\`: Coordinate multiple vendors
- \`allocate-equipment\`: Allocate equipment to event
- \`finalize-event\`: Complete event coordination

## Error Codes

Each contract uses specific error codes for different failure scenarios:
- \`ERR-NOT-AUTHORIZED\` (u100): Unauthorized access
- \`ERR-INVALID-INPUT\` (u101): Invalid input parameters
- \`ERR-NOT-FOUND\` (u102): Resource not found
- \`ERR-ALREADY-EXISTS\` (u103): Resource already exists
- \`ERR-INSUFFICIENT-FUNDS\` (u104): Insufficient payment
- \`ERR-EXPIRED\` (u105): License or certification expired

## Security Considerations

- All contracts implement proper authorization checks
- Deposit handling includes multi-signature requirements
- Equipment safety data is immutable once recorded
- Service ratings prevent manipulation through blockchain verification

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.
