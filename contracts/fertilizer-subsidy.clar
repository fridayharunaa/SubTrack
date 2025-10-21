;; SubTrack - Fertilizer Subsidy Transparency System
;; A comprehensive smart contract for tracking fertilizer subsidies to farmers
;; ensuring transparency, accountability, and preventing fraud in distribution

;; Constants for error codes
(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-FARMER-NOT-FOUND (err u102))
(define-constant ERR-FARMER-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-INSUFFICIENT-SUBSIDY (err u105))
(define-constant ERR-SUBSIDY-EXPIRED (err u106))
(define-constant ERR-INVALID-INPUT (err u107))
(define-constant ERR-DISTRIBUTION-NOT-FOUND (err u108))
(define-constant ERR-ALREADY-DISTRIBUTED (err u109))
(define-constant ERR-FARMER-NOT-ELIGIBLE (err u110))

;; Constants for access control
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-FARM-SIZE u100) ;; Minimum farm size in hectares
(define-constant MAX-SUBSIDY-AMOUNT u10000) ;; Maximum subsidy amount
(define-constant BLOCKS-PER-DAY u144) ;; Approximate blocks per day

;; Data structures

;; Farmer profile structure
(define-map farmers
  principal
  {
    name: (string-ascii 50),
    farm-id: (string-ascii 20),
    farm-size: uint, ;; in hectares
    crops: (string-ascii 100),
    registration-block: uint,
    is-eligible: bool,
    total-received: uint
  }
)

;; Subsidy allocation structure
(define-map subsidies
  principal
  {
    allocated-amount: uint,
    remaining-amount: uint,
    allocation-block: uint,
    expiry-block: uint,
    program-id: (string-ascii 20),
    is-active: bool
  }
)

;; Distribution record structure
(define-map distributions
  { farmer: principal, distribution-id: uint }
  {
    amount: uint,
    fertilizer-type: (string-ascii 50),
    distribution-block: uint,
    distributor: principal,
    verified: bool
  }
)

;; Administrator roles
(define-map administrators principal bool)

;; Distributor roles
(define-map distributors principal bool)

;; Program statistics
(define-data-var total-farmers uint u0)
(define-data-var total-subsidies-allocated uint u0)
(define-data-var total-subsidies-distributed uint u0)
(define-data-var next-distribution-id uint u1)
(define-data-var program-active bool true)

;; Initialize contract owner as administrator
(map-set administrators CONTRACT-OWNER true)

;; Helper functions

;; Check if caller is administrator
(define-private (is-administrator (user principal))
  (default-to false (map-get? administrators user))
)

;; Check if caller is distributor
(define-private (is-distributor (user principal))
  (default-to false (map-get? distributors user))
)

;; Validate string input is not empty - for names and farm IDs
(define-private (is-valid-string-50 (input (string-ascii 50)))
  (> (len input) u0)
)

;; Validate string input is not empty - for crops
(define-private (is-valid-string-100 (input (string-ascii 100)))
  (> (len input) u0)
)

;; Validate string input is not empty - for program IDs
(define-private (is-valid-string-20 (input (string-ascii 20)))
  (> (len input) u0)
)

;; Check if subsidy is expired
(define-private (is-subsidy-expired (expiry-block uint))
  (>= stacks-block-height expiry-block)
)

;; Administrative functions

;; Add administrator
(define-public (add-administrator (new-admin principal))
  (begin
    (asserts! (is-administrator tx-sender) ERR-NOT-AUTHORIZED)
    (ok (map-set administrators new-admin true))
  )
)

;; Remove administrator
(define-public (remove-administrator (admin principal))
  (begin
    (asserts! (is-administrator tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq admin CONTRACT-OWNER)) ERR-NOT-AUTHORIZED) ;; Cannot remove contract owner
    (ok (map-delete administrators admin))
  )
)

;; Add distributor
(define-public (add-distributor (new-distributor principal))
  (begin
    (asserts! (is-administrator tx-sender) ERR-NOT-AUTHORIZED)
    (ok (map-set distributors new-distributor true))
  )
)

