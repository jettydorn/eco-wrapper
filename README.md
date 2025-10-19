# ECO Wrapper

A smart contract for wrapping carbon credit standards into unified tradeable tokens on the Stacks blockchain.

## Description

ECO Wrapper is a Clarity smart contract that standardizes various carbon credit standards (VCS, Gold Standard, CAR, ACR) into a single fungible token called ECO. This enables seamless trading, transfer, and retirement of carbon credits across different standards while maintaining full transparency and traceability.

The contract implements the SIP-010 fungible token standard and provides comprehensive functionality for wrapping, unwrapping, transferring, and retiring carbon credits.

## Features

- **Multi-Standard Support**: Wrap carbon credits from VCS, Gold Standard, CAR, and ACR standards
- **SIP-010 Compliance**: Fully compliant with the Stacks fungible token standard
- **Credit Wrapping**: Convert carbon credits into ECO tokens with full metadata preservation
- **Credit Retirement**: Permanently retire carbon credits with on-chain verification
- **Credit Unwrapping**: Burn ECO tokens to reclaim underlying carbon credits
- **Transparent Tracking**: Complete audit trail of all wrapped, transferred, and retired credits
- **Vintage Year Tracking**: Maintain vintage year information for each wrapped credit
- **Project Attribution**: Link credits to specific carbon offset projects
- **Administrative Controls**: Contract pause functionality and operator approvals
- **Statistical Reporting**: Real-time contract statistics and metrics

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Token Standard**: SIP-010 Fungible Token

### Token Details
- **Token Name**: ECO Wrapped Carbon Credit
- **Token Symbol**: ECO
- **Decimals**: 6
- **Token Type**: Fungible Token

### Supported Carbon Credit Standards
- **VCS** (Verified Carbon Standard)
- **GOLD** (Gold Standard)
- **CAR** (Climate Action Reserve)
- **ACR** (American Carbon Registry)

### Data Structures

#### Wrapped Credit Record
Each wrapped credit contains:
- Owner principal
- Carbon credit standard
- Original credit ID
- Amount of credits wrapped
- Vintage year
- Project ID
- Wrap timestamp (block height)
- Retirement status

#### Retirement Record
Each retirement contains:
- Principal who retired the credits
- Retirement timestamp (block height)
- Amount retired

## Installation

### Prerequisites
- Node.js (v14 or higher)
- Clarinet CLI
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/eco-wrapper.git
cd eco-wrapper
```

2. Install Clarinet (if not already installed):
```bash
# macOS
brew install clarinet

