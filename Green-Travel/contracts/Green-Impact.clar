;; Eco-Tourism Impact Tracking Smart Contract
;; This contract tracks environmental impact of eco-tourism activities,
;; rewards sustainable practices, and maintains a transparent record system

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_INSUFFICIENT_BALANCE (err u104))
(define-constant ERR_INVALID_PARAMS (err u105))
(define-constant ERR_ACTIVITY_CLOSED (err u106))
(define-constant ERR_INVALID_RATING (err u107))
(define-constant ERR_VERIFICATION_REQUIRED (err u108))
(define-constant ERR_ALREADY_PARTICIPATED (err u109))
(define-constant ERR_CAPACITY_EXCEEDED (err u110))
(define-constant ERR_INVALID_STRING (err u111))
(define-constant ERR_INVALID_ID (err u112))

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var next-operator-id uint u1)
(define-data-var next-activity-id uint u1)
(define-data-var next-participation-id uint u1)
(define-data-var min-verification-score uint u70)
(define-data-var reward-pool uint u0)
(define-data-var carbon-offset-price uint u10) ;; STX per kg CO2

;; Data Maps

;; Eco-tourism operators
(define-map operators
  uint
  {
    operator: principal,
    name: (string-ascii 64),
    location: (string-ascii 128),
    certification-level: uint, ;; 1-5 stars
    verified: bool,
    total-activities: uint,
    sustainability-score: uint, ;; 0-100
    created-at: uint,
    status: (string-ascii 16) ;; "active", "suspended", "pending"
  }
)

;; Tourism activities/trips
(define-map activities
  uint
  {
    operator-id: uint,
    name: (string-ascii 128),
    description: (string-ascii 512),
    location: (string-ascii 128),
    activity-type: (string-ascii 32), ;; "wildlife", "marine", "forest", "cultural"
    max-participants: uint,
    current-participants: uint,
    price: uint, ;; in STX
    duration-days: uint,
    carbon-footprint: uint, ;; kg CO2 per participant
    conservation-contribution: uint, ;; percentage of price
    start-date: uint,
    end-date: uint,
    status: (string-ascii 16), ;; "active", "completed", "cancelled"
    created-at: uint,
    verified: bool
  }
)

;; Participation records
(define-map participations
  uint
  {
    participant: principal,
    activity-id: uint,
    participation-date: uint,
    carbon-offset: uint, ;; kg CO2 offset
    sustainability-rating: uint, ;; 1-5 rating given by participant
    review: (string-ascii 256),
    impact-verified: bool,
    rewards-earned: uint,
    status: (string-ascii 16) ;; "active", "completed", "cancelled"
  }
)

;; Environmental impact tracking
(define-map impact-metrics
  uint ;; activity-id
  {
    total-carbon-offset: uint, ;; total kg CO2 offset
    waste-reduction: uint, ;; kg waste reduced
    conservation-funds: uint, ;; STX contributed to conservation
    biodiversity-score: uint, ;; impact on local biodiversity (0-100)
    community-benefit: uint, ;; benefit to local community (0-100)
    water-conservation: uint, ;; liters saved
    energy-efficiency: uint, ;; % renewable energy used
    last-updated: uint
  }
)

;; Verification system
(define-map verifications
  uint ;; activity-id
  {
    verifier: principal,
    verification-date: uint,
    carbon-verified: bool,
    impact-verified: bool,
    documentation: (string-ascii 256),
    score: uint, ;; 0-100
    notes: (string-ascii 512)
  }
)

;; Reward tracking
(define-map user-rewards
  principal
  {
    total-earned: uint,
    carbon-offset-rewards: uint,
    sustainability-bonus: uint,
    referral-rewards: uint,
    last-activity: uint
  }
)

;; Operator lookups
(define-map operator-principals principal uint)

;; Helper Functions

;; Check if contract is paused
(define-private (is-contract-active)
  (not (var-get contract-paused))
)

;; Validate string input
(define-private (is-valid-string (input (string-ascii 512)))
  (and (> (len input) u0) (<= (len input) u512))
)

;; Validate shorter string input
(define-private (is-valid-short-string (input (string-ascii 128)))
  (and (> (len input) u0) (<= (len input) u128))
)

;; Validate very short string input
(define-private (is-valid-very-short-string (input (string-ascii 64)))
  (and (> (len input) u0) (<= (len input) u64))
)

;; Validate name string input
(define-private (is-valid-name-string (input (string-ascii 32)))
  (and (> (len input) u0) (<= (len input) u32))
)

;; Validate operator ID exists
(define-private (is-valid-operator-id (operator-id uint))
  (and (> operator-id u0) (< operator-id (var-get next-operator-id)) (is-some (map-get? operators operator-id)))
)

