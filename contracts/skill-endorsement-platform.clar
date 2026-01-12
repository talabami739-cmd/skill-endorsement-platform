;; Skill Endorsement Platform
;; A decentralized system where peers endorse verified skills with reputation tokens

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-reputation (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-skill-not-found (err u106))
(define-constant err-endorsement-not-found (err u107))
(define-constant err-cannot-endorse-self (err u108))
(define-constant err-already-claimed (err u109))
(define-constant err-invalid-proficiency (err u110))
(define-constant err-endorsement-locked (err u111))
(define-constant err-not-endorser (err u112))

;; Initial reputation tokens for new users
(define-constant initial-reputation u100)

;; Minimum endorsement amount
(define-constant min-endorsement-amount u1)

;; Lock period for endorsements (blocks)
(define-constant endorsement-lock-period u144)

;; Data Variables
(define-data-var skill-id-nonce uint u0)
(define-data-var endorsement-id-nonce uint u0)
(define-data-var total-skills-registered uint u0)
(define-data-var total-endorsements-given uint u0)
(define-data-var platform-reputation-pool uint u0)

;; Data Maps

;; Skill structure: stores all skill information
(define-map skills
  { skill-id: uint }
  {
    owner: principal,
    skill-name: (string-ascii 100),
    category: (string-ascii 50),
    proficiency-level: uint,
    endorsement-count: uint,
    total-reputation-staked: uint,
    created-at: uint,
    active: bool
  }
)

;; User skill portfolio: tracks which skills belong to which user
(define-map user-skills
  { user: principal, skill-id: uint }
  { registered: bool }
)

;; User skill list counter
(define-map user-skill-count
  { user: principal }
  { count: uint }
)

;; Endorsement structure: records all endorsements
(define-map endorsements
  { endorsement-id: uint }
  {
    endorser: principal,
    endorsee: principal,
    skill-id: uint,
    reputation-amount: uint,
    created-at: uint,
    withdrawn: bool
  }
)

;; Skill endorsements: maps skill to endorsement IDs
(define-map skill-endorsements
  { skill-id: uint, endorser: principal }
  { endorsement-id: uint, amount: uint }
)

;; Reputation balances: tracks reputation tokens for each user
(define-map reputation-balances
  { user: principal }
  { balance: uint }
)

;; Reputation claimed: tracks if user has claimed initial tokens
(define-map reputation-claimed
  { user: principal }
  { claimed: bool }
)

;; User endorsement history counter
(define-map user-endorsements-given
  { user: principal }
  { count: uint }
)

(define-map user-endorsements-received
  { user: principal }
  { count: uint }
)

;; Private Functions

;; Get next skill ID
(define-private (get-next-skill-id)
  (let ((current-id (var-get skill-id-nonce)))
    (var-set skill-id-nonce (+ current-id u1))
    current-id
  )
)

;; Get next endorsement ID
(define-private (get-next-endorsement-id)
  (let ((current-id (var-get endorsement-id-nonce)))
    (var-set endorsement-id-nonce (+ current-id u1))
    current-id
  )
)

;; Check if user has claimed reputation
(define-private (has-claimed-reputation (user principal))
  (default-to false (get claimed (map-get? reputation-claimed { user: user })))
)

;; Get reputation balance
(define-private (get-reputation-balance (user principal))
  (default-to u0 (get balance (map-get? reputation-balances { user: user })))
)

;; Update reputation balance
(define-private (update-reputation-balance (user principal) (new-balance uint))
  (map-set reputation-balances { user: user } { balance: new-balance })
)

;; Increment user skill count
(define-private (increment-user-skill-count (user principal))
  (let ((current-count (default-to u0 (get count (map-get? user-skill-count { user: user })))))
    (map-set user-skill-count { user: user } { count: (+ current-count u1) })
  )
)

;; Increment endorsements given counter
(define-private (increment-endorsements-given (user principal))
  (let ((current-count (default-to u0 (get count (map-get? user-endorsements-given { user: user })))))
    (map-set user-endorsements-given { user: user } { count: (+ current-count u1) })
  )
)

;; Increment endorsements received counter
(define-private (increment-endorsements-received (user principal))
  (let ((current-count (default-to u0 (get count (map-get? user-endorsements-received { user: user })))))
    (map-set user-endorsements-received { user: user } { count: (+ current-count u1) })
  )
)

