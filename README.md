# Sustainable Shopping Score Smart Contract

A Clarity smart contract that tracks and rewards sustainable shopping behaviors on the Stacks blockchain. Users earn rewards based on the sustainability scores of their purchases, creating incentives for environmentally conscious consumer choices.

## Overview

This contract enables:
- **User Registration**: Create profiles to track shopping behavior
- **Purchase Recording**: Log purchases with sustainability scores
- **Rewards System**: Automatic reward calculation and redemption
- **Merchant Tracking**: Monitor merchant sustainability ratings
- **Level Progression**: 5-tier user leveling system based on cumulative scores

## Features

### User Management
- Register with a unique username (minimum 3 characters)
- Track total sustainability score, purchases, and rewards
- Automatic level progression (Levels 1-5)
- View personal shopping history and statistics

### Purchase System
- Record purchases with merchant, sustainability score (0-100), amount, and category
- Automatic reward generation (default: 10% of sustainability score)
- Purchase verification by contract owner
- Category-based tracking for detailed analytics

### Rewards Mechanism
- Earn rewards proportional to sustainability scores
- Redeem accumulated rewards
- Adjustable reward rate (owner-controlled)
- Transparent reward calculation

### Merchant Features
- Track merchant sales volume
- Rate merchants (0-100 scale)
- Verify trusted merchants
- View merchant statistics

## Contract Functions

### Public Functions

#### User Functions
```clarity
(register-user (username (string-ascii 50)))
```
Register a new user profile with a username.

```clarity
(record-purchase (merchant (string-ascii 100)) (sustainability-score uint) (amount uint) (category (string-ascii 50)))
```
Record a sustainable purchase. Returns purchase ID.

```clarity
(redeem-rewards (amount uint))
```
Redeem accumulated rewards.

#### Owner-Only Functions
```clarity
(verify-purchase (user principal) (purchase-id uint))
```
Verify a user's purchase for authenticity.

```clarity
(update-merchant-rating (merchant (string-ascii 100)) (rating uint))
```
Update and verify a merchant's sustainability rating.

```clarity
(set-reward-rate (new-rate uint))
```
Adjust the reward calculation rate (max 1000).

### Read-Only Functions

```clarity
(get-user-profile (user principal))
(get-user-rewards (user principal))
(get-purchase (user principal) (purchase-id uint))
(get-merchant-info (merchant (string-ascii 100)))
(get-total-users)
(get-reward-rate)
(get-user-level (user principal))
(get-leaderboard-score (user principal))
```

## Data Structures

### User Profile
- `username`: User's display name
- `total-score`: Cumulative sustainability score
- `purchases`: Total number of purchases
- `rewards-earned`: Total rewards accumulated
- `level`: Current user level (1-5)
- `registered-at`: Block height at registration

### Purchase Record
- `merchant`: Merchant name
- `sustainability-score`: Score (0-100)
- `amount`: Purchase amount
- `category`: Product category
- `timestamp`: Block height when recorded
- `verified`: Verification status

### Merchant Data
- `rating`: Sustainability rating (0-100)
- `total-sales`: Number of recorded sales
- `verified`: Verification status

## Level System

Users progress through 5 levels based on total sustainability score:
- **Level 1**: 0-99 points
- **Level 2**: 100-249 points
- **Level 3**: 250-499 points
- **Level 4**: 500-999 points
- **Level 5**: 1000+ points

## Error Codes

- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Resource already exists
- `u103`: Invalid score (must be 0-100)
- `u104`: Insufficient balance
- `u105`: Invalid amount (must be > 0)
- `u106`: Unauthorized access
- `u107`: Invalid username (too short)
- `u108`: Invalid merchant name (too short)
- `u109`: Invalid category (too short)
- `u110`: Invalid reward rate

## Validation Rules

- **Username**: Minimum 3 characters
- **Merchant Name**: Minimum 2 characters
- **Category**: Minimum 2 characters
- **Sustainability Score**: 0-100 range
- **Purchase Amount**: Must be greater than 0
- **Reward Rate**: 1-1000 range

## Security Features

- Input validation on all untrusted data
- Owner-only administrative functions
- Purchase verification system
- Proper error handling and assertions
- Protected against overflow/underflow
- Principal-based access control

## Usage Example

```clarity
;; Register a user
(contract-call? .sustainable-shopping register-user "EcoShopper")

;; Record a purchase
(contract-call? .sustainable-shopping record-purchase 
    "GreenMarket" 
    u85 
    u5000 
    "organic-food")

;; Check rewards
(contract-call? .sustainable-shopping get-user-rewards tx-sender)

;; Redeem rewards
(contract-call? .sustainable-shopping redeem-rewards u50)
```

## Deployment

Deploy this contract to the Stacks blockchain using Clarinet or the Stacks CLI. Ensure you have sufficient STX for deployment fees.

```bash
clarinet contract deploy sustainable-shopping
```

## Testing

Test all functions thoroughly before mainnet deployment:
1. User registration and profile creation
2. Purchase recording with various scores
3. Reward calculation accuracy
4. Merchant rating updates
5. Access control for owner functions

## Future Enhancements

- Multi-token reward support
- Community voting for merchant ratings
- Badge/achievement system
- Carbon offset tracking
- Integration with real-world merchants
- Leaderboard competitions

