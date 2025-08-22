# Lottery Contract

A decentralized lottery system built on Stacks blockchain with transparent ticket sales and winner selection.

## Features

- Create time-bounded lotteries
- Fixed-price ticket purchasing
- Transparent ticket tracking
- Owner-controlled winner drawing
- Automatic prize pool accumulation

## Contract Functions

### Public Functions
- `create-lottery` - Create new lottery (owner only)
- `buy-ticket` - Purchase lottery ticket
- `draw-winner` - Select lottery winner (owner only)

### Read-Only Functions
- `get-lottery` - Get lottery details
- `get-ticket-owner` - Get ticket ownership info
- `get-user-tickets` - Get user's ticket count

## Lottery Lifecycle

1. Owner creates lottery with ticket price and duration
2. Users buy tickets before end block
3. Owner draws winner after lottery ends
4. Winner receives entire prize pool

## Security Features

- Time-based lottery closure
- Transparent ticket numbering
- Secure STX transfers
- Owner-only administrative functions

## Usage

```bash
# Deploy contract
clarinet deploy

# Create lottery
clarinet console
(contract-call? .lottery create-lottery "Weekly Draw" u1000000 u1000)

# Buy ticket
(contract-call? .lottery buy-ticket u1)