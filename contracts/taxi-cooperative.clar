;; Cooperative Taxi Booking Platform
;; A decentralized platform where drivers collectively own and manage the taxi service

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-insufficient-stake (err u103))
(define-constant err-ride-not-found (err u104))
(define-constant err-ride-already-accepted (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-not-authorized (err u107))
(define-constant err-proposal-not-found (err u108))
(define-constant err-already-voted (err u109))
(define-constant err-voting-closed (err u110))
(define-constant err-insufficient-balance (err u111))
(define-constant err-invalid-rating (err u112))
(define-constant err-member-pending (err u113))
(define-constant err-invalid-amount (err u114))
(define-constant err-not-found (err u115))

;; Minimum stake required to join cooperative (10 STX)
(define-constant min-stake u10000000)

;; Platform fee percentage (5%)
(define-constant platform-fee-percent u5)

;; Voting period in blocks (approximately 24 hours)
(define-constant voting-period u144)

;; Data Variables
(define-data-var next-ride-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var total-members uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var total-shares uint u0)

;; Data Maps

;; Member information
(define-map members
  principal
  {
    stake: uint,
    shares: uint,
    reputation-score: uint,
    total-rides: uint,
    joined-at: uint,
    is-active: bool,
    is-approved: bool
  }
)

;; Ride information
(define-map rides
  uint
  {
    passenger: principal,
    driver: (optional principal),
    pickup-location: (string-ascii 100),
    dropoff-location: (string-ascii 100),
    fare: uint,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: (optional uint),
    rating: (optional uint)
  }
)

;; Governance proposals
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 50),
    description: (string-ascii 200),
    votes-for: uint,
    votes-against: uint,
    created-at: uint,
    expires-at: uint,
    executed: bool,
    proposal-type: (string-ascii 20)
  }
)

;; Track votes for each proposal
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool }
)

;; Member application approvals
(define-map approval-votes
  { applicant: principal, voter: principal }
  { approved: bool }
)

;; Track approval vote counts
(define-map application-approvals
  principal
  { votes-for: uint, votes-against: uint, total-voters: uint }
)

;; Public Functions

;; Apply for membership in the cooperative
(define-public (apply-for-membership (stake-amount uint))
  (let
    (
      (applicant tx-sender)
    )
    (asserts! (>= stake-amount min-stake) err-insufficient-stake)
    (asserts! (is-none (map-get? members applicant)) err-already-member)
    
    ;; Transfer stake to contract
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
    
    ;; Create pending member profile
    (map-set members applicant {
      stake: stake-amount,
      shares: u0,
      reputation-score: u100,
      total-rides: u0,
      joined-at: stacks-block-height,
      is-active: false,
      is-approved: false
    })
    
    ;; Initialize approval tracking
    (map-set application-approvals applicant {
      votes-for: u0,
      votes-against: u0,
      total-voters: u0
    })
    
    (ok true)
  )
)

;; Vote on member application
(define-public (vote-on-application (applicant principal) (approve bool))
  (let
    (
      (voter tx-sender)
      (voter-data (unwrap! (map-get? members voter) err-not-member))
      (applicant-data (unwrap! (map-get? members applicant) err-not-found))
      (approval-data (unwrap! (map-get? application-approvals applicant) err-proposal-not-found))
    )
    ;; Verify voter is approved member
    (asserts! (get is-approved voter-data) err-not-member)
    
    ;; Check if already voted
    (asserts! (is-none (map-get? approval-votes { applicant: applicant, voter: voter })) err-already-voted)
    
    ;; Record vote
    (map-set approval-votes { applicant: applicant, voter: voter } { approved: approve })
    
    ;; Update approval counts
    (map-set application-approvals applicant {
      votes-for: (if approve (+ (get votes-for approval-data) u1) (get votes-for approval-data)),
      votes-against: (if approve (get votes-against approval-data) (+ (get votes-against approval-data) u1)),
      total-voters: (+ (get total-voters approval-data) u1)
    })
    
    ;; Check if approval threshold met (simple majority)
    (let
      (
        (updated-approval (unwrap! (map-get? application-approvals applicant) err-not-found))
        (total-members-count (var-get total-members))
      )
      (if (and 
            (> (get votes-for updated-approval) (/ total-members-count u2))
            (not (get is-approved applicant-data)))
        (begin
          ;; Approve member
          (map-set members applicant (merge applicant-data {
            is-approved: true,
            is-active: true,
            shares: u10
          }))
          (var-set total-members (+ total-members-count u1))
          (var-set total-shares (+ (var-get total-shares) u10))
          (ok true)
        )
        (ok false)
      )
    )
  )
)

