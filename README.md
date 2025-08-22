# Trainchain - Apprenticeship Credential NFTs

Trainchain is a Clarity smart contract that enables the creation, management, and verification of apprenticeship credentials as NFTs on the Stacks blockchain. The contract provides a decentralized system for issuing tamper-proof digital certificates that represent completed apprenticeship programs.

## Features

- **NFT-based Credentials**: Each apprenticeship completion is represented as a unique non-fungible token
- **Authorized Issuers**: Only authorized organizations can issue credentials
- **Program Management**: Structured apprenticeship programs with verification
- **Marketplace Integration**: Credentials can be listed and traded on an integrated marketplace
- **Batch Issuance**: Efficiently issue credentials to multiple apprentices at once
- **Verification System**: Built-in verification of credential authenticity and validity

## Core Functions

### Authorization Management

- `authorize-issuer` - Grant issuing authority to an organization
- `revoke-issuer` - Remove issuing authority from an organization
- `is-authorized-issuer` - Check if a principal can issue credentials

### Program Management

- `register-apprenticeship-program` - Create a new apprenticeship program
- `deactivate-program` - Deactivate an existing program
- `get-program-info` - Retrieve program details

### Credential Issuance

- `issue-credential` - Issue a single credential NFT
- `batch-issue-credentials` - Issue multiple credentials in one transaction
- `update-credential-grade` - Modify the grade of an existing credential

### Verification & Queries

- `verify-credential` - Verify and retrieve credential details
- `get-credential-metadata` - Get full metadata for a credential
- `get-program-credential-count` - Count credentials issued for a program
- `get-issuer-stats` - Get statistics for an issuer

### Marketplace

- `list-in-market` - List a credential for sale
- `unlist-in-market` - Remove a credential from the marketplace
- `buy-in-market` - Purchase a credential from the marketplace
- `get-market-listing` - View marketplace listing details

## Usage Examples

### Initialize as Contract Owner

```clarity
;; Authorize a training organization
(contract-call? .trainchain authorize-issuer 'SP1ABC...)

;; Register a new apprenticeship program
(contract-call? .trainchain register-apprenticeship-program "cybersecurity-fundamentals")
```

### Issue Credentials (Authorized Issuer)

```clarity
;; Issue a single credential
(contract-call? .trainchain issue-credential 
  'SP2DEF...
  "blockchain-development"
  "intermediate"
  0x1234567890abcdef
  "smart-contracts"
  u12
  "A+"
)

;; Batch issue credentials
(contract-call? .trainchain batch-issue-credentials
  (list 'SP2DEF... 'SP3GHI...)
  "web3-security"
  "beginner"
  "penetration-testing"
  u6
  "B+"
)
```

### Verify Credentials

```clarity
;; Verify a credential
(contract-call? .trainchain verify-credential u1)

;; Get credential metadata
(contract-call? .trainchain get-credential-metadata u1)
```

### Marketplace Operations

```clarity
;; List credential for sale
(contract-call? .trainchain list-in-market u1 u1000000 tx-sender)

;; Purchase a credential
(contract-call? .trainchain buy-in-market u1)
```

## Credential Metadata Structure

Each credential contains:
- `apprentice`: The principal who earned the credential
- `program-name`: Name of the apprenticeship program
- `issuing-authority`: The organization that issued the credential
- `completion-date`: Block height when credential was issued
- `skill-level`: Level achieved (beginner/intermediate/advanced/expert)
- `verification-hash`: Cryptographic hash for authenticity
- `specialization`: Specific area of expertise
- `duration-months`: Length of the apprenticeship program
- `grade`: Performance grade achieved

## Error Codes

- `u100`: Owner only operation
- `u101`: Not token owner
- `u102`: Listing already exists
- `u103`: Wrong commission
- `u104`: Listing not found
- `u105`: NFT not found
- `u106`: Sender equals recipient
- `u107`: Invalid apprenticeship
- `u108`: Credential already exists
- `u109`: Unauthorized issuer
- `u110`: Invalid skill level

## Pre-configured Programs

The contract initializes with three default apprenticeship programs:
- `blockchain-development`
- `web3-security`
- `smart-contract-auditing`

## Development

To test the contract:

```bash
npm install
npm test
```

To check contract validity:

```bash
clarinet check
```
