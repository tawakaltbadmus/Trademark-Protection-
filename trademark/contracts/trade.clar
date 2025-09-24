;; Trademark Protection System Smart Contract
;; Comprehensive system for trademark registration, management, and protection

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_TRADEMARK_EXISTS (err u101))
(define-constant ERR_TRADEMARK_NOT_FOUND (err u102))
(define-constant ERR_INVALID_EXPIRY (err u103))
(define-constant ERR_EXPIRED_TRADEMARK (err u104))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u105))
(define-constant ERR_DISPUTE_EXISTS (err u106))
(define-constant ERR_LICENSE_EXISTS (err u107))
(define-constant ERR_INVALID_INPUT (err u108))

;; Registration and renewal fees (in microSTX)
(define-constant REGISTRATION_FEE u1000000) ;; 1 STX
(define-constant RENEWAL_FEE u500000)       ;; 0.5 STX
(define-constant DISPUTE_FEE u2000000)      ;; 2 STX

;; Data structures
(define-map trademarks
  { trademark-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    registration-date: uint,
    expiry-date: uint,
    status: (string-ascii 20),
    metadata-uri: (optional (string-ascii 200))
  }
)

(define-map trademark-names
  { name: (string-ascii 100) }
  { trademark-id: uint }
)

(define-map licenses
  { trademark-id: uint, licensee: principal }
  {
    licensor: principal,
    start-date: uint,
    end-date: uint,
    royalty-rate: uint,
    terms: (string-ascii 300),
    active: bool
  }
)

(define-map disputes
  { dispute-id: uint }
  {
    trademark-id: uint,
    challenger: principal,
    owner: principal,
    reason: (string-ascii 300),
    status: (string-ascii 20),
    creation-date: uint,
    resolution-date: (optional uint)
  }
)

(define-map user-trademark-count
  { owner: principal }
  { count: uint }
)

;; Data variables
(define-data-var next-trademark-id uint u1)
(define-data-var next-dispute-id uint u1)
(define-data-var contract-balance uint u0)

;; Input validation functions
(define-private (validate-string-input (input (string-ascii 500)))
  (and (> (len input) u0) (<= (len input) u500))
)

(define-private (validate-trademark-name (name (string-ascii 100)))
  (and (> (len name) u0) (<= (len name) u100))
)

(define-private (validate-category (category (string-ascii 50)))
  (and (> (len category) u0) (<= (len category) u50))
)

(define-private (validate-terms (terms (string-ascii 300)))
  (and (> (len terms) u0) (<= (len terms) u300))
)

(define-private (validate-reason (reason (string-ascii 300)))
  (and (> (len reason) u0) (<= (len reason) u300))
)

;; Helper functions
(define-private (is-trademark-expired (trademark-id uint))
  (match (map-get? trademarks { trademark-id: trademark-id })
    trademark-data (> block-height (get expiry-date trademark-data))
    true
  )
)

(define-private (validate-trademark-owner (trademark-id uint) (expected-owner principal))
  (match (map-get? trademarks { trademark-id: trademark-id })
    trademark-data (is-eq (get owner trademark-data) expected-owner)
    false
  )
)

(define-private (trademark-exists (trademark-id uint))
  (is-some (map-get? trademarks { trademark-id: trademark-id }))
)

;; Public functions

