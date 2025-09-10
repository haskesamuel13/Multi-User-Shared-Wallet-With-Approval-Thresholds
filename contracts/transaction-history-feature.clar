(define-data-var transaction-counter uint u0)

(define-map transaction-history
    uint
    {
        proposal-id: uint,
        executor: principal,
        recipient: principal,
        amount: uint,
        description: (string-ascii 256),
        executed-at: uint,
        executed-by-member-count: uint,
    }
)

(define-map monthly-spending
    {
        year: uint,
        month: uint,
    }
    uint
)

(define-private (get-month-from-block (height uint))
    (/ height u4320)
)

(define-private (get-year-from-block (height uint))
    (/ height u52560)
)

(define-private (record-transaction
        (proposal-id uint)
        (recipient principal)
        (amount uint)
        (description (string-ascii 256))
    )
    (let (
            (transaction-id (+ (var-get transaction-counter) u1))
            (current-block stacks-block-height)
            (current-month (get-month-from-block current-block))
            (current-year (get-year-from-block current-block))
            (monthly-key {
                year: current-year,
                month: current-month,
            })
            (current-monthly-spending (default-to u0 (map-get? monthly-spending monthly-key)))
        )
        (map-set transaction-history transaction-id {
            proposal-id: proposal-id,
            executor: tx-sender,
            recipient: recipient,
            amount: amount,
            description: description,
            executed-at: current-block,
            executed-by-member-count: u0,
        })
        (map-set monthly-spending monthly-key (+ current-monthly-spending amount))
        (var-set transaction-counter transaction-id)
        transaction-id
    )
)

(define-read-only (get-transaction (transaction-id uint))
    (map-get? transaction-history transaction-id)
)

(define-read-only (get-total-transactions)
    (var-get transaction-counter)
)

(define-read-only (get-monthly-spending
        (year uint)
        (month uint)
    )
    (default-to u0
        (map-get? monthly-spending {
            year: year,
            month: month,
        })
    )
)

(define-read-only (get-current-month-spending)
    (let (
            (current-block stacks-block-height)
            (current-month (get-month-from-block current-block))
            (current-year (get-year-from-block current-block))
        )
        (get-monthly-spending current-year current-month)
    )
)
