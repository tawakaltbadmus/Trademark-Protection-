# Trademark Protection Smart Contract

A comprehensive Clarity smart contract for managing trademark registration, licensing, and dispute resolution on the Stacks blockchain.

## Overview

This smart contract provides a decentralized trademark protection system enabling users to register trademarks, manage ownership transfers, grant licenses, and handle disputes in a trustless environment.

## Features

### 🏷️ Trademark Registration
- Register unique trademark names with metadata
- Automatic expiry management with configurable duration
- Registration fees in STX tokens
- Category-based organization

### 👥 Ownership Management  
- Transfer trademark ownership between users
- Automatic user trademark counting
- Owner-only operations with authorization checks
- Expired trademark protection

### 📄 Licensing System
- Grant time-bound licenses to other users
- Configurable royalty rates (0-100%)
- Custom licensing terms and conditions
- License validation and tracking

### ⚖️ Dispute Resolution
- File disputes against existing trademarks
- Anti-spam protection through dispute fees
- Status tracking (pending/resolved)
- Challenge system for trademark validity

## Contract Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `REGISTRATION_FEE` | 1,000,000 µSTX | Cost to register new trademark |
| `RENEWAL_FEE` | 500,000 µSTX | Cost to renew existing trademark |
| `DISPUTE_FEE` | 2,000,000 µSTX | Cost to file trademark dispute |

## Public Functions

### Registration & Management

#### `register-trademark`
```clarity
(register-trademark name description category duration-blocks metadata-uri)
```
Registers a new trademark with specified parameters.

**Parameters:**
- `name` (string-ascii 100): Unique trademark name
- `description` (string-ascii 500): Trademark description
- `category` (string-ascii 50): Business category
- `duration-blocks` (uint): Registration duration in blocks
- `metadata-uri` (optional string-ascii 200): Optional metadata URL

**Returns:** `(response uint uint)` - Trademark ID on success

#### `renew-trademark`
```clarity
(renew-trademark trademark-id additional-blocks)
```
Extends trademark registration period.

#### `transfer-trademark`
```clarity
(transfer-trademark trademark-id new-owner)
```
Transfers trademark ownership to another principal.

### Licensing

#### `grant-license`
```clarity
(grant-license trademark-id licensee duration-blocks royalty-rate terms)
```
Grants usage license to another user.

**Parameters:**
- `royalty-rate`: Percentage (0-10000 = 0-100%)
- `terms`: License conditions and terms

### Disputes

#### `file-dispute`
```clarity
(file-dispute trademark-id reason)
```
Files a dispute against an existing trademark.

## Read-Only Functions

### Query Functions

- `get-trademark(trademark-id)` - Retrieve trademark details
- `get-trademark-by-name(name)` - Find trademark by name
- `get-license(trademark-id, licensee)` - Get license information
- `get-dispute(dispute-id)` - Retrieve dispute details
- `is-trademark-valid(trademark-id)` - Check trademark validity
- `get-user-trademark-count(owner)` - Count user's trademarks
- `get-contract-balance()` - View contract's STX balance

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR_NOT_AUTHORIZED` | Unauthorized operation |
| u101 | `ERR_TRADEMARK_EXISTS` | Trademark name already taken |
| u102 | `ERR_TRADEMARK_NOT_FOUND` | Trademark doesn't exist |
| u103 | `ERR_INVALID_EXPIRY` | Invalid duration parameter |
| u104 | `ERR_EXPIRED_TRADEMARK` | Trademark has expired |
| u105 | `ERR_INSUFFICIENT_PAYMENT` | Insufficient STX balance |
| u106 | `ERR_DISPUTE_EXISTS` | Dispute already filed |
| u107 | `ERR_LICENSE_EXISTS` | License already granted |
| u108 | `ERR_INVALID_INPUT` | Invalid input parameters |

## Security Features

### Input Validation
- String length validation for all text inputs
- Numeric range validation for durations and rates
- Trademark existence verification
- Owner authorization checks

### Economic Security
- Registration and renewal fees prevent spam
- Dispute fees discourage frivolous challenges
- Automatic fee collection and contract funding

### Access Control
- Owner-only operations for sensitive functions
- Principal-based authorization system
- Expired trademark protection

## Usage Examples

### Register a Trademark
```clarity
(contract-call? .trademark-contract register-trademark
  "MyBrand" 
  "Premium consumer electronics brand"
  "Electronics"
  u144000  ;; ~1 year (assuming 10 min blocks)
  (some "https://mybrand.com/metadata.json")
)
```

### Grant License
```clarity
(contract-call? .trademark-contract grant-license
  u1        ;; trademark-id
  'SP1234...  ;; licensee principal
  u52560    ;; ~1 year duration
  u500      ;; 5% royalty
  "Standard licensing agreement with attribution requirements"
)
```

### File Dispute
```clarity
(contract-call? .trademark-contract file-dispute
  u1  ;; trademark-id
  "Prior use evidence: operated similar business since 2020"
)
```

## Development

### Prerequisites
- Clarity CLI tools
- Stacks node (for testnet/mainnet deployment)
- STX tokens for transaction fees

### Testing
The contract includes comprehensive input validation and error handling. All functions should be tested with:
- Valid inputs for success cases
- Invalid inputs for error handling
- Edge cases for boundary conditions