;; Request a ride
(define-public (request-ride (pickup (string-ascii 100)) (dropoff (string-ascii 100)) (fare uint))
  (let
    (
      (ride-id (var-get next-ride-id))
      (passenger tx-sender)
    )
    (asserts! (> fare u0) err-invalid-amount)
    
    ;; Transfer fare to contract
    (try! (stx-transfer? fare passenger (as-contract tx-sender)))
    
    ;; Create ride record
    (map-set rides ride-id {
      passenger: passenger,
      driver: none,
      pickup-location: pickup,
      dropoff-location: dropoff,
      fare: fare,
      status: "pending",
      created-at: stacks-block-height,
      completed-at: none,
      rating: none
    })
    
    (var-set next-ride-id (+ ride-id u1))
    (ok ride-id)
  )
)

;; Accept a ride request
(define-public (accept-ride (ride-id uint))
  (let
    (
      (driver tx-sender)
      (driver-data (unwrap! (map-get? members driver) err-not-member))
      (ride (unwrap! (map-get? rides ride-id) err-ride-not-found))
    )
    ;; Verify driver is approved and active
    (asserts! (get is-approved driver-data) err-not-member)
    (asserts! (get is-active driver-data) err-not-authorized)
    
    ;; Verify ride is pending
    (asserts! (is-eq (get status ride) "pending") err-ride-already-accepted)
    
    ;; Update ride with driver
    (map-set rides ride-id (merge ride {
      driver: (some driver),
      status: "accepted"
    }))
    
    (ok true)
  )
)

;; Complete a ride
(define-public (complete-ride (ride-id uint))
  (let
    (
      (driver tx-sender)
      (ride (unwrap! (map-get? rides ride-id) err-ride-not-found))
      (ride-driver (unwrap! (get driver ride) err-not-authorized))
    )
    ;; Verify caller is the assigned driver
    (asserts! (is-eq driver ride-driver) err-not-authorized)
    
    ;; Verify ride status
    (asserts! (is-eq (get status ride) "accepted") err-invalid-status)
    
    ;; Calculate platform fee and driver payment
    (let
      (
        (fare (get fare ride))
        (fee (/ (* fare platform-fee-percent) u100))
        (driver-payment (- fare fee))
      )
      ;; Pay driver
      (try! (as-contract (stx-transfer? driver-payment tx-sender driver)))
      
      ;; Add fee to treasury
      (var-set treasury-balance (+ (var-get treasury-balance) fee))
      
      ;; Update ride status
      (map-set rides ride-id (merge ride {
        status: "completed",
        completed-at: (some stacks-block-height)
      }))
      
      ;; Update driver statistics
      (let
        (
          (driver-data (unwrap! (map-get? members driver) err-not-member))
        )
        (map-set members driver (merge driver-data {
          total-rides: (+ (get total-rides driver-data) u1),
          reputation-score: (+ (get reputation-score driver-data) u10)
        }))
      )
      
      (ok true)
    )
  )
)

