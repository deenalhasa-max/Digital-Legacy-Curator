;; Legacy Planner Contract
;; Inheritance workflows, memorial creation, privacy protection, archive maintenance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-input (err u204))
(define-constant err-not-ready (err u205))

;; Data Variables
(define-data-var legacy-id-nonce uint u0)
(define-data-var memorial-id-nonce uint u0)

;; Privacy Levels
(define-constant PRIVACY-PUBLIC u1)
(define-constant PRIVACY-FAMILY u2)
(define-constant PRIVACY-PRIVATE u3)
(define-constant PRIVACY-RESTRICTED u4)

;; Legacy Status
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-TRIGGERED u2)
(define-constant STATUS-COMPLETED u3)
(define-constant STATUS-CANCELLED u4)

;; Data Maps
(define-map legacy-plans
  { legacy-id: uint }
  {
    owner: principal,
    plan-name: (string-ascii 100),
    trigger-condition: uint,
    trigger-block: uint,
    status: uint,
    privacy-level: uint,
    created-at: uint,
    updated-at: uint,
    is-active: bool
  }
)

(define-map beneficiaries
  { legacy-id: uint, beneficiary: principal }
  {
    allocation-percentage: uint,
    access-granted: bool,
    notified: bool,
    added-at: uint
  }
)

(define-map memorials
  { memorial-id: uint }
  {
    subject: principal,
    creator: principal,
    title: (string-ascii 200),
    description: (string-ascii 1000),
    privacy-level: uint,
    created-at: uint,
    tribute-count: uint,
    is-active: bool
  }
)

(define-map memorial-tributes
  { memorial-id: uint, tribute-id: uint }
  {
    author: principal,
    message: (string-ascii 500),
    created-at: uint
  }
)

(define-map archive-entries
  { legacy-id: uint, entry-id: uint }
  {
    content-hash: (string-ascii 64),
    description: (string-ascii 200),
    archived-at: uint,
    archived-by: principal
  }
)

(define-map user-legacy-count
  { owner: principal }
  { count: uint }
)

;; Read-only functions
(define-read-only (get-legacy-plan (legacy-id uint))
  (map-get? legacy-plans { legacy-id: legacy-id })
)

(define-read-only (get-beneficiary-info (legacy-id uint) (beneficiary principal))
  (map-get? beneficiaries { legacy-id: legacy-id, beneficiary: beneficiary })
)

(define-read-only (get-memorial (memorial-id uint))
  (map-get? memorials { memorial-id: memorial-id })
)

(define-read-only (get-memorial-tribute (memorial-id uint) (tribute-id uint))
  (map-get? memorial-tributes { memorial-id: memorial-id, tribute-id: tribute-id })
)

(define-read-only (get-archive-entry (legacy-id uint) (entry-id uint))
  (map-get? archive-entries { legacy-id: legacy-id, entry-id: entry-id })
)

(define-read-only (get-user-legacy-count (user principal))
  (default-to { count: u0 }
    (map-get? user-legacy-count { owner: user }))
)

(define-read-only (get-current-legacy-id)
  (var-get legacy-id-nonce)
)

(define-read-only (get-current-memorial-id)
  (var-get memorial-id-nonce)
)

;; Private functions
(define-private (is-legacy-owner (legacy-id uint) (caller principal))
  (match (map-get? legacy-plans { legacy-id: legacy-id })
    plan (is-eq (get owner plan) caller)
    false
  )
)

(define-private (is-memorial-creator (memorial-id uint) (caller principal))
  (match (map-get? memorials { memorial-id: memorial-id })
    memorial (is-eq (get creator memorial) caller)
    false
  )
)

(define-private (increment-user-legacy-count (user principal))
  (let ((current-count (get count (get-user-legacy-count user))))
    (map-set user-legacy-count
      { owner: user }
      { count: (+ current-count u1) }
    )
  )
)

