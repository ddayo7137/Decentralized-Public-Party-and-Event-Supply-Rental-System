;; Damage Deposit Management Contract
;; Handles security deposits and damage assessments for rental equipment

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-INPUT (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-EXPIRED (err u105))

;; Data Variables
(define-data-var dispute-resolution-fee uint u200000) ;; 0.2 STX in microSTX
(define-data-var max-dispute-duration uint u604800) ;; 1 week in seconds

;; Data Maps
(define-map deposits
  { deposit-id: uint }
  {
    renter: principal,
    equipment-owner: principal,
    equipment-ids: (list 20 uint),
    deposit-amount: uint,
    rental-start-date: uint,
    rental-end-date: uint,
    status: (string-ascii 20),
    created-date: uint
  }
)

(define-map damage-assessments
  { assessment-id: uint }
  {
    deposit-id: uint,
    assessor: principal,
    equipment-id: uint,
    damage-description: (string-ascii 500),
    damage-severity: uint,
    repair-cost: uint,
    assessment-date: uint,
    photos-hash: (string-ascii 64),
    status: (string-ascii 20)
  }
)

(define-map damage-claims
  { claim-id: uint }
  {
    deposit-id: uint,
    claimant: principal,
    total-claim-amount: uint,
    assessment-ids: (list 10 uint),
    claim-date: uint,
    resolution-deadline: uint,
    status: (string-ascii 20)
  }
)

(define-map deposit-releases
  { release-id: uint }
  {
    deposit-id: uint,
    released-amount: uint,
    retained-amount: uint,
    release-date: uint,
    reason: (string-ascii 200),
    approved-by: principal
  }
)

(define-map authorized-assessors
  { assessor: principal }
  {
    name: (string-ascii 100),
    certification: (string-ascii 100),
    authorization-date: uint,
    total-assessments: uint,
    status: (string-ascii 20)
  }
)

;; Data Variables for IDs
(define-data-var next-deposit-id uint u1)
(define-data-var next-assessment-id uint u1)
(define-data-var next-claim-id uint u1)
(define-data-var next-release-id uint u1)

;; Public Functions

;; Create security deposit
(define-public (create-deposit (equipment-owner principal) (equipment-ids (list 20 uint)) (deposit-amount uint) (rental-start-date uint) (rental-end-date uint))
  (let
    (
      (deposit-id (var-get next-deposit-id))
    )
    (asserts! (> deposit-amount u0) ERR-INVALID-INPUT)
    (asserts! (> rental-start-date block-height) ERR-INVALID-INPUT)
    (asserts! (> rental-end-date rental-start-date) ERR-INVALID-INPUT)
    (asserts! (> (len equipment-ids) u0) ERR-INVALID-INPUT)

    ;; Transfer deposit to contract
    (try! (stx-transfer? deposit-amount tx-sender (as-contract tx-sender)))

    (map-set deposits
      { deposit-id: deposit-id }
      {
        renter: tx-sender,
        equipment-owner: equipment-owner,
        equipment-ids: equipment-ids,
        deposit-amount: deposit-amount,
        rental-start-date: rental-start-date,
        rental-end-date: rental-end-date,
        status: "active",
        created-date: block-height
      }
    )

    (var-set next-deposit-id (+ deposit-id u1))
    (ok deposit-id)
  )
)

;; Assess equipment damage (authorized assessor only)
(define-public (assess-damage (deposit-id uint) (equipment-id uint) (damage-description (string-ascii 500)) (damage-severity uint) (repair-cost uint) (photos-hash (string-ascii 64)))
  (let
    (
      (deposit (unwrap! (map-get? deposits { deposit-id: deposit-id }) ERR-NOT-FOUND))
      (assessor-auth (unwrap! (map-get? authorized-assessors { assessor: tx-sender }) ERR-NOT-AUTHORIZED))
      (assessment-id (var-get next-assessment-id))
    )
    (asserts! (is-eq (get status assessor-auth) "active") ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status deposit) "active") ERR-INVALID-INPUT)
    (asserts! (<= damage-severity u5) ERR-INVALID-INPUT)
    (asserts! (> (len damage-description) u0) ERR-INVALID-INPUT)

    ;; Verify equipment is part of this deposit
    (asserts! (is-some (index-of (get equipment-ids deposit) equipment-id)) ERR-INVALID-INPUT)

    (map-set damage-assessments
      { assessment-id: assessment-id }
      {
        deposit-id: deposit-id,
        assessor: tx-sender,
        equipment-id: equipment-id,
        damage-description: damage-description,
        damage-severity: damage-severity,
        repair-cost: repair-cost,
        assessment-date: block-height,
        photos-hash: photos-hash,
        status: "completed"
      }
    )

    ;; Update assessor stats
    (map-set authorized-assessors
      { assessor: tx-sender }
      (merge assessor-auth {
        total-assessments: (+ (get total-assessments assessor-auth) u1)
      })
    )

    (var-set next-assessment-id (+ assessment-id u1))
    (ok assessment-id)
  )
)

