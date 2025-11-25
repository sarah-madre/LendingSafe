;; title: LendingSafe
;; version: 1.0.0
;; summary: Community pool protecting lenders and borrowers in decentralized lending markets
;; description: This contract creates a protection pool where users contribute funds to cover
;; losses from smart contract vulnerabilities and liquidation failures in lending protocols.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-claim-not-found (err u103))
(define-constant err-claim-already-processed (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-pool-locked (err u106))
(define-constant err-already-member (err u107))
(define-constant err-not-member (err u108))

;; Minimum contribution to join the pool (1 STX)
(define-constant min-contribution u1000000)

;; data vars
(define-data-var total-pool-balance uint u0)
(define-data-var total-claims-paid uint u0)
(define-data-var claim-counter uint u0)
(define-data-var pool-locked bool false)

;; data maps
;; Track member contributions
(define-map member-contributions
    principal
    {
        amount: uint,
        joined-at: uint,
        total-claims-received: uint
    }
)

;; Track protection claims
(define-map claims
    uint
    {
        claimant: principal,
        amount: uint,
        reason: (string-ascii 256),
        status: (string-ascii 20),
        submitted-at: uint,
        processed-at: (optional uint)
    }
)

;; Track pool validators (trusted parties who can approve claims)
(define-map validators principal bool)

;; public functions

;; Initialize the contract with the deployer as the first validator
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set validators contract-owner true))
    )
)

;; Join the protection pool by contributing STX
(define-public (join-pool (amount uint))
    (let
        (
            (current-contribution (get-member-contribution tx-sender))
        )
        (asserts! (not (var-get pool-locked)) err-pool-locked)
        (asserts! (>= amount min-contribution) err-invalid-amount)

        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update member contribution
        (if (is-none current-contribution)
            (map-set member-contributions tx-sender {
                amount: amount,
                joined-at: stacks-block-height,
                total-claims-received: u0
            })
            (map-set member-contributions tx-sender {
                amount: (+ (get amount (unwrap-panic current-contribution)) amount),
                joined-at: (get joined-at (unwrap-panic current-contribution)),
                total-claims-received: (get total-claims-received (unwrap-panic current-contribution))
            })
        )

        ;; Update total pool balance
        (var-set total-pool-balance (+ (var-get total-pool-balance) amount))

        (ok true)
    )
)

;; Submit a claim for protection
(define-public (submit-claim (amount uint) (reason (string-ascii 256)))
    (let
        (
            (claim-id (+ (var-get claim-counter) u1))
            (member-data (get-member-contribution tx-sender))
        )
        (asserts! (is-some member-data) err-not-member)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount (var-get total-pool-balance)) err-insufficient-balance)

        ;; Create claim
        (map-set claims claim-id {
            claimant: tx-sender,
            amount: amount,
            reason: reason,
            status: "pending",
            submitted-at: stacks-block-height,
            processed-at: none
        })

        (var-set claim-counter claim-id)

        (ok claim-id)
    )
)

;; Approve and process a claim (validator only)
(define-public (approve-claim (claim-id uint))
    (let
        (
            (claim (unwrap! (map-get? claims claim-id) err-claim-not-found))
            (claimant (get claimant claim))
            (amount (get amount claim))
            (member-data (unwrap! (get-member-contribution claimant) err-not-member))
        )
        (asserts! (is-validator tx-sender) err-unauthorized)
        (asserts! (is-eq (get status claim) "pending") err-claim-already-processed)
        (asserts! (<= amount (var-get total-pool-balance)) err-insufficient-balance)

        ;; Transfer funds to claimant
        (try! (as-contract (stx-transfer? amount tx-sender claimant)))

        ;; Update claim status
        (map-set claims claim-id (merge claim {
            status: "approved",
            processed-at: (some stacks-block-height)
        }))

        ;; Update member data
        (map-set member-contributions claimant (merge member-data {
            total-claims-received: (+ (get total-claims-received member-data) amount)
        }))

        ;; Update pool balance and total claims paid
        (var-set total-pool-balance (- (var-get total-pool-balance) amount))
        (var-set total-claims-paid (+ (var-get total-claims-paid) amount))

        (ok true)
    )
)

;; Reject a claim (validator only)
(define-public (reject-claim (claim-id uint))
    (let
        (
            (claim (unwrap! (map-get? claims claim-id) err-claim-not-found))
        )
        (asserts! (is-validator tx-sender) err-unauthorized)
        (asserts! (is-eq (get status claim) "pending") err-claim-already-processed)

        ;; Update claim status
        (map-set claims claim-id (merge claim {
            status: "rejected",
            processed-at: (some stacks-block-height)
        }))

        (ok true)
    )
)

;; Add a validator (owner only)
(define-public (add-validator (validator principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set validators validator true))
    )
)

;; Remove a validator (owner only)
(define-public (remove-validator (validator principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete validators validator))
    )
)

;; Lock/unlock the pool (owner only)
(define-public (set-pool-locked (locked bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set pool-locked locked))
    )
)

;; Withdraw contribution (when pool is not locked)
(define-public (withdraw (amount uint))
    (let
        (
            (member-data (unwrap! (get-member-contribution tx-sender) err-not-member))
            (member-amount (get amount member-data))
        )
        (asserts! (not (var-get pool-locked)) err-pool-locked)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount member-amount) err-insufficient-balance)
        (asserts! (<= amount (var-get total-pool-balance)) err-insufficient-balance)

        ;; Transfer STX back to member
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))

        ;; Update member contribution
        (map-set member-contributions tx-sender (merge member-data {
            amount: (- member-amount amount)
        }))

        ;; Update total pool balance
        (var-set total-pool-balance (- (var-get total-pool-balance) amount))

        (ok true)
    )
)

;; read only functions

;; Get member contribution details
(define-read-only (get-member-contribution (member principal))
    (map-get? member-contributions member)
)

;; Get claim details
(define-read-only (get-claim (claim-id uint))
    (map-get? claims claim-id)
)

;; Get total pool balance
(define-read-only (get-pool-balance)
    (ok (var-get total-pool-balance))
)

;; Get total claims paid
(define-read-only (get-total-claims-paid)
    (ok (var-get total-claims-paid))
)

;; Get claim counter
(define-read-only (get-claim-counter)
    (ok (var-get claim-counter))
)

;; Check if address is a validator
(define-read-only (is-validator (address principal))
    (default-to false (map-get? validators address))
)

;; Check if pool is locked
(define-read-only (is-pool-locked)
    (ok (var-get pool-locked))
)

;; Get pool statistics
(define-read-only (get-pool-stats)
    (ok {
        total-balance: (var-get total-pool-balance),
        total-claims-paid: (var-get total-claims-paid),
        total-claims: (var-get claim-counter),
        is-locked: (var-get pool-locked)
    })
)
