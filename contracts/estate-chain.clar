;; ------------------------------------------------------------
;; Contract: LandProof Registry
;; Description: Decentralized land ownership registration and 
;;              transfer system built on the Stacks blockchain.
;; Author: Aliyu Umar Kontagora
;; Version: 1.0.0
;; ------------------------------------------------------------

(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_OWNER (err u101))
(define-constant ERR_LAND_EXISTS (err u102))
(define-constant ERR_LAND_NOT_FOUND (err u103))
(define-constant ERR_LAND_LOCKED (err u104))

;; ------------------------------------------------------------
;; DATA STRUCTURES
;; ------------------------------------------------------------

;; Each land record has: owner, coordinates, description, isLocked
(define-map land-registry
  uint
  {
    owner: principal,
    coordinates: (string-ascii 100),
    description: (string-ascii 200),
    isLocked: bool
  }
)

;; Keep track of all registered lands
(define-data-var total-lands uint u0)

;; Contract admin (government registrar or authority)
(define-data-var contract-admin principal tx-sender)

;; ------------------------------------------------------------
;; PRIVATE HELPER FUNCTIONS
;; ------------------------------------------------------------

(define-private (is-admin (user principal))
  (is-eq user (var-get contract-admin))
)

(define-private (land-exists? (land-id uint))
  (is-some (map-get? land-registry land-id))
)

;; ------------------------------------------------------------
;; PUBLIC FUNCTIONS
;; ------------------------------------------------------------

;; 1. Register a new land parcel
(define-public (register-land (land-id uint) 
                              (coordinates (string-ascii 100))
                              (description (string-ascii 200))
                              (owner principal))
  (begin
    (if (not (is-admin tx-sender))
        ERR_UNAUTHORIZED
        (if (land-exists? land-id)
            ERR_LAND_EXISTS
            (begin
              (map-set land-registry land-id 
                {
                  owner: owner,
                  coordinates: coordinates,
                  description: description,
                  isLocked: false
                })
              (var-set total-lands (+ (var-get total-lands) u1))
              (ok "Land successfully registered.")
            )
        )
    )
  )
)

;; 2. Transfer land ownership to a new owner
(define-public (transfer-land (land-id uint) (new-owner principal))
  (let 
    (
      (land (map-get? land-registry land-id))
    )
    (if (is-none land)
        ERR_LAND_NOT_FOUND
        (let
          (
            (record (unwrap! land ERR_LAND_NOT_FOUND))
          )
          (if (or (not (is-eq (get owner record) tx-sender)) (get isLocked record))
              ERR_NOT_OWNER
              (begin
                (map-set land-registry land-id
                  (merge record { owner: new-owner })
                )
                (ok "Ownership transferred successfully.")
              )
          )
        )
    )
  )
)

;; 3. Lock a land parcel (in case of dispute)
(define-public (lock-land (land-id uint))
  (if (not (is-admin tx-sender))
      ERR_UNAUTHORIZED
      (let ((land (map-get? land-registry land-id)))
        (if (is-none land)
            ERR_LAND_NOT_FOUND
            (let ((record (unwrap! land ERR_LAND_NOT_FOUND)))
              (map-set land-registry land-id (merge record { isLocked: true }))
              (ok "Land successfully locked for review.")
            )
        )
      )
  )
)

;; 4. View current owner of a land
(define-read-only (verify-owner (land-id uint))
  (let ((land (map-get? land-registry land-id)))
    (if (is-none land)
        ERR_LAND_NOT_FOUND
        (ok (get owner (unwrap-panic land)))
    )
  )
)

;; 5. Get land details (metadata + owner + lock status)
(define-read-only (get-land-details (land-id uint))
  (match (map-get? land-registry land-id)
    land-data (ok land-data)
    ERR_LAND_NOT_FOUND
  )
)

;; 6. Get total number of lands registered
(define-read-only (get-total-lands)
  (ok (var-get total-lands))
)

;; ------------------------------------------------------------
;; END OF CONTRACT
;; ------------------------------------------------------------