;; Public Functions

;; Claim initial reputation tokens (one-time per user)
(define-public (claim-initial-reputation)
  (let ((user tx-sender))
    (asserts! (not (has-claimed-reputation user)) err-already-claimed)
    (map-set reputation-claimed { user: user } { claimed: true })
    (map-set reputation-balances { user: user } { balance: initial-reputation })
    (var-set platform-reputation-pool (+ (var-get platform-reputation-pool) initial-reputation))
    (ok initial-reputation)
  )
)

;; Register a new skill
(define-public (register-skill (skill-name (string-ascii 100)) (category (string-ascii 50)) (proficiency-level uint))
  (let 
    (
      (user tx-sender)
      (new-skill-id (get-next-skill-id))
      (current-block burn-block-height)
    )
    ;; Validate proficiency level (1-10 scale)
    (asserts! (and (>= proficiency-level u1) (<= proficiency-level u10)) err-invalid-proficiency)
    
    ;; Create skill entry
    (map-set skills
      { skill-id: new-skill-id }
      {
        owner: user,
        skill-name: skill-name,
        category: category,
        proficiency-level: proficiency-level,
        endorsement-count: u0,
        total-reputation-staked: u0,
        created-at: current-block,
        active: true
      }
    )
    
    ;; Link skill to user
    (map-set user-skills
      { user: user, skill-id: new-skill-id }
      { registered: true }
    )
    
    ;; Update counters
    (increment-user-skill-count user)
    (var-set total-skills-registered (+ (var-get total-skills-registered) u1))
    
    (ok new-skill-id)
  )
)

;; Endorse a skill with reputation tokens
(define-public (endorse-skill (skill-id uint) (endorsee principal) (reputation-amount uint))
  (let 
    (
      (endorser tx-sender)
      (skill-data (unwrap! (map-get? skills { skill-id: skill-id }) err-skill-not-found))
      (endorser-balance (get-reputation-balance endorser))
      (new-endorsement-id (get-next-endorsement-id))
      (current-block burn-block-height)
    )
    ;; Validations
    (asserts! (is-eq (get owner skill-data) endorsee) err-unauthorized)
    (asserts! (not (is-eq endorser endorsee)) err-cannot-endorse-self)
    (asserts! (>= reputation-amount min-endorsement-amount) err-invalid-amount)
    (asserts! (>= endorser-balance reputation-amount) err-insufficient-reputation)
    (asserts! (get active skill-data) err-skill-not-found)
    
    ;; Deduct reputation from endorser
    (update-reputation-balance endorser (- endorser-balance reputation-amount))
    
    ;; Create endorsement record
    (map-set endorsements
      { endorsement-id: new-endorsement-id }
      {
        endorser: endorser,
        endorsee: endorsee,
        skill-id: skill-id,
        reputation-amount: reputation-amount,
        created-at: current-block,
        withdrawn: false
      }
    )
    
    ;; Track endorsement for skill
    (map-set skill-endorsements
      { skill-id: skill-id, endorser: endorser }
      { endorsement-id: new-endorsement-id, amount: reputation-amount }
    )
    
    ;; Update skill data
    (map-set skills
      { skill-id: skill-id }
      (merge skill-data
        {
          endorsement-count: (+ (get endorsement-count skill-data) u1),
          total-reputation-staked: (+ (get total-reputation-staked skill-data) reputation-amount)
        }
      )
    )
    
    ;; Update counters
    (increment-endorsements-given endorser)
    (increment-endorsements-received endorsee)
    (var-set total-endorsements-given (+ (var-get total-endorsements-given) u1))
    
    (ok new-endorsement-id)
  )
)

