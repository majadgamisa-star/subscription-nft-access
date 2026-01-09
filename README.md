A blockchain-based software subscription system that uses transferable NFTs as access credentials for SaaS products. Each NFT represents an active subscription with built-in expiration dates and renewal capabilities.

## Overview

This smart contract enables software vendors to sell subscriptions as NFTs on the Stacks blockchain. Subscribers purchase these NFTs to gain access to software services, and the NFTs remain transferable throughout their validity period. When a subscription expires, the NFT can be renewed by paying the renewal fee.

## Core Features

### Subscription Management
- **NFT-Based Access**: Each subscription is represented as a unique, transferable NFT
- **Time-Bound Validity**: Subscriptions have clear start and end dates
- **Flexible Durations**: Support for monthly, quarterly, and annual subscription plans
- **Renewal System**: Expired subscriptions can be renewed without creating new tokens
- **Transfer Capability**: Active subscriptions can be transferred between users

### Administrative Controls
- **Dynamic Pricing**: Vendors can adjust subscription prices based on plan duration
- **Revenue Withdrawal**: Contract owners can withdraw accumulated subscription fees
- **Access Verification**: Real-time validation of active subscriptions
- **Subscription Cancellation**: Vendors can revoke access when necessary

### Transparency
- **On-Chain Records**: All subscription data stored immutably on the blockchain
- **Public Verification**: Anyone can verify subscription status and history
- **Audit Trail**: Complete transaction history for all subscriptions

## Technical Architecture

### Data Structures

**Subscription NFT Properties:**
- Unique token identifier
- Owner address
- Subscription tier (monthly/quarterly/annual)
- Activation timestamp
- Expiration timestamp
- Renewal count
- Total revenue generated

**Pricing Tiers:**
- Monthly: 10 STX
- Quarterly: 25 STX
- Annual: 90 STX

### Core Functions

1. **Purchase Subscription** - Mint a new NFT subscription pass
2. **Renew Subscription** - Extend existing subscription duration
3. **Transfer Subscription** - Move NFT to another address
4. **Verify Access** - Check if subscription is currently valid
5. **Update Pricing** - Modify tier pricing (admin only)
6. **Withdraw Revenue** - Extract contract balance (admin only)

## Use Cases

### Software Vendors
- Sell recurring access to web applications
- Reduce payment processing complexity
- Enable secondary market for subscriptions
- Automate access control verification

### Subscribers
- Own and control subscription credentials
- Transfer unused subscription time to others
- Maintain subscription privacy
- Benefit from blockchain transparency

### Enterprises
- Purchase subscriptions in bulk as NFTs
- Distribute access passes to employees
- Transfer licenses between departments
- Maintain audit-compliant records

## Security Considerations

- Contract owner controls pricing and revenue withdrawal
- Subscriptions cannot be extended beyond maximum duration per renewal
- Transfer restrictions prevent manipulation of expired subscriptions
- All state changes emit verifiable events

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity and Stacks blockchain

### Installation

```bash
clarinet new subscription-nft-access
cd subscription-nft-access
clarinet contract new subscription-access-pass
```

### Verification

```bash
clarinet check
```

### Testing

```bash
npm test
```

## Contract Interaction Examples

### Purchase a Monthly Subscription
```clarity
(contract-call? .subscription-access-pass purchase-subscription u1)
```

### Renew Existing Subscription
```clarity
(contract-call? .subscription-access-pass renew-subscription u1 u1)
```

### Check Subscription Status
```clarity
(contract-call? .subscription-access-pass verify-active-subscription u1)
```

### Transfer Subscription to Another User
```clarity
(contract-call? .subscription-access-pass transfer-subscription u1 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)
```

## Project Structure

```
subscription-nft-access/
├── contracts/
│   └── subscription-access-pass.clar
├── tests/
│   └── subscription-access-pass.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-title.txt
│   ├── pr-description.md
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Future Enhancements

- Multi-tier subscription levels with different feature access
- Automatic renewal with stored payment methods
- Subscription pausing and resumption
- Referral rewards for new subscribers
- Bulk subscription management for enterprises

## License

MIT License - Free to use and modify for commercial and non-commercial projects.

## Support

For issues, questions, or contributions, please refer to the project repository.