;; Rate a completed ride
(define-public (rate-ride (ride-id uint) (rating uint))
  (let
    (
      (passenger tx-sender)
      (ride (unwrap! (map-get? rides ride-id) err-ride-not-found))
    )
    ;; Verify caller is passenger
    (asserts! (is-eq passenger (get passenger ride)) err-not-authorized)
    
    ;; Verify ride is completed
    (asserts! (is-eq (get status ride) "completed") err-invalid-status)
    
    ;; Verify rating is valid (1-5)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    
    ;; Update ride rating
    (map-set rides ride-id (merge ride {
      rating: (some rating)
    }))
    
    ;; Update driver reputation
    (let
      (
        (driver (unwrap! (get driver ride) err-not-found))
        (driver-data (unwrap! (map-get? members driver) err-not-found))
        (reputation-change (if (>= rating u4) u5 (if (>= rating u3) u0 (- u0 u5))))
      )
      (map-set members driver (merge driver-data {
        reputation-score: (+ (get reputation-score driver-data) reputation-change)
      }))
    )
    
    (ok true)
  )
)

;; Create a governance proposal
(define-public (create-proposal (title (string-ascii 50)) (description (string-ascii 200)) (proposal-type (string-ascii 20)))
  (let
    (
      (proposer tx-sender)
      (proposer-data (unwrap! (map-get? members proposer) err-not-member))
      (proposal-id (var-get next-proposal-id))
    )
    ;; Verify proposer is approved member
    (asserts! (get is-approved proposer-data) err-not-member)
    
    ;; Create proposal
    (map-set proposals proposal-id {
      proposer: proposer,
      title: title,
      description: description,
      votes-for: u0,
      votes-against: u0,
      created-at: stacks-block-height,
      expires-at: (+ stacks-block-height voting-period),
      executed: false,
      proposal-type: proposal-type
    })
    
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (voter tx-sender)
      (voter-data (unwrap! (map-get? members voter) err-not-member))
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    )
    ;; Verify voter is approved member
    (asserts! (get is-approved voter-data) err-not-member)
    
    ;; Verify voting period is active
    (asserts! (<= stacks-block-height (get expires-at proposal)) err-voting-closed)
    
    ;; Check if already voted
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: voter })) err-already-voted)
    
    ;; Record vote
    (map-set votes { proposal-id: proposal-id, voter: voter } { vote: vote-for })
    
    ;; Update proposal vote counts
    (map-set proposals proposal-id (merge proposal {
      votes-for: (if vote-for (+ (get votes-for proposal) u1) (get votes-for proposal)),
      votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) u1))
    }))
    
    (ok true)
  )
)

;; Distribute dividends to members
(define-public (distribute-dividends)
  (let
    (
      (caller tx-sender)
      (treasury (var-get treasury-balance))
      (total-shares-count (var-get total-shares))
    )
    ;; Only members can trigger distribution
    (asserts! (is-some (map-get? members caller)) err-not-member)
    
    ;; Ensure treasury has balance
    (asserts! (> treasury u0) err-insufficient-balance)
    
    ;; Set aside 20% for emergency fund
    (let
      (
        (distributable (/ (* treasury u80) u100))
      )
      ;; Update treasury (keeping 20%)
      (var-set treasury-balance (- treasury distributable))
      
      (ok distributable)
    )
  )
)

;; Withdraw member stake (leave cooperative)
(define-public (withdraw-stake)
  (let
    (
      (member tx-sender)
      (member-data (unwrap! (map-get? members member) err-not-member))
      (stake (get stake member-data))
    )
    ;; Verify member is approved
    (asserts! (get is-approved member-data) err-not-member)
    
    ;; Deactivate member
    (map-set members member (merge member-data {
      is-active: false,
      shares: u0
    }))
    
    ;; Update totals
    (var-set total-members (- (var-get total-members) u1))
    (var-set total-shares (- (var-get total-shares) (get shares member-data)))
    
    ;; Return stake
    (try! (as-contract (stx-transfer? stake tx-sender member)))
    
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-member-info (member principal))
  (ok (map-get? members member))
)

(define-read-only (get-ride-info (ride-id uint))
  (ok (map-get? rides ride-id))
)

(define-read-only (get-proposal-info (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

(define-read-only (get-total-members)
  (ok (var-get total-members))
)

(define-read-only (get-member-vote (proposal-id uint) (voter principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (get-application-status (applicant principal))
  (ok (map-get? application-approvals applicant))
)

;; title: taxi-cooperative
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

