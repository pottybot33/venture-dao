;; VentureDAO - Blockchain Venture Co-op Smart Contract
;; A decentralized platform for shared startup funding pools with democratic governance

;; =============================================================================
;; CONSTANTS
;; =============================================================================

;; Error constants
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_POOL_NOT_FOUND (err u101))
(define-constant ERR_INSUFFICIENT_FUNDS (err u102))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u103))
(define-constant ERR_VOTING_CLOSED (err u104))
(define-constant ERR_VOTING_ACTIVE (err u105))
(define-constant ERR_ALREADY_VOTED (err u106))
(define-constant ERR_NOT_POOL_MEMBER (err u107))
(define-constant ERR_INVALID_AMOUNT (err u108))
(define-constant ERR_PROPOSAL_EXECUTED (err u109))
(define-constant ERR_QUORUM_NOT_MET (err u110))
(define-constant ERR_PROPOSAL_REJECTED (err u111))

;; Configuration constants
(define-constant MIN_POOL_CONTRIBUTION u1000000) ;; 1 STX minimum
(define-constant VOTING_PERIOD u144) ;; ~24 hours in blocks
(define-constant QUORUM_PERCENTAGE u51) ;; 51% quorum requirement
(define-constant MAX_PROPOSAL_AMOUNT u100000000000) ;; 100,000 STX max

;; =============================================================================
;; DATA STRUCTURES
;; =============================================================================

;; Pool information structure
(define-map pools
  { pool-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 500),
    total-funds: uint,
    member-count: uint,
    min-contribution: uint,
    creator: principal,
    created-at: uint
  }
)

;; Pool membership tracking
(define-map pool-members
  { pool-id: uint, member: principal }
  {
    contribution: uint,
    joined-at: uint,
    voting-power: uint
  }
)

;; Investment proposals
(define-map proposals
  { proposal-id: uint }
  {
    pool-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 1000),
    funding-amount: uint,
    equity-percentage: uint,
    proposer: principal,
    created-at: uint,
    voting-end: uint,
    executed: bool,
    approved: bool,
    yes-votes: uint,
    no-votes: uint,
    total-voting-power: uint
  }
)

;; Vote tracking
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote: bool, ;; true = yes, false = no
    voting-power: uint,
    cast-at: uint
  }
)

;; =============================================================================
;; STATE VARIABLES
;; =============================================================================

(define-data-var pool-counter uint u0)
(define-data-var proposal-counter uint u0)
(define-data-var contract-owner principal tx-sender)

;; =============================================================================
;; PRIVATE FUNCTIONS
;; =============================================================================

;; Calculate voting power based on contribution amount
(define-private (calculate-voting-power (contribution uint) (total-funds uint))
  (if (> total-funds u0)
    (/ (* contribution u100) total-funds)
    u0
  )
)

;; Check if user is a pool member
(define-private (is-pool-member (pool-id uint) (member principal))
  (is-some (map-get? pool-members { pool-id: pool-id, member: member }))
)

;; Get pool total funds
(define-private (get-pool-funds (pool-id uint))
  (match (map-get? pools { pool-id: pool-id })
    pool-info (get total-funds pool-info)
    u0
  )
)

