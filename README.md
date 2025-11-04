# Vaccine Distribution Tracking

A blockchain-based cold chain vaccine distribution platform for tracking inventory, managing appointments, recording administrations, and monitoring adverse events while ensuring cold chain compliance.

## Overview

This platform provides a decentralized solution for managing the entire vaccine distribution lifecycle, from inventory tracking to adverse event reporting. Built on the Stacks blockchain using Clarity smart contracts, it ensures transparency, immutability, and regulatory compliance throughout the vaccine distribution process.

## Features

### 1. Inventory Management
- Track vaccine batches with unique identifiers
- Monitor vaccine quantities and storage locations
- Record manufacturing dates and expiration dates
- Manage different vaccine types and manufacturers

### 2. Appointment Scheduling
- Create and manage vaccination appointments
- Track appointment status (scheduled, completed, cancelled)
- Link appointments to specific patients and vaccine batches
- Support for bulk appointment creation

### 3. Administration Records
- Record vaccine administrations with timestamp verification
- Link administered vaccines to specific batches for traceability
- Track healthcare provider information
- Maintain patient vaccination history

### 4. Adverse Event Reporting
- Document adverse events following vaccination
- Classify events by severity level
- Enable timely reporting to health authorities
- Track follow-up actions and outcomes

### 5. Cold Chain Compliance
- Monitor temperature conditions during storage and transport
- Alert on temperature excursions
- Maintain compliance audit trails
- Verify vaccine integrity before administration

## Smart Contract: vaccine-coordinator

The `vaccine-coordinator` contract manages all core functionality through the following capabilities:

- **Vaccine Batch Registration**: Register new vaccine batches with complete metadata
- **Inventory Tracking**: Real-time monitoring of vaccine stock levels
- **Appointment Management**: Schedule and manage vaccination appointments
- **Administration Recording**: Document vaccine administrations with full traceability
- **Adverse Event Logging**: Capture and report adverse events
- **Cold Chain Monitoring**: Track temperature and storage compliance
- **Access Control**: Role-based permissions for healthcare providers and administrators

## Technical Architecture

### Contract Structure
- Data maps for storing vaccine batches, appointments, and administration records
- Counter variables for generating unique identifiers
- Error codes for comprehensive error handling
- Public functions for state-changing operations
- Read-only functions for data queries

### Data Models
- **Vaccine Batch**: batch-id, vaccine-type, manufacturer, quantity, manufacture-date, expiration-date, storage-location, temperature-status
- **Appointment**: appointment-id, patient-id, scheduled-time, vaccine-type, status, healthcare-provider
- **Administration Record**: record-id, patient-id, vaccine-batch-id, administration-date, administrator, location
- **Adverse Event**: event-id, patient-id, administration-record-id, event-description, severity, report-date

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Smart contract development tool
- Node.js and npm (for testing)
- Git

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Vaccine-distribution-tracking
```

2. Install dependencies:
```bash
npm install
```

### Development

1. Check contract syntax:
```bash
clarinet check
```

2. Run tests:
```bash
clarinet test
```

3. Open Clarinet console:
```bash
clarinet console
```

## Usage Examples

### Registering a Vaccine Batch
```clarity
(contract-call? .vaccine-coordinator register-vaccine-batch 
  "Pfizer-BioNTech" 
  "Pfizer Inc." 
  u1000 
  u1704067200 
  u1735689600 
  "Facility A - Freezer 1")
```

### Creating an Appointment
```clarity
(contract-call? .vaccine-coordinator create-appointment 
  'SP123...PATIENT 
  u1704153600 
  "Pfizer-BioNTech")
```

### Recording Administration
```clarity
(contract-call? .vaccine-coordinator record-administration 
  'SP123...PATIENT 
  u1 
  'SP456...PROVIDER 
  "Clinic A")
```

### Reporting Adverse Event
```clarity
(contract-call? .vaccine-coordinator report-adverse-event 
  'SP123...PATIENT 
  u1 
  "Mild fever and fatigue" 
  u1)
```

## Security Considerations

- Only authorized healthcare providers can record administrations
- Contract owner has administrative privileges for batch registration
- All transactions are recorded immutably on the blockchain
- Patient privacy is maintained through principal-based identification
- Temperature monitoring ensures vaccine efficacy

## Testing

The project includes comprehensive test suites covering:
- Vaccine batch registration and validation
- Appointment scheduling and management
- Administration recording with authorization checks
- Adverse event reporting workflows
- Cold chain compliance monitoring
- Error handling and edge cases

Run tests with:
```bash
npm test
```

## Deployment

### Testnet Deployment
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Support

For questions or issues:
- Open an issue on GitHub
- Contact the development team
- Review documentation at [Clarity Documentation](https://docs.stacks.co/clarity)

## Acknowledgments

- Built with Clarity smart contract language
- Powered by Stacks blockchain
- Developed with Clarinet framework

---

**Important**: This system handles sensitive healthcare data. Ensure compliance with HIPAA, GDPR, and other relevant healthcare data protection regulations in your jurisdiction.
