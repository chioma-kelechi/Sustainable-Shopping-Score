;; Sustainable Shopping Score Smart Contract
;; Tracks and rewards sustainable shopping behaviors

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-score (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-invalid-username (err u107))
(define-constant err-invalid-merchant (err u108))
(define-constant err-invalid-category (err u109))
(define-constant err-invalid-rate (err u110))

(define-constant max-score u100)
(define-constant max-reward-rate u1000)
(define-constant min-username-len u3)
(define-constant min-merchant-len u2)
(define-constant min-category-len u2)

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var reward-rate uint u10)
(define-data-var min-score-threshold uint u50)

;; Data Maps
(define-map user-profiles
    principal
    {
        username: (string-ascii 50),
        total-score: uint,
        purchases: uint,
        rewards-earned: uint,
        level: uint,
        registered-at: uint
    }
)

(define-map purchases
    {user: principal, purchase-id: uint}
    {
        merchant: (string-ascii 100),
        sustainability-score: uint,
        amount: uint,
        category: (string-ascii 50),
        timestamp: uint,
        verified: bool
    }
)

(define-map user-rewards
    principal
    uint
)

(define-map merchants
    (string-ascii 100)
    {
        rating: uint,
        total-sales: uint,
        verified: bool
    }
)

(define-map user-purchase-count
    principal
    uint
)

;; Private Functions
(define-private (calculate-level (score uint))
    (if (>= score u1000)
        u5
        (if (>= score u500)
            u4
            (if (>= score u250)
                u3
                (if (>= score u100)
                    u2
                    u1
                )
            )
        )
    )
)

(define-private (calculate-rewards (score uint))
    (begin
        (asserts! (<= score max-score) u0)
        (/ (* score (var-get reward-rate)) u100)
    )
)

(define-private (is-valid-string (str (string-ascii 50)) (min-len uint))
    (>= (len str) min-len)
)

(define-private (is-valid-merchant (merchant (string-ascii 100)))
    (>= (len merchant) min-merchant-len)
)

(define-private (is-valid-category (category (string-ascii 50)))
    (>= (len category) min-category-len)
)

;; Public Functions

;; Register new user
(define-public (register-user (username (string-ascii 50)))
    (let
        (
            (caller tx-sender)
            (validated-username username)
        )
        (asserts! (is-none (map-get? user-profiles caller)) err-already-exists)
        (asserts! (is-valid-string validated-username min-username-len) err-invalid-username)
        (map-set user-profiles
            caller
            {
                username: validated-username,
                total-score: u0,
                purchases: u0,
                rewards-earned: u0,
                level: u1,
                registered-at: block-height
            }
        )
        (map-set user-rewards caller u0)
        (map-set user-purchase-count caller u0)
        (var-set total-users (+ (var-get total-users) u1))
        (ok true)
    )
)

;; Record a purchase
(define-public (record-purchase 
    (merchant (string-ascii 100))
    (sustainability-score uint)
    (amount uint)
    (category (string-ascii 50)))
    (let
        (
            (caller tx-sender)
            (user-data (unwrap! (map-get? user-profiles caller) err-not-found))
            (purchase-count (default-to u0 (map-get? user-purchase-count caller)))
            (new-purchase-id (+ purchase-count u1))
            (validated-merchant merchant)
            (validated-score sustainability-score)
            (validated-amount amount)
            (validated-category category)
        )
        ;; Validate all inputs
        (asserts! (is-valid-merchant validated-merchant) err-invalid-merchant)
        (asserts! (<= validated-score max-score) err-invalid-score)
        (asserts! (> validated-amount u0) err-invalid-amount)
        (asserts! (is-valid-category validated-category) err-invalid-category)
        
        (let
            (
                (rewards (calculate-rewards validated-score))
                (new-total-score (+ (get total-score user-data) validated-score))
                (new-level (calculate-level new-total-score))
            )
            ;; Record purchase
            (map-set purchases
                {user: caller, purchase-id: new-purchase-id}
                {
                    merchant: validated-merchant,
                    sustainability-score: validated-score,
                    amount: validated-amount,
                    category: validated-category,
                    timestamp: block-height,
                    verified: false
                }
            )
            
            ;; Update user profile
            (map-set user-profiles
                caller
                (merge user-data {
                    total-score: new-total-score,
                    purchases: (+ (get purchases user-data) u1),
                    rewards-earned: (+ (get rewards-earned user-data) rewards),
                    level: new-level
                })
            )
            
            ;; Update rewards balance
            (map-set user-rewards 
                caller 
                (+ (default-to u0 (map-get? user-rewards caller)) rewards)
            )
            
            ;; Update purchase count
            (map-set user-purchase-count caller new-purchase-id)
            
            ;; Update merchant data
            (match (map-get? merchants validated-merchant)
                merchant-data
                (map-set merchants validated-merchant
                    (merge merchant-data {
                        total-sales: (+ (get total-sales merchant-data) u1)
                    })
                )
                (map-set merchants validated-merchant {
                    rating: u0,
                    total-sales: u1,
                    verified: false
                })
            )
            
            (ok new-purchase-id)
        )
    )
)

