# JobVerify

A privacy-preserving employment verification smart contract for the Stacks blockchain that allows users to prove their employment status or income bracket without disclosing sensitive information like employer name, exact salary, or job title.

## Overview

JobVerify is a Clarity smart contract that enables authorized verifiers (such as HR systems, payroll services, or government agencies) to issue verifiable credentials about employment status and income brackets. These credentials allow users to prove their employment standing and income range for various purposes (loan applications, rental agreements, etc.) while maintaining privacy over specific details.

## Features

- **Privacy-Preserving Verification**: Proves employment status and income bracket without revealing employer, exact salary, or job title
- **Authorized Verifier System**: Only approved verifiers can issue credentials, ensuring credibility
- **Multiple Employment Types**: Supports employed, self-employed, and contractor statuses
- **Income Bracket Classification**: Five income ranges from $0-30K to $150K+
- **Credential Expiration**: Time-limited credentials with configurable validity periods
- **Version History**: Complete audit trail of credential issuance and revocations
- **Selective Disclosure**: Query specific attributes (employment status or income bracket) independently
- **User Control**: Users can voluntarily deactivate their own credentials
- **Revocation Support**: Credentials can be revoked by issuers or contract owner
- **Privacy-Preserving Comparisons**: Verify income above a threshold without revealing exact bracket

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Income Brackets

| Bracket ID | Annual Income Range (USD) |
|------------|---------------------------|
| 1          | $0 - $30,000             |
| 2          | $30,000 - $60,000        |
| 3          | $60,000 - $100,000       |
| 4          | $100,000 - $150,000      |
| 5          | $150,000+                |

### Employment Status Types

| Status ID | Employment Type |
|-----------|----------------|
| 1         | Employed       |
| 2         | Self-Employed  |
| 3         | Contractor     |

### Error Codes

