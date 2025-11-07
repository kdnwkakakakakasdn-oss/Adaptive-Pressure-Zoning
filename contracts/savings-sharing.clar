;; title: savings-sharing
;; version: 1.0.0
;; summary: Revenue sharing system based on reduced non-revenue water
;; description: Distributes savings proportionally based on stakeholder contributions to water conservation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-already-registered (err u203))
(define-constant err-not-registered (err u204))
(define-constant err-insufficient-balance (err u205))
(define-constant err-invalid-amount (err u206))
(define-constant err-no-rewards (err u207))
(define-constant err-invalid-input (err u208))
(define-constant err-distribution-failed (err u209))

;; Basis points for percentage calculations (10000 = 100%)
(define-constant basis-points u10000)

;; Data Variables
(define-data-var total-stakeholders uint u0)
(define-data-var total-shares uint u0)
(define-data-var total-savings-pool uint u0)
(define-data-var total-distributed uint u0)
(define-data-var distribution-round uint u0)

;; Data Maps

;; Stakeholder registry with share allocation
(define-map stakeholders
  principal
  {
    shares: uint,
    total-claimed: uint,
    last-claim-round: uint,
    active: bool,
    registration-block: uint
  }
)

;; Zone performance tracking
(define-map zone-savings
  { zone-id: uint, round: uint }
  {
    baseline-nrw: uint,
    actual-nrw: uint,
    savings-amount: uint,
    recorded-by: principal,
    recorded-at: uint
  }
)

;; Distribution history
(define-map distributions
  uint
  {
    total-amount: uint,
    per-share-amount: uint,
    timestamp: uint,
    zones-included: uint
  }
)

;; Pending claims per stakeholder per round
(define-map pending-claims
  { stakeholder: principal, round: uint }
  uint
)

;; Private Functions

(define-private (calculate-share-percentage (shares uint))
  (if (is-eq (var-get total-shares) u0)
    u0
    (/ (* shares basis-points) (var-get total-shares))
  )
)

(define-private (calculate-reward (shares uint) (total-pool uint))
  (if (is-eq (var-get total-shares) u0)
    u0
    (/ (* shares total-pool) (var-get total-shares))
  )
)

(define-private (get-stakeholder-shares (stakeholder principal))
  (default-to u0
    (get shares (map-get? stakeholders stakeholder))
  )
)

(define-private (is-stakeholder-active (stakeholder principal))
  (default-to false
    (get active (map-get? stakeholders stakeholder))
  )
)

;; Public Functions

;; Register a new stakeholder with initial share allocation
(define-public (register-stakeholder (shares uint))
  (begin
    (asserts! (> shares u0) err-invalid-amount)
    (asserts! (is-none (map-get? stakeholders tx-sender)) err-already-registered)
    
    (map-set stakeholders tx-sender
      {
        shares: shares,
        total-claimed: u0,
        last-claim-round: u0,
        active: true,
        registration-block: stacks-block-height
      }
    )
    
    (var-set total-stakeholders (+ (var-get total-stakeholders) u1))
    (var-set total-shares (+ (var-get total-shares) shares))
    (ok true)
  )
)

;; Update stakeholder share allocation (owner only)
(define-public (update-stakeholder-shares (stakeholder principal) (new-shares uint))
  (let
    (
      (stakeholder-data (unwrap! (map-get? stakeholders stakeholder) err-not-registered))
      (old-shares (get shares stakeholder-data))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-shares u0) err-invalid-amount)
    
    (map-set stakeholders stakeholder (merge stakeholder-data { shares: new-shares }))
    (var-set total-shares (+ (- (var-get total-shares) old-shares) new-shares))
    (ok true)
  )
)

;; Deactivate a stakeholder
(define-public (deactivate-stakeholder (stakeholder principal))
  (let
    (
      (stakeholder-data (unwrap! (map-get? stakeholders stakeholder) err-not-registered))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active stakeholder-data) err-not-registered)
    
    (map-set stakeholders stakeholder (merge stakeholder-data { active: false }))
    (var-set total-shares (- (var-get total-shares) (get shares stakeholder-data)))
    (ok true)
  )
)

