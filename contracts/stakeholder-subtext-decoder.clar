;; stakeholder-subtext-decoder
;; Translates 'nice-to-have' into production fire

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-urgency (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-status (err u105))

;; Urgency levels
(define-constant urgency-low u1)
(define-constant urgency-medium u2)
(define-constant urgency-high u3)
(define-constant urgency-critical u4)

;; Status types
(define-constant status-pending u1)
(define-constant status-confirmed u2)
(define-constant status-disputed u3)
(define-constant status-resolved u4)

;; Data Variables
(define-data-var phrase-counter uint u0)
(define-data-var interpretation-counter uint u0)

;; Data Maps
(define-map phrases
  { phrase-id: uint }
  {
    stakeholder: principal,
    original-text: (string-ascii 256),
    decoded-meaning: (string-ascii 512),
    urgency-level: uint,
    status: uint,
    created-at: uint,
    updated-at: uint
  }
)

(define-map phrase-index
  { original-text: (string-ascii 256) }
  { phrase-id: uint }
)

(define-map interpretations
  { interpretation-id: uint }
  {
    phrase-id: uint,
    interpreter: principal,
    interpretation: (string-ascii 512),
    confidence-score: uint,
    created-at: uint
  }
)

(define-map stakeholder-votes
  { phrase-id: uint, voter: principal }
  { vote: bool, voted-at: uint }
)

(define-map phrase-vote-counts
  { phrase-id: uint }
  { approve-count: uint, dispute-count: uint }
)

;; Private Functions
(define-private (is-valid-urgency (level uint))
  (and (>= level urgency-low) (<= level urgency-critical))
)

(define-private (is-valid-status (status uint))
  (and (>= status status-pending) (<= status status-resolved))
)

;; Read-only Functions
(define-read-only (get-phrase (phrase-id uint))
  (map-get? phrases { phrase-id: phrase-id })
)

(define-read-only (get-phrase-by-text (text (string-ascii 256)))
  (match (map-get? phrase-index { original-text: text })
    phrase-data (get-phrase (get phrase-id phrase-data))
    none
  )
)

(define-read-only (get-interpretation (interpretation-id uint))
  (map-get? interpretations { interpretation-id: interpretation-id })
)

(define-read-only (get-vote (phrase-id uint) (voter principal))
  (map-get? stakeholder-votes { phrase-id: phrase-id, voter: voter })
)

(define-read-only (get-vote-counts (phrase-id uint))
  (default-to 
    { approve-count: u0, dispute-count: u0 }
    (map-get? phrase-vote-counts { phrase-id: phrase-id })
  )
)

(define-read-only (get-phrase-count)
  (var-get phrase-counter)
)

(define-read-only (get-interpretation-count)
  (var-get interpretation-counter)
)

;; Public Functions
(define-public (register-phrase 
  (original-text (string-ascii 256))
  (decoded-meaning (string-ascii 512))
  (urgency-level uint)
)
  (let
    (
      (phrase-id (+ (var-get phrase-counter) u1))
    )
    ;; Validations
    (asserts! (is-valid-urgency urgency-level) err-invalid-urgency)
    (asserts! (is-none (map-get? phrase-index { original-text: original-text })) err-already-exists)
    
    ;; Store phrase
    (map-set phrases
      { phrase-id: phrase-id }
      {
        stakeholder: tx-sender,
        original-text: original-text,
        decoded-meaning: decoded-meaning,
        urgency-level: urgency-level,
        status: status-pending,
        created-at: stacks-block-height,
        updated-at: stacks-block-height
      }
    )
    
    ;; Create index
    (map-set phrase-index
      { original-text: original-text }
      { phrase-id: phrase-id }
    )
    
    ;; Initialize vote counts
    (map-set phrase-vote-counts
      { phrase-id: phrase-id }
      { approve-count: u0, dispute-count: u0 }
    )
    
    ;; Update counter
    (var-set phrase-counter phrase-id)
    
    (ok phrase-id)
  )
)

(define-public (add-interpretation
  (phrase-id uint)
  (interpretation (string-ascii 512))
  (confidence-score uint)
)
  (let
    (
      (interpretation-id (+ (var-get interpretation-counter) u1))
      (phrase-data (unwrap! (get-phrase phrase-id) err-not-found))
    )
    ;; Validate confidence score (0-100)
    (asserts! (<= confidence-score u100) err-invalid-status)
    
    ;; Store interpretation
    (map-set interpretations
      { interpretation-id: interpretation-id }
      {
        phrase-id: phrase-id,
        interpreter: tx-sender,
        interpretation: interpretation,
        confidence-score: confidence-score,
        created-at: stacks-block-height
      }
    )
    
    ;; Update counter
    (var-set interpretation-counter interpretation-id)
    
    (ok interpretation-id)
  )
)

(define-public (vote-on-phrase (phrase-id uint) (approve bool))
  (let
    (
      (phrase-data (unwrap! (get-phrase phrase-id) err-not-found))
      (vote-counts (get-vote-counts phrase-id))
      (existing-vote (get-vote phrase-id tx-sender))
    )
    ;; Check if already voted
    (asserts! (is-none existing-vote) err-already-exists)
    
    ;; Record vote
    (map-set stakeholder-votes
      { phrase-id: phrase-id, voter: tx-sender }
      { vote: approve, voted-at: stacks-block-height }
    )
    
    ;; Update vote counts
    (if approve
      (map-set phrase-vote-counts
        { phrase-id: phrase-id }
        { 
          approve-count: (+ (get approve-count vote-counts) u1),
          dispute-count: (get dispute-count vote-counts)
        }
      )
      (map-set phrase-vote-counts
        { phrase-id: phrase-id }
        { 
          approve-count: (get approve-count vote-counts),
          dispute-count: (+ (get dispute-count vote-counts) u1)
        }
      )
    )
    
    (ok true)
  )
)

(define-public (update-phrase-status (phrase-id uint) (new-status uint))
  (let
    (
      (phrase-data (unwrap! (get-phrase phrase-id) err-not-found))
    )
    ;; Only stakeholder or contract owner can update
    (asserts! 
      (or 
        (is-eq tx-sender (get stakeholder phrase-data))
        (is-eq tx-sender contract-owner)
      )
      err-unauthorized
    )
    
    ;; Validate status
    (asserts! (is-valid-status new-status) err-invalid-status)
    
    ;; Update phrase
    (map-set phrases
      { phrase-id: phrase-id }
      (merge phrase-data { 
        status: new-status,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (update-urgency-level (phrase-id uint) (new-urgency uint))
  (let
    (
      (phrase-data (unwrap! (get-phrase phrase-id) err-not-found))
    )
    ;; Only stakeholder or contract owner can update
    (asserts! 
      (or 
        (is-eq tx-sender (get stakeholder phrase-data))
        (is-eq tx-sender contract-owner)
      )
      err-unauthorized
    )
    
    ;; Validate urgency
    (asserts! (is-valid-urgency new-urgency) err-invalid-urgency)
    
    ;; Update phrase
    (map-set phrases
      { phrase-id: phrase-id }
      (merge phrase-data { 
        urgency-level: new-urgency,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; title: stakeholder-subtext-decoder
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