;; Validate activity ID exists
(define-private (is-valid-activity-id (activity-id uint))
  (and (> activity-id u0) (< activity-id (var-get next-activity-id)) (is-some (map-get? activities activity-id)))
)

;; Calculate sustainability bonus based on activity metrics
(define-private (calculate-sustainability-bonus (activity-id uint))
  (match (map-get? activities activity-id)
    activity-data
    (let (
      (carbon-score (if (<= (get carbon-footprint activity-data) u50) u30 u10))
      (conservation-score (* (get conservation-contribution activity-data) u2))
      (duration-bonus (if (>= (get duration-days activity-data) u3) u20 u0))
    )
    (+ carbon-score conservation-score duration-bonus))
    u0
  )
)

;; Validate activity parameters
(define-private (validate-activity-params 
  (name (string-ascii 128))
  (description (string-ascii 512))
  (location (string-ascii 128))
  (activity-type (string-ascii 32))
  (max-participants uint)
  (price uint)
  (duration-days uint)
  (carbon-footprint uint)
  (conservation-contribution uint)
  (start-date uint)
  (end-date uint))
  (and
    (is-valid-short-string name)
    (is-valid-string description)
    (is-valid-short-string location)
    (is-valid-name-string activity-type)
    (> max-participants u0)
    (> price u0)
    (> duration-days u0)
    (<= carbon-footprint u10000) ;; reasonable upper limit
    (<= conservation-contribution u100)
    (< start-date end-date)
    (> end-date stacks-block-height)
  )
)

;; Public Functions

;; Contract Administration
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-public (set-min-verification-score (new-score uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= new-score u100) ERR_INVALID_PARAMS)
    (var-set min-verification-score new-score)
    (ok true)
  )
)

;; Operator Management
(define-public (register-operator 
  (name (string-ascii 64))
  (location (string-ascii 128)))
  (let (
    (operator-id (var-get next-operator-id))
  )
    (asserts! (is-contract-active) ERR_UNAUTHORIZED)
    (asserts! (is-valid-very-short-string name) ERR_INVALID_STRING)
    (asserts! (is-valid-short-string location) ERR_INVALID_STRING)
    (asserts! (is-none (map-get? operator-principals tx-sender)) ERR_ALREADY_EXISTS)
    
    (map-set operators operator-id
      {
        operator: tx-sender,
        name: name,
        location: location,
        certification-level: u1,
        verified: false,
        total-activities: u0,
        sustainability-score: u50,
        created-at: stacks-block-height,
        status: "pending"
      }
    )
    (map-set operator-principals tx-sender operator-id)
    (var-set next-operator-id (+ operator-id u1))
    (ok operator-id)
  )
)

