;; Mastery Path - Competency-based Certification with Employer Integration
;; A reputation system for skill verification and employer validation

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-UNAUTHORIZED (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-INPUT (err u104))

;; Data Variables
(define-data-var next-certification-id uint u1)
(define-data-var next-employer-id uint u1)

;; Data Maps

;; Employer registry
(define-map employers
  { employer-id: uint }
  {
    name: (string-ascii 50),
    wallet: principal,
    verified: bool,
    registration-block: uint
  }
)

;; Employer wallet to ID mapping
(define-map employer-wallets
  { wallet: principal }
  { employer-id: uint }
)

;; Certifications issued
(define-map certifications
  { certification-id: uint }
  {
    learner: principal,
    skill-name: (string-ascii 50),
    competency-level: uint, ;; 1-5 scale
    issuer: principal,
    employer-id: (optional uint),
    issue-block: uint,
    verified: bool
  }
)

;; Learner reputation scores
(define-map learner-reputation
  { learner: principal }
  {
    total-score: uint,
    certification-count: uint,
    employer-endorsed: uint,
    last-updated: uint
  }
)

;; Skill-specific reputation
(define-map skill-reputation
  { learner: principal, skill: (string-ascii 50) }
  {
    level: uint,
    certifications: uint,
    employer-validations: uint,
    score: uint
  }
)

;; Employer endorsements
(define-map employer-endorsements
  { certification-id: uint, employer-id: uint }
  {
    endorsed: bool,
    endorsement-block: uint
  }
)

;; Read-only functions

;; Get employer by ID
(define-read-only (get-employer (employer-id uint))
  (map-get? employers { employer-id: employer-id })
)

;; Get employer ID by wallet
(define-read-only (get-employer-id-by-wallet (wallet principal))
  (map-get? employer-wallets { wallet: wallet })
)

;; Get certification by ID
(define-read-only (get-certification (certification-id uint))
  (map-get? certifications { certification-id: certification-id })
)

;; Get learner reputation
(define-read-only (get-learner-reputation (learner principal))
  (default-to 
    { total-score: u0, certification-count: u0, employer-endorsed: u0, last-updated: u0 }
    (map-get? learner-reputation { learner: learner })
  )
)

;; Get skill-specific reputation
(define-read-only (get-skill-reputation (learner principal) (skill (string-ascii 50)))
  (default-to 
    { level: u0, certifications: u0, employer-validations: u0, score: u0 }
    (map-get? skill-reputation { learner: learner, skill: skill })
  )
)

;; Get employer endorsement
(define-read-only (get-employer-endorsement (certification-id uint) (employer-id uint))
  (map-get? employer-endorsements { certification-id: certification-id, employer-id: employer-id })
)

;; Check if employer is verified
(define-read-only (is-employer-verified (employer-id uint))
  (match (map-get? employers { employer-id: employer-id })
    employer (get verified employer)
    false
  )
)

;; Get next certification ID
(define-read-only (get-next-certification-id)
  (var-get next-certification-id)
)

;; Get next employer ID  
(define-read-only (get-next-employer-id)
  (var-get next-employer-id)
)

;; Public functions

;; Register employer
(define-public (register-employer (name (string-ascii 50)))
  (let 
    (
      (employer-id (var-get next-employer-id))
      (caller tx-sender)
    )
    ;; Check if employer already exists
    (asserts! (is-none (map-get? employer-wallets { wallet: caller })) ERR-ALREADY-EXISTS)
    
    ;; Register employer
    (map-set employers
      { employer-id: employer-id }
      {
        name: name,
        wallet: caller,
        verified: false,
        registration-block: stacks-block-height
      }
    )
    
    ;; Map wallet to employer ID
    (map-set employer-wallets
      { wallet: caller }
      { employer-id: employer-id }
    )
    
    ;; Increment next employer ID
    (var-set next-employer-id (+ employer-id u1))
    
    (ok employer-id)
  )
)

