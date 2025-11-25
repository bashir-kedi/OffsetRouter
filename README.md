# OffsetRouter

Automatically routing carbon credit trades to the best available prices across multiple decentralized exchanges on the Stacks blockchain.

## Overview

OffsetRouter is a smart contract written in Clarity that enables efficient carbon credit trading by aggregating liquidity across multiple decentralized exchanges (DEXes). The contract automatically routes trades to registered DEXes, tracks trading volume, and manages protocol fees to ensure optimal price execution for carbon credit transactions.

## Features

- **Multi-DEX Integration**: Register and manage multiple decentralized exchanges through a standardized trait interface
- **Carbon Token Registry**: Maintain a curated list of verified carbon credit tokens
- **Automated Routing**: Execute swaps through registered DEXes with built-in fee calculation
- **Batch Trading**: Process multiple swap transactions in a single contract call (up to 10 swaps)
- **Trade History**: Track all user trades with detailed metadata including timestamps and amounts
- **Protocol Fee Management**: Configurable fee system with a maximum cap of 1%
- **Access Control**: Owner-controlled administration with operator authorization system
- **Emergency Controls**: Pausable functionality for security incidents
- **Volume Tracking**: Monitor trading volume and statistics per DEX and carbon token

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0

### Contract Architecture

#### Traits
- `dex-trait`: Standard interface for DEX integration
  - `get-quote`: Retrieve exchange rates and fees for token pairs
  - `execute-swap`: Execute token swaps on the DEX

#### Constants
- `max-fee-bps`: 100 basis points (1% maximum protocol fee)
- `bps-base`: 10,000 (basis point calculation base)
- Default protocol fee: 10 basis points (0.1%)

#### Error Codes
- `u100`: Owner-only operation
- `u101`: Not authorized
- `u102`: Invalid amount
- `u103`: Insufficient balance
- `u104`: DEX not registered
- `u105`: Price too low
- `u106`: Slippage exceeded
- `u107`: Swap failed
- `u108`: Already registered
- `u109`: Invalid fee

#### Data Structures

**Registered DEXes**
```clarity
{
  active: bool,
  total-volume: uint,
  trade-count: uint
}
```

**Carbon Tokens**
```clarity
{
  active: bool,
  total-traded: uint,
  symbol: (string-ascii 10)
}
```

**User Trades**
```clarity
{
  dex: principal,
  token-in: principal,
  token-out: principal,
  amount-in: uint,
  amount-out: uint,
  timestamp: uint
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- Node.js 16+ (for testing)
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd OffsetRouter
```