;; Verify purchase (owner only)
(define-public (verify-purchase (user principal) (purchase-id uint))
    (let
        (
            (validated-user user)
            (validated-id purchase-id)
            (purchase-data (unwrap! (map-get? purchases {user: validated-user, purchase-id: validated-id}) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> validated-id u0) err-invalid-amount)
        (map-set purchases
            {user: validated-user, purchase-id: validated-id}
            (merge purchase-data {verified: true})
        )
        (ok true)
    )
)

;; Redeem rewards
(define-public (redeem-rewards (amount uint))
    (let
        (
            (caller tx-sender)
            (validated-amount amount)
            (balance (default-to u0 (map-get? user-rewards caller)))
        )
        (asserts! (>= balance validated-amount) err-insufficient-balance)
        (asserts! (> validated-amount u0) err-invalid-amount)
        (map-set user-rewards caller (- balance validated-amount))
        (ok validated-amount)
    )
)

;; Update merchant rating (owner only)
(define-public (update-merchant-rating (merchant (string-ascii 100)) (rating uint))
    (let
        (
            (validated-merchant merchant)
            (validated-rating rating)
            (merchant-data (unwrap! (map-get? merchants validated-merchant) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-valid-merchant validated-merchant) err-invalid-merchant)
        (asserts! (<= validated-rating max-score) err-invalid-score)
        (map-set merchants validated-merchant
            (merge merchant-data {rating: validated-rating, verified: true})
        )
        (ok true)
    )
)

;; Update reward rate (owner only)
(define-public (set-reward-rate (new-rate uint))
    (let
        (
            (validated-rate new-rate)
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= validated-rate max-reward-rate) err-invalid-rate)
        (asserts! (> validated-rate u0) err-invalid-rate)
        (var-set reward-rate validated-rate)
        (ok true)
    )
)

;; Read-only Functions

(define-read-only (get-user-profile (user principal))
    (ok (map-get? user-profiles user))
)

(define-read-only (get-user-rewards (user principal))
    (ok (default-to u0 (map-get? user-rewards user)))
)

(define-read-only (get-purchase (user principal) (purchase-id uint))
    (ok (map-get? purchases {user: user, purchase-id: purchase-id}))
)

(define-read-only (get-merchant-info (merchant (string-ascii 100)))
    (ok (map-get? merchants merchant))
)

(define-read-only (get-total-users)
    (ok (var-get total-users))
)

(define-read-only (get-reward-rate)
    (ok (var-get reward-rate))
)

(define-read-only (get-user-level (user principal))
    (match (map-get? user-profiles user)
        user-data (ok (some (get level user-data)))
        (ok none)
    )
)

(define-read-only (get-leaderboard-score (user principal))
    (match (map-get? user-profiles user)
        user-data (ok (get total-score user-data))
        (ok u0)
    )
)

(define-read-only (get-min-score-threshold)
    (ok (var-get min-score-threshold))
)