;; vaccine-coordinator
;; Cold chain vaccine distribution platform tracking inventory, appointments, 
;; administration records, and adverse event reporting

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-BATCH (err u101))
(define-constant ERR-INVALID-APPOINTMENT (err u102))
(define-constant ERR-INVALID-RECORD (err u103))
(define-constant ERR-EXPIRED-VACCINE (err u104))
(define-constant ERR-INSUFFICIENT-QUANTITY (err u105))
(define-constant ERR-TEMPERATURE-VIOLATION (err u106))
(define-constant ERR-ALREADY-EXISTS (err u107))
(define-constant ERR-NOT-FOUND (err u108))
(define-constant ERR-INVALID-STATUS (err u109))

;; Status codes
(define-constant STATUS-SCHEDULED u1)
(define-constant STATUS-COMPLETED u2)
(define-constant STATUS-CANCELLED u3)
(define-constant TEMP-NORMAL u1)
(define-constant TEMP-WARNING u2)
(define-constant TEMP-CRITICAL u3)

;; Data Variables
(define-data-var batch-id-nonce uint u0)
(define-data-var appointment-id-nonce uint u0)
(define-data-var administration-id-nonce uint u0)
(define-data-var adverse-event-id-nonce uint u0)

;; Data Maps
(define-map vaccine-batches
  { batch-id: uint }
  {
    vaccine-type: (string-ascii 50),
    manufacturer: (string-ascii 50),
    quantity: uint,
    remaining-quantity: uint,
    manufacture-date: uint,
    expiration-date: uint,
    storage-location: (string-ascii 100),
    temperature-status: uint,
    created-by: principal,
    created-at: uint
  }
)

(define-map appointments
  { appointment-id: uint }
  {
    patient: principal,
    scheduled-time: uint,
    vaccine-type: (string-ascii 50),
    status: uint,
    healthcare-provider: (optional principal),
    batch-id: (optional uint),
    created-at: uint,
    updated-at: uint
  }
)

(define-map administration-records
  { record-id: uint }
  {
    patient: principal,
    vaccine-batch-id: uint,
    appointment-id: uint,
    administration-date: uint,
    administrator: principal,
    location: (string-ascii 100),
    dose-number: uint,
    notes: (string-ascii 200)
  }
)

(define-map adverse-events
  { event-id: uint }
  {
    patient: principal,
    administration-record-id: uint,
    event-description: (string-ascii 300),
    severity: uint,
    report-date: uint,
    reported-by: principal,
    follow-up-required: bool,
    resolved: bool
  }
)

(define-map patient-vaccination-history
  { patient: principal, vaccine-type: (string-ascii 50) }
  { dose-count: uint, last-vaccination: uint }
)

(define-map healthcare-providers
  { provider: principal }
  { authorized: bool, license-number: (string-ascii 50), added-at: uint }
)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-authorized-provider)
  (default-to false (get authorized (map-get? healthcare-providers { provider: tx-sender })))
)

;; Public Functions

;; Register a new vaccine batch
(define-public (register-vaccine-batch 
  (vaccine-type (string-ascii 50))
  (manufacturer (string-ascii 50))
  (quantity uint)
  (manufacture-date uint)
  (expiration-date uint)
  (storage-location (string-ascii 100)))
  (let
    (
      (new-batch-id (+ (var-get batch-id-nonce) u1))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (> quantity u0) ERR-INSUFFICIENT-QUANTITY)
    (asserts! (> expiration-date manufacture-date) ERR-EXPIRED-VACCINE)
    
    (map-set vaccine-batches
      { batch-id: new-batch-id }
      {
        vaccine-type: vaccine-type,
        manufacturer: manufacturer,
        quantity: quantity,
        remaining-quantity: quantity,
        manufacture-date: manufacture-date,
        expiration-date: expiration-date,
        storage-location: storage-location,
        temperature-status: TEMP-NORMAL,
        created-by: tx-sender,
        created-at: block-height
      }
    )
    (var-set batch-id-nonce new-batch-id)
    (ok new-batch-id)
  )
)

;; Update vaccine batch temperature status
(define-public (update-temperature-status (batch-id uint) (status uint))
  (let
    (
      (batch (unwrap! (map-get? vaccine-batches { batch-id: batch-id }) ERR-INVALID-BATCH))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (<= status u3) ERR-INVALID-STATUS)
    
    (map-set vaccine-batches
      { batch-id: batch-id }
      (merge batch { temperature-status: status })
    )
    (ok true)
  )
)

;; Add healthcare provider
(define-public (add-healthcare-provider (provider principal) (license-number (string-ascii 50)))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (map-set healthcare-providers
      { provider: provider }
      { authorized: true, license-number: license-number, added-at: block-height }
    )
    (ok true)
  )
)

;; Create appointment
(define-public (create-appointment
  (patient principal)
  (scheduled-time uint)
  (vaccine-type (string-ascii 50)))
  (let
    (
      (new-appointment-id (+ (var-get appointment-id-nonce) u1))
    )
    (map-set appointments
      { appointment-id: new-appointment-id }
      {
        patient: patient,
        scheduled-time: scheduled-time,
        vaccine-type: vaccine-type,
        status: STATUS-SCHEDULED,
        healthcare-provider: none,
        batch-id: none,
        created-at: block-height,
        updated-at: block-height
      }
    )
    (var-set appointment-id-nonce new-appointment-id)
    (ok new-appointment-id)
  )
)

