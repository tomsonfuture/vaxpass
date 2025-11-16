
**Version:** 1.0.0  
**Summary:** Portable immunization records stored on blockchain  
**Description:** A comprehensive vaccine passport system for secure, verifiable immunization records

## Overview

VaxPass is a decentralized vaccine passport system built on the Stacks blockchain using Clarity smart contracts. It provides a secure, immutable, and portable way to store and verify vaccination records, enabling individuals to maintain ownership of their immunization data while providing verifiable certificates to healthcare providers and institutions.

## Features

### 🔐 Core Security Features
- **Immutable Records**: All vaccination data is stored immutably on the blockchain
- **Decentralized Ownership**: Users maintain complete control over their data
- **Verified Providers**: Only authorized healthcare providers can record vaccinations
- **Certificate Validity**: Automatic expiration tracking for vaccination certificates
- **Tamper-Proof**: Cryptographic security prevents data manipulation

### 👤 User Features
- **Digital Passport Creation**: Users can create their own vaccine passport
- **Multi-Vaccine Support**: Track multiple vaccine types and doses
- **Portable Records**: Access vaccination history from anywhere
- **Real-time Verification**: Instant verification of vaccination status
- **Privacy Control**: Users control who can access their records

### 🏥 Healthcare Provider Features
- **Provider Registration**: Secure registration system for healthcare providers
- **Vaccination Recording**: Record patient vaccinations with complete metadata
- **Batch Tracking**: Track vaccine batch numbers and lot information
- **License Management**: Provider license verification and management
- **Administrative Controls**: Full administrative controls for authorized providers

## Smart Contract Architecture

### Data Structures

#### Vaccines
- Vaccine registration and management
- Support for multiple doses per vaccine
- Active/inactive status tracking

#### Healthcare Providers
- Provider registration with license verification
- Authorization controls
- Location and contact information

#### User Passports
- Individual user vaccination passports
- Personal information storage
- Creation and update tracking

#### Vaccination Records
- Individual vaccination entries
- Complete metadata including batch numbers
- Provider information and verification status

### Key Functions

#### Public Functions
- `create-passport`: Create a new vaccine passport
- `register-vaccine`: Register new vaccine types (admin only)
- `register-provider`: Register healthcare providers (admin only)
- `record-vaccination`: Record new vaccinations (providers only)
- `update-passport`: Update passport information

#### Read-Only Functions
- `get-vaccination-certificate`: Retrieve vaccination certificates
- `verify-vaccination-status`: Verify user vaccination status
- `is-fully-vaccinated`: Check if user is fully vaccinated
- `get-passport`: Get user passport information

## Usage Guide

### For Users

#### 1. Create Your Passport
```clarity
(contract-call? .vaxpass create-passport "John Doe" u123456789)
```

#### 2. View Your Vaccination Status
```clarity
(contract-call? .vaxpass verify-vaccination-status tx-sender u1)
```

#### 3. Get Vaccination Certificate
```clarity
(contract-call? .vaxpass get-vaccination-certificate tx-sender u1 u1)
```

### For Healthcare Providers

#### 1. Record a Vaccination
```clarity
(contract-call? .vaxpass record-vaccination 
  'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE
  u1  ;; vaccine-id
  u1  ;; dose-number
  u1  ;; provider-id
  u1640995200  ;; vaccination-date
  "BATCH123"   ;; batch-number
  "LOT456"     ;; lot-number
  u1672531200  ;; expiration-date
  "Dr. Smith"  ;; administered-by
  "NYC Clinic" ;; location
)
```

### For Administrators

#### 1. Register New Vaccine
```clarity
(contract-call? .vaxpass register-vaccine 
  "COVID-19 mRNA" 
  "Pfizer-BioNTech" 
  u2)
```

#### 2. Register Healthcare Provider
```clarity
(contract-call? .vaxpass register-provider 
  "City Health Clinic"
  "123 Main St, City, State"
  "LIC123456789"
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller not authorized for this action |
| u101 | ERR_INVALID_VACCINE_ID | Invalid vaccine identifier |
| u102 | ERR_INVALID_PROVIDER_ID | Invalid provider identifier |
| u103 | ERR_VACCINE_NOT_FOUND | Vaccine not found in registry |
| u104 | ERR_PROVIDER_NOT_FOUND | Provider not found in registry |
| u105 | ERR_ALREADY_VACCINATED | Vaccination record already exists |
| u106 | ERR_INVALID_DATE | Invalid date provided |
| u107 | ERR_PASSPORT_NOT_FOUND | User passport not found |
| u108 | ERR_PROVIDER_NOT_AUTHORIZED | Provider not authorized |
| u109 | ERR_INVALID_DOSE_NUMBER | Invalid dose number |
| u110 | ERR_CERTIFICATE_EXPIRED | Vaccination certificate expired |

## Security Considerations

### Access Control
- **Contract Owner**: Can register vaccines and providers, pause contract
- **Healthcare Providers**: Can record vaccinations for users
- **Users**: Can create and update their own passports

### Data Validation
- All input data is validated for format and length
- Date validation prevents future dates beyond reasonable limits
- Dose numbers are validated against vaccine requirements

### Privacy Features
- Users control their own passport data
- Only authorized providers can add vaccination records
- Public verification functions enable institutional verification

## Development Setup

### Prerequisites
- [Clarinet CLI](https://github.com/hirosystems/clarinet)
- Node.js (for testing)

### Installation
```bash
# Clone and install dependencies
git clone <repository-url>
cd vaxpass
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Testing
```bash
# Run all tests
clarinet test

# Run specific test
clarinet test tests/vaxpass.test.ts
```

## Deployment

### Testnet Deployment
```bash
clarinet deploy --testnet
```

### Mainnet Deployment
```bash
clarinet deploy --mainnet
```

## API Reference

### Data Types

#### Passport
```clarity
{
  passport-id: uint,
  full-name: (string-ascii 100),
  date-of-birth: uint,
  created-at: uint,
  updated-at: uint,
  active: bool
}
```

#### Vaccination Record
```clarity
{
  provider-id: uint,
  vaccination-date: uint,
  batch-number: (string-ascii 50),
  lot-number: (string-ascii 50),
  expiration-date: uint,
  administered-by: (string-ascii 100),
  location: (string-ascii 100),
  verified: bool,
  created-at: uint
}
```

## Roadmap

### Phase 1 (Current)
- ✅ Basic passport creation
- ✅ Vaccination recording
- ✅ Provider management
- ✅ Certificate generation

### Phase 2 (Future)
- Integration with QR codes
- Mobile app development
- International standards compliance
- Multi-language support

### Phase 3 (Future)
- Cross-chain compatibility
- API for third-party integrations
- Advanced analytics dashboard
- Bulk import/export features

## Contributing

We welcome contributions to VaxPass! Please see our contributing guidelines and submit pull requests for any improvements.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support, please open an issue on our GitHub repository or contact our development team.

---

**Built with ❤️ for public health and blockchain innovation**