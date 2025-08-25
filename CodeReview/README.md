# CodeReview - Decentralized Code Audit Network

A decentralized smart contract platform built on Stacks blockchain that facilitates secure code auditing through a network of bonded security researchers and developers.

## Overview

CodeReview creates a trustless ecosystem where:
- **Developers** can submit their code projects for security auditing
- **Security Auditors** stake tokens to participate in the network and earn bounties
- **Community members** can object to audit results to maintain quality
- **Platform administrators** manage network parameters and ensure integrity

## Features

### 🔐 **Bonded Security Model**
- Auditors must bond STX tokens to participate
- Bonds ensure accountability and quality of audits
- Withdrawal restrictions prevent malicious behavior

### 💰 **Incentive System**
- Auditors earn bounties for completed audits
- Reputation scores track auditor performance
- Transparent earning calculations

### 🛡️ **Quality Assurance**
- Community objection mechanism for disputed audits
- Multi-status project lifecycle management
- Comprehensive audit tracking and history

### 📊 **Transparency**
- All audit data stored on-chain
- Public access to project and auditor statistics
- Immutable audit trail with timestamps

## Contract Architecture

### Data Structures

#### CodeRepository
Stores project information:
```clarity
{
    developer: principal,
    codebase-hash: (string-ascii 64),
    status: (string-ascii 20),
    audit-count: uint,
    total-security-score: uint,
    creation-time: uint
}
```

#### SecurityAudits
Tracks individual audit submissions:
```clarity
{
    security-score: uint,
    findings-hash: (string-ascii 64),
    timestamp: uint,
    status: (string-ascii 20)
}
```

#### SecurityAuditors
Manages auditor profiles:
```clarity
{
    bond: uint,
    audit-count: uint,
    reputation-score: uint,
    status: (string-ascii 20)
}
```

## Usage Guide

### For Developers

#### 1. Submit a Project
```clarity
(submit-project "abc123def456..." u1)
```
- `codebase-hash`: SHA-256 hash of your codebase
- `project-id`: Unique identifier for your project

**Requirements:**
- Valid non-empty codebase hash
- Unique project ID
- No duplicate submissions

#### 2. Update Project Status
```clarity
(update-project-status u1 "certified")
```
**Available statuses:**
- `"pending"` - Awaiting audits
- `"audited"` - Has received audits
- `"rejected"` - Developer rejected
- `"certified"` - Final approval

### For Security Auditors

#### 1. Register as Auditor
```clarity
(register-auditor)
```
**Requirements:**
- Minimum bond amount in STX (default: 100 STX)
- Sufficient STX balance
- Not already registered

#### 2. Submit Security Audit
```clarity
(submit-audit u1 u85 "findings123abc...")
```
- `project-id`: Target project ID
- `security-score`: Score from 0-100
- `findings-hash`: Hash of audit findings document

**Requirements:**
- Must be registered active auditor
- Cannot audit own projects
- Score must be 0-100
- Valid findings hash
- No duplicate audits for same project

#### 3. Withdraw Bond
```clarity
(withdraw-bond)
```
**Requirements:**
- Auditor status must be "paused" or "inactive"
- Only withdraws your own bond

### For Community Members

#### Object to Audit Results
```clarity
(object-audit u1 'SP1ABC... "Audit appears incomplete and lacks proper analysis")
```
- `project-id`: Project being contested
- `auditor`: Principal of auditor being challenged
- `reason`: Detailed objection reason

**Requirements:**
- Pay objection fee (equal to minimum bond)
- Cannot object to your own audits
- Must provide valid reason

## Administrative Functions

### Update Platform Settings
```clarity
(update-platform-settings u150 u75)
```
- Updates minimum bond and audit bounty amounts
- Only callable by lead developer

### Suspend Auditor
```clarity
(suspend-auditor 'SP1ABC...)
```
- Changes auditor status to "paused"
- Only callable by lead developer

## Read-Only Functions

