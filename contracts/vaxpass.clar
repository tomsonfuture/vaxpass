;; title: VaxPass - On-Chain Vaccine Passport
;; version: 1.0.0
;; summary: Portable immunization records stored on blockchain
;; description: A comprehensive vaccine passport system for secure, verifiable immunization records

;; ===== CONSTANTS =====
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_VACCINE_ID (err u101))
(define-constant ERR_INVALID_PROVIDER_ID (err u102))
(define-constant ERR_VACCINE_NOT_FOUND (err u103))
(define-constant ERR_PROVIDER_NOT_FOUND (err u104))
(define-constant ERR_ALREADY_VACCINATED (err u105))
(define-constant ERR_INVALID_DATE (err u106))
(define-constant ERR_PASSPORT_NOT_FOUND (err u107))
(define-constant ERR_PROVIDER_NOT_AUTHORIZED (err u108))
(define-constant ERR_INVALID_DOSE_NUMBER (err u109))
(define-constant ERR_CERTIFICATE_EXPIRED (err u110))

;; Maximum values for validation
(define-constant MAX_VACCINE_NAME_LENGTH u50)
(define-constant MAX_PROVIDER_NAME_LENGTH u100)
(define-constant MAX_LOCATION_LENGTH u100)
(define-constant MAX_BATCH_LENGTH u50)
(define-constant CERTIFICATE_VALIDITY_YEARS u5)
(define-constant SECONDS_PER_YEAR u31536000)

;; ===== DATA VARIABLES =====
(define-data-var next-vaccine-id uint u1)
(define-data-var next-provider-id uint u1)
(define-data-var next-passport-id uint u1)
(define-data-var contract-paused bool false)

;; ===== DATA MAPS =====

;; Vaccine definitions
(define-map vaccines
  uint
  {
    name: (string-ascii 50),
    manufacturer: (string-ascii 50),
    required-doses: uint,
    active: bool,
    created-at: uint
  }
)

;; Healthcare providers
(define-map providers
  uint
  {
    name: (string-ascii 100),
    location: (string-ascii 100),
    license-number: (string-ascii 50),
    authorized: bool,
    admin: principal,
    created-at: uint
  }
)

;; User passport records
(define-map passports
  principal
  {
    passport-id: uint,
    full-name: (string-ascii 100),
    date-of-birth: uint,
    created-at: uint,
    updated-at: uint,
    active: bool
  }
)

;; Individual vaccination records
(define-map vaccination-records
  { user: principal, vaccine-id: uint, dose-number: uint }
  {
    provider-id: uint,
    vaccination-date: uint,
    batch-number: (string-ascii 50),
    lot-number: (string-ascii 50),
    expiration-date: uint,
    administered-by: (string-ascii 100),
    location: (string-ascii 100),
    verified: bool,
    created-at: uint
  }
)

;; User vaccination status summary
(define-map user-vaccine-status
  { user: principal, vaccine-id: uint }
  {
    total-doses: uint,
    last-dose-date: uint,
    completed: bool,
    next-due-date: (optional uint)
  }
)

;; Provider authorization by contract owner
(define-map provider-admins
  principal
  uint
)

;; ===== PRIVATE FUNCTIONS =====

(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT_OWNER)
)

(define-private (is-provider-admin (provider-id uint))
  (match (map-get? providers provider-id)
    provider (is-eq tx-sender (get admin provider))
    false
  )
)

(define-private (is-valid-vaccine-name (name (string-ascii 50)))
  (and (> (len name) u0) (<= (len name) MAX_VACCINE_NAME_LENGTH))
)

(define-private (is-valid-provider-name (name (string-ascii 100)))
  (and (> (len name) u0) (<= (len name) MAX_PROVIDER_NAME_LENGTH))
)

(define-private (is-valid-date (date uint))
  (and (> date u0) (<= date (+ stacks-block-height u1000000)))
)

(define-private (calculate-certificate-expiry (vaccination-date uint))
  (+ vaccination-date (* CERTIFICATE_VALIDITY_YEARS SECONDS_PER_YEAR))
)

(define-private (is-certificate-valid (vaccination-date uint))
  (<= stacks-block-height (calculate-certificate-expiry vaccination-date))
)

;; ===== PUBLIC FUNCTIONS =====

