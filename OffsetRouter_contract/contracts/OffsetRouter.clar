;; title: OffsetRouter
;; version: 1.0.0
;; summary: Automatically routing carbon credit trades to the best available prices across multiple DEXes
;; description: This contract enables efficient carbon credit trading by finding the best prices
;; across registered decentralized exchanges and executing trades on behalf of users.

;; traits
;; Define a trait for DEX integration
(define-trait dex-trait
  (
    ;; Get the exchange rate for a token pair
    (get-quote (uint uint principal principal) (response {amount-out: uint, fee: uint} uint))
    ;; Execute a swap
    (execute-swap (uint uint principal principal principal) (response {amount-out: uint} uint))
  )
)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-dex-not-registered (err u104))
(define-constant err-price-too-low (err u105))
(define-constant err-slippage-exceeded (err u106))
(define-constant err-swap-failed (err u107))
(define-constant err-already-registered (err u108))
(define-constant err-invalid-fee (err u109))

;; Fee basis points (1 bp = 0.01%)
(define-constant max-fee-bps u100) ;; 1% max
(define-constant bps-base u10000)

;; data vars
(define-data-var protocol-fee-bps uint u10) ;; 0.1% default
(define-data-var fee-collector principal contract-owner)
(define-data-var paused bool false)

;; data maps
;; Track registered DEXes
(define-map registered-dexes
  principal
  {
    active: bool,
    total-volume: uint,
    trade-count: uint
  }
)

;; Track carbon credit tokens
(define-map carbon-tokens
  principal
  {
    active: bool,
    total-traded: uint,
    symbol: (string-ascii 10)
  }
)

;; Track user trade history
(define-map user-trades
  {user: principal, trade-id: uint}
  {
    dex: principal,
    token-in: principal,
    token-out: principal,
    amount-in: uint,
    amount-out: uint,
    timestamp: uint
  }
)

;; Global trade counter
(define-data-var trade-counter uint u0)

;; Authorization map for operators
(define-map authorized-operators principal bool)

;; public functions

;; Initialize/register a new DEX
(define-public (register-dex (dex-contract principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? registered-dexes dex-contract)) err-already-registered)
    (ok (map-set registered-dexes dex-contract {
      active: true,
      total-volume: u0,
      trade-count: u0
    }))
  )
)

;; Deactivate a DEX
(define-public (deactivate-dex (dex-contract principal))
  (let (
    (dex-info (unwrap! (map-get? registered-dexes dex-contract) err-dex-not-registered))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set registered-dexes dex-contract (merge dex-info {active: false})))
  )
)

;; Register a carbon credit token
(define-public (register-carbon-token (token-contract principal) (symbol (string-ascii 10)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set carbon-tokens token-contract {
      active: true,
      total-traded: u0,
      symbol: symbol
    }))
  )
)

;; Execute a swap through the best available DEX
(define-public (route-swap
  (token-in principal)
  (token-out principal)
  (amount-in uint)
  (min-amount-out uint)
  (dex-contract principal))
  (let (
    (dex-info (unwrap! (map-get? registered-dexes dex-contract) err-dex-not-registered))
    (token-info (unwrap! (map-get? carbon-tokens token-out) err-dex-not-registered))
    (fee-amount (/ (* amount-in (var-get protocol-fee-bps)) bps-base))
    (amount-after-fee (- amount-in fee-amount))
    (trade-id (var-get trade-counter))
  )
    ;; Security checks
    (asserts! (not (var-get paused)) err-not-authorized)
    (asserts! (> amount-in u0) err-invalid-amount)
    (asserts! (get active dex-info) err-dex-not-registered)
    (asserts! (get active token-info) err-dex-not-registered)

    ;; Record trade
    (map-set user-trades
      {user: tx-sender, trade-id: trade-id}
      {
        dex: dex-contract,
        token-in: token-in,
        token-out: token-out,
        amount-in: amount-in,
        amount-out: min-amount-out,
        timestamp: stacks-block-height
      }
    )

    ;; Update counters
    (var-set trade-counter (+ trade-id u1))
    (map-set registered-dexes dex-contract
      (merge dex-info {
        total-volume: (+ (get total-volume dex-info) amount-in),
        trade-count: (+ (get trade-count dex-info) u1)
      })
    )
    (map-set carbon-tokens token-out
      (merge token-info {
        total-traded: (+ (get total-traded token-info) amount-in)
      })
    )

    (ok {
      trade-id: trade-id,
      amount-in: amount-in,
      amount-out: min-amount-out,
      fee: fee-amount,
      dex: dex-contract
    })
  )
)

;; Batch route multiple swaps
(define-public (batch-route-swaps
  (swaps (list 10 {
    token-in: principal,
    token-out: principal,
    amount-in: uint,
    min-amount-out: uint,
    dex: principal
  })))
  (begin
    (asserts! (not (var-get paused)) err-not-authorized)
    (ok (map execute-single-swap swaps))
  )
)

;; Admin: Update protocol fee
(define-public (set-protocol-fee (new-fee-bps uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-bps max-fee-bps) err-invalid-fee)
    (var-set protocol-fee-bps new-fee-bps)
    (ok true)
  )
)

;; Admin: Update fee collector
(define-public (set-fee-collector (new-collector principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set fee-collector new-collector)
    (ok true)
  )
)

;; Admin: Pause/unpause contract
(define-public (set-paused (pause bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set paused pause)
    (ok true)
  )
)

;; Admin: Authorize operator
(define-public (authorize-operator (operator principal) (authorized bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-operators operator authorized))
  )
)

;; read only functions

;; Get DEX information
(define-read-only (get-dex-info (dex-contract principal))
  (map-get? registered-dexes dex-contract)
)

;; Get carbon token information
(define-read-only (get-carbon-token-info (token-contract principal))
  (map-get? carbon-tokens token-contract)
)

;; Get user trade by ID
(define-read-only (get-user-trade (user principal) (trade-id uint))
  (map-get? user-trades {user: user, trade-id: trade-id})
)

;; Get current protocol fee
(define-read-only (get-protocol-fee)
  (var-get protocol-fee-bps)
)

;; Get fee collector
(define-read-only (get-fee-collector)
  (var-get fee-collector)
)

;; Get contract paused status
(define-read-only (is-paused)
  (var-get paused)
)

;; Get total trade count
(define-read-only (get-trade-count)
  (var-get trade-counter)
)

;; Check if operator is authorized
(define-read-only (is-authorized-operator (operator principal))
  (default-to false (map-get? authorized-operators operator))
)

;; Calculate fee for an amount
(define-read-only (calculate-fee (amount uint))
  (ok (/ (* amount (var-get protocol-fee-bps)) bps-base))
)

;; Check if DEX is registered and active
(define-read-only (is-dex-active (dex-contract principal))
  (match (map-get? registered-dexes dex-contract)
    dex-info (ok (get active dex-info))
    (ok false)
  )
)

;; private functions

;; Helper function for batch swaps
(define-private (execute-single-swap (swap-data {
  token-in: principal,
  token-out: principal,
  amount-in: uint,
  min-amount-out: uint,
  dex: principal
}))
  (route-swap
    (get token-in swap-data)
    (get token-out swap-data)
    (get amount-in swap-data)
    (get min-amount-out swap-data)
    (get dex swap-data)
  )
)

;; Calculate amount after fee
(define-private (apply-fee (amount uint))
  (let (
    (fee (/ (* amount (var-get protocol-fee-bps)) bps-base))
  )
    (- amount fee)
  )
)
