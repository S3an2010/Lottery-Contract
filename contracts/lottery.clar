;; lottery.clar
;; Optimized and robust lottery smart contract

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-lottery-not-found (err u301))
(define-constant err-lottery-ended (err u302))
(define-constant err-lottery-active (err u303))
(define-constant err-insufficient-funds (err u304))
(define-constant err-no-participants (err u305))
(define-constant err-invalid-ticket-price (err u306))
(define-constant err-invalid-duration (err u307))
(define-constant err-transfer-failed (err u308))
(define-constant err-invalid-name (err u309))
(define-constant err-invalid-lottery-id (err u310))

;; Data structures
(define-map lotteries
  { lottery-id: uint }
  {
    name: (string-ascii 100),
    ticket-price: uint,
    end-block: uint,
    total-tickets: uint,
    prize-pool: uint,
    winner: (optional principal),
    status: (string-ascii 20)
  }
)

(define-map tickets
  { lottery-id: uint, ticket-number: uint }
  { owner: principal }
)

(define-map user-tickets
  { lottery-id: uint, user: principal }
  { ticket-count: uint }
)

(define-data-var next-lottery-id uint u1)

;; Public functions
(define-public (create-lottery (name (string-ascii 100)) (ticket-price uint) (duration uint))
  (let (
    (lottery-id (var-get next-lottery-id))
    (end-block (+ block-height duration))
    (validated-name (unwrap! (some name) err-invalid-name))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> ticket-price u0) err-invalid-ticket-price)
    (asserts! (> duration u0) err-invalid-duration)
    (asserts! (> (len name) u0) err-invalid-name)
    (asserts! (< lottery-id u1000000) err-invalid-lottery-id) ;; Prevent overflow

    (map-set lotteries { lottery-id: lottery-id }
      {
        name: validated-name,
        ticket-price: ticket-price,
        end-block: end-block,
        total-tickets: u0,
        prize-pool: u0,
        winner: none,
        status: "active"
      }
    )
    (var-set next-lottery-id (+ lottery-id u1))
    (ok lottery-id)
  )
)

(define-public (buy-ticket (lottery-id uint))
  (let (
    (validated-lottery-id (unwrap! (some lottery-id) err-invalid-lottery-id))
    (lottery (unwrap! (map-get? lotteries { lottery-id: validated-lottery-id }) err-lottery-not-found))
    (current-tickets (get total-tickets lottery))
    (user-ticket-data (default-to { ticket-count: u0 } 
      (map-get? user-tickets { lottery-id: validated-lottery-id, user: tx-sender })))
    (ticket-price (get ticket-price lottery))
  )
    ;; Validate inputs
    (asserts! (< lottery-id u1000000) err-invalid-lottery-id)
    (asserts! (< current-tickets u1000000) err-no-participants) ;; Prevent overflow

    ;; Validate lottery state
    (asserts! (< block-height (get end-block lottery)) err-lottery-ended)
    (asserts! (is-eq (get status lottery) "active") err-lottery-ended)

    ;; Transfer payment
    (match (stx-transfer? ticket-price tx-sender (as-contract tx-sender))
      success (begin
        ;; Record ticket ownership
        (map-set tickets { lottery-id: validated-lottery-id, ticket-number: current-tickets }
          { owner: tx-sender }
        )
        ;; Update user ticket count
        (map-set user-tickets { lottery-id: validated-lottery-id, user: tx-sender }
          { ticket-count: (+ (get ticket-count user-ticket-data) u1) }
        )
        ;; Update lottery data
        (map-set lotteries { lottery-id: validated-lottery-id }
          (merge lottery {
            total-tickets: (+ current-tickets u1),
            prize-pool: (+ (get prize-pool lottery) ticket-price)
          })
        )
        (ok current-tickets)
      )
      error err-transfer-failed
    )
  )
)

(define-public (draw-winner (lottery-id uint) (winning-ticket uint))
  (let (
    (validated-lottery-id (unwrap! (some lottery-id) err-invalid-lottery-id))
    (lottery (unwrap! (map-get? lotteries { lottery-id: validated-lottery-id }) err-lottery-not-found))
    (ticket-data (unwrap! (map-get? tickets { lottery-id: validated-lottery-id, ticket-number: winning-ticket }) err-lottery-not-found))
    (winner-address (get owner ticket-data))
  )
    ;; Validate inputs
    (asserts! (< lottery-id u1000000) err-invalid-lottery-id)
    (asserts! (< winning-ticket u1000000) err-lottery-not-found)

    ;; Only owner can draw winner
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    ;; Lottery must have ended
    (asserts! (>= block-height (get end-block lottery)) err-lottery-active)
    ;; Must have participants
    (asserts! (> (get total-tickets lottery) u0) err-no-participants)
    ;; Winning ticket must be valid
    (asserts! (< winning-ticket (get total-tickets lottery)) err-lottery-not-found)
    ;; Lottery must still be active
    (asserts! (is-eq (get status lottery) "active") err-lottery-ended)

    ;; Update lottery with winner
    (map-set lotteries { lottery-id: validated-lottery-id }
      (merge lottery {
        winner: (some winner-address),
        status: "completed"
      })
    )
    (ok winner-address)
  )
)

(define-public (claim-prize (lottery-id uint))
  (let (
    (validated-lottery-id (unwrap! (some lottery-id) err-invalid-lottery-id))
    (lottery (unwrap! (map-get? lotteries { lottery-id: validated-lottery-id }) err-lottery-not-found))
    (winner (unwrap! (get winner lottery) err-lottery-not-found))
    (prize-amount (get prize-pool lottery))
  )
    ;; Validate input
    (asserts! (< lottery-id u1000000) err-invalid-lottery-id)

    ;; Only winner can claim
    (asserts! (is-eq tx-sender winner) err-owner-only)
    ;; Lottery must be completed
    (asserts! (is-eq (get status lottery) "completed") err-lottery-active)

    ;; Transfer prize to winner
    (match (as-contract (stx-transfer? prize-amount tx-sender winner))
      success (begin
        ;; Mark as claimed
        (map-set lotteries { lottery-id: validated-lottery-id }
          (merge lottery { status: "claimed" })
        )
        (ok prize-amount)
      )
      error err-transfer-failed
    )
  )
)

;; Read-only functions
(define-read-only (get-lottery (lottery-id uint))
  (map-get? lotteries { lottery-id: lottery-id })
)

(define-read-only (get-ticket-owner (lottery-id uint) (ticket-number uint))
  (map-get? tickets { lottery-id: lottery-id, ticket-number: ticket-number })
)

(define-read-only (get-user-tickets (lottery-id uint) (user principal))
  (map-get? user-tickets { lottery-id: lottery-id, user: user })
)

(define-read-only (get-next-lottery-id)
  (var-get next-lottery-id)
)

(define-read-only (is-lottery-ended (lottery-id uint))
  (match (map-get? lotteries { lottery-id: lottery-id })
    lottery (>= block-height (get end-block lottery))
    false
  )
)

(define-read-only (get-lottery-status (lottery-id uint))
  (match (map-get? lotteries { lottery-id: lottery-id })
    lottery (get status lottery)
    "not-found"
  )
)