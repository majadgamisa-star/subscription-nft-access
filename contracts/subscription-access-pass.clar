;; Subscription NFT Access Pass Contract
;; A smart contract for managing software subscriptions as transferable NFTs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-token-not-found (err u102))
(define-constant err-subscription-expired (err u103))
(define-constant err-invalid-tier (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-transfer-failed (err u106))
(define-constant err-already-exists (err u107))
(define-constant err-invalid-duration (err u108))
(define-constant err-cannot-transfer-expired (err u109))
(define-constant err-price-too-low (err u110))

;; Duration constants (in blocks, ~10 minutes per block)
(define-constant blocks-per-day u144)
(define-constant blocks-per-month u4320)
(define-constant blocks-per-quarter u12960)
(define-constant blocks-per-year u51840)

;; Subscription tier identifiers
(define-constant tier-monthly u1)
(define-constant tier-quarterly u2)
(define-constant tier-annual u3)

;; Data Variables
(define-data-var last-token-id uint u0)
(define-data-var total-revenue uint u0)
(define-data-var monthly-price uint u10000000)
(define-data-var quarterly-price uint u25000000)
(define-data-var annual-price uint u90000000)
(define-data-var total-subscriptions uint u0)
(define-data-var active-subscriptions uint u0)

;; NFT Definition
(define-non-fungible-token subscription-pass uint)

;; Data Maps
(define-map subscriptions
  uint
  {
    owner: principal,
    tier: uint,
    start-block: uint,
    end-block: uint,
    renewal-count: uint,
    total-paid: uint,
    is-active: bool,
    last-verified: uint
  }
)

(define-map user-subscriptions
  principal
  (list 100 uint)
)

(define-map subscription-metadata
  uint
  {
    created-at: uint,
    created-by: principal,
    transfer-count: uint,
    total-duration: uint
  }
)

(define-map tier-statistics
  uint
  {
    total-purchases: uint,
    total-renewals: uint,
    total-revenue: uint
  }
)

;; Private Functions

(define-private (get-tier-price (tier uint))
  (if (is-eq tier tier-monthly)
    (var-get monthly-price)
    (if (is-eq tier tier-quarterly)
      (var-get quarterly-price)
      (if (is-eq tier tier-annual)
        (var-get annual-price)
        u0
      )
    )
  )
)

(define-private (get-tier-duration (tier uint))
  (if (is-eq tier tier-monthly)
    blocks-per-month
    (if (is-eq tier tier-quarterly)
      blocks-per-quarter
      (if (is-eq tier tier-annual)
        blocks-per-year
        u0
      )
    )
  )
)

(define-private (is-valid-tier (tier uint))
  (or (is-eq tier tier-monthly)
      (or (is-eq tier tier-quarterly)
          (is-eq tier tier-annual)))
)

(define-private (calculate-end-block (start-block uint) (tier uint))
  (+ start-block (get-tier-duration tier))
)

(define-private (update-tier-stats (tier uint) (amount uint) (is-renewal bool))
  (let
    (
      (current-stats (default-to
        { total-purchases: u0, total-renewals: u0, total-revenue: u0 }
        (map-get? tier-statistics tier)
      ))
    )
    (map-set tier-statistics tier
      {
        total-purchases: (if is-renewal
          (get total-purchases current-stats)
          (+ (get total-purchases current-stats) u1)
        ),
        total-renewals: (if is-renewal
          (+ (get total-renewals current-stats) u1)
          (get total-renewals current-stats)
        ),
        total-revenue: (+ (get total-revenue current-stats) amount)
      }
    )
  )
)

(define-private (add-subscription-to-user (user principal) (token-id uint))
  (let
    (
      (current-list (default-to (list) (map-get? user-subscriptions user)))
    )
    (map-set user-subscriptions user (unwrap-panic (as-max-len? (append current-list token-id) u100)))
  )
)

(define-private (remove-subscription-from-user (user principal) (token-id uint))
  (let
    (
      (current-list (default-to (list) (map-get? user-subscriptions user)))
      (filtered-list (filter is-not-token-id current-list))
    )
    (map-set user-subscriptions user filtered-list)
  )
)

(define-private (is-not-token-id (id uint))
  (not (is-eq id (var-get last-token-id)))
)

;; Read-Only Functions

(define-read-only (get-last-token-id)
  (ok (var-get last-token-id))
)

(define-read-only (get-subscription-info (token-id uint))
  (ok (map-get? subscriptions token-id))
)

(define-read-only (get-subscription-metadata (token-id uint))
  (ok (map-get? subscription-metadata token-id))
)

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? subscription-pass token-id))
)