;; Contract administration
(define-public (pause-contract)
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Vaccine management
(define-public (register-vaccine (name (string-ascii 50)) (manufacturer (string-ascii 50)) (required-doses uint))
  (let (
    (vaccine-id (var-get next-vaccine-id))
  )
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-valid-vaccine-name name) ERR_INVALID_VACCINE_ID)
    (asserts! (> required-doses u0) ERR_INVALID_VACCINE_ID)
    
    (map-set vaccines vaccine-id {
      name: name,
      manufacturer: manufacturer,
      required-doses: required-doses,
      active: true,
      created-at: stacks-block-height
    })
    
    (var-set next-vaccine-id (+ vaccine-id u1))
    (ok vaccine-id)
  )
)

(define-public (deactivate-vaccine (vaccine-id uint))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? vaccines vaccine-id)) ERR_VACCINE_NOT_FOUND)
    
    (map-set vaccines vaccine-id 
      (merge (unwrap! (map-get? vaccines vaccine-id) ERR_VACCINE_NOT_FOUND) 
        { active: false }
      )
    )
    (ok true)
  )
)

;; Provider management
(define-public (register-provider (name (string-ascii 100)) (location (string-ascii 100)) 
                                 (license-number (string-ascii 50)) (admin principal))
  (let (
    (provider-id (var-get next-provider-id))
  )
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-valid-provider-name name) ERR_INVALID_PROVIDER_ID)
    
    (map-set providers provider-id {
      name: name,
      location: location,
      license-number: license-number,
      authorized: true,
      admin: admin,
      created-at: stacks-block-height
    })
    
    (map-set provider-admins admin provider-id)
    (var-set next-provider-id (+ provider-id u1))
    (ok provider-id)
  )
)

(define-public (authorize-provider (provider-id uint))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? providers provider-id)) ERR_PROVIDER_NOT_FOUND)
    
    (map-set providers provider-id
      (merge (unwrap! (map-get? providers provider-id) ERR_PROVIDER_NOT_FOUND)
        { authorized: true }
      )
    )
    (ok true)
  )
)

(define-public (revoke-provider (provider-id uint))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? providers provider-id)) ERR_PROVIDER_NOT_FOUND)
    
    (map-set providers provider-id
      (merge (unwrap! (map-get? providers provider-id) ERR_PROVIDER_NOT_FOUND)
        { authorized: false }
      )
    )
    (ok true)
  )
)

;; Passport management
(define-public (create-passport (full-name (string-ascii 100)) (date-of-birth uint))
  (let (
    (passport-id (var-get next-passport-id))
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? passports tx-sender)) ERR_UNAUTHORIZED)
    (asserts! (is-valid-date date-of-birth) ERR_INVALID_DATE)
    (asserts! (> (len full-name) u0) ERR_UNAUTHORIZED)
    
    (map-set passports tx-sender {
      passport-id: passport-id,
      full-name: full-name,
      date-of-birth: date-of-birth,
      created-at: stacks-block-height,
      updated-at: stacks-block-height,
      active: true
    })
    
    (var-set next-passport-id (+ passport-id u1))
    (ok passport-id)
  )
)

(define-public (update-passport (full-name (string-ascii 100)))
  (begin
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? passports tx-sender)) ERR_PASSPORT_NOT_FOUND)
    (asserts! (> (len full-name) u0) ERR_UNAUTHORIZED)
    
    (map-set passports tx-sender
      (merge (unwrap! (map-get? passports tx-sender) ERR_PASSPORT_NOT_FOUND)
        { 
          full-name: full-name,
          updated-at: stacks-block-height
        }
      )
    )
    (ok true)
  )
)

