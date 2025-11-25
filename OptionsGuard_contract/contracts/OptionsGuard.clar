;; title: OptionsGuard
;; version: 1.0.0
;; summary: Mutual insurance for decentralized options platform users
;; description: Provides coverage for smart contract failures in option creation, execution, and settlement

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_INSUFFICIENT_POOL (err u102))
(define-constant ERR_CLAIM_NOT_FOUND (err u103))
(define-constant ERR_CLAIM_ALREADY_PROCESSED (err u104))
(define-constant ERR_INVALID_CLAIM_TYPE (err u105))
(define-constant ERR_NOT_INSURED (err u106))
(define-constant ERR_COVERAGE_EXPIRED (err u107))
(define-constant ERR_ALREADY_VOTED (err u108))
(define-constant ERR_VOTING_ENDED (err u109))
(define-constant ERR_INVALID_COVERAGE_AMOUNT (err u110))

;; Claim types
(define-constant CLAIM_TYPE_CREATION u1)
(define-constant CLAIM_TYPE_EXECUTION u2)
(define-constant CLAIM_TYPE_SETTLEMENT u3)

;; Claim status
(define-constant STATUS_PENDING u1)
(define-constant STATUS_APPROVED u2)
(define-constant STATUS_REJECTED u3)
(define-constant STATUS_PAID u4)

;; Coverage duration in blocks (approximately 30 days)
(define-constant COVERAGE_DURATION u4320)

;; Minimum votes required for claim approval (60%)
(define-constant APPROVAL_THRESHOLD u60)

;; Data Variables
(define-data-var total-pool-balance uint u0)
(define-data-var claim-counter uint u0)
(define-data-var minimum-premium uint u1000000) ;; 1 STX in microSTX
(define-data-var maximum-coverage uint u100000000) ;; 100 STX in microSTX

;; Data Maps

;; Track insurance coverage for each user
(define-map insurance-coverage
    principal
    {
        coverage-amount: uint,
        premium-paid: uint,
        start-block: uint,
        end-block: uint,
        active: bool
    }
)

;; Track claims submitted by users
(define-map claims
    uint
    {
        claimant: principal,
        claim-type: uint,
        amount: uint,
        description: (string-ascii 256),
        submission-block: uint,
        status: uint,
        votes-for: uint,
        votes-against: uint,
        total-voters: uint
    }
)

;; Track votes on claims
(define-map claim-votes
    {claim-id: uint, voter: principal}
    {vote: bool, voted-at: uint}
)

;; Track contribution history
(define-map contribution-history
    {contributor: principal, timestamp: uint}
    uint
)

;; Pool statistics
(define-map pool-stats
    uint ;; block height
    {
        total-contributions: uint,
        total-payouts: uint,
        active-policies: uint
    }
)

;; Public Functions

;; Purchase insurance coverage
(define-public (purchase-coverage (coverage-amount uint))
    (let
        (
            (caller tx-sender)
            (premium (calculate-premium coverage-amount))
            (current-block stacks-block-height)
        )
        ;; Validate coverage amount
        (asserts! (and (> coverage-amount u0) (<= coverage-amount (var-get maximum-coverage))) ERR_INVALID_COVERAGE_AMOUNT)
        (asserts! (>= premium (var-get minimum-premium)) ERR_INVALID_AMOUNT)

        ;; Transfer premium to contract
        (try! (stx-transfer? premium caller (as-contract tx-sender)))

        ;; Update pool balance
        (var-set total-pool-balance (+ (var-get total-pool-balance) premium))

        ;; Create insurance coverage record
        (map-set insurance-coverage caller
            {
                coverage-amount: coverage-amount,
                premium-paid: premium,
                start-block: current-block,
                end-block: (+ current-block COVERAGE_DURATION),
                active: true
            }
        )

        ;; Record contribution
        (map-set contribution-history
            {contributor: caller, timestamp: current-block}
            premium
        )

        (ok true)
    )
)

;; Submit a claim for smart contract failure
(define-public (submit-claim (claim-type uint) (amount uint) (description (string-ascii 256)))
    (let
        (
            (caller tx-sender)
            (coverage (unwrap! (map-get? insurance-coverage caller) ERR_NOT_INSURED))
            (current-block stacks-block-height)
            (new-claim-id (+ (var-get claim-counter) u1))
        )
        ;; Validate claim type
        (asserts! (or (is-eq claim-type CLAIM_TYPE_CREATION)
                     (or (is-eq claim-type CLAIM_TYPE_EXECUTION)
                         (is-eq claim-type CLAIM_TYPE_SETTLEMENT)))
                 ERR_INVALID_CLAIM_TYPE)

        ;; Check if coverage is active and valid
        (asserts! (get active coverage) ERR_NOT_INSURED)
        (asserts! (<= current-block (get end-block coverage)) ERR_COVERAGE_EXPIRED)

        ;; Validate claim amount
        (asserts! (and (> amount u0) (<= amount (get coverage-amount coverage))) ERR_INVALID_AMOUNT)

        ;; Create claim record
        (map-set claims new-claim-id
            {
                claimant: caller,
                claim-type: claim-type,
                amount: amount,
                description: description,
                submission-block: current-block,
                status: STATUS_PENDING,
                votes-for: u0,
                votes-against: u0,
                total-voters: u0
            }
        )

        ;; Increment claim counter
        (var-set claim-counter new-claim-id)

        (ok new-claim-id)
    )
)