(define-public (verify-operator (operator-id uint) (certification-level uint))
  (let (
    (operator-data (unwrap! (map-get? operators operator-id) ERR_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-valid-operator-id operator-id) ERR_INVALID_ID)
    (asserts! (<= certification-level u5) ERR_INVALID_PARAMS)
    (asserts! (>= certification-level u1) ERR_INVALID_PARAMS)
    
    (map-set operators operator-id
      (merge operator-data {
        verified: true,
        certification-level: certification-level,
        status: "active"
      })
    )
    (ok true)
  )
)

;; Activity Management
(define-public (create-activity
  (name (string-ascii 128))
  (description (string-ascii 512))
  (location (string-ascii 128))
  (activity-type (string-ascii 32))
  (max-participants uint)
  (price uint)
  (duration-days uint)
  (carbon-footprint uint)
  (conservation-contribution uint)
  (start-date uint)
  (end-date uint))
  (let (
    (activity-id (var-get next-activity-id))
    (operator-id (unwrap! (map-get? operator-principals tx-sender) ERR_UNAUTHORIZED))
    (operator-data (unwrap! (map-get? operators operator-id) ERR_NOT_FOUND))
  )
    (asserts! (is-contract-active) ERR_UNAUTHORIZED)
    (asserts! (get verified operator-data) ERR_VERIFICATION_REQUIRED)
    (asserts! (is-eq (get status operator-data) "active") ERR_UNAUTHORIZED)
    (asserts! (validate-activity-params name description location activity-type max-participants price duration-days carbon-footprint conservation-contribution start-date end-date) ERR_INVALID_PARAMS)
    
    (map-set activities activity-id
      {
        operator-id: operator-id,
        name: name,
        description: description,
        location: location,
        activity-type: activity-type,
        max-participants: max-participants,
        current-participants: u0,
        price: price,
        duration-days: duration-days,
        carbon-footprint: carbon-footprint,
        conservation-contribution: conservation-contribution,
        start-date: start-date,
        end-date: end-date,
        status: "active",
        created-at: stacks-block-height,
        verified: false
      }
    )
    
    ;; Initialize impact metrics
    (map-set impact-metrics activity-id
      {
        total-carbon-offset: u0,
        waste-reduction: u0,
        conservation-funds: u0,
        biodiversity-score: u50,
        community-benefit: u50,
        water-conservation: u0,
        energy-efficiency: u0,
        last-updated: stacks-block-height
      }
    )
    
    ;; Update operator stats
    (map-set operators operator-id
      (merge operator-data {
        total-activities: (+ (get total-activities operator-data) u1)
      })
    )
    
    (var-set next-activity-id (+ activity-id u1))
    (ok activity-id)
  )
)

;; Participation and Booking
(define-public (book-activity (activity-id uint))
  (let (
    (activity-data (unwrap! (map-get? activities activity-id) ERR_NOT_FOUND))
    (participation-id (var-get next-participation-id))
    (conservation-amount (/ (* (get price activity-data) (get conservation-contribution activity-data)) u100))
  )
    (asserts! (is-contract-active) ERR_UNAUTHORIZED)
    (asserts! (is-valid-activity-id activity-id) ERR_INVALID_ID)
    (asserts! (is-eq (get status activity-data) "active") ERR_ACTIVITY_CLOSED)
    (asserts! (< (get current-participants activity-data) (get max-participants activity-data)) ERR_CAPACITY_EXCEEDED)
    (asserts! (>= (get start-date activity-data) stacks-block-height) ERR_INVALID_PARAMS)
    
    ;; Transfer payment
    (try! (stx-transfer? (get price activity-data) tx-sender (as-contract tx-sender)))
    
    ;; Transfer conservation contribution to reward pool
    (var-set reward-pool (+ (var-get reward-pool) conservation-amount))
    
    ;; Create participation record
    (map-set participations participation-id
      {
        participant: tx-sender,
        activity-id: activity-id,
        participation-date: stacks-block-height,
        carbon-offset: (get carbon-footprint activity-data),
        sustainability-rating: u0,
        review: "",
        impact-verified: false,
        rewards-earned: u0,
        status: "active"
      }
    )
    
    ;; Update activity participant count
    (map-set activities activity-id
      (merge activity-data {
        current-participants: (+ (get current-participants activity-data) u1)
      })
    )
    
    (var-set next-participation-id (+ participation-id u1))
    (ok participation-id)
  )
)

;; Impact Reporting and Verification
(define-public (submit-activity-review 
  (participation-id uint)
  (rating uint)
  (review (string-ascii 256)))
  (let (
    (participation-data (unwrap! (map-get? participations participation-id) ERR_NOT_FOUND))
  )
    (asserts! (is-eq (get participant participation-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (<= rating u5) ERR_INVALID_RATING)
    (asserts! (>= rating u1) ERR_INVALID_RATING)
    (asserts! (<= (len review) u256) ERR_INVALID_STRING)
    
    (map-set participations participation-id
      (merge participation-data {
        sustainability-rating: rating,
        review: review,
        status: "completed"
      })
    )
    
    ;; Calculate and award rewards
    (let (
      (sustainability-bonus (calculate-sustainability-bonus (get activity-id participation-data)))
      (rating-bonus (* rating u5))
      (total-reward (+ sustainability-bonus rating-bonus))
    )
      (map-set participations participation-id
        (merge participation-data {
          rewards-earned: total-reward
        })
      )
      
      ;; Update user rewards
      (match (map-get? user-rewards tx-sender)
        existing-rewards
        (map-set user-rewards tx-sender
          (merge existing-rewards {
            total-earned: (+ (get total-earned existing-rewards) total-reward),
            sustainability-bonus: (+ (get sustainability-bonus existing-rewards) sustainability-bonus),
            last-activity: stacks-block-height
          })
        )
        (map-set user-rewards tx-sender
          {
            total-earned: total-reward,
            carbon-offset-rewards: u0,
            sustainability-bonus: sustainability-bonus,
            referral-rewards: u0,
            last-activity: stacks-block-height
          }
        )
      )
      
      (ok total-reward)
    )
  )
)

(define-public (verify-activity-impact 
  (activity-id uint)
  (carbon-verified bool)
  (impact-verified bool)
  (score uint)
  (documentation (string-ascii 256))
  (notes (string-ascii 512)))
  (let (
    (activity-data (unwrap! (map-get? activities activity-id) ERR_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-valid-activity-id activity-id) ERR_INVALID_ID)
    (asserts! (<= score u100) ERR_INVALID_PARAMS)
    (asserts! (<= (len documentation) u256) ERR_INVALID_STRING)
    (asserts! (<= (len notes) u512) ERR_INVALID_STRING)
    
    (map-set verifications activity-id
      {
        verifier: tx-sender,
        verification-date: stacks-block-height,
        carbon-verified: carbon-verified,
        impact-verified: impact-verified,
        documentation: documentation,
        score: score,
        notes: notes
      }
    )
    
    ;; Update activity verification status
    (map-set activities activity-id
      (merge activity-data {
        verified: (and carbon-verified impact-verified (>= score (var-get min-verification-score)))
      })
    )
    
    (ok true)
  )
)

;; Carbon Offset System
(define-public (purchase-carbon-offset (kg-co2 uint))
  (let (
    (cost (* kg-co2 (var-get carbon-offset-price)))
  )
    (asserts! (is-contract-active) ERR_UNAUTHORIZED)
    (asserts! (> kg-co2 u0) ERR_INVALID_AMOUNT)
    (asserts! (<= kg-co2 u100000) ERR_INVALID_AMOUNT) ;; reasonable upper limit
    
    ;; Transfer payment to contract
    (try! (stx-transfer? cost tx-sender (as-contract tx-sender)))
    
    ;; Add to reward pool
    (var-set reward-pool (+ (var-get reward-pool) cost))
    
    ;; Update user rewards
    (match (map-get? user-rewards tx-sender)
      existing-rewards
      (map-set user-rewards tx-sender
        (merge existing-rewards {
          carbon-offset-rewards: (+ (get carbon-offset-rewards existing-rewards) (* kg-co2 u2))
        })
      )
      (map-set user-rewards tx-sender
        {
          total-earned: u0,
          carbon-offset-rewards: (* kg-co2 u2),
          sustainability-bonus: u0,
          referral-rewards: u0,
          last-activity: stacks-block-height
        }
      )
    )
    
    (ok true)
  )
)

;; Reward Distribution
(define-public (claim-rewards)
  (let (
    (user-reward-data (unwrap! (map-get? user-rewards tx-sender) ERR_NOT_FOUND))
    (total-rewards (get total-earned user-reward-data))
  )
    (asserts! (> total-rewards u0) ERR_INSUFFICIENT_BALANCE)
    (asserts! (>= (var-get reward-pool) total-rewards) ERR_INSUFFICIENT_BALANCE)
    
    ;; Transfer rewards
    (try! (as-contract (stx-transfer? total-rewards tx-sender tx-sender)))
    
    ;; Update reward pool and user rewards
    (var-set reward-pool (- (var-get reward-pool) total-rewards))
    (map-set user-rewards tx-sender
      (merge user-reward-data {
        total-earned: u0
      })
    )
    
    (ok total-rewards)
  )
)

;; Read-only Functions

(define-read-only (get-operator (operator-id uint))
  (map-get? operators operator-id)
)

(define-read-only (get-activity (activity-id uint))
  (map-get? activities activity-id)
)

(define-read-only (get-participation (participation-id uint))
  (map-get? participations participation-id)
)

(define-read-only (get-impact-metrics (activity-id uint))
  (map-get? impact-metrics activity-id)
)

(define-read-only (get-verification (activity-id uint))
  (map-get? verifications activity-id)
)

(define-read-only (get-user-rewards (user principal))
  (map-get? user-rewards user)
)

(define-read-only (get-operator-by-principal (operator principal))
  (match (map-get? operator-principals operator)
    operator-id (map-get? operators operator-id)
    none
  )
)

(define-read-only (get-contract-info)
  {
    paused: (var-get contract-paused),
    next-operator-id: (var-get next-operator-id),
    next-activity-id: (var-get next-activity-id),
    next-participation-id: (var-get next-participation-id),
    min-verification-score: (var-get min-verification-score),
    reward-pool: (var-get reward-pool),
    carbon-offset-price: (var-get carbon-offset-price)
  }
)

(define-read-only (calculate-activity-impact (activity-id uint))
  (match (map-get? activities activity-id)
    activity-data
    (let (
      (total-participants (get current-participants activity-data))
      (total-carbon (+ (* total-participants (get carbon-footprint activity-data)) u0))
      (conservation-funds (* total-participants (/ (* (get price activity-data) (get conservation-contribution activity-data)) u100)))
    )
    (ok {
      total-carbon-impact: total-carbon,
      conservation-contribution: conservation-funds,
      participant-count: total-participants
    }))
    ERR_NOT_FOUND
  )
)

;; Emergency Functions
(define-public (emergency-withdraw (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= amount (stx-get-balance (as-contract tx-sender))) ERR_INSUFFICIENT_BALANCE)
    (try! (as-contract (stx-transfer? amount tx-sender CONTRACT_OWNER)))
    (ok amount)
  )
)