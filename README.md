# E-Waste Recycling Rewards Smart Contract

A Clarity smart contract that incentivizes electronic waste recycling through a token-based reward system. Users earn tokens by recycling e-waste at registered centers, with different reward multipliers for various device categories.

## Overview

This contract creates a transparent and automated system for rewarding individuals who recycle electronic waste. It tracks recycling activities, manages multiple recycling centers, and distributes rewards based on the weight and type of e-waste recycled.

## Key Features

### 🎁 Token Rewards System
- Earn tokens for every kilogram of e-waste recycled
- Base reward rate: 10 tokens per kg (configurable)
- Category-specific multipliers increase rewards for high-value items

### 📱 E-Waste Categories
Pre-configured categories with reward multipliers:
- **Smartphones**: 15x multiplier
- **Laptops**: 20x multiplier
- **Tablets**: 12x multiplier
- **Batteries**: 25x multiplier (highest reward due to environmental impact)
- **Cables**: 5x multiplier

### 🏢 Recycling Centers
- Register and manage multiple recycling facilities
- Track processing volumes per center
- Enable/disable centers as needed

### 📊 User Statistics
- Total weight recycled per user
- Total rewards earned
- Number of recycling transactions
- Complete recycling history with timestamps

### 🔒 Security Features
- Owner-only administrative functions
- Input validation on all user data
- Balance verification before token operations
- Active center verification for submissions

## Smart Contract Functions

### Read-Only Functions

```clarity
(get-balance (user principal))
```
Returns the token balance for a specific user.

```clarity
(get-user-stats (user principal))
```
Returns comprehensive statistics for a user including total weight recycled, rewards earned, and transaction count.

```clarity
(get-recycling-center (center-id uint))
```
Retrieves information about a specific recycling center.

```clarity
(get-waste-category (category string-ascii))
```
Returns the multiplier and active status for a waste category.

```clarity
(calculate-rewards (weight uint) (category string-ascii))
```
Calculates potential rewards before submission (preview function).

```clarity
(get-reward-rate)
```
Returns the current base reward rate (tokens per kg).

```clarity
(get-total-recycled)
```
Returns the total weight of e-waste recycled across all users.

### Public Functions (User Actions)

```clarity
(submit-recycling (center-id uint) (category string-ascii) (weight uint))
```
**Primary function** - Submit e-waste for recycling and receive rewards.
- Validates center is active
- Calculates rewards based on weight and category
- Updates user stats and token balance
- Records transaction with timestamp
- Returns record-id and rewards earned

```clarity
(redeem-tokens (amount uint))
```
Redeem accumulated tokens (burn mechanism).
- Validates sufficient balance
- Deducts tokens from user account

```clarity
(transfer-tokens (recipient principal) (amount uint))
```
Transfer tokens to another user.
- Validates sufficient balance
- Prevents self-transfers
- Updates both sender and recipient balances

### Admin Functions (Owner Only)

```clarity
(set-reward-rate (new-rate uint))
```
Updates the base reward rate for all recycling submissions.

```clarity
(add-waste-category (category string-ascii) (multiplier uint))
```
Adds a new e-waste category with a custom reward multiplier.

```clarity
(toggle-category (category string-ascii))
```
Activates or deactivates a waste category without deleting it.

```clarity
(register-recycling-center (name string-ascii) (location string-ascii))
```
Registers a new recycling center in the network.
- Returns the new center-id
- Center starts in active state

```clarity
(toggle-center (center-id uint))
```
Activates or deactivates a recycling center.

## Usage Example

### For Users

1. **Check available recycling centers:**
```clarity
(get-recycling-center u1)
```

2. **Preview rewards:**
```clarity
(calculate-rewards u5 "smartphones") ;; 5kg of smartphones
;; Returns: (ok u750) - 5kg × 10 tokens × 15 multiplier
```

3. **Submit recycling:**
```clarity
(submit-recycling u1 "smartphones" u5)
;; Returns: (ok {record-id: u1, rewards: u750})
```

4. **Check your stats:**
```clarity
(get-user-stats tx-sender)
;; Returns: {total-weight: u5, total-rewards: u750, recycling-count: u1}
```

5. **Transfer tokens:**
```clarity
(transfer-tokens 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u100)
```

### For Administrators

1. **Register a new center:**
```clarity
(register-recycling-center "Green Tech Hub" "123 Eco Street, Lagos")
;; Returns: (ok u1)
```

2. **Add new category:**
```clarity
(add-waste-category "monitors" u18)
```

3. **Adjust reward rate:**
```clarity
(set-reward-rate u15) ;; Increase to 15 tokens per kg
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Function restricted to contract owner |
| u101 | `err-not-found` | Resource not found (center/category/record) |
| u102 | `err-already-exists` | Category already exists |
| u103 | `err-insufficient-balance` | Insufficient token balance |
| u104 | `err-invalid-amount` | Invalid amount (zero or negative) |
| u105 | `err-center-inactive` | Recycling center is not active |
| u106 | `err-unauthorized` | Unauthorized operation |
| u107 | `err-invalid-weight` | Invalid weight value |
| u108 | `err-invalid-input` | Invalid input data (empty strings, etc.) |

## Reward Calculation Formula

```
Base Reward = Weight (kg) × Base Rate (10 tokens/kg)
Final Reward = Base Reward × Category Multiplier

Example:
- 3kg of laptops
- Base: 3 × 10 = 30 tokens
- Final: 30 × 20 = 600 tokens
```

## Data Persistence

The contract maintains several data maps:
- **waste-categories**: E-waste types and their multipliers
- **recycling-centers**: Registered facilities and their stats
- **user-stats**: Aggregated user recycling data
- **token-balances**: User reward balances
- **recycling-records**: Complete transaction history

## Security Considerations

✅ All user inputs are validated before processing  
✅ Balance checks prevent overdraft  
✅ Center activation status verified  
✅ Owner-only functions protect admin operations  
✅ No external dependencies or oracle requirements  
✅ Immutable transaction records  

## Deployment Notes

- Contract owner is set to the deploying principal (`tx-sender`)
- Five default categories are pre-initialized
- Initial reward rate: 10 tokens per kg
- No tokens are minted initially (earned through recycling only)

## Use Cases

1. **Municipal Recycling Programs**: Cities can deploy this to incentivize residents
2. **Corporate ESG Initiatives**: Companies can reward employees for proper e-waste disposal
3. **Community Recycling Drives**: NGOs can gamify recycling efforts
4. **Educational Programs**: Schools can teach sustainability through token rewards
5. **Producer Responsibility**: Electronics manufacturers can fund recycling programs

## Future Enhancements

Potential upgrades could include:
- Token marketplace integration
- NFT certificates for milestone achievements
- Leaderboards and competitions
- Partner redemption programs
- Carbon credit integration
- Mobile app integration via API