### Get Project Information
```clarity
(get-project-details u1)
```
Returns complete project data including audit statistics.

### Get Audit Details
```clarity
(get-audit-details u1 'SP1ABC...)
```
Returns specific audit submission details.

### Get Auditor Profile
```clarity
(get-auditor-details 'SP1ABC...)
```
Returns auditor statistics and status.

### Calculate Auditor Earnings
```clarity
(get-auditor-earnings 'SP1ABC...)
```
Returns total STX earned from completed audits.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-NOT-AUTHORIZED | Insufficient permissions |
| 101 | ERR-PROJECT-NOT-FOUND | Project doesn't exist |
| 102 | ERR-ALREADY-AUDITED | Duplicate audit attempt |
| 103 | ERR-INVALID-SECURITY-SCORE | Score outside 0-100 range |
| 104 | ERR-INSUFFICIENT-BALANCE | Insufficient STX balance |
| 105 | ERR-NOT-AUDITOR | Not registered as auditor |
| 106 | ERR-PROJECT-EXISTS | Project ID already taken |
| 107 | ERR-EMPTY-HASH | Hash parameter cannot be empty |
| 108 | ERR-INVALID-ID | Invalid project ID |
| 109 | ERR-EMPTY-REASON | Objection reason required |
| 110 | ERR-SELF-OBJECTION | Cannot object to own audit |
| 111 | ERR-EMPTY-STATUS | Status cannot be empty |
| 112 | ERR-INVALID-STATUS | Status not in allowed list |
| 113 | ERR-ALREADY-REGISTERED | Already registered as auditor |

## Economic Model

### Default Parameters
- **Minimum Bond**: 100 STX
- **Audit Bounty**: 50 STX per audit
- **Objection Fee**: Equal to minimum bond

### Earning Potential
Auditors earn bounties for each completed audit:
```
Total Earnings = Audit Count × Bounty Amount
```

### Risk Management
- Bonds at risk for malicious behavior
- Community objection system
- Administrative oversight capabilities

## Security Considerations

### Audit Quality
- Reputation scoring system
- Community objection mechanism
- Administrative suspension powers

### Financial Security
- Bonded participation model
- Objection fees prevent spam
- Contract holds all bonded funds

### Access Control
- Function-level authorization checks
- Status-based permissions
- Lead developer administrative controls

## Deployment Requirements

### Prerequisites
- Stacks blockchain node access
- STX tokens for bonding and bounties
- Clarinet for testing (recommended)

### Contract Variables
Set initial values for:
- `min-bond`: Minimum auditor bond amount
- `audit-bounty`: Bounty per audit
- `lead-developer`: Administrative principal

## Integration Examples

### Web3 Frontend Integration
```javascript
// Submit project example
const projectHash = await calculateCodebaseHash(codebase);
const projectId = generateUniqueId();

await contractCall({
  contractAddress: 'SP1ABC...',
  contractName: 'codereview',
  functionName: 'submit-project',
  functionArgs: [
    stringAsciiCV(projectHash),
    uintCV(projectId)
  ]
});
```

### Monitoring Audit Status
```javascript
// Check project audit status
const projectDetails = await contractCall({
  contractAddress: 'SP1ABC...',
  contractName: 'codereview',
  functionName: 'get-project-details',
  functionArgs: [uintCV(projectId)]
});
```

## Roadmap

### Phase 1 (Current)
- ✅ Core auditing functionality
- ✅ Bonded auditor system
- ✅ Basic reputation tracking

### Phase 2 (Planned)
- 🔄 Advanced reputation algorithms
- 🔄 Multi-signature audit requirements
- 🔄 Automated vulnerability scanning integration

### Phase 3 (Future)
- 📋 Cross-chain audit support
- 📋 AI-assisted audit verification
- 📋 Insurance fund for certified projects

## Contributing

1. Fork the repository
2. Create feature branch
3. Add comprehensive tests
4. Submit pull request with detailed description
