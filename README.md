# ArtistRegistry - Reputation & Credential System

A comprehensive reputation and credential management system for digital artists, featuring verification, endorsements, ratings, badges, and tiered status progression.

## Overview

ArtistRegistry provides a decentralized identity and reputation platform for artists in the ArtCollective ecosystem. Artists build reputation through sales, endorsements, ratings, and community engagement, earning badges and tier progression along the way.

## Key Features

- 🎨 **Artist Profiles**: Detailed profiles with bio, style, and portfolio
- ⭐ **Reputation System**: Score-based progression with decay mechanism
- 🏆 **Tier System**: 4 tiers from Emerging to Legendary
- 🎖️ **Badges**: Earn achievements for milestones
- ✅ **Verification**: Official platform verification for credibility
- 💬 **Endorsements**: Peer-to-peer artist endorsements
- 📊 **Ratings**: 5-star rating system with comments
- 🖼️ **Portfolio**: Up to 50 featured works per artist

## Artist Tiers

| Tier | Reputation Required | Description |
|------|---------------------|-------------|
| 🌱 Emerging | 0 | New artists starting their journey |
| 🎯 Established | 1,000 | Consistent sales and engagement |
| 🌟 Renowned | 5,000 | High reputation and community standing |
| 👑 Legendary | 10,000 | Elite artists with exceptional reputation |

## Badge Types

| Badge | ID | How to Earn |
|-------|----|--------------|
| ✅ Verified | 1 | Request and get admin approval |
| 💰 Top Seller | 2 | Reach 100 STX in total sales |
| ❤️ Community Favorite | 3 | Admin awarded for community impact |
| 💡 Innovator | 4 | Admin awarded for innovation |
| 🎓 Mentor | 5 | Admin awarded for mentoring others |

## Reputation System

### Earning Reputation
- **Sales**: +100 points per sale
- **Endorsements**: +50 points per endorsement
- **Ratings**: +10-50 points (based on 1-5 stars × 10)
- **Verification**: +500 points bonus
- **Portfolio Addition**: Indirect through engagement

### Reputation Decay
- Reputation decays if inactive for 100+ days
- Decay factor = `reputation-decay-blocks / blocks-since-active`
- Stay active to maintain reputation!

## Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `max-portfolio-pieces` | 50 | Maximum artworks in portfolio |
| `endorsement-cost` | 1 STX | Fee to endorse another artist |
| `verification-fee` | 5 STX | Fee to request verification |
| `reputation-decay-blocks` | 14,400 | ~100 days until decay starts |

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u200 | ERR-NOT-REGISTERED | Artist not registered |
| u201 | ERR-ALREADY-REGISTERED | Already registered |
| u202 | ERR-NOT-AUTHORIZED | Not authorized for action |
| u203 | ERR-INVALID-RATING | Rating must be 1-5 |
| u204 | ERR-ALREADY-VERIFIED | Already verified |
| u205 | ERR-VERIFICATION-DENIED | Verification request denied |
| u206 | ERR-BADGE-NOT-EARNED | Badge requirements not met |
| u207 | ERR-INVALID-TIER | Invalid tier value |
| u208 | ERR-INSUFFICIENT-REPUTATION | Not enough reputation |
| u209 | ERR-ENDORSEMENT-SELF | Cannot endorse yourself |
| u210 | ERR-ALREADY-ENDORSED | Already endorsed this artist |
| u211 | ERR-PORTFOLIO-FULL | Portfolio at max capacity |
| u212 | ERR-INVALID-CATEGORY | Invalid artwork category |

## Public Functions

### Registration & Profile

#### `register-artist`
```clarity
(register-artist 
    (display-name (string-utf8 50))
    (bio (string-utf8 500))
    (art-style (string-ascii 32)))
```
Register as a new artist on the platform.

**Parameters:**
- `display-name`: Public display name (max 50 chars)
- `bio`: Artist biography (max 500 chars)
- `art-style`: Primary art style (e.g., "abstract", "digital", "photography")

**Example:**
```clarity
(contract-call? .artist-registry register-artist
    u"Alice Artworks"
    u"Digital artist specializing in surreal landscapes and vibrant color palettes"
    "digital-surrealism")
```

#### `update-profile`
```clarity
(update-profile 
    (display-name (string-utf8 50))
    (bio (string-utf8 500))
    (art-style (string-ascii 32)))
```
Update your artist profile information.

### Portfolio Management

#### `add-to-portfolio`
```clarity
(add-to-portfolio
    (title (string-utf8 100))
    (description (string-utf8 300))
    (category (string-ascii 32)))
```
Add an artwork to your portfolio (max 50 pieces).

**Parameters:**
- `title`: Artwork title
- `description`: Detailed description
- `category`: Art category (e.g., "painting", "sculpture", "digital")

**Returns:** `(ok piece-index)`

**Example:**
```clarity
(contract-call? .artist-registry add-to-portfolio
    u"Sunset Over Mountains"
    u"A vibrant digital painting capturing the golden hour over mountain peaks"
    "landscape")
```

#### `feature-portfolio-piece`
```clarity
(feature-portfolio-piece (piece-index uint))
```
Mark a portfolio piece as featured.

### Social Features

#### `endorse-artist`
```clarity
(endorse-artist (artist principal) (message (optional (string-utf8 200))))
```
Endorse another artist (costs 1 STX).

**Benefits:**
- Endorsed artist gains +50 reputation
- Shows on their profile
- Strengthens community connections

**Example:**
```clarity
(contract-call? .artist-registry endorse-artist
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    (some u"Amazing artist with unique style!"))
```

#### `rate-artist`
```clarity
(rate-artist (artist principal) (rating uint) (comment (optional (string-utf8 200))))
```
Rate an artist from 1-5 stars with optional comment.

