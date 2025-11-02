;; acceptance-criteria-literalizer
;; Pins vague wishes to testable sentences

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-priority (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-invalid-percentage (err u106))

;; Priority levels
(define-constant priority-low u1)
(define-constant priority-medium u2)
(define-constant priority-high u3)
(define-constant priority-critical u4)

;; Verification status
(define-constant verification-pending u1)
(define-constant verification-passed u2)
(define-constant verification-failed u3)
(define-constant verification-blocked u4)

;; Data Variables
(define-data-var requirement-counter uint u0)
(define-data-var criteria-counter uint u0)
(define-data-var test-result-counter uint u0)

;; Data Maps
(define-map requirements
  { requirement-id: uint }
  {
    creator: principal,
    title: (string-ascii 128),
    description: (string-ascii 512),
    priority: uint,
    created-at: uint,
    updated-at: uint
  }
)

(define-map acceptance-criteria
  { criteria-id: uint }
  {
    requirement-id: uint,
    creator: principal,
    description: (string-ascii 512),
    success-condition: (string-ascii 256),
    verification-method: (string-ascii 256),
    verification-status: uint,
    completion-percentage: uint,
    created-at: uint,
    updated-at: uint
  }
)

(define-map criteria-by-requirement
  { requirement-id: uint, criteria-index: uint }
  { criteria-id: uint }
)

(define-map requirement-criteria-count
  { requirement-id: uint }
  { count: uint }
)

(define-map test-results
  { test-id: uint }
  {
    criteria-id: uint,
    tester: principal,
    result: bool,
    evidence: (string-ascii 512),
    tested-at: uint
  }
)

(define-map criteria-test-history
  { criteria-id: uint, test-index: uint }
  { test-id: uint }
)

(define-map criteria-test-count
  { criteria-id: uint }
  { count: uint }
)

;; Private Functions
(define-private (is-valid-priority (priority uint))
  (and (>= priority priority-low) (<= priority priority-critical))
)

(define-private (is-valid-verification-status (status uint))
  (and (>= status verification-pending) (<= status verification-blocked))
)

(define-private (is-valid-percentage (percentage uint))
  (<= percentage u100)
)

;; Read-only Functions
(define-read-only (get-requirement (requirement-id uint))
  (map-get? requirements { requirement-id: requirement-id })
)

(define-read-only (get-criteria (criteria-id uint))
  (map-get? acceptance-criteria { criteria-id: criteria-id })
)

(define-read-only (get-test-result (test-id uint))
  (map-get? test-results { test-id: test-id })
)

(define-read-only (get-requirement-criteria-count (requirement-id uint))
  (default-to 
    { count: u0 }
    (map-get? requirement-criteria-count { requirement-id: requirement-id })
  )
)

(define-read-only (get-criteria-by-requirement (requirement-id uint) (criteria-index uint))
  (match (map-get? criteria-by-requirement { requirement-id: requirement-id, criteria-index: criteria-index })
    criteria-data (get-criteria (get criteria-id criteria-data))
    none
  )
)

(define-read-only (get-criteria-test-count (criteria-id uint))
  (default-to 
    { count: u0 }
    (map-get? criteria-test-count { criteria-id: criteria-id })
  )
)

(define-read-only (get-test-by-criteria (criteria-id uint) (test-index uint))
  (match (map-get? criteria-test-history { criteria-id: criteria-id, test-index: test-index })
    test-data (get-test-result (get test-id test-data))
    none
  )
)

(define-read-only (get-requirement-count)
  (var-get requirement-counter)
)

(define-read-only (get-criteria-count)
  (var-get criteria-counter)
)

(define-read-only (get-test-result-count)
  (var-get test-result-counter)
)

;; Public Functions
(define-public (create-requirement
  (title (string-ascii 128))
  (description (string-ascii 512))
  (priority uint)
)
  (let
    (
      (requirement-id (+ (var-get requirement-counter) u1))
    )
    ;; Validate priority
    (asserts! (is-valid-priority priority) err-invalid-priority)
    
    ;; Store requirement
    (map-set requirements
      { requirement-id: requirement-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        priority: priority,
        created-at: stacks-block-height,
        updated-at: stacks-block-height
      }
    )
    
    ;; Initialize criteria count
    (map-set requirement-criteria-count
      { requirement-id: requirement-id }
      { count: u0 }
    )
    
    ;; Update counter
    (var-set requirement-counter requirement-id)
    
    (ok requirement-id)
  )
)

