(define-constant ERR_NOT_AUTHORIZED (err u300))
(define-constant ERR_AMOUNT_EXCEEDS_LIMIT (err u301))
(define-constant ERR_INVALID_LIMIT (err u302))

(define-map member-spending-limits
    principal
    uint
)

(define-map limit-history
    uint
    {
        member: principal,
        previous-limit: uint,
        new-limit: uint,
        updated-at: uint
    }
)

(define-data-var limit-update-counter uint u0)

(define-public (set-spending-limit (limit uint))
    (let (
        (member tx-sender)
        (current-limit (default-to u0 (map-get? member-spending-limits member)))
        (update-id (+ (var-get limit-update-counter) u1))
        (current-block stacks-block-height)
    )
        (map-set member-spending-limits member limit)
        (map-set limit-history update-id {
            member: member,
            previous-limit: current-limit,
            new-limit: limit,
            updated-at: current-block
        })
        (var-set limit-update-counter update-id)
        (ok limit)
    )
)

(define-public (remove-spending-limit)
    (let (
        (member tx-sender)
    )
        (map-delete member-spending-limits member)
        (ok true)
    )
)

(define-read-only (get-spending-limit (member principal))
    (map-get? member-spending-limits member)
)

(define-read-only (can-approve-amount (member principal) (amount uint))
    (match (map-get? member-spending-limits member)
        limit-value (<= amount limit-value)
        true
    )
)

(define-read-only (get-limit-history (update-id uint))
    (map-get? limit-history update-id)
)

(define-read-only (get-total-limit-updates)
    (var-get limit-update-counter)
)

(define-public (validate-approval (approver principal) (proposal-amount uint))
    (begin
        (asserts! (can-approve-amount approver proposal-amount) ERR_AMOUNT_EXCEEDS_LIMIT)
        (ok true)
    )
)