;; Remove distributor
(define-public (remove-distributor (distributor principal))
  (begin
    (asserts! (is-administrator tx-sender) ERR-NOT-AUTHORIZED)
    (ok (map-delete distributors distributor))
  )
)

;; Toggle program active status
(define-public (toggle-program-status)
  (begin
    (asserts! (is-administrator tx-sender) ERR-NOT-AUTHORIZED)
    (ok (var-set program-active (not (var-get program-active))))
  )
)

;; Farmer management functions

;; Register a new farmer
(define-public (register-farmer 
                (name (string-ascii 50))
                (farm-id (string-ascii 20))
                (farm-size uint)
                (crops (string-ascii 100)))
  (let (
    (farmer tx-sender)
  )
    (asserts! (is-administrator tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? farmers farmer)) ERR-FARMER-ALREADY-EXISTS)
    (asserts! (is-valid-string-50 name) ERR-INVALID-INPUT)
    (asserts! (is-valid-string-20 farm-id) ERR-INVALID-INPUT)
    (asserts! (>= farm-size MIN-FARM-SIZE) ERR-INVALID-INPUT)
    (asserts! (is-valid-string-100 crops) ERR-INVALID-INPUT)
    
    (map-set farmers farmer {
      name: name,
      farm-id: farm-id,
      farm-size: farm-size,
      crops: crops,
      registration-block: stacks-block-height,
      is-eligible: true,
      total-received: u0
    })
    
    (var-set total-farmers (+ (var-get total-farmers) u1))
    (ok true)
  )
)

;; Update farmer eligibility
(define-public (update-farmer-eligibility (farmer principal) (eligible bool))
  (let (
    (farmer-data (unwrap! (map-get? farmers farmer) ERR-FARMER-NOT-FOUND))
  )
    (asserts! (is-administrator tx-sender) ERR-NOT-AUTHORIZED)
    (map-set farmers farmer (merge farmer-data { is-eligible: eligible }))
    (ok true)
  )
)

;; Subsidy management functions

;; Allocate subsidy to a farmer
(define-public (allocate-subsidy 
                (farmer principal)
                (amount uint)
                (validity-days uint)
                (program-id (string-ascii 20)))
  (let (
    (farmer-data (unwrap! (map-get? farmers farmer) ERR-FARMER-NOT-FOUND))
    (expiry-block (+ stacks-block-height (* validity-days BLOCKS-PER-DAY)))
  )
    (asserts! (is-administrator tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (var-get program-active) ERR-NOT-AUTHORIZED)
    (asserts! (get is-eligible farmer-data) ERR-FARMER-NOT-ELIGIBLE)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= amount MAX-SUBSIDY-AMOUNT) ERR-INVALID-AMOUNT)
    (asserts! (> validity-days u0) ERR-INVALID-INPUT)
    (asserts! (is-valid-string-20 program-id) ERR-INVALID-INPUT)
    
    (map-set subsidies farmer {
      allocated-amount: amount,
      remaining-amount: amount,
      allocation-block: stacks-block-height,
      expiry-block: expiry-block,
      program-id: program-id,
      is-active: true
    })
    
    (var-set total-subsidies-allocated (+ (var-get total-subsidies-allocated) amount))
    (ok true)
  )
)

;; Update subsidy allocation
(define-public (update-subsidy-amount (farmer principal) (new-amount uint))
  (let (
    (subsidy-data (unwrap! (map-get? subsidies farmer) ERR-FARMER-NOT-FOUND))
    (distributed-amount (- (get allocated-amount subsidy-data) (get remaining-amount subsidy-data)))
  )
    (asserts! (is-administrator tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> new-amount distributed-amount) ERR-INVALID-AMOUNT)
    (asserts! (<= new-amount MAX-SUBSIDY-AMOUNT) ERR-INVALID-AMOUNT)
    
    (map-set subsidies farmer (merge subsidy-data {
      allocated-amount: new-amount,
      remaining-amount: (- new-amount distributed-amount)
    }))
    
    (ok true)
  )
)