;; Register new trademark
(define-public (register-trademark 
  (name (string-ascii 100))
  (description (string-ascii 500))
  (category (string-ascii 50))
  (duration-blocks uint)
  (metadata-uri (optional (string-ascii 200)))
)
  (let (
    (trademark-id (var-get next-trademark-id))
    (expiry-date (+ block-height duration-blocks))
    (validated-name (if (validate-trademark-name name) name ""))
    (validated-description (if (validate-string-input description) description ""))
    (validated-category (if (validate-category category) category ""))
  )
    ;; Validate inputs
    (asserts! (validate-trademark-name name) ERR_INVALID_INPUT)
    (asserts! (validate-string-input description) ERR_INVALID_INPUT)
    (asserts! (validate-category category) ERR_INVALID_INPUT)
    (asserts! (> duration-blocks u0) ERR_INVALID_EXPIRY)
    (asserts! (< duration-blocks u52560000) ERR_INVALID_EXPIRY) ;; Max ~100 years
    (asserts! (is-none (map-get? trademark-names { name: validated-name })) ERR_TRADEMARK_EXISTS)
    (asserts! (>= (stx-get-balance tx-sender) REGISTRATION_FEE) ERR_INSUFFICIENT_PAYMENT)
    
    ;; Transfer registration fee
    (try! (stx-transfer? REGISTRATION_FEE tx-sender (as-contract tx-sender)))
    
    ;; Store trademark data
    (map-set trademarks
      { trademark-id: trademark-id }
      {
        owner: tx-sender,
        name: validated-name,
        description: validated-description,
        category: validated-category,
        registration-date: block-height,
        expiry-date: expiry-date,
        status: "active",
        metadata-uri: metadata-uri
      }
    )
    
    ;; Create name mapping
    (map-set trademark-names { name: validated-name } { trademark-id: trademark-id })
    
    ;; Update user trademark count
    (map-set user-trademark-count 
      { owner: tx-sender }
      { count: (+ (default-to u0 (get count (map-get? user-trademark-count { owner: tx-sender }))) u1) }
    )
    
    ;; Update counters
    (var-set next-trademark-id (+ trademark-id u1))
    (var-set contract-balance (+ (var-get contract-balance) REGISTRATION_FEE))
    
    (ok trademark-id)
  )
)