(define-read-only (get-total-revenue)
  (ok (var-get total-revenue))
)

(define-read-only (get-tier-price-public (tier uint))
  (ok (get-tier-price tier))
)

(define-read-only (get-current-prices)
  (ok {
    monthly: (var-get monthly-price),
    quarterly: (var-get quarterly-price),
    annual: (var-get annual-price)
  })
)

(define-read-only (verify-active-subscription (token-id uint))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions token-id) err-token-not-found))
      (current-block stacks-block-height)
    )
    (ok (and
      (get is-active subscription)
      (>= current-block (get start-block subscription))
      (<= current-block (get end-block subscription))
    ))
  )
)

(define-read-only (get-subscription-time-remaining (token-id uint))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions token-id) err-token-not-found))
      (current-block stacks-block-height)
      (end-block (get end-block subscription))
    )
    (if (<= current-block end-block)
      (ok (- end-block current-block))
      (ok u0)
    )
  )
)

(define-read-only (get-user-subscriptions (user principal))
  (ok (map-get? user-subscriptions user))
)

(define-read-only (get-tier-statistics (tier uint))
  (ok (map-get? tier-statistics tier))
)

(define-read-only (get-contract-statistics)
  (ok {
    total-revenue: (var-get total-revenue),
    total-subscriptions: (var-get total-subscriptions),
    active-subscriptions: (var-get active-subscriptions),
    last-token-id: (var-get last-token-id)
  })
)

;; Public Functions

(define-public (purchase-subscription (tier uint))
  (let
    (
      (price (get-tier-price tier))
      (new-token-id (+ (var-get last-token-id) u1))
      (start-block stacks-block-height)
      (end-block (calculate-end-block start-block tier))
    )
    (asserts! (is-valid-tier tier) err-invalid-tier)
    (asserts! (> price u0) err-invalid-tier)
    
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    
    (try! (nft-mint? subscription-pass new-token-id tx-sender))
    
    (map-set subscriptions new-token-id
      {
        owner: tx-sender,
        tier: tier,
        start-block: start-block,
        end-block: end-block,
        renewal-count: u0,
        total-paid: price,
        is-active: true,
        last-verified: start-block
      }
    )
    
    (map-set subscription-metadata new-token-id
      {
        created-at: start-block,
        created-by: tx-sender,
        transfer-count: u0,
        total-duration: (get-tier-duration tier)
      }
    )
    
    (add-subscription-to-user tx-sender new-token-id)
    (update-tier-stats tier price false)
    
    (var-set last-token-id new-token-id)
    (var-set total-revenue (+ (var-get total-revenue) price))
    (var-set total-subscriptions (+ (var-get total-subscriptions) u1))
    (var-set active-subscriptions (+ (var-get active-subscriptions) u1))
    
    (ok new-token-id)
  )
)