;; Distribution functions

;; Record fertilizer distribution to farmer
(define-public (record-distribution 
                (farmer principal)
                (amount uint)
                (fertilizer-type (string-ascii 50)))
  (let (
    (subsidy-data (unwrap! (map-get? subsidies farmer) ERR-FARMER-NOT-FOUND))
    (farmer-data (unwrap! (map-get? farmers farmer) ERR-FARMER-NOT-FOUND))
    (distribution-id (var-get next-distribution-id))
  )
    (asserts! (or (is-administrator tx-sender) (is-distributor tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (var-get program-active) ERR-NOT-AUTHORIZED)
    (asserts! (get is-eligible farmer-data) ERR-FARMER-NOT-ELIGIBLE)
    (asserts! (get is-active subsidy-data) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-subsidy-expired (get expiry-block subsidy-data))) ERR-SUBSIDY-EXPIRED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= amount (get remaining-amount subsidy-data)) ERR-INSUFFICIENT-SUBSIDY)
    (asserts! (is-valid-string-50 fertilizer-type) ERR-INVALID-INPUT)
    
    ;; Record the distribution
    (map-set distributions 
      { farmer: farmer, distribution-id: distribution-id }
      {
        amount: amount,
        fertilizer-type: fertilizer-type,
        distribution-block: stacks-block-height,
        distributor: tx-sender,
        verified: true
      }
    )
    
    ;; Update subsidy remaining amount
    (map-set subsidies farmer (merge subsidy-data {
      remaining-amount: (- (get remaining-amount subsidy-data) amount)
    }))
    
    ;; Update farmer total received
    (map-set farmers farmer (merge farmer-data {
      total-received: (+ (get total-received farmer-data) amount)
    }))
    
    ;; Update global statistics
    (var-set total-subsidies-distributed (+ (var-get total-subsidies-distributed) amount))
    (var-set next-distribution-id (+ distribution-id u1))
    
    (ok distribution-id)
  )
)

;; Query functions (read-only)

;; Get farmer details
(define-read-only (get-farmer (farmer principal))
  (map-get? farmers farmer)
)

;; Get subsidy details
(define-read-only (get-subsidy (farmer principal))
  (map-get? subsidies farmer)
)

;; Get distribution details
(define-read-only (get-distribution (farmer principal) (distribution-id uint))
  (map-get? distributions { farmer: farmer, distribution-id: distribution-id })
)

;; Get program statistics
(define-read-only (get-program-stats)
  {
    total-farmers: (var-get total-farmers),
    total-subsidies-allocated: (var-get total-subsidies-allocated),
    total-subsidies-distributed: (var-get total-subsidies-distributed),
    program-active: (var-get program-active),
    current-distribution-id: (var-get next-distribution-id)
  }
)

;; Check if user is administrator
(define-read-only (check-administrator (user principal))
  (is-administrator user)
)

;; Check if user is distributor
(define-read-only (check-distributor (user principal))
  (is-distributor user)
)

;; Get farmer subsidy summary
(define-read-only (get-farmer-summary (farmer principal))
  (match (map-get? farmers farmer)
    farmer-info (some {
      farmer-details: farmer-info,
      subsidy-details: (map-get? subsidies farmer),
      utilization-rate: (match (map-get? subsidies farmer)
        subsidy-info (if (> (get allocated-amount subsidy-info) u0)
          (/ (* (- (get allocated-amount subsidy-info) (get remaining-amount subsidy-info)) u100)
             (get allocated-amount subsidy-info))
          u0
        )
        u0
      )
    })
    none
  )
)

;; Emergency functions

;; Deactivate subsidy (emergency)
(define-public (deactivate-subsidy (farmer principal))
  (let (
    (subsidy-data (unwrap! (map-get? subsidies farmer) ERR-FARMER-NOT-FOUND))
  )
    (asserts! (is-administrator tx-sender) ERR-NOT-AUTHORIZED)
    (map-set subsidies farmer (merge subsidy-data { is-active: false }))
    (ok true)
  )
)

;; title: fertilizer-subsidy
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

