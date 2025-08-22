# Lottery Smart Contract

A robust and secure lottery smart contract built with Clarity for the Stacks blockchain. This contract enables the creation and management of decentralized lotteries with transparent winner selection and prize distribution.

## Features

- 🎯 **Multiple Lottery Support**: Create and manage multiple concurrent lotteries
- 🎫 **Ticket Purchase System**: Users can buy tickets with STX tokens
- 🏆 **Transparent Winner Selection**: Provable random winner selection
- 💰 **Automatic Prize Pool**: Accumulated from ticket sales
- 🔒 **Owner Controls**: Only contract owner can create lotteries and draw winners
- 📊 **Comprehensive Analytics**: Track tickets, participants, and lottery status
- 🛡️ **Security First**: Input validation, overflow protection, and robust error handling

## Contract Overview

### Constants & Error Codes

```clarity
;; Error codes for different failure scenarios
err-owner-only (u300)           ;; Only contract owner can perform this action
err-lottery-not-found (u301)    ;; Lottery ID does not exist
err-lottery-ended (u302)        ;; Lottery has already ended
err-lottery-active (u303)       ;; Lottery is still active
err-insufficient-funds (u304)   ;; Not enough STX for ticket purchase
err-no-participants (u305)      ;; No tickets sold for this lottery
err-invalid-ticket-price (u306) ;; Ticket price must be greater than 0
err-invalid-duration (u307)     ;; Duration must be greater than 0
err-transfer-failed (u308)      ;; STX transfer failed
err-invalid-name (u309)         ;; Invalid lottery name
err-invalid-lottery-id (u310)   ;; Invalid lottery ID
```

### Data Structures

#### Lotteries Map
Stores complete lottery information:
- `name`: Lottery name (max 100 characters)
- `ticket-price`: Price per ticket in STX
- `end-block`: Block height when lottery ends
- `total-tickets`: Number of tickets sold
- `prize-pool`: Total prize amount accumulated
- `winner`: Winner's principal address (optional)
- `status`: Current status ("active", "completed", "claimed")

#### Tickets Map
Maps ticket numbers to their owners for each lottery.

#### User Tickets Map
Tracks how many tickets each user has purchased per lottery.

## Public Functions

### `create-lottery`
Creates a new lottery (owner only).

```clarity
(define-public (create-lottery 
  (name (string-ascii 100)) 
  (ticket-price uint) 
  (duration uint))
)
```

**Parameters:**
- `name`: Descriptive name for the lottery
- `ticket-price`: Cost per ticket in STX (must be > 0)
- `duration`: Number of blocks until lottery ends (must be > 0)

**Returns:** `(ok lottery-id)` on success

**Example:**
```clarity
;; Create a lottery with 1000000 STX ticket price, ending in 1440 blocks (~1 day)
(contract-call? .lottery create-lottery "Weekly Jackpot" u1000000 u1440)
```

### `buy-ticket`
Purchase a ticket for an active lottery.

```clarity
(define-public (buy-ticket (lottery-id uint)))
```

**Parameters:**
- `lottery-id`: ID of the lottery to buy ticket for

**Returns:** `(ok ticket-number)` on success

**Example:**
```clarity
;; Buy a ticket for lottery #1
(contract-call? .lottery buy-ticket u1)
```

### `draw-winner`
Select a winner for an ended lottery (owner only).

```clarity
(define-public (draw-winner (lottery-id uint) (winning-ticket uint)))
```

**Parameters:**
- `lottery-id`: ID of the lottery to draw winner for
- `winning-ticket`: The winning ticket number

**Returns:** `(ok winner-address)` on success

**Example:**
```clarity
;; Draw winner with ticket #5 for lottery #1
(contract-call? .lottery draw-winner u1 u5)
```

### `claim-prize`
Allow lottery winner to claim their prize.

```clarity
(define-public (claim-prize (lottery-id uint)))
```

**Parameters:**
- `lottery-id`: ID of the lottery to claim prize from

**Returns:** `(ok prize-amount)` on success