;; Verify employer (contract owner only)
(define-public (verify-employer (employer-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    
    (match (map-get? employers { employer-id: employer-id })
      employer 
        (begin
          (map-set employers
            { employer-id: employer-id }
            (merge employer { verified: true })
          )
          (ok true)
        )
      ERR-NOT-FOUND
    )
  )
)

;; Issue certification
(define-public (issue-certification 
  (learner principal) 
  (skill-name (string-ascii 50)) 
  (competency-level uint)
  (employer-id (optional uint))
)
  (let 
    (
      (certification-id (var-get next-certification-id))
      (caller tx-sender)
    )
    ;; Validate competency level (1-5)
    (asserts! (and (>= competency-level u1) (<= competency-level u5)) ERR-INVALID-INPUT)
    
    ;; If employer-id provided, verify caller is that employer
    (match employer-id
      emp-id
        (begin
          ;; Check if employer exists
          (asserts! (is-some (map-get? employers { employer-id: emp-id })) ERR-NOT-FOUND)
          ;; Check if caller is authorized for this employer
          (asserts! (is-some (map-get? employer-wallets { wallet: caller })) ERR-UNAUTHORIZED)
          (let ((caller-emp-id (unwrap-panic (get employer-id (map-get? employer-wallets { wallet: caller })))))
            (asserts! (is-eq caller-emp-id emp-id) ERR-UNAUTHORIZED)
          )
        )
      true ;; No employer specified, anyone can issue
    )
    
    ;; Issue certification
    (map-set certifications
      { certification-id: certification-id }
      {
        learner: learner,
        skill-name: skill-name,
        competency-level: competency-level,
        issuer: caller,
        employer-id: employer-id,
        issue-block: stacks-block-height,
        verified: (is-some employer-id)
      }
    )
    
    ;; Update reputation
    (update-learner-reputation learner skill-name competency-level (is-some employer-id))
    
    ;; Increment certification ID
    (var-set next-certification-id (+ certification-id u1))
    
    (ok certification-id)
  )
)

;; Endorse certification (employers only)
(define-public (endorse-certification (certification-id uint))
  (let
    (
      (caller tx-sender)
    )
    ;; Get employer ID for caller
    (match (map-get? employer-wallets { wallet: caller })
      emp-data
        (let
          (
            (employer-id (get employer-id emp-data))
          )
          ;; Check if employer is verified
          (asserts! (is-employer-verified employer-id) ERR-UNAUTHORIZED)
          
          ;; Check if certification exists
          (match (map-get? certifications { certification-id: certification-id })
            cert
              (let
                (
                  (learner (get learner cert))
                  (skill-name (get skill-name cert))
                )
                ;; Record endorsement
                (map-set employer-endorsements
                  { certification-id: certification-id, employer-id: employer-id }
                  {
                    endorsed: true,
                    endorsement-block: stacks-block-height
                  }
                )
                
                ;; Update learner reputation with employer endorsement
                (add-employer-endorsement learner skill-name)
                
                (ok true)
              )
            ERR-NOT-FOUND
          )
        )
      ERR-UNAUTHORIZED
    )
  )
)

;; Private functions

;; Update learner reputation
(define-private (update-learner-reputation 
  (learner principal) 
  (skill-name (string-ascii 50)) 
  (competency-level uint)
  (employer-issued bool)
)
  (let
    (
      (current-rep (get-learner-reputation learner))
      (current-skill-rep (get-skill-reputation learner skill-name))
      (score-boost (if employer-issued (* competency-level u20) (* competency-level u10)))
      (employer-boost (if employer-issued u1 u0))
    )
    ;; Update overall reputation
    (map-set learner-reputation
      { learner: learner }
      {
        total-score: (+ (get total-score current-rep) score-boost),
        certification-count: (+ (get certification-count current-rep) u1),
        employer-endorsed: (+ (get employer-endorsed current-rep) employer-boost),
        last-updated: stacks-block-height
      }
    )
    
    ;; Update skill-specific reputation
    (map-set skill-reputation
      { learner: learner, skill: skill-name }
      {
        level: (max (get level current-skill-rep) competency-level),
        certifications: (+ (get certifications current-skill-rep) u1),
        employer-validations: (+ (get employer-validations current-skill-rep) employer-boost),
        score: (+ (get score current-skill-rep) score-boost)
      }
    )
    
    true
  )
)

;; Add employer endorsement to reputation
(define-private (add-employer-endorsement 
  (learner principal) 
  (skill-name (string-ascii 50))
)
  (let
    (
      (current-rep (get-learner-reputation learner))
      (current-skill-rep (get-skill-reputation learner skill-name))
    )
    ;; Update overall reputation
    (map-set learner-reputation
      { learner: learner }
      {
        total-score: (+ (get total-score current-rep) u25),
        certification-count: (get certification-count current-rep),
        employer-endorsed: (+ (get employer-endorsed current-rep) u1),
        last-updated: stacks-block-height
      }
    )
    
    ;; Update skill-specific reputation  
    (map-set skill-reputation
      { learner: learner, skill: skill-name }
      {
        level: (get level current-skill-rep),
        certifications: (get certifications current-skill-rep),
        employer-validations: (+ (get employer-validations current-skill-rep) u1),
        score: (+ (get score current-skill-rep) u25)
      }
    )
    
    true
  )
)

;; Helper function for max
(define-private (max (a uint) (b uint))
  (if (>= a b) a b)
)