;; Public functions
(define-public (create-legacy-plan
  (plan-name (string-ascii 100))
  (trigger-condition uint)
  (trigger-block uint)
  (privacy-level uint)
)
  (let
    (
      (new-legacy-id (+ (var-get legacy-id-nonce) u1))
    )
    (asserts! (> (len plan-name) u0) err-invalid-input)
    (asserts! (<= privacy-level u4) err-invalid-input)
    (asserts! (> trigger-block stacks-block-height) err-invalid-input)
    
    (map-set legacy-plans
      { legacy-id: new-legacy-id }
      {
        owner: tx-sender,
        plan-name: plan-name,
        trigger-condition: trigger-condition,
        trigger-block: trigger-block,
        status: STATUS-ACTIVE,
        privacy-level: privacy-level,
        created-at: stacks-block-height,
        updated-at: stacks-block-height,
        is-active: true
      }
    )
    
    (var-set legacy-id-nonce new-legacy-id)
    (increment-user-legacy-count tx-sender)
    (ok new-legacy-id)
  )
)

(define-public (add-beneficiary
  (legacy-id uint)
  (beneficiary principal)
  (allocation-percentage uint)
)
  (begin
    (asserts! (is-legacy-owner legacy-id tx-sender) err-unauthorized)
    (asserts! (<= allocation-percentage u100) err-invalid-input)
    (asserts! (is-none (map-get? beneficiaries { legacy-id: legacy-id, beneficiary: beneficiary })) err-already-exists)
    
    (map-set beneficiaries
      { legacy-id: legacy-id, beneficiary: beneficiary }
      {
        allocation-percentage: allocation-percentage,
        access-granted: false,
        notified: false,
        added-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (update-beneficiary-allocation
  (legacy-id uint)
  (beneficiary principal)
  (new-allocation uint)
)
  (let
    (
      (beneficiary-info (unwrap! (map-get? beneficiaries { legacy-id: legacy-id, beneficiary: beneficiary }) err-not-found))
    )
    (asserts! (is-legacy-owner legacy-id tx-sender) err-unauthorized)
    (asserts! (<= new-allocation u100) err-invalid-input)
    
    (map-set beneficiaries
      { legacy-id: legacy-id, beneficiary: beneficiary }
      (merge beneficiary-info { allocation-percentage: new-allocation })
    )
    (ok true)
  )
)

(define-public (grant-beneficiary-access (legacy-id uint) (beneficiary principal))
  (let
    (
      (plan (unwrap! (map-get? legacy-plans { legacy-id: legacy-id }) err-not-found))
      (beneficiary-info (unwrap! (map-get? beneficiaries { legacy-id: legacy-id, beneficiary: beneficiary }) err-not-found))
    )
    (asserts! (is-legacy-owner legacy-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status plan) STATUS-TRIGGERED) err-not-ready)
    
    (map-set beneficiaries
      { legacy-id: legacy-id, beneficiary: beneficiary }
      (merge beneficiary-info { access-granted: true, notified: true })
    )
    (ok true)
  )
)

(define-public (trigger-legacy-plan (legacy-id uint))
  (let
    (
      (plan (unwrap! (map-get? legacy-plans { legacy-id: legacy-id }) err-not-found))
    )
    (asserts! (is-legacy-owner legacy-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status plan) STATUS-ACTIVE) err-invalid-input)
    (asserts! (>= stacks-block-height (get trigger-block plan)) err-not-ready)
    
    (map-set legacy-plans
      { legacy-id: legacy-id }
      (merge plan {
        status: STATUS-TRIGGERED,
        updated-at: stacks-block-height
      })
    )
    (ok true)
  )
)

(define-public (complete-legacy-plan (legacy-id uint))
  (let
    (
      (plan (unwrap! (map-get? legacy-plans { legacy-id: legacy-id }) err-not-found))
    )
    (asserts! (is-legacy-owner legacy-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status plan) STATUS-TRIGGERED) err-invalid-input)
    
    (map-set legacy-plans
      { legacy-id: legacy-id }
      (merge plan {
        status: STATUS-COMPLETED,
        updated-at: stacks-block-height
      })
    )
    (ok true)
  )
)

