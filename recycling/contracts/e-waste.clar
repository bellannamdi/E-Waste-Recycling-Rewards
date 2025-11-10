;; E-Waste Recycling Rewards Smart Contract
;; A system to incentivize e-waste recycling through token rewards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-center-inactive (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-invalid-weight (err u107))
(define-constant err-invalid-input (err u108))

;; Data Variables
(define-data-var reward-rate uint u10) ;; tokens per kg
(define-data-var total-recycled uint u0)
(define-data-var recycling-center-count uint u0)

;; E-waste categories with multipliers
(define-map waste-categories
    {category: (string-ascii 50)}
    {multiplier: uint, active: bool}
)

;; Recycling centers
(define-map recycling-centers
    {center-id: uint}
    {
        operator: principal,
        name: (string-ascii 100),
        location: (string-ascii 200),
        active: bool,
        total-processed: uint
    }
)

;; User recycling records
(define-map user-stats
    {user: principal}
    {
        total-weight: uint,
        total-rewards: uint,
        recycling-count: uint
    }
)

;; User token balances
(define-map token-balances
    {user: principal}
    uint
)

;; Recycling transactions
(define-map recycling-records
    {record-id: uint}
    {
        user: principal,
        center-id: uint,
        category: (string-ascii 50),
        weight: uint,
        rewards: uint,
        timestamp: uint
    }
)

(define-data-var record-counter uint u0)

;; Read-only functions
(define-read-only (get-balance (user principal))
    (default-to u0 (map-get? token-balances {user: user}))
)

(define-read-only (get-user-stats (user principal))
    (map-get? user-stats {user: user})
)

(define-read-only (get-recycling-center (center-id uint))
    (map-get? recycling-centers {center-id: center-id})
)

(define-read-only (get-waste-category (category (string-ascii 50)))
    (map-get? waste-categories {category: category})
)

(define-read-only (get-recycling-record (record-id uint))
    (map-get? recycling-records {record-id: record-id})
)

(define-read-only (get-reward-rate)
    (var-get reward-rate)
)

(define-read-only (get-total-recycled)
    (var-get total-recycled)
)

(define-read-only (calculate-rewards (weight uint) (category (string-ascii 50)))
    (let (
        (cat-info (map-get? waste-categories {category: category}))
        (base-reward (* weight (var-get reward-rate)))
    )
    (match cat-info
        category-data (ok (* base-reward (get multiplier category-data)))
        (ok base-reward)
    ))
)

;; Private validation functions
(define-private (is-valid-string (str (string-ascii 200)))
    (> (len str) u0)
)

(define-private (is-valid-category (cat (string-ascii 50)))
    (and (> (len cat) u0) (<= (len cat) u50))
)

;; Private functions
(define-private (add-tokens (user principal) (amount uint))
    (let ((current-balance (get-balance user)))
        (map-set token-balances {user: user} (+ current-balance amount))
    )
)

(define-private (deduct-tokens (user principal) (amount uint))
    (let ((current-balance (get-balance user)))
        (if (>= current-balance amount)
            (begin
                (map-set token-balances {user: user} (- current-balance amount))
                (ok true)
            )
            err-insufficient-balance
        )
    )
)

;; Admin functions
(define-public (set-reward-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-rate u0) err-invalid-amount)
        (var-set reward-rate new-rate)
        (ok true)
    )
)

(define-public (add-waste-category (category (string-ascii 50)) (multiplier uint))
    (let (
        (validated-category category)
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-valid-category validated-category) err-invalid-input)
        (asserts! (> multiplier u0) err-invalid-amount)
        (asserts! (is-none (map-get? waste-categories {category: validated-category})) err-already-exists)
        (map-set waste-categories {category: validated-category} {multiplier: multiplier, active: true})
        (ok true)
    )
)

(define-public (toggle-category (category (string-ascii 50)))
    (let (
        (validated-category category)
        (cat-info (map-get? waste-categories {category: validated-category}))
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-valid-category validated-category) err-invalid-input)
        (asserts! (is-some cat-info) err-not-found)
        (match cat-info
            data (ok (map-set waste-categories {category: validated-category} 
                {multiplier: (get multiplier data), active: (not (get active data))}))
            err-not-found
        )
    )
)