(define-public (renew-subscription (token-id uint) (tier uint))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions token-id) err-token-not-found))
      (price (get-tier-price tier))
      (current-block stacks-block-height)
      (old-end-block (get end-block subscription))
      (new-start-block (if (> old-end-block current-block) old-end-block current-block))
      (new-end-block (calculate-end-block new-start-block tier))
      (metadata (unwrap! (map-get? subscription-metadata token-id) err-token-not-found))
    )
    (asserts! (is-eq tx-sender (get owner subscription)) err-not-token-owner)
    (asserts! (is-valid-tier tier) err-invalid-tier)
    (asserts! (> price u0) err-invalid-tier)
    
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    
    (map-set subscriptions token-id
      (merge subscription {
        tier: tier,
        end-block: new-end-block,
        renewal-count: (+ (get renewal-count subscription) u1),
        total-paid: (+ (get total-paid subscription) price),
        is-active: true,
        last-verified: current-block
      })
    )
    
    (map-set subscription-metadata token-id
      (merge metadata {
        total-duration: (+ (get total-duration metadata) (get-tier-duration tier))
      })
    )
    
    (update-tier-stats tier price true)
    
    (var-set total-revenue (+ (var-get total-revenue) price))
    
    (ok true)
  )
)

(define-public (transfer-subscription (token-id uint) (recipient principal))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions token-id) err-token-not-found))
      (metadata (unwrap! (map-get? subscription-metadata token-id) err-token-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get owner subscription)) err-not-token-owner)
    (asserts! (<= current-block (get end-block subscription)) err-cannot-transfer-expired)
    (asserts! (get is-active subscription) err-subscription-expired)
    
    (try! (nft-transfer? subscription-pass token-id tx-sender recipient))
    
    (remove-subscription-from-user tx-sender token-id)
    (add-subscription-to-user recipient token-id)
    
    (map-set subscriptions token-id
      (merge subscription {
        owner: recipient,
        last-verified: current-block
      })
    )
    
    (map-set subscription-metadata token-id
      (merge metadata {
        transfer-count: (+ (get transfer-count metadata) u1)
      })
    )
    
    (ok true)
  )
)

(define-public (cancel-subscription (token-id uint))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions token-id) err-token-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set subscriptions token-id
      (merge subscription {
        is-active: false,
        last-verified: stacks-block-height
      })
    )
    
    (var-set active-subscriptions (- (var-get active-subscriptions) u1))
    
    (ok true)
  )
)

(define-public (reactivate-subscription (token-id uint))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions token-id) err-token-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= current-block (get end-block subscription)) err-subscription-expired)
    
    (map-set subscriptions token-id
      (merge subscription {
        is-active: true,
        last-verified: current-block
      })
    )
    
    (var-set active-subscriptions (+ (var-get active-subscriptions) u1))
    
    (ok true)
  )
)

(define-public (update-monthly-price (new-price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-price u0) err-price-too-low)
    (var-set monthly-price new-price)
    (ok true)
  )
)

(define-public (update-quarterly-price (new-price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-price u0) err-price-too-low)
    (var-set quarterly-price new-price)
    (ok true)
  )
)

(define-public (update-annual-price (new-price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-price u0) err-price-too-low)
    (var-set annual-price new-price)
    (ok true)
  )
)

(define-public (withdraw-revenue (amount uint))
  (let
    (
      (contract-balance (stx-get-balance (as-contract tx-sender)))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount contract-balance) err-insufficient-payment)
    
    (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
    
    (ok amount)
  )
)

(define-public (withdraw-all-revenue)
  (let
    (
      (contract-balance (stx-get-balance (as-contract tx-sender)))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (try! (as-contract (stx-transfer? contract-balance tx-sender contract-owner)))
    
    (ok contract-balance)
  )
)

(define-public (update-subscription-verification (token-id uint))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions token-id) err-token-not-found))
      (current-block stacks-block-height)
      (is-still-active (and
        (get is-active subscription)
        (<= current-block (get end-block subscription))
      ))
    )
    (map-set subscriptions token-id
      (merge subscription {
        last-verified: current-block
      })
    )
    
    (ok is-still-active)
  )
)

;; title: subscription-access-pass
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

