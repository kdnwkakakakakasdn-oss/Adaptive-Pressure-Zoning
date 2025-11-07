;; title: zone-governance
;; version: 1.0.0
;; summary: Democratic governance system for water pressure zone management
;; description: Enables token-weighted voting on pressure setpoints and maintenance priorities

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-proposal-expired (err u104))
(define-constant err-proposal-not-ended (err u105))
(define-constant err-proposal-failed (err u106))
(define-constant err-already-executed (err u107))
(define-constant err-insufficient-tokens (err u108))
(define-constant err-invalid-input (err u109))

;; Proposal states
(define-constant state-active u1)
(define-constant state-passed u2)
(define-constant state-failed u3)
(define-constant state-executed u4)

;; Governance parameters
(define-constant voting-period u144) ;; ~24 hours in blocks
(define-constant quorum-threshold u1000) ;; Minimum votes required
(define-constant approval-threshold u6000) ;; 60% approval needed (basis points)

;; Data Variables
(define-data-var proposal-count uint u0)
(define-data-var total-voting-power uint u0)

;; Data Maps
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 256),
    description: (string-ascii 1024),
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    state: uint,
    executed: bool
  }
)

(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, weight: uint }
)

(define-map voting-tokens
  principal
  uint
)

(define-map delegations
  principal
  principal
)

;; Private Functions

(define-private (calculate-approval-rate (votes-for uint) (votes-against uint))
  (let
    (
      (total-votes (+ votes-for votes-against))
    )
    (if (is-eq total-votes u0)
      u0
      (/ (* votes-for u10000) total-votes)
    )
  )
)

(define-private (meets-quorum (votes-for uint) (votes-against uint))
  (>= (+ votes-for votes-against) quorum-threshold)
)

(define-private (get-voter-weight (voter principal))
  (default-to u0 (map-get? voting-tokens voter))
)

(define-private (get-delegated-voter (voter principal))
  (default-to voter (map-get? delegations voter))
)

;; Public Functions

;; Initialize voting tokens for a participant
(define-public (mint-voting-tokens (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-input)
    (let
      (
        (current-balance (get-voter-weight recipient))
      )
      (map-set voting-tokens recipient (+ current-balance amount))
      (var-set total-voting-power (+ (var-get total-voting-power) amount))
      (ok true)
    )
  )
)

;; Delegate voting power to another address
(define-public (delegate-votes (delegate principal))
  (begin
    (asserts! (not (is-eq tx-sender delegate)) err-invalid-input)
    (map-set delegations tx-sender delegate)
    (ok true)
  )
)

;; Remove vote delegation
(define-public (undelegate-votes)
  (begin
    (map-delete delegations tx-sender)
    (ok true)
  )
)

;; Create a new governance proposal
(define-public (create-proposal (title (string-ascii 256)) (description (string-ascii 1024)))
  (let
    (
      (proposal-id (+ (var-get proposal-count) u1))
      (start-block stacks-block-height)
      (end-block (+ stacks-block-height voting-period))
    )
    (asserts! (> (get-voter-weight tx-sender) u0) err-insufficient-tokens)
    (asserts! (> (len title) u0) err-invalid-input)
    (map-set proposals proposal-id
      {
        proposer: tx-sender,
        title: title,
        description: description,
        start-block: start-block,
        end-block: end-block,
        votes-for: u0,
        votes-against: u0,
        state: state-active,
        executed: false
      }
    )
    (var-set proposal-count proposal-id)
    (ok proposal-id)
  )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (voter (get-delegated-voter tx-sender))
      (weight (get-voter-weight voter))
      (vote-key { proposal-id: proposal-id, voter: voter })
    )
    (asserts! (> weight u0) err-insufficient-tokens)
    (asserts! (is-eq (get state proposal) state-active) err-proposal-expired)
    (asserts! (< stacks-block-height (get end-block proposal)) err-proposal-expired)
    (asserts! (is-none (map-get? votes vote-key)) err-already-voted)
    
    (map-set votes vote-key { vote: support, weight: weight })
    
    (if support
      (map-set proposals proposal-id (merge proposal { votes-for: (+ (get votes-for proposal) weight) }))
      (map-set proposals proposal-id (merge proposal { votes-against: (+ (get votes-against proposal) weight) }))
    )
    (ok true)
  )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (votes-for (get votes-for proposal))
      (votes-against (get votes-against proposal))
      (approval-rate (calculate-approval-rate votes-for votes-against))
    )
    (asserts! (is-eq (get state proposal) state-active) err-already-executed)
    (asserts! (>= stacks-block-height (get end-block proposal)) err-proposal-not-ended)
    
    (let
      (
        (new-state
          (if (and (meets-quorum votes-for votes-against) (>= approval-rate approval-threshold))
            state-passed
            state-failed
          )
        )
      )
      (map-set proposals proposal-id (merge proposal { state: new-state }))
      (ok (is-eq new-state state-passed))
    )
  )
)

;; Execute an approved proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
    )
    (asserts! (is-eq (get state proposal) state-passed) err-proposal-failed)
    (asserts! (not (get executed proposal)) err-already-executed)
    
    (map-set proposals proposal-id (merge proposal { state: state-executed, executed: true }))
    (ok true)
  )
)

;; Read-Only Functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get vote details for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get voting token balance for an address
(define-read-only (get-voting-balance (account principal))
  (ok (get-voter-weight account))
)

;; Get current proposal count
(define-read-only (get-proposal-count)
  (ok (var-get proposal-count))
)

;; Get total voting power in circulation
(define-read-only (get-total-voting-power)
  (ok (var-get total-voting-power))
)

;; Check if proposal voting is active
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (ok (and 
        (is-eq (get state proposal) state-active)
        (< stacks-block-height (get end-block proposal))
      ))
    (ok false)
  )
)

;; Get proposal results
(define-read-only (get-proposal-results (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (ok {
        votes-for: (get votes-for proposal),
        votes-against: (get votes-against proposal),
        total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
        approval-rate: (calculate-approval-rate (get votes-for proposal) (get votes-against proposal)),
        state: (get state proposal)
      })
    err-not-found
  )
)

;; Get delegate for a voter
(define-read-only (get-delegate (voter principal))
  (ok (get-delegated-voter voter))
)