;; Update appointment status
(define-public (update-appointment-status (appointment-id uint) (new-status uint))
  (let
    (
      (appointment (unwrap! (map-get? appointments { appointment-id: appointment-id }) ERR-INVALID-APPOINTMENT))
    )
    (asserts! (or (is-contract-owner) (is-authorized-provider)) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-status u3) ERR-INVALID-STATUS)
    
    (map-set appointments
      { appointment-id: appointment-id }
      (merge appointment { status: new-status, updated-at: block-height })
    )
    (ok true)
  )
)

;; Record vaccine administration
(define-public (record-administration
  (patient principal)
  (vaccine-batch-id uint)
  (appointment-id uint)
  (location (string-ascii 100))
  (dose-number uint)
  (notes (string-ascii 200)))
  (let
    (
      (new-record-id (+ (var-get administration-id-nonce) u1))
      (batch (unwrap! (map-get? vaccine-batches { batch-id: vaccine-batch-id }) ERR-INVALID-BATCH))
      (appointment (unwrap! (map-get? appointments { appointment-id: appointment-id }) ERR-INVALID-APPOINTMENT))
      (current-history (default-to 
        { dose-count: u0, last-vaccination: u0 }
        (map-get? patient-vaccination-history { patient: patient, vaccine-type: (get vaccine-type batch) })
      ))
    )
    (asserts! (is-authorized-provider) ERR-NOT-AUTHORIZED)
    (asserts! (> (get remaining-quantity batch) u0) ERR-INSUFFICIENT-QUANTITY)
    (asserts! (> (get expiration-date batch) block-height) ERR-EXPIRED-VACCINE)
    (asserts! (is-eq (get temperature-status batch) TEMP-NORMAL) ERR-TEMPERATURE-VIOLATION)
    
    ;; Record administration
    (map-set administration-records
      { record-id: new-record-id }
      {
        patient: patient,
        vaccine-batch-id: vaccine-batch-id,
        appointment-id: appointment-id,
        administration-date: block-height,
        administrator: tx-sender,
        location: location,
        dose-number: dose-number,
        notes: notes
      }
    )
    
    ;; Update batch quantity
    (map-set vaccine-batches
      { batch-id: vaccine-batch-id }
      (merge batch { remaining-quantity: (- (get remaining-quantity batch) u1) })
    )
    
    ;; Update appointment
    (map-set appointments
      { appointment-id: appointment-id }
      (merge appointment { 
        status: STATUS-COMPLETED, 
        healthcare-provider: (some tx-sender),
        batch-id: (some vaccine-batch-id),
        updated-at: block-height 
      })
    )
    
    ;; Update patient history
    (map-set patient-vaccination-history
      { patient: patient, vaccine-type: (get vaccine-type batch) }
      { 
        dose-count: (+ (get dose-count current-history) u1),
        last-vaccination: block-height
      }
    )
    
    (var-set administration-id-nonce new-record-id)
    (ok new-record-id)
  )
)

;; Report adverse event
(define-public (report-adverse-event
  (patient principal)
  (administration-record-id uint)
  (event-description (string-ascii 300))
  (severity uint))
  (let
    (
      (new-event-id (+ (var-get adverse-event-id-nonce) u1))
      (record (unwrap! (map-get? administration-records { record-id: administration-record-id }) ERR-INVALID-RECORD))
    )
    (asserts! (is-authorized-provider) ERR-NOT-AUTHORIZED)
    (asserts! (<= severity u3) ERR-INVALID-STATUS)
    
    (map-set adverse-events
      { event-id: new-event-id }
      {
        patient: patient,
        administration-record-id: administration-record-id,
        event-description: event-description,
        severity: severity,
        report-date: block-height,
        reported-by: tx-sender,
        follow-up-required: (>= severity u2),
        resolved: false
      }
    )
    
    (var-set adverse-event-id-nonce new-event-id)
    (ok new-event-id)
  )
)

;; Resolve adverse event
(define-public (resolve-adverse-event (event-id uint))
  (let
    (
      (event (unwrap! (map-get? adverse-events { event-id: event-id }) ERR-NOT-FOUND))
    )
    (asserts! (is-authorized-provider) ERR-NOT-AUTHORIZED)
    
    (map-set adverse-events
      { event-id: event-id }
      (merge event { resolved: true })
    )
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-vaccine-batch (batch-id uint))
  (map-get? vaccine-batches { batch-id: batch-id })
)

(define-read-only (get-appointment (appointment-id uint))
  (map-get? appointments { appointment-id: appointment-id })
)

(define-read-only (get-administration-record (record-id uint))
  (map-get? administration-records { record-id: record-id })
)

(define-read-only (get-adverse-event (event-id uint))
  (map-get? adverse-events { event-id: event-id })
)

(define-read-only (get-patient-history (patient principal) (vaccine-type (string-ascii 50)))
  (map-get? patient-vaccination-history { patient: patient, vaccine-type: vaccine-type })
)

(define-read-only (is-provider-authorized (provider principal))
  (default-to false (get authorized (map-get? healthcare-providers { provider: provider })))
)

(define-read-only (get-batch-count)
  (var-get batch-id-nonce)
)

(define-read-only (get-appointment-count)
  (var-get appointment-id-nonce)
)

(define-read-only (get-administration-count)
  (var-get administration-id-nonce)
)

(define-read-only (get-adverse-event-count)
  (var-get adverse-event-id-nonce)
)


;; title: vaccine-coordinator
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

