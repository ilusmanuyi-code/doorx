;; DoorX - Smart Property Access Control System
;; A blockchain-based keyless entry management system

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-property-inactive (err u104))
(define-constant err-access-expired (err u105))
(define-constant err-invalid-params (err u106))
(define-constant err-emergency-lockdown (err u107))

;; Access level constants
(define-constant access-level-owner u1)
(define-constant access-level-resident u2)
(define-constant access-level-guest u3)
(define-constant access-level-service u4)

;; Data Variables
(define-data-var property-count uint u0)
(define-data-var access-log-count uint u0)
(define-data-var emergency-lockdown bool false)

;; Data Maps
;; Property management map
(define-map properties
  { property-id: uint }
  {
    owner: principal,
    property-address: (string-ascii 256),
    is-active: bool,
    created-at: uint,
    last-modified: uint
  }
)

;; Permanent access rights map
(define-map access-rights
  { property-id: uint, user: principal }
  {
    access-level: uint,
    granted-by: principal,
    granted-at: uint,
    is-active: bool
  }
)

;; Temporary access map with expiration
(define-map temporary-access
  { property-id: uint, user: principal }
  {
    access-level: uint,
    granted-by: principal,
    granted-at: uint,
    expires-at: uint,
    is-active: bool
  }
)

;; Access log for audit trail
(define-map access-logs
  { log-id: uint }
  {
    property-id: uint,
    user: principal,
    timestamp: uint,
    access-granted: bool,
    access-type: (string-ascii 32)
  }
)

;; Emergency access override map
(define-map emergency-access
  { property-id: uint }
  {
    is-locked-down: bool,
    locked-by: principal,
    locked-at: uint,
    reason: (string-ascii 256)
  }
)

;; Property owner verification helper
(define-read-only (is-property-owner (property-id uint) (user principal))
  (match (map-get? properties { property-id: property-id })
    property (is-eq (get owner property) user)
    false
  )
)

;; Check if property exists and is active
(define-read-only (is-property-active (property-id uint))
  (match (map-get? properties { property-id: property-id })
    property (get is-active property)
    false
  )
)

;; Register a new property
(define-public (register-property (property-address (string-ascii 256)))
  (let
    (
      (new-property-id (+ (var-get property-count) u1))
    )
    (asserts! (> (len property-address) u0) err-invalid-params)
    (map-set properties
      { property-id: new-property-id }
      {
        owner: tx-sender,
        property-address: property-address,
        is-active: true,
        created-at: stacks-block-height,
        last-modified: stacks-block-height
      }
    )
    (map-set access-rights
      { property-id: new-property-id, user: tx-sender }
      {
        access-level: access-level-owner,
        granted-by: tx-sender,
        granted-at: stacks-block-height,
        is-active: true
      }
    )
    (var-set property-count new-property-id)
    (ok new-property-id)
  )
)

;; Transfer property ownership
(define-public (transfer-ownership (property-id uint) (new-owner principal))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-property-owner property-id tx-sender) err-unauthorized)
    (asserts! (get is-active property) err-property-inactive)
    (asserts! (not (is-eq tx-sender new-owner)) err-invalid-params)
    
    ;; Update property owner
    (map-set properties
      { property-id: property-id }
      (merge property { 
        owner: new-owner,
        last-modified: stacks-block-height
      })
    )
    
    ;; Revoke old owner's access rights
    (map-set access-rights
      { property-id: property-id, user: tx-sender }
      {
        access-level: access-level-owner,
        granted-by: tx-sender,
        granted-at: (get granted-at (unwrap! (map-get? access-rights { property-id: property-id, user: tx-sender }) err-not-found)),
        is-active: false
      }
    )
    
    ;; Grant new owner access rights
    (map-set access-rights
      { property-id: property-id, user: new-owner }
      {
        access-level: access-level-owner,
        granted-by: tx-sender,
        granted-at: stacks-block-height,
        is-active: true
      }
    )
    
    (ok true)
  )
)