# Linux
wget -nv https://github.com/hirosystems/clarinet/releases/download/v1.7.0/clarinet-linux-x64.tar.gz -O clarinet.tar.gz
tar -xf clarinet.tar.gz
chmod +x ./clarinet
mv ./clarinet /usr/local/bin
```

3. Navigate to the contract directory:
```bash
cd eco-wrapper_contract
```

4. Check the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Wrapping Carbon Credits

Wrap carbon credits from a supported standard into ECO tokens:

```clarity
(contract-call? .eco-wrapper wrap-credits
  "VCS"                                    ;; standard
  "VCS-123-2023"                          ;; credit-id
  u1000000                                ;; amount (1 credit with 6 decimals)
  u2023                                   ;; vintage-year
  "PROJECT-AMAZON-REFORESTATION-001"      ;; project-id
)
```

### Transferring ECO Tokens

Transfer ECO tokens to another principal:

```clarity
(contract-call? .eco-wrapper transfer
  u500000                                 ;; amount (0.5 ECO tokens)
  tx-sender                               ;; sender
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
  (some 0x01)                             ;; optional memo
)
```

### Retiring Carbon Credits

Permanently retire carbon credits by burning ECO tokens:

```clarity
(contract-call? .eco-wrapper retire-credits
  u1                                      ;; wrap-id
  u1000000                                ;; amount to retire
)
```

### Unwrapping Credits

Burn ECO tokens to reclaim the underlying carbon credits:

```clarity
(contract-call? .eco-wrapper unwrap-credits
  u1                                      ;; wrap-id
)
```

### Querying Balance

Check ECO token balance for an account:

```clarity
(contract-call? .eco-wrapper get-balance
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)
```

### Getting Wrapped Credit Details

Retrieve information about a specific wrapped credit:

```clarity
(contract-call? .eco-wrapper get-wrapped-credit
  u1                                      ;; wrap-id
)
```

### Viewing Contract Statistics

Get overall contract statistics:

```clarity
(contract-call? .eco-wrapper get-contract-stats)
```

Returns:
```clarity
{
  total-wrapped: uint,
  total-retired: uint,
  total-active: uint,
  wrap-counter: uint,
  is-paused: bool
}
```

## Contract Functions Documentation

### Public Functions

#### wrap-credits
Wrap carbon credits into ECO tokens.

**Parameters:**
- `standard` (string-ascii 10): Carbon credit standard (VCS, GOLD, CAR, or ACR)
- `credit-id` (string-ascii 64): Unique identifier for the carbon credit
- `amount` (uint): Amount of credits to wrap (with 6 decimal precision)
- `vintage-year` (uint): Year the carbon credits were generated
- `project-id` (string-ascii 64): Identifier for the carbon offset project

**Returns:** `(response uint uint)` - Wrap ID on success, error code on failure

**Errors:**
- `err-paused (u107)`: Contract is paused
- `err-invalid-amount (u103)`: Amount must be greater than 0
- `err-not-authorized (u101)`: Invalid carbon credit standard

#### transfer
Transfer ECO tokens between principals.

**Parameters:**
- `amount` (uint): Amount of ECO tokens to transfer
- `sender` (principal): Sender's principal (must be tx-sender)
- `recipient` (principal): Recipient's principal
- `memo` (optional buff 34): Optional memo for the transfer

**Returns:** `(response bool uint)` - True on success, error code on failure

**Errors:**
- `err-paused (u107)`: Contract is paused
- `err-not-authorized (u101)`: Sender is not tx-sender
- Standard fungible token errors

#### retire-credits
Retire carbon credits by burning ECO tokens.

**Parameters:**
- `wrap-id` (uint): ID of the wrapped credit to retire
- `amount` (uint): Amount of credits to retire

**Returns:** `(response bool uint)` - True on success, error code on failure

**Errors:**
- `err-paused (u107)`: Contract is paused
- `err-invalid-amount (u103)`: Amount must be greater than 0
- `err-insufficient-balance (u102)`: Amount exceeds wrapped credit balance
- `err-not-found (u105)`: Wrap ID not found
- `err-already-retired (u106)`: Credits already retired
- `err-not-authorized (u101)`: Caller is not the owner

#### unwrap-credits
Unwrap credits by burning ECO tokens and releasing underlying credits.

**Parameters:**
- `wrap-id` (uint): ID of the wrapped credit to unwrap

**Returns:** `(response uint uint)` - Amount unwrapped on success, error code on failure

**Errors:**
- `err-paused (u107)`: Contract is paused
- `err-not-found (u105)`: Wrap ID not found
- `err-not-authorized (u101)`: Caller is not the owner
- `err-already-retired (u106)`: Credits already retired

### Administrative Functions

#### set-contract-paused
Pause or unpause contract operations (owner only).

**Parameters:**
- `paused` (bool): True to pause, false to unpause

**Returns:** `(response bool uint)` - True on success

**Errors:**
- `err-owner-only (u100)`: Caller is not contract owner

#### set-token-uri
Update the token metadata URI (owner only).

**Parameters:**
- `new-uri` (optional string-utf8 256): New token URI

**Returns:** `(response bool uint)` - True on success

**Errors:**
- `err-owner-only (u100)`: Caller is not contract owner

#### approve-wrapper
Approve or revoke wrapper operator status (owner only).

**Parameters:**
- `wrapper` (principal): Principal to approve/revoke
- `approved` (bool): True to approve, false to revoke

**Returns:** `(response bool uint)` - True on success

**Errors:**
- `err-owner-only (u100)`: Caller is not contract owner

### Read-Only Functions

#### get-name
Returns the token name.

**Returns:** `(response (string-ascii 32) uint)` - "ECO Wrapped Carbon Credit"

#### get-symbol
Returns the token symbol.

**Returns:** `(response (string-ascii 32) uint)` - "ECO"

#### get-decimals
Returns the number of decimals.

**Returns:** `(response uint uint)` - u6

#### get-balance
Returns the ECO token balance for an account.

**Parameters:**
- `account` (principal): Account to query

**Returns:** `(response uint uint)` - Balance amount

#### get-total-supply
Returns the total supply of ECO tokens.

**Returns:** `(response uint uint)` - Total supply

#### get-token-uri
Returns the token metadata URI.

**Returns:** `(response (optional (string-utf8 256)) uint)` - Token URI

#### get-wrapped-credit
Returns details about a wrapped credit.

**Parameters:**
- `wrap-id` (uint): Wrap ID to query

**Returns:** `(response (optional {...}) uint)` - Wrapped credit details or none

#### get-retirement-details
Returns retirement details for a wrap ID.

**Parameters:**
- `wrap-id` (uint): Wrap ID to query

**Returns:** `(response (optional {...}) uint)` - Retirement details or none

#### has-user-wrap
Check if a user has wrapped a specific credit.

**Parameters:**
- `user` (principal): User to check
- `wrap-id` (uint): Wrap ID to check

**Returns:** `bool` - True if user wrapped this credit

#### is-approved-wrapper
Check if a principal is an approved wrapper operator.

**Parameters:**
- `wrapper` (principal): Principal to check

**Returns:** `bool` - True if approved

#### get-contract-stats
Returns overall contract statistics.

**Returns:** `(response {...} uint)` - Statistics object with total wrapped, retired, active, wrap counter, and pause status

#### is-paused
Check if the contract is paused.

**Returns:** `(response bool uint)` - True if paused

#### get-contract-owner
Returns the contract owner principal.

**Returns:** `(response principal uint)` - Contract owner

## Deployment Guide

### Devnet Deployment

1. Start a local devnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Ensure you have STX in your testnet wallet

3. Deploy to testnet:
```bash
clarinet deploy --testnet
```

4. Verify the deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Review and audit the contract thoroughly

3. Ensure sufficient STX for deployment fees

4. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

5. Verify the deployment on a Stacks explorer

### Post-Deployment Steps

1. Set the token URI:
```clarity
(contract-call? .eco-wrapper set-token-uri
  (some u"https://your-domain.com/token-metadata"))