2. Navigate to the contract directory:
```bash
cd OffsetRouter_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation:
```bash
clarinet check
```

## Usage Examples

### Registering a DEX

Only the contract owner can register new DEXes:

```clarity
(contract-call? .OffsetRouter register-dex 'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR.dex-contract)
```

### Registering a Carbon Token

Register carbon credit tokens that can be traded:

```clarity
(contract-call? .OffsetRouter register-carbon-token
  'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR.carbon-token
  "CARBON")
```

### Executing a Single Swap

Route a swap through a registered DEX:

```clarity
(contract-call? .OffsetRouter route-swap
  'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR.token-in
  'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR.carbon-token
  u1000000  ;; amount-in
  u950000   ;; min-amount-out (with slippage tolerance)
  'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR.dex-contract)
```

### Batch Swaps

Execute multiple swaps in a single transaction:

```clarity
(contract-call? .OffsetRouter batch-route-swaps
  (list
    {
      token-in: 'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR.token-a,
      token-out: 'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR.carbon-token,
      amount-in: u1000000,
      min-amount-out: u950000,
      dex: 'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR.dex-one
    }
    {
      token-in: 'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR.token-b,
      token-out: 'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR.carbon-token,
      amount-in: u2000000,
      min-amount-out: u1900000,
      dex: 'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR.dex-two
    }
  ))
```

### Querying Trade Information

Get details about a specific trade:

```clarity
(contract-call? .OffsetRouter get-user-trade tx-sender u0)
```

Check DEX statistics:

```clarity
(contract-call? .OffsetRouter get-dex-info 'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR.dex-contract)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**`register-dex`**
- **Description**: Register a new DEX contract for routing
- **Parameters**: `dex-contract` (principal)
- **Access**: Owner only
- **Returns**: `(response bool uint)`

**`deactivate-dex`**
- **Description**: Deactivate a registered DEX
- **Parameters**: `dex-contract` (principal)
- **Access**: Owner only
- **Returns**: `(response bool uint)`

**`register-carbon-token`**
- **Description**: Register a carbon credit token for trading
- **Parameters**: `token-contract` (principal), `symbol` (string-ascii 10)
- **Access**: Owner only
- **Returns**: `(response bool uint)`

**`set-protocol-fee`**
- **Description**: Update the protocol fee (max 1%)
- **Parameters**: `new-fee-bps` (uint)
- **Access**: Owner only
- **Returns**: `(response bool uint)`

**`set-fee-collector`**
- **Description**: Update the fee collector address
- **Parameters**: `new-collector` (principal)
- **Access**: Owner only
- **Returns**: `(response bool uint)`

**`set-paused`**
- **Description**: Pause or unpause the contract
- **Parameters**: `pause` (bool)
- **Access**: Owner only
- **Returns**: `(response bool uint)`

**`authorize-operator`**
- **Description**: Grant or revoke operator authorization
- **Parameters**: `operator` (principal), `authorized` (bool)
- **Access**: Owner only
- **Returns**: `(response bool uint)`

#### Trading Functions

**`route-swap`**
- **Description**: Execute a token swap through a specified DEX
- **Parameters**:
  - `token-in` (principal): Input token contract
  - `token-out` (principal): Output token contract (must be registered carbon token)
  - `amount-in` (uint): Amount of input tokens
  - `min-amount-out` (uint): Minimum acceptable output amount
  - `dex-contract` (principal): DEX to execute the swap
- **Access**: Public (when not paused)
- **Returns**: `(response {trade-id: uint, amount-in: uint, amount-out: uint, fee: uint, dex: principal} uint)`

**`batch-route-swaps`**
- **Description**: Execute multiple swaps in a single transaction
- **Parameters**: `swaps` (list of swap data, max 10)
- **Access**: Public (when not paused)
- **Returns**: `(response (list) uint)`

### Read-Only Functions

**`get-dex-info`**
- **Parameters**: `dex-contract` (principal)
- **Returns**: Optional DEX information

**`get-carbon-token-info`**
- **Parameters**: `token-contract` (principal)
- **Returns**: Optional carbon token information

**`get-user-trade`**
- **Parameters**: `user` (principal), `trade-id` (uint)
- **Returns**: Optional trade information

**`get-protocol-fee`**
- **Returns**: Current protocol fee in basis points

**`get-fee-collector`**
- **Returns**: Current fee collector principal

**`is-paused`**
- **Returns**: Contract paused status

**`get-trade-count`**
- **Returns**: Total number of trades executed

**`is-authorized-operator`**
- **Parameters**: `operator` (principal)
- **Returns**: Operator authorization status

**`calculate-fee`**
- **Parameters**: `amount` (uint)
- **Returns**: Calculated fee for the given amount

**`is-dex-active`**
- **Parameters**: `dex-contract` (principal)
- **Returns**: DEX active status

## Testing

### Run Tests

Execute the test suite:

```bash
npm test
```

### Generate Coverage Report

Run tests with coverage and cost analysis:

```bash
npm run test:report
```

### Watch Mode

Automatically run tests on file changes:

```bash
npm run test:watch
```

## Deployment Guide

### Local Deployment (Devnet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .OffsetRouter register-dex 'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR.example-dex)
```

### Testnet Deployment

1. Configure your testnet credentials in `settings/Testnet.toml`

2. Check the deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure your mainnet credentials in `settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

5. Verify the contract:
```bash
clarinet deployments check --mainnet
```

## Security Notes

### Access Control

- **Owner Privileges**: Only the contract owner can register/deactivate DEXes, register tokens, modify fees, and pause the contract
- **Operator System**: Additional authorized operators can be configured for specific administrative tasks
- **Emergency Pause**: The contract can be paused immediately in case of security incidents

### Safety Mechanisms

1. **Fee Cap**: Protocol fees are capped at 1% (100 basis points) to prevent excessive charges
2. **Active Checks**: All swaps verify that both the DEX and carbon token are active before execution
3. **Amount Validation**: Zero-amount trades are rejected
4. **Slippage Protection**: Users specify minimum output amounts to protect against unfavorable price movements
5. **DEX Registration**: Only pre-registered and verified DEXes can be used for routing

### Best Practices

1. **Test Thoroughly**: Always test on devnet and testnet before mainnet deployment
2. **Monitor Trades**: Regularly review trade history and volume statistics
3. **Fee Management**: Keep protocol fees reasonable to encourage adoption
4. **DEX Verification**: Thoroughly audit DEX contracts before registration
5. **Token Verification**: Only register legitimate carbon credit tokens
6. **Slippage Tolerance**: Set appropriate minimum output amounts based on market conditions
7. **Batch Size**: Keep batch swaps under the 10-item limit
8. **Emergency Preparedness**: Have a plan for pausing the contract if issues arise

### Known Limitations

1. The contract does not implement actual token transfers - integration with SIP-010 token standard is required
2. The `execute-swap` functionality relies on external DEX implementations
3. Price discovery is delegated to individual DEXes through the trait interface
4. No built-in MEV protection - consider additional safeguards for high-value trades
5. Trade history is indexed by user and trade-id, requiring both for lookups

### Audit Recommendations

Before production use, conduct a professional security audit focusing on:
- DEX trait implementation and integration points
- Fee calculation accuracy and potential overflow scenarios
- Access control enforcement across all administrative functions
- Reentrancy protection in swap execution
- State consistency during batch operations

## Contributing

Contributions are welcome! Please ensure:
- All tests pass before submitting pull requests
- New features include appropriate test coverage
- Code follows Clarity best practices and style guidelines
- Documentation is updated to reflect changes

## License

ISC

## Support

For issues, questions, or contributions, please open an issue in the repository.

---

**Version**: 1.0.0
**Last Updated**: 2024
**Blockchain**: Stacks
**Language**: Clarity