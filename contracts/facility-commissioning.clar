;; Building Commissioning Services Platform
;; Smart contract for facility optimization with system verification, performance testing, and monitoring

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-unauthorized (err u104))

;; Data Variables
(define-data-var next-facility-id uint u1)
(define-data-var next-system-id uint u1)
(define-data-var next-test-id uint u1)
(define-data-var next-document-id uint u1)

;; Data Maps
(define-map facilities
  { facility-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    facility-type: (string-ascii 50),
    square-footage: uint,
    commissioning-status: (string-ascii 20),
    commissioning-agent: principal,
    start-date: uint,
    completion-date: uint
  }
)

(define-map building-systems
  { system-id: uint }
  {
    facility-id: uint,
    system-name: (string-ascii 100),
    system-type: (string-ascii 50),
    verification-status: (string-ascii 20),
    performance-score: uint,
    last-tested: uint,
    operational: bool
  }
)

(define-map performance-tests
  { test-id: uint }
  {
    system-id: uint,
    test-type: (string-ascii 50),
    test-date: uint,
    expected-performance: uint,
    actual-performance: uint,
    pass-fail: bool,
    test-notes: (string-ascii 500)
  }
)

(define-map commissioning-documents
  { document-id: uint }
  {
    facility-id: uint,
    document-type: (string-ascii 50),
    document-hash: (string-ascii 64),
    created-date: uint,
    created-by: principal,
    version: uint,
    approved: bool
  }
)

(define-map ongoing-monitoring
  { facility-id: uint, monitoring-month: uint }
  {
    energy-efficiency: uint,
    system-uptime: uint,
    maintenance-issues: uint,
    performance-rating: uint,
    cost-savings: uint,
    monitoring-notes: (string-ascii 500)
  }
)

;; Public Functions

;; Register a new facility for commissioning
(define-public (register-facility (owner principal) (name (string-ascii 100)) (facility-type (string-ascii 50)) (square-footage uint) (commissioning-agent principal))
  (let ((facility-id (var-get next-facility-id)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? facilities { facility-id: facility-id })) err-already-exists)
    (map-set facilities
      { facility-id: facility-id }
      {
        owner: owner,
        name: name,
        facility-type: facility-type,
        square-footage: square-footage,
        commissioning-status: "registered",
        commissioning-agent: commissioning-agent,
        start-date: stacks-block-height,
        completion-date: u0
      }
    )
    (var-set next-facility-id (+ facility-id u1))
    (ok facility-id)
  )
)

;; Add a building system to be commissioned
(define-public (add-building-system (facility-id uint) (system-name (string-ascii 100)) (system-type (string-ascii 50)))
  (let (
    (system-id (var-get next-system-id))
    (facility-data (unwrap! (map-get? facilities { facility-id: facility-id }) err-not-found))
  )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get commissioning-agent facility-data))) err-unauthorized)
    (map-set building-systems
      { system-id: system-id }
      {
        facility-id: facility-id,
        system-name: system-name,
        system-type: system-type,
        verification-status: "pending",
        performance-score: u0,
        last-tested: u0,
        operational: false
      }
    )
    (var-set next-system-id (+ system-id u1))
    (ok system-id)
  )
)

;; Update system verification status
(define-public (update-system-verification (system-id uint) (verification-status (string-ascii 20)) (performance-score uint))
  (let (
    (system-data (unwrap! (map-get? building-systems { system-id: system-id }) err-not-found))
    (facility-data (unwrap! (map-get? facilities { facility-id: (get facility-id system-data) }) err-not-found))
  )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get commissioning-agent facility-data))) err-unauthorized)
    (map-set building-systems
      { system-id: system-id }
      (merge system-data {
        verification-status: verification-status,
        performance-score: performance-score,
        last-tested: stacks-block-height,
        operational: (is-eq verification-status "verified")
      })
    )
    (ok true)
  )
)