;; Deactivate a property
(define-public (deactivate-property (property-id uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-property-owner property-id tx-sender) err-unauthorized)
    (map-set properties
      { property-id: property-id }
      (merge property { 
        is-active: false,
        last-modified: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Reactivate a property
(define-public (reactivate-property (property-id uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-property-owner property-id tx-sender) err-unauthorized)
    (map-set properties
      { property-id: property-id }
      (merge property { 
        is-active: true,
        last-modified: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Grant permanent access to a user
(define-public (grant-access (property-id uint) (user principal) (level uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-property-owner property-id tx-sender) err-unauthorized)
    (asserts! (get is-active property) err-property-inactive)
    (asserts! (not (is-eq tx-sender user)) err-invalid-params)
    (asserts! (or (is-eq level access-level-resident) 
                   (is-eq level access-level-guest)
                   (is-eq level access-level-service)) err-invalid-params)
    
    (map-set access-rights
      { property-id: property-id, user: user }
      {
        access-level: level,
        granted-by: tx-sender,
        granted-at: stacks-block-height,
        is-active: true
      }
    )
    (ok true)
  )
)

;; Grant temporary access with expiration
(define-public (grant-temporary-access 
  (property-id uint) 
  (user principal) 
  (level uint) 
  (expires-at uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-property-owner property-id tx-sender) err-unauthorized)
    (asserts! (get is-active property) err-property-inactive)
    (asserts! (not (is-eq tx-sender user)) err-invalid-params)
    (asserts! (> expires-at stacks-block-height) err-invalid-params)
    (asserts! (or (is-eq level access-level-guest)
                   (is-eq level access-level-service)) err-invalid-params)
    
    (map-set temporary-access
      { property-id: property-id, user: user }
      {
        access-level: level,
        granted-by: tx-sender,
        granted-at: stacks-block-height,
        expires-at: expires-at,
        is-active: true
      }
    )
    (ok true)
  )
)

;; Revoke access from a user
(define-public (revoke-access (property-id uint) (user principal))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-property-owner property-id tx-sender) err-unauthorized)
    (asserts! (not (is-eq tx-sender user)) err-invalid-params)
    
    ;; Revoke permanent access
    (match (map-get? access-rights { property-id: property-id, user: user })
      access-right
        (map-set access-rights
          { property-id: property-id, user: user }
          (merge access-right { is-active: false })
        )
      true
    )
    
    ;; Revoke temporary access
    (match (map-get? temporary-access { property-id: property-id, user: user })
      temp-access
        (map-set temporary-access
          { property-id: property-id, user: user }
          (merge temp-access { is-active: false })
        )
      true
    )
    
    (ok true)
  )
)

;; Update access level for existing user
(define-public (update-access-level (property-id uint) (user principal) (new-level uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (access-right (unwrap! (map-get? access-rights { property-id: property-id, user: user }) err-not-found))
    )
    (asserts! (is-property-owner property-id tx-sender) err-unauthorized)
    (asserts! (get is-active property) err-property-inactive)
    (asserts! (get is-active access-right) err-unauthorized)
    (asserts! (or (is-eq new-level access-level-resident)
                   (is-eq new-level access-level-guest)
                   (is-eq new-level access-level-service)) err-invalid-params)
    
    (map-set access-rights
      { property-id: property-id, user: user }
      (merge access-right { access-level: new-level })
    )
    (ok true)
  )
)

;; Verify if user has valid access
(define-public (verify-access (property-id uint) (user principal))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (log-id (+ (var-get access-log-count) u1))
      (has-permanent-access (check-permanent-access property-id user))
      (has-temp-access (check-temporary-access property-id user stacks-block-height))
      (access-granted (or has-permanent-access has-temp-access))
      (lockdown-status (get-lockdown-status property-id))
    )
    (asserts! (get is-active property) err-property-inactive)
    (asserts! (not lockdown-status) err-emergency-lockdown)
    
    ;; Log access attempt
    (map-set access-logs
      { log-id: log-id }
      {
        property-id: property-id,
        user: user,
        timestamp: stacks-block-height,
        access-granted: access-granted,
        access-type: (if has-permanent-access "permanent" "temporary")
      }
    )
    (var-set access-log-count log-id)
    
    (if access-granted
      (ok true)
      err-unauthorized
    )
  )
)

;; Helper: Check permanent access
(define-private (check-permanent-access (property-id uint) (user principal))
  (match (map-get? access-rights { property-id: property-id, user: user })
    access-right (get is-active access-right)
    false
  )
)

;; Helper: Check temporary access with expiration validation
(define-private (check-temporary-access (property-id uint) (user principal) (current-block uint))
  (match (map-get? temporary-access { property-id: property-id, user: user })
    temp-access 
      (and 
        (get is-active temp-access)
        (<= current-block (get expires-at temp-access))
      )
    false
  )
)

;; Emergency lockdown activation
(define-public (activate-emergency-lockdown (property-id uint) (reason (string-ascii 256)))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-property-owner property-id tx-sender) err-unauthorized)
    (asserts! (> (len reason) u0) err-invalid-params)
    
    (map-set emergency-access
      { property-id: property-id }
      {
        is-locked-down: true,
        locked-by: tx-sender,
        locked-at: stacks-block-height,
        reason: reason
      }
    )
    (ok true)
  )
)

;; Deactivate emergency lockdown
(define-public (deactivate-emergency-lockdown (property-id uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-property-owner property-id tx-sender) err-unauthorized)
    
    (map-set emergency-access
      { property-id: property-id }
      {
        is-locked-down: false,
        locked-by: tx-sender,
        locked-at: stacks-block-height,
        reason: "Lockdown deactivated"
      }
    )
    (ok true)
  )
)

;; Read-only: Get property information
(define-read-only (get-property-info (property-id uint))
  (map-get? properties { property-id: property-id })
)

;; Read-only: Get access rights for user
(define-read-only (get-access-rights (property-id uint) (user principal))
  (map-get? access-rights { property-id: property-id, user: user })
)

;; Read-only: Get temporary access info
(define-read-only (get-temporary-access-info (property-id uint) (user principal))
  (map-get? temporary-access { property-id: property-id, user: user })
)

;; Read-only: Get access log entry
(define-read-only (get-access-log (log-id uint))
  (map-get? access-logs { log-id: log-id })
)

;; Read-only: Get total property count
(define-read-only (get-property-count)
  (ok (var-get property-count))
)

;; Read-only: Get total access log count
(define-read-only (get-access-log-count)
  (ok (var-get access-log-count))
)

;; Read-only: Check if property is in lockdown
(define-read-only (get-lockdown-status (property-id uint))
  (match (map-get? emergency-access { property-id: property-id })
    lockdown-info (get is-locked-down lockdown-info)
    false
  )
)

;; Read-only: Get emergency access details
(define-read-only (get-emergency-access-info (property-id uint))
  (map-get? emergency-access { property-id: property-id })
)

;; Read-only: Check access expiration for temporary access
(define-read-only (check-access-expiration (property-id uint) (user principal))
  (match (map-get? temporary-access { property-id: property-id, user: user })
    temp-access
      (ok {
        is-active: (get is-active temp-access),
        expires-at: (get expires-at temp-access),
        is-expired: (> stacks-block-height (get expires-at temp-access)),
        blocks-remaining: (if (> (get expires-at temp-access) stacks-block-height)
                            (- (get expires-at temp-access) stacks-block-height)
                            u0)
      })
    err-not-found
  )
)

