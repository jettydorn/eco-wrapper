;; title: eco-wrapper
;; version: 1.0.0
;; summary: A smart contract for wrapping carbon credit standards into unified tradeable tokens
;; description: This contract allows wrapping of various carbon credit standards (VCS, Gold Standard, etc.)
;;              into standardized ECO tokens that can be traded, transferred, and retired.

;; traits
(define-trait sip-010-trait
  (
    ;; Transfer from the sender to a new principal
    (transfer (uint principal principal (optional (buff 34))) (response bool uint))

    ;; Get the token balance of a principal
    (get-balance (principal) (response uint uint))

    ;; Get the total supply of tokens
    (get-total-supply () (response uint uint))

    ;; Get the token name
    (get-name () (response (string-ascii 32) uint))

    ;; Get the token symbol
    (get-symbol () (response (string-ascii 32) uint))

    ;; Get the number of decimals
    (get-decimals () (response uint uint))

    ;; Get the token URI
    (get-token-uri () (response (optional (string-utf8 256)) uint))
  )
)

;; token definitions
(define-fungible-token eco-token)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-wrapped (err u104))
(define-constant err-not-found (err u105))
(define-constant err-already-retired (err u106))
(define-constant err-paused (err u107))

;; Token configuration
(define-constant token-name "ECO Wrapped Carbon Credit")
(define-constant token-symbol "ECO")
(define-constant token-decimals u6)

;; Carbon credit standards supported
(define-constant standard-vcs "VCS")
(define-constant standard-gold "GOLD")
(define-constant standard-car "CAR")
(define-constant standard-acr "ACR")

;; data vars
(define-data-var token-uri (optional (string-utf8 256)) (some u"https://eco-wrapper.io/token-metadata"))
(define-data-var contract-paused bool false)
(define-data-var total-wrapped uint u0)
(define-data-var total-retired uint u0)
(define-data-var wrap-counter uint u0)

;; data maps
;; Store wrapped carbon credit details
(define-map wrapped-credits
  { wrap-id: uint }
  {
    owner: principal,
    standard: (string-ascii 10),
    credit-id: (string-ascii 64),
    amount: uint,
    vintage-year: uint,
    project-id: (string-ascii 64),
    wrapped-at: uint,
    retired: bool
  }
)

;; Track user's wrapped credits
(define-map user-wraps
  { user: principal, wrap-id: uint }
  bool
)

;; Approved wrapper operators (can wrap credits on behalf of users)
(define-map approved-wrappers
  { wrapper: principal }
  bool
)

;; Track retired credits
(define-map retired-credits
  { wrap-id: uint }
  {
    retired-by: principal,
    retired-at: uint,
    amount: uint
  }
)

;; public functions

;; Wrap carbon credits into ECO tokens
(define-public (wrap-credits (standard (string-ascii 10))
                             (credit-id (string-ascii 64))
                             (amount uint)
                             (vintage-year uint)
                             (project-id (string-ascii 64)))
  (let
    (
      (new-wrap-id (+ (var-get wrap-counter) u1))
      (sender tx-sender)
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-valid-standard standard) err-not-authorized)

    ;; Store wrap details
    (map-set wrapped-credits
      { wrap-id: new-wrap-id }
      {
        owner: sender,
        standard: standard,
        credit-id: credit-id,
        amount: amount,
        vintage-year: vintage-year,
        project-id: project-id,
        wrapped-at: stacks-block-height,
        retired: false
      }
    )

    ;; Track user wrap
    (map-set user-wraps
      { user: sender, wrap-id: new-wrap-id }
      true
    )

    ;; Mint ECO tokens to the wrapper
    (try! (ft-mint? eco-token amount sender))

    ;; Update counters
    (var-set wrap-counter new-wrap-id)
    (var-set total-wrapped (+ (var-get total-wrapped) amount))

    (ok new-wrap-id)
  )
)

;; Transfer ECO tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (is-eq tx-sender sender) err-not-authorized)
    (try! (ft-transfer? eco-token amount sender recipient))
    (match memo to-print (print to-print) 0x)
    (ok true)
  )
)

