;; Composting Cycle Manager
;; Manages organic waste collection, composting processes, and distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-insufficient-compost (err u106))

;; Batch status types
(define-constant status-collecting u1)
(define-constant status-processing u2)
(define-constant status-ready u3)
(define-constant status-distributed u4)

;; Data Variables
(define-data-var next-participant-id uint u1)
(define-data-var next-batch-id uint u1)
(define-data-var next-distribution-id uint u1)
(define-data-var total-waste-collected uint u0)
(define-data-var total-compost-produced uint u0)

;; Data Maps
(define-map participants
  principal
  {
    participant-id: uint,
    name: (string-ascii 50),
    total-waste-contributed: uint,
    total-compost-received: uint,
    active: bool,
    registration-block: uint
  }
)

(define-map participant-ids
  uint
  principal
)

(define-map composting-batches
  uint
  {
    batch-id: uint,
    status: uint,
    waste-amount: uint,
    compost-amount: uint,
    start-block: uint,
    processing-start: uint,
    ready-block: uint,
    temperature: uint,
    moisture-level: uint,
    quality-score: uint,
    manager: principal
  }
)

(define-map collection-schedules
  { participant: principal, schedule-id: uint }
  {
    collection-date: uint,
    estimated-amount: uint,
    actual-amount: uint,
    collected: bool,
    batch-id: uint
  }
)

(define-map participant-schedule-count
  principal
  uint
)

(define-map distributions
  uint
  {
    distribution-id: uint,
    batch-id: uint,
    recipient: principal,
    amount: uint,
    distribution-block: uint,
    purpose: (string-ascii 100)
  }
)

(define-map batch-distributions
  uint
  uint
)

;; Read-only functions
(define-read-only (get-participant (participant principal))
  (map-get? participants participant)
)

(define-read-only (get-participant-by-id (id uint))
  (match (map-get? participant-ids id)
    participant-principal (map-get? participants participant-principal)
    none
  )
)

(define-read-only (get-batch (batch-id uint))
  (map-get? composting-batches batch-id)
)

(define-read-only (get-collection-schedule (participant principal) (schedule-id uint))
  (map-get? collection-schedules { participant: participant, schedule-id: schedule-id })
)

(define-read-only (get-distribution (distribution-id uint))
  (map-get? distributions distribution-id)
)

(define-read-only (get-total-waste-collected)
  (ok (var-get total-waste-collected))
)

(define-read-only (get-total-compost-produced)
  (ok (var-get total-compost-produced))
)

(define-read-only (get-next-batch-id)
  (ok (var-get next-batch-id))
)

(define-read-only (get-participant-schedule-count (participant principal))
  (ok (default-to u0 (map-get? participant-schedule-count participant)))
)

(define-read-only (get-batch-distributed-amount (batch-id uint))
  (ok (default-to u0 (map-get? batch-distributions batch-id)))
)

;; Public functions

;; Register a new participant
(define-public (register-participant (name (string-ascii 50)))
  (let
    (
      (participant-id (var-get next-participant-id))
      (participant tx-sender)
    )
    (asserts! (is-none (map-get? participants participant)) err-already-exists)
    (map-set participants
      participant
      {
        participant-id: participant-id,
        name: name,
        total-waste-contributed: u0,
        total-compost-received: u0,
        active: true,
        registration-block: stacks-block-height
      }
    )
    (map-set participant-ids participant-id participant)
    (var-set next-participant-id (+ participant-id u1))
    (ok participant-id)
  )
)