(define-public (add-acceptance-criteria
  (requirement-id uint)
  (description (string-ascii 512))
  (success-condition (string-ascii 256))
  (verification-method (string-ascii 256))
)
  (let
    (
      (criteria-id (+ (var-get criteria-counter) u1))
      (requirement-data (unwrap! (get-requirement requirement-id) err-not-found))
      (current-count (get count (get-requirement-criteria-count requirement-id)))
    )
    ;; Store acceptance criteria
    (map-set acceptance-criteria
      { criteria-id: criteria-id }
      {
        requirement-id: requirement-id,
        creator: tx-sender,
        description: description,
        success-condition: success-condition,
        verification-method: verification-method,
        verification-status: verification-pending,
        completion-percentage: u0,
        created-at: stacks-block-height,
        updated-at: stacks-block-height
      }
    )
    
    ;; Link criteria to requirement
    (map-set criteria-by-requirement
      { requirement-id: requirement-id, criteria-index: current-count }
      { criteria-id: criteria-id }
    )
    
    ;; Update criteria count
    (map-set requirement-criteria-count
      { requirement-id: requirement-id }
      { count: (+ current-count u1) }
    )
    
    ;; Initialize test count
    (map-set criteria-test-count
      { criteria-id: criteria-id }
      { count: u0 }
    )
    
    ;; Update counter
    (var-set criteria-counter criteria-id)
    
    (ok criteria-id)
  )
)

(define-public (submit-test-result
  (criteria-id uint)
  (result bool)
  (evidence (string-ascii 512))
)
  (let
    (
      (test-id (+ (var-get test-result-counter) u1))
      (criteria-data (unwrap! (get-criteria criteria-id) err-not-found))
      (current-test-count (get count (get-criteria-test-count criteria-id)))
    )
    ;; Store test result
    (map-set test-results
      { test-id: test-id }
      {
        criteria-id: criteria-id,
        tester: tx-sender,
        result: result,
        evidence: evidence,
        tested-at: stacks-block-height
      }
    )
    
    ;; Link test to criteria
    (map-set criteria-test-history
      { criteria-id: criteria-id, test-index: current-test-count }
      { test-id: test-id }
    )
    
    ;; Update test count
    (map-set criteria-test-count
      { criteria-id: criteria-id }
      { count: (+ current-test-count u1) }
    )
    
    ;; Update counter
    (var-set test-result-counter test-id)
    
    ;; Update verification status based on result
    (if result
      (try! (update-verification-status criteria-id verification-passed))
      (try! (update-verification-status criteria-id verification-failed))
    )
    
    (ok test-id)
  )
)

(define-public (update-verification-status (criteria-id uint) (new-status uint))
  (let
    (
      (criteria-data (unwrap! (get-criteria criteria-id) err-not-found))
    )
    ;; Only criteria creator, requirement creator, or contract owner can update
    (asserts! 
      (or 
        (is-eq tx-sender (get creator criteria-data))
        (is-eq tx-sender contract-owner)
      )
      err-unauthorized
    )
    
    ;; Validate status
    (asserts! (is-valid-verification-status new-status) err-invalid-status)
    
    ;; Update criteria
    (map-set acceptance-criteria
      { criteria-id: criteria-id }
      (merge criteria-data { 
        verification-status: new-status,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (update-completion-percentage (criteria-id uint) (percentage uint))
  (let
    (
      (criteria-data (unwrap! (get-criteria criteria-id) err-not-found))
    )
    ;; Only criteria creator or contract owner can update
    (asserts! 
      (or 
        (is-eq tx-sender (get creator criteria-data))
        (is-eq tx-sender contract-owner)
      )
      err-unauthorized
    )
    
    ;; Validate percentage
    (asserts! (is-valid-percentage percentage) err-invalid-percentage)
    
    ;; Update criteria
    (map-set acceptance-criteria
      { criteria-id: criteria-id }
      (merge criteria-data { 
        completion-percentage: percentage,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (update-requirement-priority (requirement-id uint) (new-priority uint))
  (let
    (
      (requirement-data (unwrap! (get-requirement requirement-id) err-not-found))
    )
    ;; Only requirement creator or contract owner can update
    (asserts! 
      (or 
        (is-eq tx-sender (get creator requirement-data))
        (is-eq tx-sender contract-owner)
      )
      err-unauthorized
    )
    
    ;; Validate priority
    (asserts! (is-valid-priority new-priority) err-invalid-priority)
    
    ;; Update requirement
    (map-set requirements
      { requirement-id: requirement-id }
      (merge requirement-data { 
        priority: new-priority,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; title: acceptance-criteria-literalizer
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

