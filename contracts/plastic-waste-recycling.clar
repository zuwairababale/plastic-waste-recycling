;; Plastic Waste Recycling Program Smart Contract
;; A blockchain-based system that rewards users with tokens for depositing verified plastic waste

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-registered (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-invalid-plastic-type (err u105))
(define-constant err-center-not-found (err u106))
(define-constant err-center-inactive (err u107))
(define-constant err-invalid-weight (err u108))
(define-constant err-self-transfer (err u109))
(define-constant err-center-already-exists (err u110))
(define-constant err-invalid-rate (err u111))
(define-constant err-participant-exists (err u112))

;; Plastic type constants
(define-constant plastic-type-pet u1)
(define-constant plastic-type-hdpe u2)
(define-constant plastic-type-pvc u3)
(define-constant plastic-type-ldpe u4)
(define-constant plastic-type-pp u5)

;; Data Variables
(define-data-var total-participants uint u0)
(define-data-var total-centers uint u0)
(define-data-var total-deposits uint u0)
(define-data-var total-plastic-collected uint u0)
(define-data-var total-tokens-issued uint u0)

;; Data Maps

;; Participant information
(define-map participants
  principal
  {
    balance: uint,
    total-deposited: uint,
    deposit-count: uint,
    registered-at: uint,
    is-active: bool
  }
)

;; Collection center information
(define-map collection-centers
  principal
  {
    name: (string-ascii 50),
    location: (string-ascii 100),
    is-active: bool,
    total-collected: uint,
    registered-at: uint,
    deposit-count: uint
  }
)

;; Deposit records
(define-map deposits
  uint
  {
    participant: principal,
    center: principal,
    weight: uint,
    plastic-type: uint,
    tokens-earned: uint,
    timestamp: uint
  }
)

;; Token rates per kilogram for each plastic type (in tokens per kg)
(define-map plastic-type-rates
  uint
  uint
)

;; Center statistics by participant
(define-map participant-center-stats
  { participant: principal, center: principal }
  {
    deposits: uint,
    total-weight: uint
  }
)

;; Initialize default rates for plastic types
(map-set plastic-type-rates plastic-type-pet u10)
(map-set plastic-type-rates plastic-type-hdpe u8)
(map-set plastic-type-rates plastic-type-pvc u6)
(map-set plastic-type-rates plastic-type-ldpe u5)
(map-set plastic-type-rates plastic-type-pp u7)

;; Private Functions

;; Calculate tokens based on weight and plastic type
(define-private (calculate-tokens (weight uint) (plastic-type uint))
  (let
    (
      (rate (default-to u0 (map-get? plastic-type-rates plastic-type)))
    )
    (/ (* weight rate) u1000) ;; weight is in grams, convert to kg
  )
)

;; Check if participant is registered
(define-private (is-participant-registered (participant principal))
  (is-some (map-get? participants participant))
)

;; Check if collection center is active
(define-private (is-center-active (center principal))
  (match (map-get? collection-centers center)
    center-info (get is-active center-info)
    false
  )
)

;; Validate plastic type
(define-private (is-valid-plastic-type (plastic-type uint))
  (and 
    (>= plastic-type u1)
    (<= plastic-type u5)
  )
)

;; Public Functions

;; Register a new participant
(define-public (register-participant)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (not (is-participant-registered caller)) err-participant-exists)
    (map-set participants caller
      {
        balance: u0,
        total-deposited: u0,
        deposit-count: u0,
        registered-at: burn-block-height,
        is-active: true
      }
    )
    (var-set total-participants (+ (var-get total-participants) u1))
    (ok true)
  )
)

;; Register a new collection center (owner only)
(define-public (register-collection-center (center principal) (name (string-ascii 50)) (location (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? collection-centers center)) err-center-already-exists)
    (map-set collection-centers center
      {
        name: name,
        location: location,
        is-active: true,
        total-collected: u0,
        registered-at: burn-block-height,
        deposit-count: u0
      }
    )
    (var-set total-centers (+ (var-get total-centers) u1))
    (ok true)
  )
)

;; Record a plastic waste deposit
(define-public (record-deposit (participant principal) (weight uint) (plastic-type uint))
  (let
    (
      (caller tx-sender)
      (deposit-id (var-get total-deposits))
      (tokens-to-issue (calculate-tokens weight plastic-type))
      (participant-info (unwrap! (map-get? participants participant) err-not-registered))
      (center-info (unwrap! (map-get? collection-centers caller) err-center-not-found))
    )
    ;; Validations
    (asserts! (is-center-active caller) err-center-inactive)
    (asserts! (> weight u0) err-invalid-weight)
    (asserts! (is-valid-plastic-type plastic-type) err-invalid-plastic-type)
    (asserts! (get is-active participant-info) err-not-registered)
    
    ;; Update participant balance and stats
    (map-set participants participant
      (merge participant-info
        {
          balance: (+ (get balance participant-info) tokens-to-issue),
          total-deposited: (+ (get total-deposited participant-info) weight),
          deposit-count: (+ (get deposit-count participant-info) u1)
        }
      )
    )
    
    ;; Update center stats
    (map-set collection-centers caller
      (merge center-info
        {
          total-collected: (+ (get total-collected center-info) weight),
          deposit-count: (+ (get deposit-count center-info) u1)
        }
      )
    )
    
    ;; Record the deposit
    (map-set deposits deposit-id
      {
        participant: participant,
        center: caller,
        weight: weight,
        plastic-type: plastic-type,
        tokens-earned: tokens-to-issue,
        timestamp: burn-block-height
      }
    )
    
    ;; Update participant-center stats
    (match (map-get? participant-center-stats { participant: participant, center: caller })
      existing-stats
        (map-set participant-center-stats 
          { participant: participant, center: caller }
          {
            deposits: (+ (get deposits existing-stats) u1),
            total-weight: (+ (get total-weight existing-stats) weight)
          }
        )
      (map-set participant-center-stats 
        { participant: participant, center: caller }
        {
          deposits: u1,
          total-weight: weight
        }
      )
    )
    
    ;; Update global statistics
    (var-set total-deposits (+ deposit-id u1))
    (var-set total-plastic-collected (+ (var-get total-plastic-collected) weight))
    (var-set total-tokens-issued (+ (var-get total-tokens-issued) tokens-to-issue))
    
    (ok deposit-id)
  )
)