;; Update participant status
(define-public (update-participant-status (participant principal) (active bool))
  (let
    (
      (participant-data (unwrap! (map-get? participants participant) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set participants
      participant
      (merge participant-data { active: active })
    )
    (ok true)
  )
)

;; Create a new composting batch
(define-public (create-batch (initial-waste uint))
  (let
    (
      (batch-id (var-get next-batch-id))
    )
    (asserts! (> initial-waste u0) err-invalid-amount)
    (map-set composting-batches
      batch-id
      {
        batch-id: batch-id,
        status: status-collecting,
        waste-amount: initial-waste,
        compost-amount: u0,
        start-block: stacks-block-height,
        processing-start: u0,
        ready-block: u0,
        temperature: u0,
        moisture-level: u0,
        quality-score: u0,
        manager: tx-sender
      }
    )
    (var-set next-batch-id (+ batch-id u1))
    (var-set total-waste-collected (+ (var-get total-waste-collected) initial-waste))
    (ok batch-id)
  )
)

;; Schedule waste collection
(define-public (schedule-collection (participant principal) (collection-date uint) (estimated-amount uint))
  (let
    (
      (participant-data (unwrap! (map-get? participants participant) err-not-found))
      (schedule-count (default-to u0 (map-get? participant-schedule-count participant)))
      (schedule-id (+ schedule-count u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active participant-data) err-unauthorized)
    (asserts! (> estimated-amount u0) err-invalid-amount)
    (map-set collection-schedules
      { participant: participant, schedule-id: schedule-id }
      {
        collection-date: collection-date,
        estimated-amount: estimated-amount,
        actual-amount: u0,
        collected: false,
        batch-id: u0
      }
    )
    (map-set participant-schedule-count participant schedule-id)
    (ok schedule-id)
  )
)

;; Record waste collection
(define-public (record-collection (participant principal) (schedule-id uint) (actual-amount uint) (batch-id uint))
  (let
    (
      (schedule-key { participant: participant, schedule-id: schedule-id })
      (schedule-data (unwrap! (map-get? collection-schedules schedule-key) err-not-found))
      (participant-data (unwrap! (map-get? participants participant) err-not-found))
      (batch-data (unwrap! (map-get? composting-batches batch-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get collected schedule-data)) err-already-exists)
    (asserts! (is-eq (get status batch-data) status-collecting) err-invalid-status)
    (asserts! (> actual-amount u0) err-invalid-amount)
    
    ;; Update collection schedule
    (map-set collection-schedules
      schedule-key
      (merge schedule-data { actual-amount: actual-amount, collected: true, batch-id: batch-id })
    )
    
    ;; Update participant data
    (map-set participants
      participant
      (merge participant-data { total-waste-contributed: (+ (get total-waste-contributed participant-data) actual-amount) })
    )
    
    ;; Update batch waste amount
    (map-set composting-batches
      batch-id
      (merge batch-data { waste-amount: (+ (get waste-amount batch-data) actual-amount) })
    )
    
    (var-set total-waste-collected (+ (var-get total-waste-collected) actual-amount))
    (ok true)
  )
)

;; Start processing a batch
(define-public (start-processing (batch-id uint) (temperature uint) (moisture-level uint))
  (let
    (
      (batch-data (unwrap! (map-get? composting-batches batch-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status batch-data) status-collecting) err-invalid-status)
    (map-set composting-batches
      batch-id
      (merge batch-data {
        status: status-processing,
        processing-start: stacks-block-height,
        temperature: temperature,
        moisture-level: moisture-level
      })
    )
    (ok true)
  )
)

;; Update batch monitoring data
(define-public (update-batch-monitoring (batch-id uint) (temperature uint) (moisture-level uint))
  (let
    (
      (batch-data (unwrap! (map-get? composting-batches batch-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status batch-data) status-processing) err-invalid-status)
    (map-set composting-batches
      batch-id
      (merge batch-data { temperature: temperature, moisture-level: moisture-level })
    )
    (ok true)
  )
)

;; Mark batch as ready
(define-public (mark-batch-ready (batch-id uint) (compost-amount uint) (quality-score uint))
  (let
    (
      (batch-data (unwrap! (map-get? composting-batches batch-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status batch-data) status-processing) err-invalid-status)
    (asserts! (> compost-amount u0) err-invalid-amount)
    (asserts! (<= quality-score u100) err-invalid-amount)
    (map-set composting-batches
      batch-id
      (merge batch-data {
        status: status-ready,
        compost-amount: compost-amount,
        quality-score: quality-score,
        ready-block: stacks-block-height
      })
    )
    (var-set total-compost-produced (+ (var-get total-compost-produced) compost-amount))
    (ok true)
  )
)

;; Distribute compost
(define-public (distribute-compost (batch-id uint) (recipient principal) (amount uint) (purpose (string-ascii 100)))
  (let
    (
      (batch-data (unwrap! (map-get? composting-batches batch-id) err-not-found))
      (recipient-data (unwrap! (map-get? participants recipient) err-not-found))
      (distribution-id (var-get next-distribution-id))
      (distributed-so-far (default-to u0 (map-get? batch-distributions batch-id)))
      (available-amount (- (get compost-amount batch-data) distributed-so-far))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status batch-data) status-ready) err-invalid-status)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount available-amount) err-insufficient-compost)
    
    ;; Record distribution
    (map-set distributions
      distribution-id
      {
        distribution-id: distribution-id,
        batch-id: batch-id,
        recipient: recipient,
        amount: amount,
        distribution-block: stacks-block-height,
        purpose: purpose
      }
    )
    
    ;; Update batch distributed amount
    (map-set batch-distributions batch-id (+ distributed-so-far amount))
    
    ;; Update recipient data
    (map-set participants
      recipient
      (merge recipient-data { total-compost-received: (+ (get total-compost-received recipient-data) amount) })
    )
    
    ;; Update batch status if fully distributed
    (if (is-eq (+ distributed-so-far amount) (get compost-amount batch-data))
      (map-set composting-batches batch-id (merge batch-data { status: status-distributed }))
      true
    )
    
    (var-set next-distribution-id (+ distribution-id u1))
    (ok distribution-id)
  )
)