;; Retire carbon credits (burns ECO tokens)
(define-public (retire-credits (wrap-id uint) (amount uint))
  (let
    (
      (wrap-data (unwrap! (map-get? wrapped-credits { wrap-id: wrap-id }) err-not-found))
      (sender tx-sender)
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount (get amount wrap-data)) err-insufficient-balance)
    (asserts! (not (get retired wrap-data)) err-already-retired)
    (asserts! (is-eq (get owner wrap-data) sender) err-not-authorized)

    ;; Burn ECO tokens
    (try! (ft-burn? eco-token amount sender))

    ;; Mark as retired if full amount
    (if (is-eq amount (get amount wrap-data))
      (map-set wrapped-credits
        { wrap-id: wrap-id }
        (merge wrap-data { retired: true })
      )
      true
    )

    ;; Record retirement
    (map-set retired-credits
      { wrap-id: wrap-id }
      {
        retired-by: sender,
        retired-at: stacks-block-height,
        amount: amount
      }
    )

    ;; Update total retired
    (var-set total-retired (+ (var-get total-retired) amount))

    (ok true)
  )
)

;; Unwrap credits (burn ECO tokens and return underlying credits)
(define-public (unwrap-credits (wrap-id uint))
  (let
    (
      (wrap-data (unwrap! (map-get? wrapped-credits { wrap-id: wrap-id }) err-not-found))
      (sender tx-sender)
      (amount (get amount wrap-data))
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (is-eq (get owner wrap-data) sender) err-not-authorized)
    (asserts! (not (get retired wrap-data)) err-already-retired)

    ;; Burn ECO tokens
    (try! (ft-burn? eco-token amount sender))

    ;; Mark as retired (unwrapped)
    (map-set wrapped-credits
      { wrap-id: wrap-id }
      (merge wrap-data { retired: true })
    )

    ;; Update counter
    (var-set total-wrapped (- (var-get total-wrapped) amount))

    (ok amount)
  )
)

;; Admin functions

;; Pause/unpause contract (owner only)
(define-public (set-contract-paused (paused bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused paused)
    (ok true)
  )
)

;; Update token URI (owner only)
(define-public (set-token-uri (new-uri (optional (string-utf8 256))))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set token-uri new-uri)
    (ok true)
  )
)

;; Approve wrapper operator (owner only)
(define-public (approve-wrapper (wrapper principal) (approved bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set approved-wrappers { wrapper: wrapper } approved)
    (ok true)
  )
)

;; read only functions

;; Get token name
(define-read-only (get-name)
  (ok token-name)
)

;; Get token symbol
(define-read-only (get-symbol)
  (ok token-symbol)
)

;; Get token decimals
(define-read-only (get-decimals)
  (ok token-decimals)
)

;; Get token balance
(define-read-only (get-balance (account principal))
  (ok (ft-get-balance eco-token account))
)

;; Get total supply
(define-read-only (get-total-supply)
  (ok (ft-get-supply eco-token))
)

;; Get token URI
(define-read-only (get-token-uri)
  (ok (var-get token-uri))
)

;; Get wrapped credit details
(define-read-only (get-wrapped-credit (wrap-id uint))
  (ok (map-get? wrapped-credits { wrap-id: wrap-id }))
)

;; Get retirement details
(define-read-only (get-retirement-details (wrap-id uint))
  (ok (map-get? retired-credits { wrap-id: wrap-id }))
)

;; Check if user has wrapped a credit
(define-read-only (has-user-wrap (user principal) (wrap-id uint))
  (default-to false (map-get? user-wraps { user: user, wrap-id: wrap-id }))
)

;; Check if wrapper is approved
(define-read-only (is-approved-wrapper (wrapper principal))
  (default-to false (map-get? approved-wrappers { wrapper: wrapper }))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-wrapped: (var-get total-wrapped),
    total-retired: (var-get total-retired),
    total-active: (- (var-get total-wrapped) (var-get total-retired)),
    wrap-counter: (var-get wrap-counter),
    is-paused: (var-get contract-paused)
  })
)

;; Check if contract is paused
(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; private functions

;; Validate carbon credit standard
(define-private (is-valid-standard (standard (string-ascii 10)))
  (or
    (is-eq standard standard-vcs)
    (is-eq standard standard-gold)
    (is-eq standard standard-car)
    (is-eq standard standard-acr)
  )
)