;; Record water savings for a zone
(define-public (record-zone-savings (zone-id uint) (baseline-nrw uint) (actual-nrw uint))
  (let
    (
      (current-round (var-get distribution-round))
      (savings (if (> baseline-nrw actual-nrw) (- baseline-nrw actual-nrw) u0))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> baseline-nrw u0) err-invalid-input)
    
    (map-set zone-savings { zone-id: zone-id, round: current-round }
      {
        baseline-nrw: baseline-nrw,
        actual-nrw: actual-nrw,
        savings-amount: savings,
        recorded-by: tx-sender,
        recorded-at: stacks-block-height
      }
    )
    
    (var-set total-savings-pool (+ (var-get total-savings-pool) savings))
    (ok savings)
  )
)

;; Distribute savings to stakeholders for current round
(define-public (distribute-savings (amount uint))
  (let
    (
      (current-round (var-get distribution-round))
      (new-round (+ current-round u1))
      (per-share (if (> (var-get total-shares) u0)
                    (/ amount (var-get total-shares))
                    u0))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> (var-get total-shares) u0) err-distribution-failed)
    
    (map-set distributions new-round
      {
        total-amount: amount,
        per-share-amount: per-share,
        timestamp: stacks-block-height,
        zones-included: u1
      }
    )
    
    (var-set distribution-round new-round)
    (var-set total-savings-pool (+ (var-get total-savings-pool) amount))
    (ok new-round)
  )
)

;; Claim rewards for a stakeholder (simplified - only claims most recent round)
(define-public (claim-rewards)
  (let
    (
      (stakeholder-data (unwrap! (map-get? stakeholders tx-sender) err-not-registered))
      (current-round (var-get distribution-round))
      (last-claimed (get last-claim-round stakeholder-data))
      (shares (get shares stakeholder-data))
    )
    (asserts! (get active stakeholder-data) err-unauthorized)
    (asserts! (> current-round last-claimed) err-no-rewards)
    
    (let
      (
        (distribution (unwrap! (map-get? distributions current-round) err-no-rewards))
        (claimable-amount (* shares (get per-share-amount distribution)))
      )
      (asserts! (> claimable-amount u0) err-no-rewards)
      
      (map-set stakeholders tx-sender
        (merge stakeholder-data
          {
            total-claimed: (+ (get total-claimed stakeholder-data) claimable-amount),
            last-claim-round: current-round
          }
        )
      )
      
      (var-set total-distributed (+ (var-get total-distributed) claimable-amount))
      (ok claimable-amount)
    )
  )
)

;; Add funds to savings pool (owner only)
(define-public (add-to-savings-pool (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    
    (var-set total-savings-pool (+ (var-get total-savings-pool) amount))
    (ok true)
  )
)

;; Read-Only Functions

;; Get stakeholder information
(define-read-only (get-stakeholder-info (stakeholder principal))
  (map-get? stakeholders stakeholder)
)

;; Get zone savings for a specific round
(define-read-only (get-zone-savings (zone-id uint) (round uint))
  (map-get? zone-savings { zone-id: zone-id, round: round })
)

;; Get distribution details for a round
(define-read-only (get-distribution (round uint))
  (map-get? distributions round)
)

;; Get total stakeholders count
(define-read-only (get-total-stakeholders)
  (ok (var-get total-stakeholders))
)

;; Get total shares in circulation
(define-read-only (get-total-shares)
  (ok (var-get total-shares))
)

;; Get total savings pool
(define-read-only (get-total-savings-pool)
  (ok (var-get total-savings-pool))
)

;; Get total amount distributed
(define-read-only (get-total-distributed)
  (ok (var-get total-distributed))
)

;; Get current distribution round
(define-read-only (get-current-round)
  (ok (var-get distribution-round))
)

;; Calculate pending rewards for a stakeholder (current round only)
(define-read-only (get-pending-rewards (stakeholder principal))
  (match (map-get? stakeholders stakeholder)
    stakeholder-data
      (let
        (
          (current-round (var-get distribution-round))
          (last-claimed (get last-claim-round stakeholder-data))
          (shares (get shares stakeholder-data))
        )
        (if (and (get active stakeholder-data) (> current-round last-claimed))
          (match (map-get? distributions current-round)
            distribution
              (ok (* shares (get per-share-amount distribution)))
            (ok u0)
          )
          (ok u0)
        )
      )
    err-not-registered
  )
)

;; Get stakeholder share percentage
(define-read-only (get-share-percentage (stakeholder principal))
  (ok (calculate-share-percentage (get-stakeholder-shares stakeholder)))
)

;; Check if address is registered stakeholder
(define-read-only (is-registered (stakeholder principal))
  (ok (is-some (map-get? stakeholders stakeholder)))
)
