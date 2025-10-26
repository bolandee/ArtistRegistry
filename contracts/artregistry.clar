;; ArtistRegistry - Reputation & Credential System for Artists

(define-constant ERR-NOT-REGISTERED (err u200))
(define-constant ERR-ALREADY-REGISTERED (err u201))
(define-constant ERR-NOT-AUTHORIZED (err u202))
(define-constant ERR-INVALID-RATING (err u203))
(define-constant ERR-ALREADY-VERIFIED (err u204))
(define-constant ERR-VERIFICATION-DENIED (err u205))
(define-constant ERR-BADGE-NOT-EARNED (err u206))
(define-constant ERR-INVALID-TIER (err u207))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u208))
(define-constant ERR-ENDORSEMENT-SELF (err u209))
(define-constant ERR-ALREADY-ENDORSED (err u210))
(define-constant ERR-PORTFOLIO-FULL (err u211))
(define-constant ERR-INVALID-CATEGORY (err u212))

(define-constant contract-admin tx-sender)
(define-constant max-portfolio-pieces u50)
(define-constant endorsement-cost u1000000) ;; 1 STX to endorse
(define-constant verification-fee u5000000) ;; 5 STX for verification
(define-constant reputation-decay-blocks u14400) ;; ~100 days

;; Artist tiers
(define-constant TIER-EMERGING u1)
(define-constant TIER-ESTABLISHED u2)
(define-constant TIER-RENOWNED u3)
(define-constant TIER-LEGENDARY u4)

;; Reputation thresholds for tiers
(define-constant TIER-ESTABLISHED-REP u1000)
(define-constant TIER-RENOWNED-REP u5000)
(define-constant TIER-LEGENDARY-REP u10000)

;; Badge types
(define-constant BADGE-VERIFIED u1)
(define-constant BADGE-TOP-SELLER u2)
(define-constant BADGE-COMMUNITY-FAVORITE u3)
(define-constant BADGE-INNOVATOR u4)
(define-constant BADGE-MENTOR u5)

(define-data-var total-artists uint u0)
(define-data-var total-verifications uint u0)
(define-data-var total-endorsements uint u0)

(define-map artist-profiles
    principal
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
)

(define-map artist-badges
    { artist: principal, badge-type: uint }
    {
        earned-at: uint,
        valid: bool
    }
)

(define-map endorsements
    { endorser: principal, artist: principal }
    {
        endorsed-at: uint,
        message: (optional (string-utf8 200))
    }
)

(define-map artist-ratings
    { rater: principal, artist: principal }
    {
        rating: uint,
        rated-at: uint,
        comment: (optional (string-utf8 200))
    }
)

(define-map artist-portfolio
    { artist: principal, piece-index: uint }
    {
        title: (string-utf8 100),
        description: (string-utf8 300),
        category: (string-ascii 32),
        created-at: uint,
        sales: uint,
        featured: bool
    }
)

(define-map verification-requests
    principal
    {
        requested-at: uint,
        status: (string-ascii 20),
        reviewed-by: (optional principal),
        reviewed-at: (optional uint)
    }
)

(define-map artist-stats
    principal
    {
        total-endorsements: uint,
        avg-rating: uint,
        total-ratings: uint,
        collaboration-count: uint,
        mentees: uint
    }
)

;; Register as an artist
(define-public (register-artist
    (display-name (string-utf8 50))
    (bio (string-utf8 500))
    (art-style (string-ascii 32)))
    (begin
        (asserts! (is-none (map-get? artist-profiles tx-sender)) ERR-ALREADY-REGISTERED)
        
        (map-set artist-profiles
            tx-sender
            {
                display-name: display-name,
                bio: bio,
                art-style: art-style,
                registration-block: block-height,
                reputation-score: u0,
                total-sales: u0,
                total-works: u0,
                verified: false,
                tier: TIER-EMERGING,
                last-active: block-height,
                portfolio-count: u0
            }
        )
        
        (map-set artist-stats
            tx-sender
            {
                total-endorsements: u0,
                avg-rating: u0,
                total-ratings: u0,
                collaboration-count: u0,
                mentees: u0
            }
        )
        
        (var-set total-artists (+ (var-get total-artists) u1))
        
        (ok true)
    )
)

;; Update artist profile
(define-public (update-profile
    (display-name (string-utf8 50))
    (bio (string-utf8 500))
    (art-style (string-ascii 32)))
    (let (
        (profile (unwrap! (map-get? artist-profiles tx-sender) ERR-NOT-REGISTERED))
    )
    (begin
        (map-set artist-profiles
            tx-sender
            (merge profile {
                display-name: display-name,
                bio: bio,
                art-style: art-style,
                last-active: block-height
            })
        )
        (ok true)
    ))
)