;; Withdraw endorsement after lock period
(define-public (withdraw-endorsement (endorsement-id uint))
  (let 
    (
      (endorsement-data (unwrap! (map-get? endorsements { endorsement-id: endorsement-id }) err-endorsement-not-found))
      (endorser tx-sender)
      (current-block burn-block-height)
      (skill-id (get skill-id endorsement-data))
      (skill-data (unwrap! (map-get? skills { skill-id: skill-id }) err-skill-not-found))
      (reputation-amount (get reputation-amount endorsement-data))
    )
    ;; Validations
    (asserts! (is-eq (get endorser endorsement-data) endorser) err-not-endorser)
    (asserts! (not (get withdrawn endorsement-data)) err-endorsement-not-found)
    (asserts! (>= (- current-block (get created-at endorsement-data)) endorsement-lock-period) err-endorsement-locked)
    
    ;; Mark endorsement as withdrawn
    (map-set endorsements
      { endorsement-id: endorsement-id }
      (merge endorsement-data { withdrawn: true })
    )
    
    ;; Return reputation to endorser
    (let ((endorser-balance (get-reputation-balance endorser)))
      (update-reputation-balance endorser (+ endorser-balance reputation-amount))
    )
    
    ;; Update skill data
    (map-set skills
      { skill-id: skill-id }
      (merge skill-data
        {
          endorsement-count: (- (get endorsement-count skill-data) u1),
          total-reputation-staked: (- (get total-reputation-staked skill-data) reputation-amount)
        }
      )
    )
    
    (ok true)
  )
)

;; Deactivate a skill
(define-public (deactivate-skill (skill-id uint))
  (let 
    (
      (skill-data (unwrap! (map-get? skills { skill-id: skill-id }) err-skill-not-found))
      (user tx-sender)
    )
    (asserts! (is-eq (get owner skill-data) user) err-unauthorized)
    (asserts! (get active skill-data) err-skill-not-found)
    
    (map-set skills
      { skill-id: skill-id }
      (merge skill-data { active: false })
    )
    
    (ok true)
  )
)

;; Reactivate a skill
(define-public (reactivate-skill (skill-id uint))
  (let 
    (
      (skill-data (unwrap! (map-get? skills { skill-id: skill-id }) err-skill-not-found))
      (user tx-sender)
    )
    (asserts! (is-eq (get owner skill-data) user) err-unauthorized)
    (asserts! (not (get active skill-data)) err-already-exists)
    
    (map-set skills
      { skill-id: skill-id }
      (merge skill-data { active: true })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get skill details
(define-read-only (get-skill-details (skill-id uint))
  (ok (unwrap! (map-get? skills { skill-id: skill-id }) err-skill-not-found))
)

;; Get user reputation balance
(define-read-only (get-user-reputation (user principal))
  (ok (get-reputation-balance user))
)

;; Get endorsement details
(define-read-only (get-endorsement-details (endorsement-id uint))
  (ok (unwrap! (map-get? endorsements { endorsement-id: endorsement-id }) err-endorsement-not-found))
)

;; Check if user has registered a skill
(define-read-only (has-user-skill (user principal) (skill-id uint))
  (ok (default-to false (get registered (map-get? user-skills { user: user, skill-id: skill-id }))))
)

;; Get user skill count
(define-read-only (get-user-skill-count (user principal))
  (ok (default-to u0 (get count (map-get? user-skill-count { user: user }))))
)

;; Get user endorsements given count
(define-read-only (get-user-endorsements-given (user principal))
  (ok (default-to u0 (get count (map-get? user-endorsements-given { user: user }))))
)

;; Get user endorsements received count
(define-read-only (get-user-endorsements-received (user principal))
  (ok (default-to u0 (get count (map-get? user-endorsements-received { user: user }))))
)

;; Get skill endorsement info by endorser
(define-read-only (get-skill-endorsement (skill-id uint) (endorser principal))
  (ok (map-get? skill-endorsements { skill-id: skill-id, endorser: endorser }))
)

;; Get total skills registered on platform
(define-read-only (get-total-skills-registered)
  (ok (var-get total-skills-registered))
)

;; Get total endorsements given on platform
(define-read-only (get-total-endorsements-given)
  (ok (var-get total-endorsements-given))
)

;; Get platform reputation pool
(define-read-only (get-platform-reputation-pool)
  (ok (var-get platform-reputation-pool))
)

;; Check if user has claimed initial reputation
(define-read-only (has-claimed-initial-reputation (user principal))
  (ok (has-claimed-reputation user))
)

;; Get current skill ID nonce
(define-read-only (get-current-skill-id-nonce)
  (ok (var-get skill-id-nonce))
)

;; Get current endorsement ID nonce
(define-read-only (get-current-endorsement-id-nonce)
  (ok (var-get endorsement-id-nonce))
)

;; title: skill-endorsement-platform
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