;; Transfer tokens between participants
(define-public (transfer-tokens (recipient principal) (amount uint))
  (let
    (
      (sender tx-sender)
      (sender-info (unwrap! (map-get? participants sender) err-not-registered))
      (recipient-info (unwrap! (map-get? participants recipient) err-not-registered))
    )
    (asserts! (not (is-eq sender recipient)) err-self-transfer)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= (get balance sender-info) amount) err-insufficient-balance)
    (asserts! (get is-active sender-info) err-not-registered)
    (asserts! (get is-active recipient-info) err-not-registered)
    
    ;; Update sender balance
    (map-set participants sender
      (merge sender-info
        { balance: (- (get balance sender-info) amount) }
      )
    )
    
    ;; Update recipient balance
    (map-set participants recipient
      (merge recipient-info
        { balance: (+ (get balance recipient-info) amount) }
      )
    )
    
    (ok true)
  )
)

;; Deactivate a collection center (owner only)
(define-public (deactivate-center (center principal))
  (let
    (
      (center-info (unwrap! (map-get? collection-centers center) err-center-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set collection-centers center
      (merge center-info { is-active: false })
    )
    (ok true)
  )
)

;; Reactivate a collection center (owner only)
(define-public (reactivate-center (center principal))
  (let
    (
      (center-info (unwrap! (map-get? collection-centers center) err-center-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set collection-centers center
      (merge center-info { is-active: true })
    )
    (ok true)
  )
)

;; Update plastic type rate (owner only)
(define-public (update-plastic-rate (plastic-type uint) (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-valid-plastic-type plastic-type) err-invalid-plastic-type)
    (asserts! (> new-rate u0) err-invalid-rate)
    (map-set plastic-type-rates plastic-type new-rate)
    (ok true)
  )
)

;; Deactivate participant account (owner only)
(define-public (deactivate-participant (participant principal))
  (let
    (
      (participant-info (unwrap! (map-get? participants participant) err-not-registered))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set participants participant
      (merge participant-info { is-active: false })
    )
    (ok true)
  )
)

;; Reactivate participant account (owner only)
(define-public (reactivate-participant (participant principal))
  (let
    (
      (participant-info (unwrap! (map-get? participants participant) err-not-registered))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set participants participant
      (merge participant-info { is-active: true })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get participant information
(define-read-only (get-participant-info (participant principal))
  (map-get? participants participant)
)

;; Get participant balance
(define-read-only (get-balance (participant principal))
  (match (map-get? participants participant)
    participant-info (ok (get balance participant-info))
    err-not-registered
  )
)

;; Get collection center information
(define-read-only (get-center-info (center principal))
  (map-get? collection-centers center)
)

;; Get deposit information
(define-read-only (get-deposit-info (deposit-id uint))
  (map-get? deposits deposit-id)
)

;; Get plastic type rate
(define-read-only (get-plastic-rate (plastic-type uint))
  (map-get? plastic-type-rates plastic-type)
)

;; Get participant-center statistics
(define-read-only (get-participant-center-stats (participant principal) (center principal))
  (map-get? participant-center-stats { participant: participant, center: center })
)

;; Get total participants
(define-read-only (get-total-participants)
  (ok (var-get total-participants))
)

;; Get total collection centers
(define-read-only (get-total-centers)
  (ok (var-get total-centers))
)

;; Get total deposits
(define-read-only (get-total-deposits)
  (ok (var-get total-deposits))
)

;; Get total plastic collected
(define-read-only (get-total-plastic-collected)
  (ok (var-get total-plastic-collected))
)

;; Get total tokens issued
(define-read-only (get-total-tokens-issued)
  (ok (var-get total-tokens-issued))
)

;; Get system statistics
(define-read-only (get-system-stats)
  (ok {
    total-participants: (var-get total-participants),
    total-centers: (var-get total-centers),
    total-deposits: (var-get total-deposits),
    total-plastic-collected: (var-get total-plastic-collected),
    total-tokens-issued: (var-get total-tokens-issued)
  })
)

;; Check if participant is active
(define-read-only (is-participant-active (participant principal))
  (match (map-get? participants participant)
    participant-info (ok (get is-active participant-info))
    err-not-registered
  )
)

;; Check if center is registered and active
(define-read-only (is-center-registered-and-active (center principal))
  (match (map-get? collection-centers center)
    center-info (ok (get is-active center-info))
    (ok false)
  )
)

;; title: plastic-waste-recycling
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