;; Renew trademark
(define-public (renew-trademark (trademark-id uint) (additional-blocks uint))
  (let (
    (trademark-data (unwrap! (map-get? trademarks { trademark-id: trademark-id }) ERR_TRADEMARK_NOT_FOUND))
    (validated-trademark-id (if (trademark-exists trademark-id) trademark-id u0))
  )
    ;; Validate inputs
    (asserts! (trademark-exists trademark-id) ERR_TRADEMARK_NOT_FOUND)
    (asserts! (> additional-blocks u0) ERR_INVALID_EXPIRY)
    (asserts! (< additional-blocks u52560000) ERR_INVALID_EXPIRY)
    (asserts! (is-eq (get owner trademark-data) tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! (>= (stx-get-balance tx-sender) RENEWAL_FEE) ERR_INSUFFICIENT_PAYMENT)
    
    ;; Transfer renewal fee
    (try! (stx-transfer? RENEWAL_FEE tx-sender (as-contract tx-sender)))
    
    ;; Update expiry date
    (map-set trademarks
      { trademark-id: validated-trademark-id }
      (merge trademark-data { expiry-date: (+ (get expiry-date trademark-data) additional-blocks) })
    )
    
    (var-set contract-balance (+ (var-get contract-balance) RENEWAL_FEE))
    (ok true)
  )
)

;; Transfer trademark ownership
(define-public (transfer-trademark (trademark-id uint) (new-owner principal))
  (let (
    (trademark-data (unwrap! (map-get? trademarks { trademark-id: trademark-id }) ERR_TRADEMARK_NOT_FOUND))
    (old-owner (get owner trademark-data))
    (validated-trademark-id (if (trademark-exists trademark-id) trademark-id u0))
    (validated-expiry-check (if (trademark-exists trademark-id) (not (is-trademark-expired trademark-id)) false))
  )
    ;; Validate inputs
    (asserts! (trademark-exists trademark-id) ERR_TRADEMARK_NOT_FOUND)
    (asserts! (is-eq old-owner tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! validated-expiry-check ERR_EXPIRED_TRADEMARK)
    
    ;; Update trademark owner
    (map-set trademarks
      { trademark-id: validated-trademark-id }
      (merge trademark-data { owner: new-owner })
    )
    
    ;; Update trademark counts
    (map-set user-trademark-count 
      { owner: old-owner }
      { count: (- (default-to u1 (get count (map-get? user-trademark-count { owner: old-owner }))) u1) }
    )
    (map-set user-trademark-count 
      { owner: new-owner }
      { count: (+ (default-to u0 (get count (map-get? user-trademark-count { owner: new-owner }))) u1) }
    )
    
    (ok true)
  )
)

;; Grant license
(define-public (grant-license 
  (trademark-id uint)
  (licensee principal)
  (duration-blocks uint)
  (royalty-rate uint)
  (terms (string-ascii 300))
)
  (let (
    (trademark-data (unwrap! (map-get? trademarks { trademark-id: trademark-id }) ERR_TRADEMARK_NOT_FOUND))
    (validated-end-date (+ block-height duration-blocks))
    (validated-terms (if (validate-terms terms) terms ""))
    (validated-royalty-rate (if (<= royalty-rate u10000) royalty-rate u0))
    (validated-expiry-check (if (trademark-exists trademark-id) (not (is-trademark-expired trademark-id)) false))
  )
    ;; Validate inputs
    (asserts! (trademark-exists trademark-id) ERR_TRADEMARK_NOT_FOUND)
    (asserts! (validate-terms terms) ERR_INVALID_INPUT)
    (asserts! (> duration-blocks u0) ERR_INVALID_EXPIRY)
    (asserts! (<= royalty-rate u10000) ERR_INVALID_INPUT) ;; Max 100%
    (asserts! (is-eq (get owner trademark-data) tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! validated-expiry-check ERR_EXPIRED_TRADEMARK)
    (asserts! (is-none (map-get? licenses { trademark-id: trademark-id, licensee: licensee })) ERR_LICENSE_EXISTS)
    
    (map-set licenses
      { trademark-id: trademark-id, licensee: licensee }
      {
        licensor: tx-sender,
        start-date: block-height,
        end-date: validated-end-date,
        royalty-rate: validated-royalty-rate,
        terms: validated-terms,
        active: true
      }
    )
    (ok true)
  )
)

;; File dispute
(define-public (file-dispute (trademark-id uint) (reason (string-ascii 300)))
  (let (
    (dispute-id (var-get next-dispute-id))
    (trademark-data (unwrap! (map-get? trademarks { trademark-id: trademark-id }) ERR_TRADEMARK_NOT_FOUND))
    (validated-reason (if (validate-reason reason) reason ""))
  )
    ;; Validate inputs
    (asserts! (trademark-exists trademark-id) ERR_TRADEMARK_NOT_FOUND)
    (asserts! (validate-reason reason) ERR_INVALID_INPUT)
    (asserts! (not (is-eq (get owner trademark-data) tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (>= (stx-get-balance tx-sender) DISPUTE_FEE) ERR_INSUFFICIENT_PAYMENT)
    
    (try! (stx-transfer? DISPUTE_FEE tx-sender (as-contract tx-sender)))
    
    (map-set disputes
      { dispute-id: dispute-id }
      {
        trademark-id: trademark-id,
        challenger: tx-sender,
        owner: (get owner trademark-data),
        reason: validated-reason,
        status: "pending",
        creation-date: block-height,
        resolution-date: none
      }
    )
    
    (var-set next-dispute-id (+ dispute-id u1))
    (var-set contract-balance (+ (var-get contract-balance) DISPUTE_FEE))
    (ok dispute-id)
  )
)

;; Read-only functions
(define-read-only (get-trademark (trademark-id uint))
  (map-get? trademarks { trademark-id: trademark-id })
)

(define-read-only (get-trademark-by-name (name (string-ascii 100)))
  (match (map-get? trademark-names { name: name })
    name-data (map-get? trademarks { trademark-id: (get trademark-id name-data) })
    none
  )
)

(define-read-only (get-license (trademark-id uint) (licensee principal))
  (map-get? licenses { trademark-id: trademark-id, licensee: licensee })
)

(define-read-only (get-dispute (dispute-id uint))
  (map-get? disputes { dispute-id: dispute-id })
)

(define-read-only (is-trademark-valid (trademark-id uint))
  (match (map-get? trademarks { trademark-id: trademark-id })
    trademark-data 
      (and 
        (is-eq (get status trademark-data) "active")
        (not (is-trademark-expired trademark-id))
      )
    false
  )
)

(define-read-only (get-user-trademark-count (owner principal))
  (default-to u0 (get count (map-get? user-trademark-count { owner: owner })))
)

(define-read-only (get-contract-balance)
  (var-get contract-balance)
)