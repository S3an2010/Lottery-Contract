;; lottery.clar
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-lottery-not-found (err u301))
(define-constant err-lottery-ended (err u302))
(define-constant err-lottery-active (err u303))
(define-constant err-insufficient-funds (err u304))
(define-constant err-no-participants (err u305))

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

(define-public (create-lottery (name (string-ascii 100)) (ticket-price uint) (duration uint))
  (let (
    (lottery-id (var-get next-lottery-id))
    (end-block (+ stacks-block-height duration))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set lotteries { lottery-id: lottery-id }
      {
        name: name,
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
    (lottery (unwrap! (map-get? lotteries { lottery-id: lottery-id }) err-lottery-not-found))
    (current-tickets (get total-tickets lottery))
    (user-ticket-data (default-to { ticket-count: u0 } 
      (map-get? user-tickets { lottery-id: lottery-id, user: tx-sender })))
  )
    (asserts! (< stacks-block-height (get end-block lottery)) err-lottery-ended)
    (asserts! (is-eq (get status lottery) "active") err-lottery-ended)

    (try! (stx-transfer? (get ticket-price lottery) tx-sender (as-contract tx-sender)))

    (map-set tickets { lottery-id: lottery-id, ticket-number: current-tickets }
      { owner: tx-sender }
    )

    (map-set user-tickets { lottery-id: lottery-id, user: tx-sender }
      { ticket-count: (+ (get ticket-count user-ticket-data) u1) }
    )

    (map-set lotteries { lottery-id: lottery-id }
      (merge lottery {
        total-tickets: (+ current-tickets u1),
        prize-pool: (+ (get prize-pool lottery) (get ticket-price lottery))
      })
    )

    (ok current-tickets)
  )
)

(define-public (draw-winner (lottery-id uint) (winning-ticket uint))
  (let (
    (lottery (unwrap! (map-get? lotteries { lottery-id: lottery-id }) err-lottery-not-found))
    (ticket-data (unwrap! (map-get? tickets { lottery-id: lottery-id, ticket-number: winning-ticket }) err-lottery-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= stacks-block-height (get end-block lottery)) err-lottery-active)
    (asserts! (> (get total-tickets lottery) u0) err-no-participants)
    (asserts! (< winning-ticket (get total-tickets lottery)) err-lottery-not-found)

    (map-set lotteries { lottery-id: lottery-id }
      (merge lottery {
        winner: (some (get owner ticket-data)),
        status: "completed"
      })
    )

    (ok (get owner ticket-data))
  )
)

(define-read-only (get-lottery (lottery-id uint))
  (map-get? lotteries { lottery-id: lottery-id })
)

(define-read-only (get-ticket-owner (lottery-id uint) (ticket-number uint))
  (map-get? tickets { lottery-id: lottery-id, ticket-number: ticket-number })
)

(define-read-only (get-user-tickets (lottery-id uint) (user principal))
  (map-get? user-tickets { lottery-id: lottery-id, user: user })
)