**Reputation Gain:** `rating × 10` points

**Example:**
```clarity
(contract-call? .artist-registry rate-artist
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u5
    (some u"Professional, responsive, and incredible artwork!"))
```

### Verification

#### `request-verification`
```clarity
(request-verification)
```
Submit verification request (costs 5 STX).

**Process:**
1. Pay 5 STX verification fee
2. Admin reviews request
3. If approved: gain verified badge + 500 reputation

#### `approve-verification` (Admin Only)
```clarity
(approve-verification (artist principal))
```
Approve an artist's verification request.

### Reputation Management

#### `update-tier`
```clarity
(update-tier)
```
Update your tier based on current reputation score.

**Automatic tier assignment:**
- 0-999: Emerging
- 1,000-4,999: Established
- 5,000-9,999: Renowned
- 10,000+: Legendary

#### `record-sale` (Marketplace Contracts)
```clarity
(record-sale (artist principal) (amount uint))
```
Record a sale and update artist stats. Called by marketplace contracts.

**Effects:**
- Adds to total sales
- +100 reputation
- Auto-awards Top Seller badge at 100 STX sales

### Admin Functions

#### `award-badge`
```clarity
(award-badge (artist principal) (badge-type uint))
```
Manually award a badge to an artist (admin only).

## Read-Only Functions

#### `get-artist-profile`
```clarity
(get-artist-profile (artist principal))
```
Get complete artist profile.

**Returns:**
```clarity
{
    display-name: (string-utf8 50),
    bio: (string-utf8 500),
    art-style: (string-ascii 32),
    registration-block: uint,
    reputation-score: uint,
    total-sales: uint,
    total-works: uint,
    verified: bool,
    tier: uint,
    last-active: uint,
    portfolio-count: uint
}
```

#### `get-artist-stats`
```clarity
(get-artist-stats (artist principal))
```
Get artist statistics.

**Returns:**
```clarity
{
    total-endorsements: uint,
    avg-rating: uint,
    total-ratings: uint,
    collaboration-count: uint,
    mentees: uint
}
```

#### `get-portfolio-piece`
```clarity
(get-portfolio-piece (artist principal) (piece-index uint))
```
Get specific portfolio piece details.

#### `has-badge`
```clarity
(has-badge (artist principal) (badge-type uint))
```
Check if artist has a specific badge.

#### `calculate-reputation-with-decay`
```clarity
(calculate-reputation-with-decay (artist principal))
```
Calculate current reputation including decay factor.

#### `get-tier-name`
```clarity
(get-tier-name (tier uint))
```
Get human-readable tier name.

## Integration Examples

### Complete Artist Onboarding
```clarity
;; 1. Register as artist
(contract-call? .artist-registry register-artist
    u"Bob Creator"
    u"Emerging digital artist exploring NFT space"
    "generative-art")

;; 2. Add portfolio pieces
(contract-call? .artist-registry add-to-portfolio
    u"Genesis Collection #1"
    u"First piece in my generative series"
    "generative")

;; 3. Request verification
(contract-call? .artist-registry request-verification)

;; 4. Make sales through marketplace
(contract-call? .artcollective purchase-artwork u5000000 (some "digital"))

;; 5. Build reputation through community
;; Others endorse and rate you!
```

### Marketplace Integration
```clarity
;; In your marketplace contract:
(define-public (complete-sale (artist principal) (amount uint))
    (begin
        ;; ... handle sale logic ...
        
        ;; Update artist reputation
        (try! (contract-call? .artist-registry record-sale artist amount))
        
        (ok true)
    )
)
```

### Reputation-Based Features
```clarity
;; Check tier before allowing certain actions
(define-read-only (can-create-auction (artist principal))
    (match (contract-call? .artist-registry get-artist-profile artist)
        profile (ok (>= (get tier profile) TIER-ESTABLISHED))
        (ok false)
    )
)
```

## Reputation Strategies

### For New Artists
1. **Complete Profile**: Fill out detailed bio and style
2. **Build Portfolio**: Add 10+ pieces to showcase work
3. **Make Sales**: Each sale = +100 reputation
4. **Get Ratings**: Ask buyers to rate you
5. **Request Verification**: Gain +500 reputation boost

### For Established Artists
1. **Stay Active**: Prevent reputation decay
2. **Endorse Peers**: Build community connections
3. **Mentor Others**: Earn Mentor badge
4. **Reach 100 STX Sales**: Earn Top Seller badge
5. **Aim for Legendary**: Reach 10,000 reputation

## Fee Structure

| Action | Cost | Goes To |
|--------|------|---------|
| Registration | Free | - |
| Profile Update | Free | - |
| Portfolio Addition | Free | - |
| Endorsement | 1 STX | Contract |
| Rating | Free | - |
| Verification Request | 5 STX | Contract |

## Security & Trust

- **No Self-Endorsement**: Cannot endorse yourself
- **One Endorsement Per Pair**: Can only endorse each artist once
- **Admin-Controlled Verification**: Prevents fake verifications
- **Reputation Decay**: Encourages ongoing activity
- **Immutable Records**: All endorsements and ratings permanent

## Best Practices

### For Artists
- Keep profile updated and professional
- Maintain an active portfolio
- Engage authentically with community
- Request verification once established
- Monitor reputation decay

### For Collectors
- Rate artists honestly after purchases
- Endorse artists whose work you appreciate
- Check verification status before purchases
- Consider tier when assessing artists

## Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet  
clarinet deploy --mainnet

# Set admin address if needed
clarinet console
```

## Future Enhancements

Potential additions:
- Collaboration tracking
- Artist collections/groups
- Achievement system expansion
- Reputation staking
- Dispute resolution
