;; Trade Hub - Commodities Trading Contract
;; Decentralized marketplace for buying and selling physical commodities with escrow

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-listing-inactive (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-already-fulfilled (err u106))
(define-constant err-delivery-pending (err u107))

;; Data Variables
(define-data-var listing-counter uint u0)
(define-data-var order-counter uint u0)
(define-data-var escrow-balance uint u0)
(define-data-var platform-fee uint u250) ;; 2.5%

;; Data Maps
(define-map listings
    uint
    {
        seller: principal,
        commodity: (string-ascii 64),
        quantity: uint,
        unit: (string-ascii 16),
        price-per-unit: uint,
        total-available: uint,
        total-sold: uint,
        location: (string-ascii 128),
        created-at: uint,
        is-active: bool,
        quality-grade: (string-ascii 32)
    }
)

(define-map listing-details
    uint
    {
        description: (string-utf8 512),
        certification: (optional (string-ascii 256)),
        delivery-terms: (string-ascii 128),
        min-order-quantity: uint
    }
)

(define-map orders
    uint
    {
        listing-id: uint,
        buyer: principal,
        seller: principal,
        quantity: uint,
        total-price: uint,
        ordered-at: uint,
        status: (string-ascii 16),
        delivered-at: (optional uint),
        escrow-amount: uint
    }
)

(define-map seller-listings
    principal
    (list 50 uint)
)

(define-map buyer-orders
    principal
    (list 100 uint)
)

(define-map seller-ratings
    principal
    {
        total-rating: uint,
        review-count: uint,
        average-rating: uint,
        completed-sales: uint
    }
)

(define-map order-disputes
    uint
    {
        initiated-by: principal,
        reason: (string-utf8 256),
        initiated-at: uint,
        is-resolved: bool
    }
)

;; Read-Only Functions
(define-read-only (get-listing (listing-id uint))
    (map-get? listings listing-id)
)

(define-read-only (get-listing-details (listing-id uint))
    (map-get? listing-details listing-id)
)

(define-read-only (get-order (order-id uint))
    (map-get? orders order-id)
)

(define-read-only (get-seller-listings (seller principal))
    (default-to (list) (map-get? seller-listings seller))
)

(define-read-only (get-buyer-orders (buyer principal))
    (default-to (list) (map-get? buyer-orders buyer))
)

(define-read-only (get-seller-rating (seller principal))
    (map-get? seller-ratings seller)
)

(define-read-only (get-order-dispute (order-id uint))
    (map-get? order-disputes order-id)
)

(define-read-only (get-escrow-balance)
    (var-get escrow-balance)
)

(define-read-only (calculate-total-price (listing-id uint) (quantity uint))
    (match (get-listing listing-id)
        listing (ok (* (get price-per-unit listing) quantity))
        (err err-not-found)
    )
)

;; Private Functions
(define-private (add-to-seller-listings (seller principal) (listing-id uint))
    (let ((current-list (default-to (list) (map-get? seller-listings seller))))
        (map-set seller-listings seller 
            (unwrap-panic (as-max-len? (append current-list listing-id) u50))
        )
    )
)

(define-private (add-to-buyer-orders (buyer principal) (order-id uint))
    (let ((current-list (default-to (list) (map-get? buyer-orders buyer))))
        (map-set buyer-orders buyer 
            (unwrap-panic (as-max-len? (append current-list order-id) u100))
        )
    )
)

;; Public Functions
(define-public (create-listing
    (commodity (string-ascii 64))
    (quantity uint)
    (unit (string-ascii 16))
    (price-per-unit uint)
    (location (string-ascii 128))
    (quality-grade (string-ascii 32))
    (description (string-utf8 512))
    (certification (optional (string-ascii 256)))
    (delivery-terms (string-ascii 128))
    (min-order-quantity uint)
)
    (let ((listing-id (+ (var-get listing-counter) u1)))
        (asserts! (> quantity u0) err-invalid-amount)
        (asserts! (> price-per-unit u0) err-invalid-amount)
        (asserts! (<= min-order-quantity quantity) err-invalid-amount)
        
        (map-set listings listing-id {
            seller: tx-sender,
            commodity: commodity,
            quantity: quantity,
            unit: unit,
            price-per-unit: price-per-unit,
            total-available: quantity,
            total-sold: u0,
            location: location,
            created-at: stacks-block-height,
            is-active: true,
            quality-grade: quality-grade
        })
        
        (map-set listing-details listing-id {
            description: description,
            certification: certification,
            delivery-terms: delivery-terms,
            min-order-quantity: min-order-quantity
        })
        
        (add-to-seller-listings tx-sender listing-id)
        (var-set listing-counter listing-id)
        
        (ok listing-id)
    )
)