(define-public (register-recycling-center (name (string-ascii 100)) (location (string-ascii 200)))
    (let (
        (center-id (+ (var-get recycling-center-count) u1))
        (validated-name name)
        (validated-location location)
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-valid-string validated-name) err-invalid-input)
        (asserts! (is-valid-string validated-location) err-invalid-input)
        (map-set recycling-centers {center-id: center-id}
            {operator: tx-sender, name: validated-name, location: validated-location, 
             active: true, total-processed: u0}
        )
        (var-set recycling-center-count center-id)
        (ok center-id)
    )
)

(define-public (toggle-center (center-id uint))
    (let (
        (validated-id center-id)
        (center-info (map-get? recycling-centers {center-id: validated-id}))
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some center-info) err-not-found)
        (match center-info
            data (ok (map-set recycling-centers {center-id: validated-id}
                {operator: (get operator data), name: (get name data), 
                 location: (get location data), active: (not (get active data)),
                 total-processed: (get total-processed data)}))
            err-not-found
        )
    )
)

;; Core recycling function
(define-public (submit-recycling (center-id uint) (category (string-ascii 50)) (weight uint))
    (let (
        (validated-center-id center-id)
        (validated-category category)
        (validated-weight weight)
        (center-info (unwrap! (map-get? recycling-centers {center-id: validated-center-id}) err-not-found))
        (cat-info (map-get? waste-categories {category: validated-category}))
        (record-id (+ (var-get record-counter) u1))
        (base-reward (* validated-weight (var-get reward-rate)))
        (final-reward (match cat-info
            data (if (get active data) (* base-reward (get multiplier data)) base-reward)
            base-reward
        ))
        (current-stats (default-to {total-weight: u0, total-rewards: u0, recycling-count: u0}
            (map-get? user-stats {user: tx-sender})))
    )
        (asserts! (get active center-info) err-center-inactive)
        (asserts! (> validated-weight u0) err-invalid-weight)
        (asserts! (is-valid-category validated-category) err-invalid-input)
        
        ;; Update user stats
        (map-set user-stats {user: tx-sender}
            {total-weight: (+ (get total-weight current-stats) validated-weight),
             total-rewards: (+ (get total-rewards current-stats) final-reward),
             recycling-count: (+ (get recycling-count current-stats) u1)}
        )
        
        ;; Add rewards to user
        (add-tokens tx-sender final-reward)
        
        ;; Update center stats
        (map-set recycling-centers {center-id: validated-center-id}
            {operator: (get operator center-info), name: (get name center-info),
             location: (get location center-info), active: (get active center-info),
             total-processed: (+ (get total-processed center-info) validated-weight)}
        )
        
        ;; Record transaction
        (map-set recycling-records {record-id: record-id}
            {user: tx-sender, center-id: validated-center-id, category: validated-category,
             weight: validated-weight, rewards: final-reward, timestamp: block-height}
        )
        
        ;; Update global stats
        (var-set total-recycled (+ (var-get total-recycled) validated-weight))
        (var-set record-counter record-id)
        
        (ok {record-id: record-id, rewards: final-reward})
    )
)

;; Token redemption
(define-public (redeem-tokens (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (try! (deduct-tokens tx-sender amount))
        (ok true)
    )
)

;; Transfer tokens between users
(define-public (transfer-tokens (recipient principal) (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (not (is-eq tx-sender recipient)) err-invalid-input)
        (try! (deduct-tokens tx-sender amount))
        (add-tokens recipient amount)
        (ok true)
    )
)

;; Initialize default categories
(map-set waste-categories {category: "smartphones"} {multiplier: u15, active: true})
(map-set waste-categories {category: "laptops"} {multiplier: u20, active: true})
(map-set waste-categories {category: "tablets"} {multiplier: u12, active: true})
(map-set waste-categories {category: "batteries"} {multiplier: u25, active: true})
(map-set waste-categories {category: "cables"} {multiplier: u5, active: true})