;; Add artwork to portfolio
(define-public (add-to-portfolio
    (title (string-utf8 100))
    (description (string-utf8 300))
    (category (string-ascii 32)))
    (let (
        (profile (unwrap! (map-get? artist-profiles tx-sender) ERR-NOT-REGISTERED))
        (piece-index (get portfolio-count profile))
    )
    (begin
        (asserts! (< piece-index max-portfolio-pieces) ERR-PORTFOLIO-FULL)
        
        (map-set artist-portfolio
            { artist: tx-sender, piece-index: piece-index }
            {
                title: title,
                description: description,
                category: category,
                created-at: block-height,
                sales: u0,
                featured: false
            }
        )
        
        (map-set artist-profiles
            tx-sender
            (merge profile {
                portfolio-count: (+ piece-index u1),
                total-works: (+ (get total-works profile) u1),
                last-active: block-height
            })
        )
        
        (ok piece-index)
    ))
)

;; Endorse another artist (costs 1 STX)
(define-public (endorse-artist (artist principal) (message (optional (string-utf8 200))))
    (let (
        (artist-profile (unwrap! (map-get? artist-profiles artist) ERR-NOT-REGISTERED))
        (endorser-profile (unwrap! (map-get? artist-profiles tx-sender) ERR-NOT-REGISTERED))
    )
    (begin
        (asserts! (not (is-eq tx-sender artist)) ERR-ENDORSEMENT-SELF)
        (asserts! (is-none (map-get? endorsements { endorser: tx-sender, artist: artist })) 
            ERR-ALREADY-ENDORSED)
        
        ;; Pay endorsement fee
        (try! (stx-transfer? endorsement-cost tx-sender (as-contract tx-sender)))
        
        ;; Record endorsement
        (map-set endorsements
            { endorser: tx-sender, artist: artist }
            {
                endorsed-at: block-height,
                message: message
            }
        )
        
        ;; Update stats
        (let (
            (stats (unwrap! (map-get? artist-stats artist) ERR-NOT-REGISTERED))
        )
            (map-set artist-stats
                artist
                (merge stats {
                    total-endorsements: (+ (get total-endorsements stats) u1)
                })
            )
        )
        
        ;; Add reputation
        (map-set artist-profiles
            artist
            (merge artist-profile {
                reputation-score: (+ (get reputation-score artist-profile) u50)
            })
        )
        
        (var-set total-endorsements (+ (var-get total-endorsements) u1))
        
        (ok true)
    ))
)

;; Rate an artist (1-5 stars)
(define-public (rate-artist (artist principal) (rating uint) (comment (optional (string-utf8 200))))
    (let (
        (artist-profile (unwrap! (map-get? artist-profiles artist) ERR-NOT-REGISTERED))
        (stats (unwrap! (map-get? artist-stats artist) ERR-NOT-REGISTERED))
    )
    (begin
        (asserts! (not (is-eq tx-sender artist)) ERR-ENDORSEMENT-SELF)
        (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-RATING)
        
        ;; Record or update rating
        (map-set artist-ratings
            { rater: tx-sender, artist: artist }
            {
                rating: rating,
                rated-at: block-height,
                comment: comment
            }
        )
        
        ;; Update stats
        (let (
            (total-ratings (get total-ratings stats))
            (current-avg (get avg-rating stats))
            (new-total (+ total-ratings u1))
            (new-avg (/ (+ (* current-avg total-ratings) rating) new-total))
        )
            (map-set artist-stats
                artist
                (merge stats {
                    avg-rating: new-avg,
                    total-ratings: new-total
                })
            )
            
            ;; Add reputation based on rating
            (map-set artist-profiles
                artist
                (merge artist-profile {
                    reputation-score: (+ (get reputation-score artist-profile) (* rating u10))
                })
            )
        )
        
        (ok true)
    ))
)

;; Request verification
(define-public (request-verification)
    (let (
        (profile (unwrap! (map-get? artist-profiles tx-sender) ERR-NOT-REGISTERED))
    )
    (begin
        (asserts! (not (get verified profile)) ERR-ALREADY-VERIFIED)
        
        ;; Pay verification fee
        (try! (stx-transfer? verification-fee tx-sender (as-contract tx-sender)))
        
        (map-set verification-requests
            tx-sender
            {
                requested-at: block-height,
                status: "pending",
                reviewed-by: none,
                reviewed-at: none
            }
        )
        
        (ok true)
    ))
)
