;; Asset Cataloger Contract
;; Account discovery, password management, content classification, access documentation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))

;; Data Variables
(define-data-var asset-id-nonce uint u0)

;; Asset Categories
(define-constant CATEGORY-SOCIAL-MEDIA u1)
(define-constant CATEGORY-FINANCIAL u2)
(define-constant CATEGORY-CLOUD-STORAGE u3)
(define-constant CATEGORY-EMAIL u4)
(define-constant CATEGORY-CRYPTOCURRENCY u5)
(define-constant CATEGORY-SUBSCRIPTION u6)
(define-constant CATEGORY-OTHER u7)

;; Data Maps
(define-map digital-assets
  { asset-id: uint }
  {
    owner: principal,
    asset-name: (string-ascii 100),
    asset-type: uint,
    platform: (string-ascii 100),
    username: (string-ascii 100),
    access-info: (string-ascii 500),
    importance-level: uint,
    created-at: uint,
    updated-at: uint,
    is-active: bool
  }
)

(define-map user-asset-count
  { owner: principal }
  { count: uint }
)

(define-map asset-metadata
  { asset-id: uint }
  {
    notes: (string-ascii 500),
    last-accessed: uint,
    access-frequency: uint,
    recovery-email: (string-ascii 100),
    two-factor-enabled: bool
  }
)

(define-map authorized-viewers
  { asset-id: uint, viewer: principal }
  { can-view: bool, granted-at: uint }
)

;; Read-only functions
(define-read-only (get-asset (asset-id uint))
  (map-get? digital-assets { asset-id: asset-id })
)

(define-read-only (get-asset-metadata (asset-id uint))
  (map-get? asset-metadata { asset-id: asset-id })
)

(define-read-only (get-user-asset-count (user principal))
  (default-to { count: u0 }
    (map-get? user-asset-count { owner: user }))
)

(define-read-only (is-authorized-viewer (asset-id uint) (viewer principal))
  (match (map-get? authorized-viewers { asset-id: asset-id, viewer: viewer })
    entry (get can-view entry)
    false
  )
)

(define-read-only (get-current-asset-id)
  (var-get asset-id-nonce)
)

;; Private functions
(define-private (is-asset-owner (asset-id uint) (caller principal))
  (match (map-get? digital-assets { asset-id: asset-id })
    asset (is-eq (get owner asset) caller)
    false
  )
)

(define-private (increment-user-count (user principal))
  (let ((current-count (get count (get-user-asset-count user))))
    (map-set user-asset-count
      { owner: user }
      { count: (+ current-count u1) }
    )
  )
)

(define-private (decrement-user-count (user principal))
  (let ((current-count (get count (get-user-asset-count user))))
    (map-set user-asset-count
      { owner: user }
      { count: (if (> current-count u0) (- current-count u1) u0) }
    )
  )
)

;; Public functions
(define-public (create-asset 
  (asset-name (string-ascii 100))
  (asset-type uint)
  (platform (string-ascii 100))
  (username (string-ascii 100))
  (access-info (string-ascii 500))
  (importance-level uint)
)
  (let
    (
      (new-asset-id (+ (var-get asset-id-nonce) u1))
    )
    (asserts! (> (len asset-name) u0) err-invalid-input)
    (asserts! (> (len platform) u0) err-invalid-input)
    (asserts! (<= asset-type u7) err-invalid-input)
    (asserts! (<= importance-level u10) err-invalid-input)
    
    (map-set digital-assets
      { asset-id: new-asset-id }
      {
        owner: tx-sender,
        asset-name: asset-name,
        asset-type: asset-type,
        platform: platform,
        username: username,
        access-info: access-info,
        importance-level: importance-level,
        created-at: stacks-block-height,
        updated-at: stacks-block-height,
        is-active: true
      }
    )
    
    (map-set asset-metadata
      { asset-id: new-asset-id }
      {
        notes: "",
        last-accessed: stacks-block-height,
        access-frequency: u0,
        recovery-email: "",
        two-factor-enabled: false
      }
    )
    
    (var-set asset-id-nonce new-asset-id)
    (increment-user-count tx-sender)
    (ok new-asset-id)
  )
)