| Code | Constant           | Description                          |
|------|--------------------|--------------------------------------|
| 100  | ERR_UNAUTHORIZED   | Caller is not authorized             |
| 101  | ERR_NOT_FOUND      | Credential or verifier not found     |
| 102  | ERR_ALREADY_EXISTS | Verifier already exists              |
| 103  | ERR_INVALID_PARAMS | Invalid function parameters          |
| 104  | ERR_EXPIRED        | Credential has expired               |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/docs/stacks-cli) - For deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd JobVerify
```

2. Navigate to the contract directory:
```bash
cd JobVerify_contract
```

3. Verify the contract:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### For Contract Owners

#### Add an Authorized Verifier

```clarity
(contract-call? .JobVerify add-verifier
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    "Acme Payroll Services"
)
```

#### Deactivate a Verifier

```clarity
(contract-call? .JobVerify deactivate-verifier
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
)
```

#### Transfer Ownership

```clarity
(contract-call? .JobVerify transfer-ownership
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
)
```

### For Authorized Verifiers

#### Issue a Credential

```clarity
(contract-call? .JobVerify issue-credential
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5  ;; user principal
    u1                                             ;; employment-status (employed)
    u3                                             ;; income-bracket ($60K-$100K)
    u52560                                         ;; validity-period (1 year in blocks)
)
```

#### Revoke a Credential

```clarity
(contract-call? .JobVerify revoke-credential
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
)
```

### For Users

#### Deactivate Your Own Credential

```clarity
(contract-call? .JobVerify deactivate-my-credential)
```

#### Check if You Have a Valid Credential

```clarity
(contract-call? .JobVerify has-valid-credential
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
)
```

#### Get Your Full Credential Information

```clarity
(contract-call? .JobVerify get-credential
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
)
```

### For Third Parties (Verification)

#### Verify Employment Status

```clarity
(contract-call? .JobVerify get-employment-status
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
)
```

#### Verify Income Bracket

```clarity
(contract-call? .JobVerify get-income-bracket
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
)
```

#### Verify Income Above Minimum Bracket

```clarity
(contract-call? .JobVerify verify-income-above-bracket
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
    u3  ;; Check if income is at least in bracket 3 ($60K+)
)
```

## Contract Functions Documentation

### Public Functions

#### add-verifier

Adds a new authorized verifier to the system. Only callable by the contract owner.

**Parameters:**
- `verifier` (principal): The principal address of the verifier
- `name` (string-ascii 100): The name of the verifying organization

**Returns:** `(response bool uint)`

**Access:** Contract owner only

---

#### deactivate-verifier

Deactivates an existing verifier, preventing them from issuing new credentials.

**Parameters:**
- `verifier` (principal): The principal address of the verifier to deactivate

**Returns:** `(response bool uint)`

**Access:** Contract owner only

---

#### issue-credential

Issues or updates an employment credential for a user.

**Parameters:**
- `user` (principal): The user receiving the credential
- `employment-status` (uint): Employment type (1-3)
- `income-bracket` (uint): Income range (1-5)
- `validity-period` (uint): Credential validity in blocks

**Returns:** `(response bool uint)`

**Access:** Authorized verifiers only

**Notes:**
- Stores credential history with versioning
- Updates verifier's credential issuance count
- Validates all parameters before issuance

---

#### revoke-credential

Revokes an active credential, marking it as inactive.

**Parameters:**
- `user` (principal): The user whose credential should be revoked

**Returns:** `(response bool uint)`

**Access:** Contract owner or credential issuer only

---

#### deactivate-my-credential

Allows users to voluntarily deactivate their own credential.

**Parameters:** None (uses tx-sender)

**Returns:** `(response bool uint)`

**Access:** Credential owner only

---

#### transfer-ownership

Transfers contract ownership to a new principal.

**Parameters:**
- `new-owner` (principal): The new contract owner

**Returns:** `(response bool uint)`

**Access:** Contract owner only

---

### Read-Only Functions

#### has-valid-credential

Checks if a user has an active, non-expired credential.

**Parameters:**
- `user` (principal): The user to check

**Returns:** `bool`

---

#### get-employment-status

Retrieves only the employment status from a valid credential.

**Parameters:**
- `user` (principal): The user whose status to retrieve

**Returns:** `(response uint uint)`

**Notes:** Returns error if credential is inactive or expired

---

#### get-income-bracket

Retrieves only the income bracket from a valid credential.

**Parameters:**
- `user` (principal): The user whose income bracket to retrieve

**Returns:** `(response uint uint)`

**Notes:** Returns error if credential is inactive or expired

---

#### get-credential

Retrieves the complete credential information for a user.

**Parameters:**
- `user` (principal): The user whose credential to retrieve

**Returns:** `(response (optional credential-data) uint)`

---

#### is-authorized-verifier

Checks if a principal is an active authorized verifier.

**Parameters:**
- `verifier` (principal): The principal to check

**Returns:** `bool`

---

#### get-verifier-info

Retrieves complete information about a verifier.

**Parameters:**
- `verifier` (principal): The verifier to query

**Returns:** `(response (optional verifier-data) uint)`

---

#### get-credential-version

Retrieves a specific version of a user's credential from history.

**Parameters:**
- `user` (principal): The user
- `version` (uint): The version number to retrieve

**Returns:** `(response (optional version-data) uint)`

---

#### get-version-count

Gets the total number of credential versions for a user.

**Parameters:**
- `user` (principal): The user to query

**Returns:** `(response uint uint)`

---

#### verify-income-above-bracket

Privacy-preserving comparison to check if income meets minimum threshold.

**Parameters:**
- `user` (principal): The user to verify
- `min-bracket` (uint): Minimum acceptable bracket

**Returns:** `(response bool uint)`

**Notes:** Returns true if user's bracket >= min-bracket, without revealing exact bracket

---

#### get-contract-owner

Retrieves the current contract owner's principal.

**Parameters:** None

**Returns:** `(response principal uint)`

---

## Deployment Guide

### Deploy to Devnet

1. Start a local devnet:
```bash
clarinet integrate
```

2. Deploy the contract in Clarinet console:
```clarity
(contract-call? .JobVerify get-contract-owner)
```

### Deploy to Testnet

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Deploy to Mainnet

1. Review and configure `settings/Mainnet.toml`

2. Thoroughly test on testnet first

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

**Important:** Verify all configurations and test extensively before mainnet deployment.

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive rights to add/deactivate verifiers and transfer ownership
- **Authorized Verifiers**: Can only issue and revoke credentials; cannot modify verifier list
- **Users**: Can only deactivate their own credentials; cannot issue or modify credentials

### Privacy Considerations

1. **Data Minimization**: The contract only stores necessary bracketed information, not exact values
2. **Selective Disclosure**: Different functions allow querying specific attributes independently
3. **No Employer Information**: The contract never stores employer names or identifiers
4. **Time-Limited Credentials**: Automatic expiration prevents stale data usage

### Best Practices

1. **Verifier Vetting**: Thoroughly vet organizations before authorizing them as verifiers
2. **Validity Periods**: Use appropriate validity periods (e.g., 52,560 blocks = ~1 year)
3. **Regular Audits**: Monitor verifier activity and credential issuance patterns
4. **User Education**: Inform users about what information is shared and with whom
5. **Revocation Policies**: Establish clear policies for when credentials should be revoked

### Known Limitations

1. **On-Chain Visibility**: While specific details aren't disclosed, credential existence is visible on-chain
2. **Verifier Trust**: System relies on verifiers accurately categorizing employment and income
3. **No Dispute Resolution**: Contract doesn't include built-in dispute mechanisms
4. **Blockchain Immutability**: Historical credential versions remain in contract storage even after revocation

### Audit Recommendations

Before production use, consider having the contract audited for:
- Access control vulnerabilities
- Logic errors in credential validation
- Potential privacy leaks
- Gas optimization opportunities
- Edge cases in version history management

## License

Copyright (c) 2024. All rights reserved.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs and feature requests.

## Support

For questions or support, please open an issue in the repository.