```

2. Approve wrapper operators if needed:
```clarity
(contract-call? .eco-wrapper approve-wrapper
  'SP...
  true)
```

3. Test basic functionality with small amounts

4. Monitor contract events and transactions

## Security Notes

### Security Features

- **Owner-Only Functions**: Critical administrative functions restricted to contract owner
- **Pause Mechanism**: Emergency pause functionality to halt operations if needed
- **Input Validation**: All inputs validated before processing
- **Balance Checks**: Prevents over-spending and invalid operations
- **Standard Validation**: Only accepts credits from approved standards
- **Retirement Protection**: Prevents double-retirement of credits
- **Authorization Checks**: Ensures only owners can retire/unwrap their credits

### Best Practices

1. **Audit Before Use**: Have the contract audited by security professionals before mainnet deployment
2. **Test Thoroughly**: Test all functions on devnet and testnet before mainnet deployment
3. **Monitor Activity**: Regularly monitor contract activity for suspicious transactions
4. **Secure Owner Key**: Protect the contract owner's private key with hardware wallet or multi-sig
5. **Gradual Rollout**: Start with small amounts and limited users before full deployment
6. **Verify Standards**: Always verify carbon credit authenticity before wrapping
7. **Document Operations**: Keep records of all wrapped credits and their underlying documentation
8. **Regular Backups**: Maintain off-chain backups of credit metadata and documentation

### Known Limitations

- Once credits are retired, they cannot be unretired
- Partial unwrapping is not supported (must unwrap entire wrap-id)
- Partial retirement marks the entire wrap as active until fully retired
- No built-in oracle integration for external credit verification
- Standard validation is limited to four predefined standards

### Error Codes Reference

- `u100` - err-owner-only: Operation restricted to contract owner
- `u101` - err-not-authorized: Caller not authorized for this operation
- `u102` - err-insufficient-balance: Insufficient balance for operation
- `u103` - err-invalid-amount: Invalid amount (must be > 0)
- `u104` - err-already-wrapped: Credit already wrapped (currently unused)
- `u105` - err-not-found: Wrap ID not found
- `u106` - err-already-retired: Credits already retired
- `u107` - err-paused: Contract is currently paused

## License

Please refer to the LICENSE file in the repository for licensing information.

## Contributing

Contributions are welcome! Please open an issue or submit a pull request for any improvements.

## Support

For questions, issues, or support, please open an issue in the GitHub repository.