(define-public (update-asset
  (asset-id uint)
  (asset-name (string-ascii 100))
  (platform (string-ascii 100))
  (username (string-ascii 100))
  (access-info (string-ascii 500))
  (importance-level uint)
)
  (let
    (
      (asset (unwrap! (map-get? digital-assets { asset-id: asset-id }) err-not-found))
    )
    (asserts! (is-asset-owner asset-id tx-sender) err-unauthorized)
    (asserts! (> (len asset-name) u0) err-invalid-input)
    (asserts! (<= importance-level u10) err-invalid-input)
    
    (map-set digital-assets
      { asset-id: asset-id }
      (merge asset {
        asset-name: asset-name,
        platform: platform,
        username: username,
        access-info: access-info,
        importance-level: importance-level,
        updated-at: stacks-block-height
      })
    )
    (ok true)
  )
)

(define-public (update-metadata
  (asset-id uint)
  (notes (string-ascii 500))
  (recovery-email (string-ascii 100))
  (two-factor-enabled bool)
)
  (let
    (
      (metadata (unwrap! (map-get? asset-metadata { asset-id: asset-id }) err-not-found))
    )
    (asserts! (is-asset-owner asset-id tx-sender) err-unauthorized)
    
    (map-set asset-metadata
      { asset-id: asset-id }
      (merge metadata {
        notes: notes,
        recovery-email: recovery-email,
        two-factor-enabled: two-factor-enabled
      })
    )
    (ok true)
  )
)

(define-public (record-access (asset-id uint))
  (let
    (
      (metadata (unwrap! (map-get? asset-metadata { asset-id: asset-id }) err-not-found))
    )
    (asserts! (is-asset-owner asset-id tx-sender) err-unauthorized)
    
    (map-set asset-metadata
      { asset-id: asset-id }
      (merge metadata {
        last-accessed: stacks-block-height,
        access-frequency: (+ (get access-frequency metadata) u1)
      })
    )
    (ok true)
  )
)

(define-public (deactivate-asset (asset-id uint))
  (let
    (
      (asset (unwrap! (map-get? digital-assets { asset-id: asset-id }) err-not-found))
    )
    (asserts! (is-asset-owner asset-id tx-sender) err-unauthorized)
    (asserts! (get is-active asset) err-not-found)
    
    (map-set digital-assets
      { asset-id: asset-id }
      (merge asset { is-active: false, updated-at: stacks-block-height })
    )
    (decrement-user-count tx-sender)
    (ok true)
  )
)

(define-public (reactivate-asset (asset-id uint))
  (let
    (
      (asset (unwrap! (map-get? digital-assets { asset-id: asset-id }) err-not-found))
    )
    (asserts! (is-asset-owner asset-id tx-sender) err-unauthorized)
    (asserts! (not (get is-active asset)) err-already-exists)
    
    (map-set digital-assets
      { asset-id: asset-id }
      (merge asset { is-active: true, updated-at: stacks-block-height })
    )
    (increment-user-count tx-sender)
    (ok true)
  )
)

(define-public (grant-viewer-access (asset-id uint) (viewer principal))
  (begin
    (asserts! (is-asset-owner asset-id tx-sender) err-unauthorized)
    (asserts! (is-some (map-get? digital-assets { asset-id: asset-id })) err-not-found)
    
    (map-set authorized-viewers
      { asset-id: asset-id, viewer: viewer }
      { can-view: true, granted-at: stacks-block-height }
    )
    (ok true)
  )
)

(define-public (revoke-viewer-access (asset-id uint) (viewer principal))
  (begin
    (asserts! (is-asset-owner asset-id tx-sender) err-unauthorized)
    
    (map-delete authorized-viewers { asset-id: asset-id, viewer: viewer })
    (ok true)
  )
)

(define-public (transfer-asset-ownership (asset-id uint) (new-owner principal))
  (let
    (
      (asset (unwrap! (map-get? digital-assets { asset-id: asset-id }) err-not-found))
    )
    (asserts! (is-asset-owner asset-id tx-sender) err-unauthorized)
    
    (map-set digital-assets
      { asset-id: asset-id }
      (merge asset { owner: new-owner, updated-at: stacks-block-height })
    )
    
    (decrement-user-count tx-sender)
    (increment-user-count new-owner)
    (ok true)
  )
)

;; title: asset-cataloger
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