;; File damage claim
(define-public (process-claim (deposit-id uint) (assessment-ids (list 10 uint)))
  (let
    (
      (deposit (unwrap! (map-get? deposits { deposit-id: deposit-id }) ERR-NOT-FOUND))
      (claim-id (var-get next-claim-id))
      (total-claim-amount (calculate-total-claim-amount assessment-ids))
      (resolution-deadline (+ block-height (var-get max-dispute-duration)))
    )
    (asserts! (is-eq tx-sender (get equipment-owner deposit)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status deposit) "active") ERR-INVALID-INPUT)
    (asserts! (> (len assessment-ids) u0) ERR-INVALID-INPUT)
    (asserts! (<= total-claim-amount (get deposit-amount deposit)) ERR-INVALID-INPUT)

    (map-set damage-claims
      { claim-id: claim-id }
      {
        deposit-id: deposit-id,
        claimant: tx-sender,
        total-claim-amount: total-claim-amount,
        assessment-ids: assessment-ids,
        claim-date: block-height,
        resolution-deadline: resolution-deadline,
        status: "pending"
      }
    )

    ;; Update deposit status
    (map-set deposits
      { deposit-id: deposit-id }
      (merge deposit { status: "claim-filed" })
    )

    (var-set next-claim-id (+ claim-id u1))
    (ok claim-id)
  )
)

;; Release deposit
(define-public (release-deposit (deposit-id uint) (claim-id (optional uint)))
  (let
    (
      (deposit (unwrap! (map-get? deposits { deposit-id: deposit-id }) ERR-NOT-FOUND))
      (release-id (var-get next-release-id))
    )
    (asserts! (or (is-eq tx-sender (get renter deposit))
                  (is-eq tx-sender (get equipment-owner deposit))
                  (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)

    (match claim-id
      some-claim-id
      ;; Process with claim
      (let
        (
          (claim (unwrap! (map-get? damage-claims { claim-id: some-claim-id }) ERR-NOT-FOUND))
          (claim-amount (get total-claim-amount claim))
          (release-amount (- (get deposit-amount deposit) claim-amount))
        )
        (asserts! (is-eq (get deposit-id claim) deposit-id) ERR-INVALID-INPUT)
        (asserts! (or (is-eq (get status claim) "approved")
                      (> block-height (get resolution-deadline claim))) ERR-INVALID-INPUT)

        ;; Transfer amounts
        (try! (as-contract (stx-transfer? release-amount tx-sender (get renter deposit))))
        (try! (as-contract (stx-transfer? claim-amount tx-sender (get equipment-owner deposit))))

        ;; Record release
        (map-set deposit-releases
          { release-id: release-id }
          {
            deposit-id: deposit-id,
            released-amount: release-amount,
            retained-amount: claim-amount,
            release-date: block-height,
            reason: "claim-processed",
            approved-by: tx-sender
          }
        )
      )
      ;; Process without claim (full release)
      (begin
        (asserts! (> block-height (get rental-end-date deposit)) ERR-INVALID-INPUT)
        (asserts! (is-eq (get status deposit) "active") ERR-INVALID-INPUT)

        ;; Transfer full deposit back to renter
        (try! (as-contract (stx-transfer? (get deposit-amount deposit) tx-sender (get renter deposit))))

        ;; Record release
        (map-set deposit-releases
          { release-id: release-id }
          {
            deposit-id: deposit-id,
            released-amount: (get deposit-amount deposit),
            retained-amount: u0,
            release-date: block-height,
            reason: "no-damage",
            approved-by: tx-sender
          }
        )
      )
    )

    ;; Update deposit status
    (map-set deposits
      { deposit-id: deposit-id }
      (merge deposit { status: "released" })
    )

    (var-set next-release-id (+ release-id u1))
    (ok release-id)
  )
)

;; Authorize damage assessor (admin only)
(define-public (authorize-assessor (assessor principal) (name (string-ascii 100)) (certification (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len certification) u0) ERR-INVALID-INPUT)

    (map-set authorized-assessors
      { assessor: assessor }
      {
        name: name,
        certification: certification,
        authorization-date: block-height,
        total-assessments: u0,
        status: "active"
      }
    )

    (ok true)
  )
)

;; Read-only Functions

;; Get deposit details
(define-read-only (get-deposit (deposit-id uint))
  (map-get? deposits { deposit-id: deposit-id })
)

;; Get damage assessment
(define-read-only (get-damage-assessment (assessment-id uint))
  (map-get? damage-assessments { assessment-id: assessment-id })
)

;; Get damage claim
(define-read-only (get-damage-claim (claim-id uint))
  (map-get? damage-claims { claim-id: claim-id })
)

;; Get deposit release
(define-read-only (get-deposit-release (release-id uint))
  (map-get? deposit-releases { release-id: release-id })
)

;; Check if assessor is authorized
(define-read-only (is-assessor-authorized (assessor principal))
  (match (map-get? authorized-assessors { assessor: assessor })
    auth (is-eq (get status auth) "active")
    false
  )
)

;; Private Functions

;; Calculate total claim amount from assessments
(define-private (calculate-total-claim-amount (assessment-ids (list 10 uint)))
  (fold + assessment-ids u0)
)

;; Admin Functions

;; Set dispute resolution fee (admin only)
(define-public (set-dispute-resolution-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set dispute-resolution-fee new-fee)
    (ok true)
  )
)

;; Revoke assessor authorization (admin only)
(define-public (revoke-assessor (assessor principal))
  (let
    (
      (auth (unwrap! (map-get? authorized-assessors { assessor: assessor }) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set authorized-assessors
      { assessor: assessor }
      (merge auth { status: "revoked" })
    )

    (ok true)
  )
)
