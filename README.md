# Mastery Path - Competency-Based Certification Smart Contract

A decentralized certification system built on the Stacks blockchain that enables skill verification, employer integration, and on-chain reputation scoring.

## Overview

Mastery Path is a smart contract that creates a trustless ecosystem for:
- **Learners**: Build verifiable on-chain skill credentials and reputation
- **Employers**: Issue verified certifications and validate candidate skills
- **Organizations**: Access transparent, immutable skill verification records

## Key Features

### 🏢 Employer Management
- Employer registration and verification system
- Verified employer status for enhanced credibility
- Employer-specific certification authority

### 📜 Certification System
- Issue competency-based certifications (1-5 skill levels)
- Support for both employer-issued and self-certifications
- Automatic verification for employer-issued credentials
- Immutable certification records with timestamps

### ⭐ Reputation System
- **Overall Reputation**: Aggregate scores across all skills
- **Skill-Specific Reputation**: Detailed competency tracking per skill
- **Dynamic Scoring**: Weighted scoring that rewards employer validation
- **Employer Endorsements**: Additional validation from verified employers

### 🔗 Employer Integration
- Employers can issue verified certifications
- Post-certification endorsement system
- Higher reputation scores for employer-backed credentials

## Architecture

### Data Structures

#### Employers
```clarity
{
  name: (string-ascii 50),
  wallet: principal,
  verified: bool,
  registration-block: uint
}
```

#### Certifications
```clarity
{
  learner: principal,
  skill-name: (string-ascii 50),
  competency-level: uint, ;; 1-5 scale
  issuer: principal,
  employer-id: (optional uint),
  issue-block: uint,
  verified: bool
}
```

#### Learner Reputation
```clarity
{
  total-score: uint,
  certification-count: uint,
  employer-endorsed: uint,
  last-updated: uint
}
```

#### Skill Reputation
```clarity
{
  level: uint,           ;; Highest competency level achieved
  certifications: uint,  ;; Number of certifications for this skill
  employer-validations: uint, ;; Employer endorsements
  score: uint           ;; Total skill-specific score
}
```

## Scoring System

### Base Scoring
- **Self-Certification**: Competency Level × 10 points
- **Employer-Issued**: Competency Level × 20 points
- **Employer Endorsement**: +25 bonus points

### Example Scoring
- Level 3 Self-Certification = 30 points
- Level 3 Employer-Issued = 60 points
- Employer Endorsement = +25 points
- **Total**: 115 points for a fully endorsed Level 3 skill

## Functions

### Read-Only Functions

#### `get-employer (employer-id uint)`
Returns employer information by ID.

#### `get-certification (certification-id uint)`
Returns certification details by ID.

#### `get-learner-reputation (learner principal)`
Returns overall reputation metrics for a learner.

#### `get-skill-reputation (learner principal) (skill string-ascii)`
Returns skill-specific reputation data.

#### `is-employer-verified (employer-id uint)`
Checks if an employer is verified.

### Public Functions

#### `register-employer (name string-ascii)`
Registers a new employer. Returns employer ID.
- **Caller**: Any principal (pending verification)
- **Requirements**: Unique wallet address

#### `verify-employer (employer-id uint)`
Verifies an employer (contract owner only).
- **Caller**: Contract owner only
- **Effect**: Enables employer to issue verified certifications

#### `issue-certification (learner principal, skill-name string-ascii, competency-level uint, employer-id optional)`
Issues a new certification.
- **Caller**: Anyone (for self-certifications) or verified employers
- **Requirements**: 
  - Competency level 1-5
  - If employer-id provided, caller must be that employer
- **Effect**: Creates certification and updates reputation

#### `endorse-certification (certification-id uint)`
Endorses an existing certification.
- **Caller**: Verified employers only
- **Effect**: Adds employer endorsement and reputation boost

## Usage Examples

### For Learners

1. **Self-Certify a Skill**:
   ```clarity
   (contract-call? .mastery-path issue-certification 
     'SP1ABC...LEARNER
     "JavaScript"
     u3
     none)
   ```

2. **Check Your Reputation**:
   ```clarity
   (contract-call? .mastery-path get-learner-reputation 'SP1ABC...LEARNER)
   ```

### For Employers

1. **Register as Employer**:
   ```clarity
   (contract-call? .mastery-path register-employer "Tech Corp Inc")
   ```

2. **Issue Verified Certification**:
   ```clarity
   (contract-call? .mastery-path issue-certification
     'SP1ABC...LEARNER
     "React Development"
     u4
     (some u1)) ;; employer-id
   ```

3. **Endorse Existing Certification**:
   ```clarity
   (contract-call? .mastery-path endorse-certification u5)
   ```

## Deployment

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment
- STX tokens for transaction fees

### Local Testing
```bash
# Clone repository
git clone <repository-url>
cd mastery-path

# Check contract syntax
clarinet check

# Run tests
npm install
npm test

# Start local devnet
clarinet integrate
```

### Mainnet Deployment
```bash
# Deploy to mainnet
clarinet deploy --network mainnet
```

## Security Features

- **Authorization Checks**: Employer verification and ownership validation
- **Input Validation**: Competency level bounds and data integrity
- **Immutable Records**: All certifications permanently stored on-chain
- **Transparent Verification**: Public read access to all reputation data

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 100  | ERR-OWNER-ONLY | Function restricted to contract owner |
| 101  | ERR-NOT-FOUND | Requested entity does not exist |
| 102  | ERR-UNAUTHORIZED | Caller lacks required permissions |
| 103  | ERR-ALREADY-EXISTS | Entity already registered |
| 104  | ERR-INVALID-INPUT | Invalid parameter values |

## Integration Guide

### For HR Platforms
```javascript
// Check candidate reputation
const reputation = await contractCall({
  contractName: 'mastery-path',
  functionName: 'get-learner-reputation',
  functionArgs: [principalCV(candidateAddress)]
});

// Verify skill competency
const skillRep = await contractCall({
  contractName: 'mastery-path',
  functionName: 'get-skill-reputation',
  functionArgs: [principalCV(candidateAddress), stringAsciiCV("JavaScript")]
});
```

### For Learning Management Systems
```javascript
// Issue certification upon course completion
await contractCall({
  contractName: 'mastery-path',
  functionName: 'issue-certification',
  functionArgs: [
    principalCV(studentAddress),
    stringAsciiCV(skillName),
    uintCV(competencyLevel),
    someCV(uintCV(employerId))
  ]
});
```

## Roadmap

### Phase 1 (Current)
- ✅ Basic certification system
- ✅ Employer registration and verification
- ✅ Reputation scoring
- ✅ Employer endorsements

### Phase 2 (Planned)
- 🔄 Skill categories and hierarchies
- 🔄 Certification expiration dates
- 🔄 Batch certification operations
- 🔄 Advanced reputation algorithms

### Phase 3 (Future)
- 📋 Integration with major job platforms
- 📋 Employer reputation system
- 📋 Certification marketplace
- 📋 Cross-chain interoperability

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

- **Documentation**: [Link to detailed docs]
- **Discord**: [Community chat]
- **GitHub Issues**: [Bug reports and feature requests]
- **Email**: support@masterypath.io
