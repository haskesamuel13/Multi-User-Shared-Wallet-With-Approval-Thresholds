(define-constant ERR_NOT_MEMBER (err u200))
(define-constant ERR_CANNOT_DELEGATE_SELF (err u201))
(define-constant ERR_DELEGATE_NOT_MEMBER (err u202))
(define-constant ERR_NO_ACTIVE_DELEGATION (err u203))
(define-constant ERR_INVALID_EXPIRY (err u204))

(define-map delegations
    principal
    {
        delegate: principal,
        expires-at: uint,
        active: bool
    }
)

(define-map delegation-history
    uint
    {
        delegator: principal,
        delegate: principal,
        activated-at: uint,
        revoked-at: (optional uint)
    }
)

(define-data-var delegation-counter uint u0)

(define-public (delegate-approval (delegate principal) (expires-at uint))
    (let (
        (delegator tx-sender)
        (current-block stacks-block-height)
        (delegation-id (+ (var-get delegation-counter) u1))
    )
        (asserts! (not (is-eq delegator delegate)) ERR_CANNOT_DELEGATE_SELF)
        (asserts! (> expires-at current-block) ERR_INVALID_EXPIRY)
        (map-set delegations delegator {
            delegate: delegate,
            expires-at: expires-at,
            active: true
        })
        (map-set delegation-history delegation-id {
            delegator: delegator,
            delegate: delegate,
            activated-at: current-block,
            revoked-at: none
        })
        (var-set delegation-counter delegation-id)
        (ok delegation-id)
    )
)

(define-public (revoke-delegation)
    (let (
        (delegator tx-sender)
        (current-delegation (unwrap! (map-get? delegations delegator) ERR_NO_ACTIVE_DELEGATION))
        (current-block stacks-block-height)
    )
        (map-delete delegations delegator)
        (ok true)
    )
)

(define-read-only (get-delegation (member principal))
    (map-get? delegations member)
)

(define-read-only (is-valid-delegator (delegate principal) (original-member principal))
    (match (map-get? delegations original-member)
        delegation-data
            (and
                (is-eq (get delegate delegation-data) delegate)
                (get active delegation-data)
                (< stacks-block-height (get expires-at delegation-data))
            )
        false
    )
)

(define-read-only (get-delegation-history (delegation-id uint))
    (map-get? delegation-history delegation-id)
)

(define-read-only (get-total-delegations)
    (var-get delegation-counter)
)
