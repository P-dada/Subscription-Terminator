# Subscription Terminator

A decentralized smart contract for managing recurring subscriptions on the Stacks blockchain. This contract enables automatic subscription management with features for cancellation, transfer, and payment processing.

## Overview

Subscription Terminator provides a trustless, blockchain-based solution for managing recurring payments and memberships. Users maintain full control over their subscriptions with the ability to cancel, transfer, or modify them at any time.

## Features

### Core Functionality

- **Create Subscriptions**: Set up recurring payment schedules with customizable intervals and amounts
- **Cancel Subscriptions**: Terminate active subscriptions at any time
- **Transfer Subscriptions**: Move subscription ownership to another user
- **Process Payments**: Execute scheduled payments when they become due
- **Auto-Termination**: Automatically cancel subscriptions that exceed grace periods
- **Reactivate Subscriptions**: Resume previously cancelled subscriptions
- **Update Subscription Amount**: Modify payment amounts for active subscriptions

### Key Benefits

- Transparent payment history on-chain
- No intermediaries or middlemen
- User maintains full control
- Automatic payment scheduling
- Transferable subscriptions
- Grace period support for failed payments

## Technical Specifications

### Block-Based Timing

The contract uses Stacks block height for timing operations. On the Stacks blockchain:
- Average block time: approximately 10 minutes
- 1 day: approximately 144 blocks
- 1 week: approximately 1,008 blocks
- 1 month (30 days): approximately 4,320 blocks

### Data Structures

**Subscription Record**:
```clarity
{
  subscriber: principal,
  service-provider: principal,
  amount: uint,
  interval: uint,
  next-payment: uint,
  is-active: bool,
  created-at: uint,
  cancelled-at: (optional uint)
}
```

## Function Reference

### Public Functions

#### create-subscription
Creates a new subscription with specified parameters.

**Parameters**:
- `service-provider` (principal): Address receiving payments
- `amount` (uint): Payment amount in microSTX
- `interval` (uint): Number of blocks between payments

**Returns**: `(ok subscription-id)` or error

**Example**:
```clarity
(contract-call? .subscription-terminator create-subscription 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  u1000000 
  u4320)
```

#### cancel-subscription
Cancels an active subscription. Only callable by the subscriber.

**Parameters**:
- `subscription-id` (uint): ID of the subscription to cancel

**Returns**: `(ok true)` or error

#### transfer-subscription
Transfers subscription ownership to another user.

**Parameters**:
- `subscription-id` (uint): ID of the subscription to transfer
- `new-subscriber` (principal): Address of the new subscriber

**Returns**: `(ok true)` or error

#### process-payment
Processes a due payment for an active subscription.

**Parameters**:
- `subscription-id` (uint): ID of the subscription to process

**Returns**: `(ok true)` or error

**Note**: Transfers STX from subscriber to service provider.

#### auto-terminate-if-expired
Automatically cancels a subscription that has exceeded its grace period. Can be called by anyone.

**Parameters**:
- `subscription-id` (uint): ID of the subscription to check
- `grace-period` (uint): Number of blocks past due date before termination

**Returns**: `(ok true)` or error

#### update-subscription-amount
Updates the payment amount for an active subscription.

**Parameters**:
- `subscription-id` (uint): ID of the subscription to update
- `new-amount` (uint): New payment amount in microSTX

**Returns**: `(ok true)` or error

#### reactivate-subscription
Reactivates a previously cancelled subscription.

**Parameters**:
- `subscription-id` (uint): ID of the subscription to reactivate

**Returns**: `(ok true)` or error

### Read-Only Functions

#### get-subscription
Retrieves complete subscription details.

**Parameters**:
- `subscription-id` (uint): ID of the subscription

**Returns**: Subscription record or none

#### get-user-subscription-count
Returns the total number of subscriptions for a user.

**Parameters**:
- `user` (principal): User address

**Returns**: `{ count: uint }`

#### get-user-subscription-id
Gets a specific subscription ID for a user by index.

**Parameters**:
- `user` (principal): User address
- `index` (uint): Subscription index

**Returns**: `{ subscription-id: uint }` or none

#### is-subscription-active
Checks if a subscription is currently active.

**Parameters**:
- `subscription-id` (uint): ID of the subscription

**Returns**: `true` or `false`

#### is-payment-due
Checks if a payment is due for a subscription.

**Parameters**:
- `subscription-id` (uint): ID of the subscription

**Returns**: `true` or `false`

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Subscription does not exist |
| u102 | err-unauthorized | Caller not authorized for this action |
| u103 | err-already-cancelled | Subscription is already cancelled |
| u104 | err-invalid-amount | Invalid amount or interval value |
| u105 | err-subscription-expired | Subscription has not exceeded grace period |
| u106 | err-payment-failed | Payment is not yet due |

## Usage Examples

### Creating a Monthly Subscription

```clarity
;; Create a subscription for 10 STX every 30 days (4320 blocks)
(contract-call? .subscription-terminator create-subscription 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  u10000000 
  u4320)
```

### Processing a Payment

```clarity
;; Process payment for subscription ID 0
(contract-call? .subscription-terminator process-payment u0)
```

### Cancelling a Subscription

```clarity
;; Cancel subscription ID 0
(contract-call? .subscription-terminator cancel-subscription u0)
```

### Transferring a Subscription

```clarity
;; Transfer subscription ID 0 to a new user
(contract-call? .subscription-terminator transfer-subscription 
  u0 
  'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE)
```

### Auto-Terminating an Expired Subscription

```clarity
;; Auto-terminate subscription ID 0 if 7 days (1008 blocks) past due
(contract-call? .subscription-terminator auto-terminate-if-expired u0 u1008)
```

## Security Considerations

### Access Control
- Only subscribers can cancel, transfer, or modify their subscriptions
- Payment processing requires the payment to be due
- Auto-termination requires grace period to have elapsed

### Payment Safety
- Payments are executed atomically using `stx-transfer?`
- Failed payments do not update subscription state
- Subscribers must have sufficient STX balance for payments

### Best Practices
1. Always verify subscription details before processing payments
2. Set appropriate grace periods for auto-termination
3. Monitor subscription payment schedules
4. Keep sufficient STX balance for recurring payments
5. Cancel subscriptions when no longer needed

## Deployment

### Prerequisites
- Clarinet CLI installed
- Stacks wallet with STX for deployment

### Steps

1. Clone the repository:
```bash
git clone <repository-url>
cd subscription-terminator
```

2. Test the contract:
```bash
clarinet check
clarinet test
```

3. Deploy to testnet:
```bash
clarinet deploy --testnet
```

4. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Testing

Run the test suite using Clarinet:

```bash
clarinet test
```

### Test Coverage

The test suite should cover:
- Subscription creation
- Payment processing
- Cancellation and reactivation
- Transfer functionality
- Auto-termination logic
- Error handling
- Access control

## Development Roadmap

### Future Enhancements
- Multi-token support (SIP-010 tokens)
- Subscription pausing without cancellation
- Batch payment processing
- Subscription discounts and promotions
- Referral program integration
- Subscription marketplace

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

This project is licensed under the MIT License. See LICENSE file for details.