(define-public (place-order (listing-id uint) (quantity uint))
    (let (
        (listing (unwrap! (get-listing listing-id) err-not-found))
        (details (unwrap! (get-listing-details listing-id) err-not-found))
        (order-id (+ (var-get order-counter) u1))
        (total-price (* quantity (get price-per-unit listing)))
        (platform-fee-amount (/ (* total-price (var-get platform-fee)) u10000))
        (escrow-amount (+ total-price platform-fee-amount))
    )
        (asserts! (get is-active listing) err-listing-inactive)
        (asserts! (>= quantity (get min-order-quantity details)) err-invalid-amount)
        (asserts! (<= quantity (get total-available listing)) err-invalid-amount)
        
        (map-set orders order-id {
            listing-id: listing-id,
            buyer: tx-sender,
            seller: (get seller listing),
            quantity: quantity,
            total-price: total-price,
            ordered-at: stacks-block-height,
            status: "pending",
            delivered-at: none,
            escrow-amount: escrow-amount
        })
        
        (map-set listings listing-id
            (merge listing {
                total-available: (- (get total-available listing) quantity)
            })
        )
        
        (var-set escrow-balance (+ (var-get escrow-balance) escrow-amount))
        (add-to-buyer-orders tx-sender order-id)
        (var-set order-counter order-id)
        
        (ok order-id)
    )
)

(define-public (confirm-delivery (order-id uint))
    (let (
        (order (unwrap! (get-order order-id) err-not-found))
        (listing (unwrap! (get-listing (get listing-id order)) err-not-found))
    )
        (asserts! (is-eq tx-sender (get buyer order)) err-unauthorized)
        (asserts! (is-eq (get status order) "pending") err-already-fulfilled)
        
        (map-set orders order-id
            (merge order {
                status: "delivered",
                delivered-at: (some stacks-block-height)
            })
        )
        
        (map-set listings (get listing-id order)
            (merge listing {
                total-sold: (+ (get total-sold listing) (get quantity order))
            })
        )
        
        (var-set escrow-balance (- (var-get escrow-balance) (get escrow-amount order)))
        
        (match (get-seller-rating (get seller order))
            rating (map-set seller-ratings (get seller order)
                (merge rating {
                    completed-sales: (+ (get completed-sales rating) u1)
                })
            )
            (map-set seller-ratings (get seller order) {
                total-rating: u0,
                review-count: u0,
                average-rating: u0,
                completed-sales: u1
            })
        )
        
        (ok true)
    )
)

(define-public (rate-seller (order-id uint) (rating uint))
    (let (
        (order (unwrap! (get-order order-id) err-not-found))
        (current-rating (unwrap! (get-seller-rating (get seller order)) err-not-found))
    )
        (asserts! (is-eq tx-sender (get buyer order)) err-unauthorized)
        (asserts! (is-eq (get status order) "delivered") err-delivery-pending)
        (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-amount)
        
        (let (
            (new-review-count (+ (get review-count current-rating) u1))
            (new-total-rating (+ (get total-rating current-rating) rating))
            (new-average (/ new-total-rating new-review-count))
        )
            (map-set seller-ratings (get seller order) {
                total-rating: new-total-rating,
                review-count: new-review-count,
                average-rating: new-average,
                completed-sales: (get completed-sales current-rating)
            })
        )
        
        (ok true)
    )
)

(define-public (initiate-dispute (order-id uint) (reason (string-utf8 256)))
    (let ((order (unwrap! (get-order order-id) err-not-found)))
        (asserts! (or 
            (is-eq tx-sender (get buyer order))
            (is-eq tx-sender (get seller order))
        ) err-unauthorized)
        (asserts! (is-eq (get status order) "pending") err-already-fulfilled)
        
        (map-set order-disputes order-id {
            initiated-by: tx-sender,
            reason: reason,
            initiated-at: stacks-block-height,
            is-resolved: false
        })
        
        (ok true)
    )
)

(define-public (resolve-dispute (order-id uint) (refund-buyer bool))
    (let (
        (order (unwrap! (get-order order-id) err-not-found))
        (dispute (unwrap! (get-order-dispute order-id) err-not-found))
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (get is-resolved dispute)) err-already-fulfilled)
        
        (map-set order-disputes order-id
            (merge dispute {is-resolved: true})
        )
        
        (if refund-buyer
            (let ((listing (unwrap! (get-listing (get listing-id order)) err-not-found)))
                (map-set orders order-id
                    (merge order {status: "refunded"})
                )
                (map-set listings (get listing-id order)
                    (merge listing {
                        total-available: (+ (get total-available listing) (get quantity order))
                    })
                )
                (var-set escrow-balance (- (var-get escrow-balance) (get escrow-amount order)))
            )
            (map-set orders order-id
                (merge order {status: "delivered"})
            )
        )
        
        (ok true)
    )
)

(define-public (update-listing-status (listing-id uint) (new-status bool))
    (let ((listing (unwrap! (get-listing listing-id) err-not-found)))
        (asserts! (is-eq tx-sender (get seller listing)) err-unauthorized)
        
        (map-set listings listing-id
            (merge listing {is-active: new-status})
        )
        
        (ok true)
    )
)

(define-public (update-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
        (var-set platform-fee new-fee)
        (ok true)
    )
)