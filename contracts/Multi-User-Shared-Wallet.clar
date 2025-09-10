(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INSUFFICIENT_BALANCE (err u101))
(define-constant ERR_INVALID_AMOUNT (err u102))
(define-constant ERR_ALREADY_APPROVED (err u103))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u104))
(define-constant ERR_PROPOSAL_EXPIRED (err u105))
(define-constant ERR_INVALID_THRESHOLD (err u106))
(define-constant ERR_NOT_MEMBER (err u107))
(define-constant ERR_ALREADY_MEMBER (err u108))

(define-constant ERR_WALLET_PAUSED (err u109))
(define-constant ERR_ALREADY_PAUSED (err u110))
(define-constant ERR_NOT_PAUSED (err u111))

(define-data-var wallet-paused bool false)
(define-data-var pause-counter uint u0)
(define-data-var unpause-counter uint u0)

(define-data-var approval-threshold uint u2)
(define-data-var proposal-counter uint u0)

(define-map wallet-members principal bool)
(define-map member-count uint uint)

(define-map proposals
  uint
  {
    proposer: principal,
    recipient: principal,
    amount: uint,
    description: (string-ascii 256),
    created-at: uint,
    executed: bool,
    expired: bool
  }
)

(define-map proposal-approvals
  {proposal-id: uint, approver: principal}
  bool
)

(define-map approval-counts uint uint)

(define-private (is-member (user principal))
  (default-to false (map-get? wallet-members user))
)

(define-private (get-member-count)
  (default-to u0 (map-get? member-count u0))
)

(define-private (increment-member-count)
  (let ((current-count (get-member-count)))
    (map-set member-count u0 (+ current-count u1))
  )
)

(define-private (decrement-member-count)
  (let ((current-count (get-member-count)))
    (if (> current-count u0)
      (map-set member-count u0 (- current-count u1))
      false
    )
  )
)

(define-private (get-approval-count (proposal-id uint))
  (default-to u0 (map-get? approval-counts proposal-id))
)

(define-private (increment-approval-count (proposal-id uint))
  (let ((current-count (get-approval-count proposal-id)))
    (map-set approval-counts proposal-id (+ current-count u1))
  )
)

(define-private (has-approved (proposal-id uint) (approver principal))
  (default-to false (map-get? proposal-approvals {proposal-id: proposal-id, approver: approver}))
)

(define-public (initialize-wallet (initial-members (list 10 principal)) (threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (and (>= threshold u1) (<= threshold (len initial-members))) ERR_INVALID_THRESHOLD)
    (var-set approval-threshold threshold)
    (map add-member-internal initial-members)
    (ok true)
  )
)

(define-private (add-member-internal (member principal))
  (begin
    (map-set wallet-members member true)
    (increment-member-count)
  )
)

(define-public (add-member (new-member principal))
  (begin
    (asserts! (is-member tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (is-member new-member)) ERR_ALREADY_MEMBER)
    (map-set wallet-members new-member true)
    (increment-member-count)
    (ok true)
  )
)

(define-public (remove-member (member principal))
  (begin
    (asserts! (is-member tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-member member) ERR_NOT_MEMBER)
    (map-delete wallet-members member)
    (decrement-member-count)
    (ok true)
  )
)

(define-public (deposit (amount uint))
  (begin
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (ok true)
  )
)