;; Vaccination recording
(define-public (record-vaccination (user principal) (vaccine-id uint) (dose-number uint)
                                  (provider-id uint) (vaccination-date uint) (batch-number (string-ascii 50))
                                  (lot-number (string-ascii 50)) (expiration-date uint)
                                  (administered-by (string-ascii 100)) (location (string-ascii 100)))
  (let (
    (vaccine (unwrap! (map-get? vaccines vaccine-id) ERR_VACCINE_NOT_FOUND))
    (provider (unwrap! (map-get? providers provider-id) ERR_PROVIDER_NOT_FOUND))
    (current-status (default-to { total-doses: u0, last-dose-date: u0, completed: false, next-due-date: none }
                                (map-get? user-vaccine-status { user: user, vaccine-id: vaccine-id })))
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-provider-admin provider-id) ERR_PROVIDER_NOT_AUTHORIZED)
    (asserts! (get authorized provider) ERR_PROVIDER_NOT_AUTHORIZED)
    (asserts! (get active vaccine) ERR_VACCINE_NOT_FOUND)
    (asserts! (is-some (map-get? passports user)) ERR_PASSPORT_NOT_FOUND)
    (asserts! (is-valid-date vaccination-date) ERR_INVALID_DATE)
    (asserts! (is-valid-date expiration-date) ERR_INVALID_DATE)
    (asserts! (> dose-number u0) ERR_INVALID_DOSE_NUMBER)
    (asserts! (<= dose-number (get required-doses vaccine)) ERR_INVALID_DOSE_NUMBER)
    (asserts! (is-none (map-get? vaccination-records { user: user, vaccine-id: vaccine-id, dose-number: dose-number })) 
              ERR_ALREADY_VACCINATED)
    
    ;; Record the vaccination
    (map-set vaccination-records { user: user, vaccine-id: vaccine-id, dose-number: dose-number } {
      provider-id: provider-id,
      vaccination-date: vaccination-date,
      batch-number: batch-number,
      lot-number: lot-number,
      expiration-date: expiration-date,
      administered-by: administered-by,
      location: location,
      verified: true,
      created-at: stacks-block-height
    })
    
    ;; Update vaccination status
    (map-set user-vaccine-status { user: user, vaccine-id: vaccine-id } {
      total-doses: (+ (get total-doses current-status) u1),
      last-dose-date: vaccination-date,
      completed: (is-eq (+ (get total-doses current-status) u1) (get required-doses vaccine)),
      next-due-date: (if (< (+ (get total-doses current-status) u1) (get required-doses vaccine))
                        (some (+ vaccination-date u2592000)) ;; 30 days later for next dose
                        none)
    })
    
    (ok true)
  )
)

;; ===== READ-ONLY FUNCTIONS =====

(define-read-only (get-vaccine (vaccine-id uint))
  (map-get? vaccines vaccine-id)
)

(define-read-only (get-provider (provider-id uint))
  (map-get? providers provider-id)
)

(define-read-only (get-passport (user principal))
  (map-get? passports user)
)

(define-read-only (get-vaccination-record (user principal) (vaccine-id uint) (dose-number uint))
  (map-get? vaccination-records { user: user, vaccine-id: vaccine-id, dose-number: dose-number })
)

(define-read-only (get-vaccination-status (user principal) (vaccine-id uint))
  (map-get? user-vaccine-status { user: user, vaccine-id: vaccine-id })
)

(define-read-only (is-fully-vaccinated (user principal) (vaccine-id uint))
  (match (map-get? user-vaccine-status { user: user, vaccine-id: vaccine-id })
    status (get completed status)
    false
  )
)

(define-read-only (get-vaccination-certificate (user principal) (vaccine-id uint) (dose-number uint))
  (let (
    (record (map-get? vaccination-records { user: user, vaccine-id: vaccine-id, dose-number: dose-number }))
    (passport (map-get? passports user))
    (vaccine (map-get? vaccines vaccine-id))
  )
    (match record
      vaccination-record
        (match passport
          user-passport
            (match vaccine
              vaccine-info
                (some {
                  user: user,
                  full-name: (get full-name user-passport),
                  vaccine-name: (get name vaccine-info),
                  manufacturer: (get manufacturer vaccine-info),
                  dose-number: dose-number,
                  vaccination-date: (get vaccination-date vaccination-record),
                  provider-id: (get provider-id vaccination-record),
                  batch-number: (get batch-number vaccination-record),
                  lot-number: (get lot-number vaccination-record),
                  administered-by: (get administered-by vaccination-record),
                  location: (get location vaccination-record),
                  verified: (get verified vaccination-record),
                  certificate-valid: (is-certificate-valid (get vaccination-date vaccination-record))
                })
              none
            )
          none
        )
      none
    )
  )
)

(define-read-only (get-user-vaccination-summary (user principal))
  (map-get? passports user)
)

(define-read-only (verify-vaccination-status (user principal) (vaccine-id uint))
  (let (
    (status (map-get? user-vaccine-status { user: user, vaccine-id: vaccine-id }))
    (vaccine (map-get? vaccines vaccine-id))
  )
    (match status
      user-status
        (match vaccine
          vaccine-info
            (some {
              user: user,
              vaccine-id: vaccine-id,
              vaccine-name: (get name vaccine-info),
              total-doses: (get total-doses user-status),
              required-doses: (get required-doses vaccine-info),
              completed: (get completed user-status),
              last-dose-date: (get last-dose-date user-status),
              certificate-valid: (is-certificate-valid (get last-dose-date user-status)),
              next-due-date: (get next-due-date user-status)
            })
          none
        )
      none
    )
  )
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

(define-read-only (get-next-ids)
  {
    next-vaccine-id: (var-get next-vaccine-id),
    next-provider-id: (var-get next-provider-id),
    next-passport-id: (var-get next-passport-id)
  }
)