(define-public (create-memorial
  (subject principal)
  (title (string-ascii 200))
  (description (string-ascii 1000))
  (privacy-level uint)
)
  (let
    (
      (new-memorial-id (+ (var-get memorial-id-nonce) u1))
    )
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (<= privacy-level u4) err-invalid-input)
    
    (map-set memorials
      { memorial-id: new-memorial-id }
      {
        subject: subject,
        creator: tx-sender,
        title: title,
        description: description,
        privacy-level: privacy-level,
        created-at: stacks-block-height,
        tribute-count: u0,
        is-active: true
      }
    )
    
    (var-set memorial-id-nonce new-memorial-id)
    (ok new-memorial-id)
  )
)

(define-public (add-memorial-tribute
  (memorial-id uint)
  (message (string-ascii 500))
)
  (let
    (
      (memorial (unwrap! (map-get? memorials { memorial-id: memorial-id }) err-not-found))
      (new-tribute-id (+ (get tribute-count memorial) u1))
    )
    (asserts! (get is-active memorial) err-not-found)
    (asserts! (> (len message) u0) err-invalid-input)
    
    (map-set memorial-tributes
      { memorial-id: memorial-id, tribute-id: new-tribute-id }
      {
        author: tx-sender,
        message: message,
        created-at: stacks-block-height
      }
    )
    
    (map-set memorials
      { memorial-id: memorial-id }
      (merge memorial { tribute-count: new-tribute-id })
    )
    (ok new-tribute-id)
  )
)

(define-public (archive-content
  (legacy-id uint)
  (entry-id uint)
  (content-hash (string-ascii 64))
  (description (string-ascii 200))
)
  (begin
    (asserts! (is-legacy-owner legacy-id tx-sender) err-unauthorized)
    (asserts! (> (len content-hash) u0) err-invalid-input)
    
    (map-set archive-entries
      { legacy-id: legacy-id, entry-id: entry-id }
      {
        content-hash: content-hash,
        description: description,
        archived-at: stacks-block-height,
        archived-by: tx-sender
      }
    )
    (ok true)
  )
)

(define-public (update-legacy-privacy
  (legacy-id uint)
  (new-privacy-level uint)
)
  (let
    (
      (plan (unwrap! (map-get? legacy-plans { legacy-id: legacy-id }) err-not-found))
    )
    (asserts! (is-legacy-owner legacy-id tx-sender) err-unauthorized)
    (asserts! (<= new-privacy-level u4) err-invalid-input)
    
    (map-set legacy-plans
      { legacy-id: legacy-id }
      (merge plan {
        privacy-level: new-privacy-level,
        updated-at: stacks-block-height
      })
    )
    (ok true)
  )
)

(define-public (deactivate-memorial (memorial-id uint))
  (let
    (
      (memorial (unwrap! (map-get? memorials { memorial-id: memorial-id }) err-not-found))
    )
    (asserts! (is-memorial-creator memorial-id tx-sender) err-unauthorized)
    (asserts! (get is-active memorial) err-not-found)
    
    (map-set memorials
      { memorial-id: memorial-id }
      (merge memorial { is-active: false })
    )
    (ok true)
  )
)

(define-public (cancel-legacy-plan (legacy-id uint))
  (let
    (
      (plan (unwrap! (map-get? legacy-plans { legacy-id: legacy-id }) err-not-found))
    )
    (asserts! (is-legacy-owner legacy-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status plan) STATUS-ACTIVE) err-invalid-input)
    
    (map-set legacy-plans
      { legacy-id: legacy-id }
      (merge plan {
        status: STATUS-CANCELLED,
        is-active: false,
        updated-at: stacks-block-height
      })
    )
    (ok true)
  )
)

;; title: legacy-planner
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