;; Check if proposal voting period is active
(define-private (is-voting-active (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (< burn-block-height (get voting-end proposal))
    false
  )
)

;; Check if quorum is met for a proposal
(define-private (check-proposal-quorum (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
      (let
        (
          (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
          (required-votes (/ (* (get total-voting-power proposal) QUORUM_PERCENTAGE) u100))
        )
        (>= total-votes required-votes)
      )
    false
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - Pool Management
;; =============================================================================

;; Create a new investment pool
(define-public (create-pool (name (string-ascii 50)) (description (string-ascii 500)) (min-contribution uint))
  (let
    (
      (new-pool-id (+ (var-get pool-counter) u1))
      (creator tx-sender)
    )
    (asserts! (>= min-contribution MIN_POOL_CONTRIBUTION) ERR_INVALID_AMOUNT)
    
    (map-set pools
      { pool-id: new-pool-id }
      {
        name: name,
        description: description,
        total-funds: u0,
        member-count: u0,
        min-contribution: min-contribution,
        creator: creator,
        created-at: burn-block-height
      }
    )
    
    (var-set pool-counter new-pool-id)
    (ok new-pool-id)
  )
)

;; Join an existing pool by contributing funds
(define-public (join-pool (pool-id uint) (amount uint))
  (let
    (
      (member tx-sender)
      (pool-info (unwrap! (map-get? pools { pool-id: pool-id }) ERR_POOL_NOT_FOUND))
      (existing-member (map-get? pool-members { pool-id: pool-id, member: member }))
    )
    (asserts! (>= amount (get min-contribution pool-info)) ERR_INVALID_AMOUNT)
    
    ;; Transfer STX from member to contract
    (try! (stx-transfer? amount member (as-contract tx-sender)))
    
    (match existing-member
      member-info
        ;; Update existing member
        (let
          (
            (new-contribution (+ (get contribution member-info) amount))
            (new-total-funds (+ (get total-funds pool-info) amount))
          )
          (map-set pool-members
            { pool-id: pool-id, member: member }
            {
              contribution: new-contribution,
              joined-at: (get joined-at member-info),
              voting-power: (calculate-voting-power new-contribution new-total-funds)
            }
          )
          
          (map-set pools
            { pool-id: pool-id }
            (merge pool-info { total-funds: new-total-funds })
          )
        )
      ;; New member
      (let
        (
          (new-total-funds (+ (get total-funds pool-info) amount))
          (new-member-count (+ (get member-count pool-info) u1))
        )
        (map-set pool-members
          { pool-id: pool-id, member: member }
          {
            contribution: amount,
            joined-at: burn-block-height,
            voting-power: (calculate-voting-power amount new-total-funds)
          }
        )
        
        (map-set pools
          { pool-id: pool-id }
          (merge pool-info {
            total-funds: new-total-funds,
            member-count: new-member-count
          })
        )
      )
    )
    
    (ok true)
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - Proposal Management
;; =============================================================================

;; Submit a new investment proposal
(define-public (submit-proposal 
  (pool-id uint) 
  (title (string-ascii 100)) 
  (description (string-ascii 1000)) 
  (funding-amount uint)
  (equity-percentage uint)
)
  (let
    (
      (new-proposal-id (+ (var-get proposal-counter) u1))
      (proposer tx-sender)
      (pool-info (unwrap! (map-get? pools { pool-id: pool-id }) ERR_POOL_NOT_FOUND))
      (voting-end (+ burn-block-height VOTING_PERIOD))
    )
    (asserts! (> funding-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= funding-amount MAX_PROPOSAL_AMOUNT) ERR_INVALID_AMOUNT)
    (asserts! (<= funding-amount (get total-funds pool-info)) ERR_INSUFFICIENT_FUNDS)
    (asserts! (and (> equity-percentage u0) (<= equity-percentage u100)) ERR_INVALID_AMOUNT)
    
    (map-set proposals
      { proposal-id: new-proposal-id }
      {
        pool-id: pool-id,
        title: title,
        description: description,
        funding-amount: funding-amount,
        equity-percentage: equity-percentage,
        proposer: proposer,
        created-at: burn-block-height,
        voting-end: voting-end,
        executed: false,
        approved: false,
        yes-votes: u0,
        no-votes: u0,
        total-voting-power: u100
      }
    )
    
    (var-set proposal-counter new-proposal-id)
    (ok new-proposal-id)
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - Voting System
;; =============================================================================

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote bool))
  (let
    (
      (voter tx-sender)
      (proposal-info (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
      (pool-id (get pool-id proposal-info))
      (member-info (unwrap! (map-get? pool-members { pool-id: pool-id, member: voter }) ERR_NOT_POOL_MEMBER))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: voter }))
    )
    (asserts! (is-voting-active proposal-id) ERR_VOTING_CLOSED)
    (asserts! (is-none existing-vote) ERR_ALREADY_VOTED)
    
    (let
      (
        (voting-power (get voting-power member-info))
        (new-yes-votes (if vote (+ (get yes-votes proposal-info) voting-power) (get yes-votes proposal-info)))
        (new-no-votes (if vote (get no-votes proposal-info) (+ (get no-votes proposal-info) voting-power)))
      )
      ;; Record the vote
      (map-set votes
        { proposal-id: proposal-id, voter: voter }
        {
          vote: vote,
          voting-power: voting-power,
          cast-at: burn-block-height
        }
      )
      
      ;; Update proposal vote counts
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal-info {
          yes-votes: new-yes-votes,
          no-votes: new-no-votes
        })
      )
    )
    
    (ok true)
  )
)

;; Execute a proposal after voting period ends
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal-info (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
    )
    (asserts! (not (is-voting-active proposal-id)) ERR_VOTING_ACTIVE)
    (asserts! (not (get executed proposal-info)) ERR_PROPOSAL_EXECUTED)
    (asserts! (check-proposal-quorum proposal-id) ERR_QUORUM_NOT_MET)
    
    (let
      (
        (approved (> (get yes-votes proposal-info) (get no-votes proposal-info)))
        (funding-amount (get funding-amount proposal-info))
        (proposer (get proposer proposal-info))
      )
      (if approved
        ;; Proposal approved - transfer funds
        (begin
          (try! (as-contract (stx-transfer? funding-amount tx-sender proposer)))
          (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal-info {
              executed: true,
              approved: true
            })
          )
          (ok { approved: true, executed: true })
        )
        ;; Proposal rejected
        (begin
          (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal-info {
              executed: true,
              approved: false
            })
          )
          (ok { approved: false, executed: true })
        )
      )
    )
  )
)

;; =============================================================================
;; READ-ONLY FUNCTIONS
;; =============================================================================

;; Get pool information
(define-read-only (get-pool-info (pool-id uint))
  (map-get? pools { pool-id: pool-id })
)

;; Get pool member information
(define-read-only (get-pool-member-info (pool-id uint) (member principal))
  (map-get? pool-members { pool-id: pool-id, member: member })
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get current pool and proposal counters
(define-read-only (get-counters)
  {
    pool-counter: (var-get pool-counter),
    proposal-counter: (var-get proposal-counter)
  }
)

;; Check if proposal has met quorum
(define-read-only (has-quorum (proposal-id uint))
  (check-proposal-quorum proposal-id)
)

;; Get vote results for a proposal
(define-read-only (get-vote-results (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
      (ok {
        yes-votes: (get yes-votes proposal),
        no-votes: (get no-votes proposal),
        total-votes: (+ (get yes-votes proposal) (get no-votes proposal)),
        voting-active: (is-voting-active proposal-id),
        quorum-met: (check-proposal-quorum proposal-id),
        approved: (> (get yes-votes proposal) (get no-votes proposal))
      })
    ERR_PROPOSAL_NOT_FOUND
  )
)
