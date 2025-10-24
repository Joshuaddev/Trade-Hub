# Trade Hub

A decentralized commodities trading platform with built-in escrow and dispute resolution.

## What It Does

Trade Hub connects commodity sellers with buyers in a trustless marketplace. Sellers list physical goods (grain, metals, oil, livestock, etc.) with detailed specifications, and buyers place orders with funds held in escrow until delivery is confirmed.

## Key Features

- **Escrow Protection**: Buyer funds held securely until delivery confirmed
- **Quality Grading**: Sellers specify commodity quality grades and certifications
- **Seller Ratings**: 5-star rating system for completed transactions
- **Dispute Resolution**: Admin-mediated dispute system for problematic orders
- **Minimum Order Quantities**: Sellers set MOQs for bulk trading
- **Platform Fee**: 2.5% fee on successful transactions

## How It Works

### For Sellers
1. Create listing with commodity details (type, quantity, price, location, quality grade)
2. Add certifications and delivery terms
3. Receive orders from buyers
4. Fulfill delivery
5. Get paid when buyer confirms delivery
6. Build reputation through ratings

### For Buyers
1. Browse commodity listings
2. Place order (funds locked in escrow)
3. Receive delivery
4. Confirm delivery to release payment
5. Rate seller (1-5 stars)

## Core Functions

**Sellers:**
- `create-listing` - List a commodity for sale
- `update-listing-status` - Activate/deactivate listings

**Buyers:**
- `place-order` - Purchase commodities (creates escrow)
- `confirm-delivery` - Release payment to seller
- `rate-seller` - Submit rating after delivery

**Both:**
- `initiate-dispute` - Start dispute resolution process

**Admin:**
- `resolve-dispute` - Resolve disputes and handle refunds
- `update-platform-fee` - Adjust platform fee

## Order Lifecycle

1. **Pending** - Order placed, funds in escrow
2. **Delivered** - Buyer confirms receipt, payment released
3. **Refunded** - Dispute resolved in buyer's favor
4. **Disputed** - Active dispute being resolved

## Data Tracked

**Per Listing:**
- Commodity type, quantity, unit, price
- Location and quality grade
- Total available vs sold
- Certifications and delivery terms

**Per Order:**
- Buyer, seller, quantity, price
- Order status and timestamps
- Escrow amount

**Per Seller:**
- Average rating (1-5 stars)
- Number of reviews
- Completed sales count

## Economic Model

- **Platform Fee**: 2.5% (max 10%)
- **Escrow**: Total price + platform fee held until delivery
- **Payment Release**: Automatic upon delivery confirmation

## Use Cases

- Agricultural products (grain, produce, livestock)
- Precious metals (gold, silver, copper)
- Energy commodities (oil, natural gas)
- Raw materials (lumber, minerals)
- Industrial supplies

## Security Features

- Funds held in escrow until delivery
- Minimum order quantity enforcement
- Dispute resolution system
- Seller reputation tracking
- Admin oversight for conflicts

## Example Listing

```
Commodity: "Grade A Wheat"
Quantity: 10000
Unit: "kg"
Price per unit: 500000 (0.5 STX per kg)
Location: "Iowa, USA"
Quality Grade: "Premium"
Min Order: 1000 kg
```

## Tech Stack

- **Language**: Clarity
- **Escrow**: On-chain fund locking
- **Storage**: All transactions on-chain
- **Dispute Resolution**: Admin-mediated

## Disclaimer

Physical delivery coordination happens off-chain. This contract handles financial transactions and trust mechanisms. Sellers and buyers are responsible for logistics and legal compliance with commodity trading regulations.