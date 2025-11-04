
A blockchain-based keyless entry system built on the Stacks blockchain using Clarity smart contracts. DoorX enables property owners to manage access permissions, grant temporary or permanent entry rights, and maintain an immutable audit trail of all access events.

## Overview

DoorX revolutionizes property access management by eliminating physical keys and centralized access control systems. Property owners can grant, revoke, and monitor access rights directly on the blockchain, ensuring transparency, security, and permanent record-keeping.

## Core Features

### Property Management
- Register properties with unique identifiers
- Transfer property ownership securely
- Deactivate properties when needed
- Track property metadata and status

### Access Control
- Grant permanent or time-limited access rights
- Issue guest passes with expiration timestamps
- Revoke access permissions instantly
- Multi-tiered access levels (owner, resident, guest, service)

### Access Logging
- Immutable record of all entry attempts
- Timestamp verification for each access event
- Success and failure tracking
- Historical audit trail for compliance

### Emergency Controls
- Emergency access override capabilities
- Lockdown mode for security incidents
- Admin-level emergency revocation
- Rapid response mechanisms

## Technical Architecture

### Data Structures
- **Properties Map**: Stores property details, owner information, and active status
- **Access Rights Map**: Manages permanent access permissions with role assignments
- **Temporary Access Map**: Handles time-bound access grants with expiration logic
- **Access Log Map**: Records every access attempt with full audit details

### Access Levels
1. **Owner**: Full control over property and access management
2. **Resident**: Permanent access with limited management capabilities
3. **Guest**: Temporary access with time restrictions
4. **Service**: Scheduled access for maintenance and services

## Usage

### For Property Owners
1. Register your property on the blockchain
2. Grant access to residents, guests, or service providers
3. Set expiration times for temporary access
4. Monitor access logs in real-time
5. Revoke access instantly when needed

### For Access Recipients
1. Receive access grant from property owner
2. Verify access rights before arrival
3. Use blockchain-verified credentials for entry
4. Maintain access for the designated period

## Security Features

- Cryptographic verification of all access attempts
- Time-based access expiration (block height validation)
- Ownership verification before any modifications
- Emergency lockdown capabilities
- Immutable access history

## Installation

```bash
# Clone the project
cd ~/Documents/OCTOBERRESUB/doorx

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to devnet
clarinet deploy --devnet
```

## Project Structure

```
doorx/
├── contracts/
│   └── property-access-control.clar
├── tests/
│   └── property-access-control.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Contract Functions

### Administrative Functions
- `register-property`: Add new property to the system
- `transfer-ownership`: Change property owner
- `deactivate-property`: Disable property access

### Access Management Functions
- `grant-access`: Provide permanent access rights
- `grant-temporary-access`: Issue time-limited access
- `revoke-access`: Remove access permissions
- `update-access-level`: Modify access tier

### Access Validation Functions
- `verify-access`: Check if access is currently valid
- `check-access-expiration`: Validate time-based permissions
- `log-access-attempt`: Record entry attempt

### Query Functions
- `get-property-info`: Retrieve property details
- `get-access-rights`: Check user permissions
- `get-access-log`: View historical access records
- `is-property-owner`: Verify ownership status

## Use Cases

1. **Residential Properties**: Manage apartment access for tenants and guests
2. **Vacation Rentals**: Grant temporary access to short-term renters
3. **Commercial Buildings**: Control office access for employees and visitors
4. **Storage Facilities**: Manage unit access and service provider entry
5. **Shared Workspaces**: Coordinate access across multiple members

## Benefits

- **Elimination of Physical Keys**: No more lost keys or lock changes
- **Remote Access Management**: Grant or revoke access from anywhere
- **Transparent Audit Trail**: Complete history of all access events
- **Time-Sensitive Access**: Automatic expiration for temporary permissions
- **Reduced Administrative Overhead**: Automated access control logic
- **Enhanced Security**: Blockchain-verified credentials

## Future Enhancements

- Integration with IoT smart locks
- Mobile application for access management
- Multi-signature requirements for high-security properties
- Recurring access schedules for service providers
- Analytics and reporting dashboard
- Integration with property management platforms

## License

MIT License

## Support

For questions, issues, or feature requests, please contact the development team.