;; Vote on a claim (community governance)
(define-public (vote-on-claim (claim-id uint) (approve bool))
    (let
        (
            (caller tx-sender)
            (claim (unwrap! (map-get? claims claim-id) ERR_CLAIM_NOT_FOUND))
            (coverage (unwrap! (map-get? insurance-coverage caller) ERR_NOT_INSURED))
        )
        ;; Check if caller has active coverage (voting power)
        (asserts! (get active coverage) ERR_NOT_INSURED)

        ;; Check if claim is still pending
        (asserts! (is-eq (get status claim) STATUS_PENDING) ERR_VOTING_ENDED)

        ;; Check if caller hasn't voted yet
        (asserts! (is-none (map-get? claim-votes {claim-id: claim-id, voter: caller})) ERR_ALREADY_VOTED)

        ;; Record vote
        (map-set claim-votes
            {claim-id: claim-id, voter: caller}
            {vote: approve, voted-at: stacks-block-height}
        )

        ;; Update claim votes
        (map-set claims claim-id
            (merge claim
                {
                    votes-for: (if approve (+ (get votes-for claim) u1) (get votes-for claim)),
                    votes-against: (if approve (get votes-against claim) (+ (get votes-against claim) u1)),
                    total-voters: (+ (get total-voters claim) u1)
                }
            )
        )

        (ok true)
    )
)

;; Process a claim after voting period
(define-public (process-claim (claim-id uint))
    (let
        (
            (claim (unwrap! (map-get? claims claim-id) ERR_CLAIM_NOT_FOUND))
            (approval-percentage (if (> (get total-voters claim) u0)
                                    (/ (* (get votes-for claim) u100) (get total-voters claim))
                                    u0))
        )
        ;; Check if claim is still pending
        (asserts! (is-eq (get status claim) STATUS_PENDING) ERR_CLAIM_ALREADY_PROCESSED)

        ;; Require minimum 5 voters
        (asserts! (>= (get total-voters claim) u5) ERR_VOTING_ENDED)

        ;; Determine if claim is approved
        (if (>= approval-percentage APPROVAL_THRESHOLD)
            ;; Approve and pay claim
            (begin
                (try! (pay-claim claim-id))
                (map-set claims claim-id (merge claim {status: STATUS_APPROVED}))
                (ok true)
            )
            ;; Reject claim
            (begin
                (map-set claims claim-id (merge claim {status: STATUS_REJECTED}))
                (ok false)
            )
        )
    )
)

;; Admin function to adjust minimum premium
(define-public (set-minimum-premium (new-minimum uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set minimum-premium new-minimum)
        (ok true)
    )
)

;; Admin function to adjust maximum coverage
(define-public (set-maximum-coverage (new-maximum uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set maximum-coverage new-maximum)
        (ok true)
    )
)

;; Private Functions

;; Calculate premium based on coverage amount (2% of coverage)
(define-private (calculate-premium (coverage-amount uint))
    (/ (* coverage-amount u2) u100)
)

;; Pay out an approved claim
(define-private (pay-claim (claim-id uint))
    (let
        (
            (claim (unwrap! (map-get? claims claim-id) ERR_CLAIM_NOT_FOUND))
            (claimant (get claimant claim))
            (amount (get amount claim))
            (current-pool (var-get total-pool-balance))
        )
        ;; Check if pool has sufficient funds
        (asserts! (>= current-pool amount) ERR_INSUFFICIENT_POOL)

        ;; Transfer funds to claimant
        (try! (as-contract (stx-transfer? amount tx-sender claimant)))

        ;; Update pool balance
        (var-set total-pool-balance (- current-pool amount))

        ;; Update claim status to paid
        (map-set claims claim-id (merge claim {status: STATUS_PAID}))

        (ok true)
    )
)

;; Read-only Functions

;; Get insurance coverage for a user
(define-read-only (get-coverage (user principal))
    (map-get? insurance-coverage user)
)

;; Get claim details
(define-read-only (get-claim (claim-id uint))
    (map-get? claims claim-id)
)

;; Get total pool balance
(define-read-only (get-pool-balance)
    (ok (var-get total-pool-balance))
)

;; Get claim counter
(define-read-only (get-total-claims)
    (ok (var-get claim-counter))
)

;; Check if coverage is active for a user
(define-read-only (is-covered (user principal))
    (match (map-get? insurance-coverage user)
        coverage (ok (and (get active coverage) (<= stacks-block-height (get end-block coverage))))
        (ok false)
    )
)

;; Get vote on a claim by a voter
(define-read-only (get-vote (claim-id uint) (voter principal))
    (map-get? claim-votes {claim-id: claim-id, voter: voter})
)

;; Get contribution history
(define-read-only (get-contribution (contributor principal) (timestamp uint))
    (map-get? contribution-history {contributor: contributor, timestamp: timestamp})
)

;; Calculate coverage status
(define-read-only (get-coverage-status (user principal))
    (match (map-get? insurance-coverage user)
        coverage
        (ok {
            is-active: (and (get active coverage) (<= stacks-block-height (get end-block coverage))),
            blocks-remaining: (if (<= stacks-block-height (get end-block coverage))
                                 (- (get end-block coverage) stacks-block-height)
                                 u0),
            coverage-amount: (get coverage-amount coverage)
        })
        (ok {is-active: false, blocks-remaining: u0, coverage-amount: u0})
    )
)

;; Get minimum premium required
(define-read-only (get-minimum-premium)
    (ok (var-get minimum-premium))
)

;; Get maximum coverage allowed
(define-read-only (get-maximum-coverage)
    (ok (var-get maximum-coverage))
)