(define-public (propose-withdrawal (recipient principal) (amount uint) (description (string-ascii 256)))
  (let (
    (proposal-id (+ (var-get proposal-counter) u1))
    (current-block stacks-block-height)
  )
    (asserts! (is-member tx-sender) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= amount (stx-get-balance (as-contract tx-sender))) ERR_INSUFFICIENT_BALANCE)
    
    (map-set proposals proposal-id {
      proposer: tx-sender,
      recipient: recipient,
      amount: amount,
      description: description,
      created-at: current-block,
      executed: false,
      expired: false
    })
    
    (map-set approval-counts proposal-id u0)
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

(define-public (approve-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (current-block stacks-block-height)
    (proposal-age (- current-block (get created-at proposal)))
  )
    (asserts! (is-member tx-sender) ERR_UNAUTHORIZED)
    (asserts! (< proposal-age u144) ERR_PROPOSAL_EXPIRED)
    (asserts! (not (get executed proposal)) ERR_PROPOSAL_NOT_FOUND)
    (asserts! (not (has-approved proposal-id tx-sender)) ERR_ALREADY_APPROVED)
    
    (map-set proposal-approvals {proposal-id: proposal-id, approver: tx-sender} true)
    (increment-approval-count proposal-id)
    (ok true)
  )
)

(define-public (execute-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (current-approvals (get-approval-count proposal-id))
    (threshold (var-get approval-threshold))
    (current-block stacks-block-height)
    (proposal-age (- current-block (get created-at proposal)))
  )
    (asserts! (is-member tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get executed proposal)) ERR_PROPOSAL_NOT_FOUND)
    (asserts! (< proposal-age u144) ERR_PROPOSAL_EXPIRED)
    (asserts! (>= current-approvals threshold) ERR_UNAUTHORIZED)
    (asserts! (<= (get amount proposal) (stx-get-balance (as-contract tx-sender))) ERR_INSUFFICIENT_BALANCE)
    
    (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))
    
    (map-set proposals proposal-id (merge proposal {executed: true}))
    (ok true)
  )
)

(define-read-only (get-wallet-balance)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-proposal-approvals (proposal-id uint))
  (get-approval-count proposal-id)
)

(define-read-only (get-threshold)
  (var-get approval-threshold)
)

(define-read-only (check-member (user principal))
  (is-member user)
)

(define-read-only (get-total-members)
  (get-member-count)
)


(define-map pause-votes
  {pause-id: uint, voter: principal}
  bool
)

(define-map unpause-votes
  {unpause-id: uint, voter: principal}
  bool
)

(define-map pause-vote-counts uint uint)
(define-map unpause-vote-counts uint uint)

(define-private (get-pause-vote-count (pause-id uint))
  (default-to u0 (map-get? pause-vote-counts pause-id))
)

(define-private (get-unpause-vote-count (unpause-id uint))
  (default-to u0 (map-get? unpause-vote-counts unpause-id))
)

(define-private (has-voted-pause (pause-id uint) (voter principal))
  (default-to false (map-get? pause-votes {pause-id: pause-id, voter: voter}))
)

(define-private (has-voted-unpause (unpause-id uint) (voter principal))
  (default-to false (map-get? unpause-votes {unpause-id: unpause-id, voter: voter}))
)

(define-public (emergency-pause)
  (begin
    (asserts! (is-member tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (var-get wallet-paused)) ERR_ALREADY_PAUSED)
    (var-set wallet-paused true)
    (ok true)
  )
)

(define-public (vote-unpause)
  (let (
    (current-unpause-id (var-get unpause-counter))
    (majority-threshold (/ (+ (get-member-count) u1) u2))
  )
    (asserts! (is-member tx-sender) ERR_UNAUTHORIZED)
    (asserts! (var-get wallet-paused) ERR_NOT_PAUSED)
    (asserts! (not (has-voted-unpause current-unpause-id tx-sender)) ERR_ALREADY_APPROVED)
    
    (map-set unpause-votes {unpause-id: current-unpause-id, voter: tx-sender} true)
    (let ((new-count (+ (get-unpause-vote-count current-unpause-id) u1)))
      (map-set unpause-vote-counts current-unpause-id new-count)
      (if (>= new-count majority-threshold)
        (begin
          (var-set wallet-paused false)
          (var-set unpause-counter (+ current-unpause-id u1))
          (ok true)
        )
        (ok false)
      )
    )
  )
)

(define-read-only (is-wallet-paused)
  (var-get wallet-paused)
)

(define-read-only (get-unpause-votes)
  (get-unpause-vote-count (var-get unpause-counter))
)