**Example:**
```clarity
;; Winner claims prize from lottery #1
(contract-call? .lottery claim-prize u1)
```

## Read-Only Functions

### `get-lottery`
Retrieve complete lottery information.

```clarity
(define-read-only (get-lottery (lottery-id uint)))
```

### `get-ticket-owner`
Find the owner of a specific ticket.

```clarity
(define-read-only (get-ticket-owner (lottery-id uint) (ticket-number uint)))
```

### `get-user-tickets`
Get the number of tickets a user owns in a lottery.

```clarity
(define-read-only (get-user-tickets (lottery-id uint) (user principal)))
```

### `get-next-lottery-id`
Get the ID that will be assigned to the next lottery.

```clarity
(define-read-only (get-next-lottery-id))
```

### `is-lottery-ended`
Check if a lottery has ended (current block >= end block).

```clarity
(define-read-only (is-lottery-ended (lottery-id uint)))
```

### `get-lottery-status`
Get the current status of a lottery.

```clarity
(define-read-only (get-lottery-status (lottery-id uint)))
```

## Usage Examples

### Complete Lottery Flow

```clarity
;; 1. Owner creates a lottery
(contract-call? .lottery create-lottery "Monthly Draw" u500000 u2160)
;; Returns: (ok u1)

;; 2. Users buy tickets
(contract-call? .lottery buy-ticket u1)  ;; User 1 gets ticket #0
(contract-call? .lottery buy-ticket u1)  ;; User 2 gets ticket #1
(contract-call? .lottery buy-ticket u1)  ;; User 1 gets ticket #2

;; 3. Check lottery details
(contract-call? .lottery get-lottery u1)
;; Returns lottery info including total-tickets: u3, prize-pool: u1500000

;; 4. After lottery ends, owner draws winner
(contract-call? .lottery draw-winner u1 u1)  ;; Ticket #1 wins
;; Returns: (ok SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; 5. Winner claims prize
(contract-call? .lottery claim-prize u1)
;; Returns: (ok u1500000)
```

### Checking User Participation

```clarity
;; Check how many tickets a user has
(contract-call? .lottery get-user-tickets u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
;; Returns: (some {ticket-count: u2})

;; Check who owns a specific ticket
(contract-call? .lottery get-ticket-owner u1 u0)
;; Returns: (some {owner: SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7})
```

## Security Features

### Input Validation
- All user inputs are validated and sanitized
- Bounds checking prevents integer overflow
- String inputs are verified for proper length

### Access Control
- Only contract owner can create lotteries and draw winners
- Only lottery winners can claim prizes
- Proper state validation prevents invalid operations

### State Management
- Lottery status transitions: `active` → `completed` → `claimed`
- Prevents double-claiming and invalid state changes
- End block validation ensures proper timing

### Financial Security
- STX transfers are wrapped with error handling
- Prize pools are accurately tracked
- No funds can be lost or double-spent

## Deployment & Testing

### Prerequisites
- Clarinet CLI tool (version 0.31.1 or later)
- Node.js for testing framework

### Installation
```bash
# Clone the repository
git clone <repository-url>
cd lottery-contract

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Configuration
Update `Clarinet.toml` with appropriate settings:

```toml
[contracts.lottery]
path = "contracts/lottery.clar"
clarity_version = 1
epoch = "2.0"
```

## Development Notes

### Randomness Considerations
This contract requires external randomness for fair winner selection. The `draw-winner` function accepts a `winning-ticket` parameter that should be generated using a verifiable random function (VRF) or other trusted randomness source.

### Gas Optimization
- Functions use efficient `let` bindings to minimize repeated computations
- Map operations are optimized for minimal gas consumption
- Error checking order prioritizes most common failures first

### Upgrade Path
The contract is designed to be immutable once deployed. For upgrades, deploy a new version and migrate state if necessary.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Support

For questions, issues, or contributions, please:
- Open an issue on GitHub
- Review the code documentation
- Check existing issues and discussions

---

**⚠️ Disclaimer:** This smart contract handles financial transactions. Always audit thoroughly before deploying to mainnet and never risk more than you can afford to lose.