;; Record performance test results
(define-public (record-performance-test (system-id uint) (test-type (string-ascii 50)) (expected-performance uint) (actual-performance uint) (test-notes (string-ascii 500)))
  (let (
    (test-id (var-get next-test-id))
    (system-data (unwrap! (map-get? building-systems { system-id: system-id }) err-not-found))
    (facility-data (unwrap! (map-get? facilities { facility-id: (get facility-id system-data) }) err-not-found))
    (pass-fail (>= actual-performance expected-performance))
  )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get commissioning-agent facility-data))) err-unauthorized)
    (map-set performance-tests
      { test-id: test-id }
      {
        system-id: system-id,
        test-type: test-type,
        test-date: stacks-block-height,
        expected-performance: expected-performance,
        actual-performance: actual-performance,
        pass-fail: pass-fail,
        test-notes: test-notes
      }
    )
    (var-set next-test-id (+ test-id u1))
    (ok test-id)
  )
)

;; Add commissioning document
(define-public (add-commissioning-document (facility-id uint) (document-type (string-ascii 50)) (document-hash (string-ascii 64)) (version uint))
  (let (
    (document-id (var-get next-document-id))
    (facility-data (unwrap! (map-get? facilities { facility-id: facility-id }) err-not-found))
  )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get commissioning-agent facility-data)) (is-eq tx-sender (get owner facility-data))) err-unauthorized)
    (map-set commissioning-documents
      { document-id: document-id }
      {
        facility-id: facility-id,
        document-type: document-type,
        document-hash: document-hash,
        created-date: stacks-block-height,
        created-by: tx-sender,
        version: version,
        approved: false
      }
    )
    (var-set next-document-id (+ document-id u1))
    (ok document-id)
  )
)

;; Approve commissioning document
(define-public (approve-document (document-id uint))
  (let (
    (document-data (unwrap! (map-get? commissioning-documents { document-id: document-id }) err-not-found))
    (facility-data (unwrap! (map-get? facilities { facility-id: (get facility-id document-data) }) err-not-found))
  )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get commissioning-agent facility-data))) err-unauthorized)
    (map-set commissioning-documents
      { document-id: document-id }
      (merge document-data { approved: true })
    )
    (ok true)
  )
)

;; Update facility commissioning status
(define-public (update-facility-status (facility-id uint) (new-status (string-ascii 20)))
  (let (
    (facility-data (unwrap! (map-get? facilities { facility-id: facility-id }) err-not-found))
    (completion-date (if (is-eq new-status "completed") stacks-block-height u0))
  )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get commissioning-agent facility-data))) err-unauthorized)
    (map-set facilities
      { facility-id: facility-id }
      (merge facility-data {
        commissioning-status: new-status,
        completion-date: completion-date
      })
    )
    (ok true)
  )
)

;; Record ongoing monitoring data
(define-public (record-monitoring-data (facility-id uint) (monitoring-month uint) (energy-efficiency uint) (system-uptime uint) (maintenance-issues uint) (performance-rating uint) (cost-savings uint) (monitoring-notes (string-ascii 500)))
  (let (
    (facility-data (unwrap! (map-get? facilities { facility-id: facility-id }) err-not-found))
  )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get commissioning-agent facility-data))) err-unauthorized)
    (map-set ongoing-monitoring
      { facility-id: facility-id, monitoring-month: monitoring-month }
      {
        energy-efficiency: energy-efficiency,
        system-uptime: system-uptime,
        maintenance-issues: maintenance-issues,
        performance-rating: performance-rating,
        cost-savings: cost-savings,
        monitoring-notes: monitoring-notes
      }
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get facility information
(define-read-only (get-facility (facility-id uint))
  (map-get? facilities { facility-id: facility-id })
)

;; Get building system details
(define-read-only (get-building-system (system-id uint))
  (map-get? building-systems { system-id: system-id })
)

;; Get performance test results
(define-read-only (get-performance-test (test-id uint))
  (map-get? performance-tests { test-id: test-id })
)

;; Get commissioning document
(define-read-only (get-commissioning-document (document-id uint))
  (map-get? commissioning-documents { document-id: document-id })
)

;; Get monitoring data
(define-read-only (get-monitoring-data (facility-id uint) (monitoring-month uint))
  (map-get? ongoing-monitoring { facility-id: facility-id, monitoring-month: monitoring-month })
)

;; Get next facility ID
(define-read-only (get-next-facility-id)
  (var-get next-facility-id)
)

;; Get next system ID
(define-read-only (get-next-system-id)
  (var-get next-system-id)
)

;; Get next test ID
(define-read-only (get-next-test-id)
  (var-get next-test-id)
)

;; Get next document ID
(define-read-only (get-next-document-id)
  (var-get next-document-id)
)


;; title: facility-commissioning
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

