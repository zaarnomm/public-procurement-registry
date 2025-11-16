;; Public Procurement Registry Smart Contract
;; A blockchain-based system for tracking and verifying government procurement contracts

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-awarded (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-deadline-passed (err u106))
(define-constant err-not-open (err u107))
(define-constant err-invalid-bid (err u108))
(define-constant err-already-exists (err u109))
(define-constant err-invalid-milestone (err u110))
(define-constant err-not-awarded (err u111))

;; Status constants
(define-constant status-open "open")
(define-constant status-awarded "awarded")
(define-constant status-completed "completed")
(define-constant status-cancelled "cancelled")

;; Data Variables
(define-data-var contract-counter uint u0)
(define-data-var bid-counter uint u0)
(define-data-var milestone-counter uint u0)
(define-data-var audit-counter uint u0)
(define-data-var document-counter uint u0)

;; Data Maps

;; Main procurement contracts storage
(define-map procurement-contracts
  uint
  {
    contract-id: uint,
    agency: principal,
    budget: uint,
    description: (string-ascii 500),
    category: (string-ascii 100),
    created-at: uint,
    deadline: uint,
    status: (string-ascii 20),
    awarded-to: (optional principal),
    total-bids: uint
  }
)

;; Bid submissions storage
(define-map bids
  uint
  {
    bid-id: uint,
    contract-id: uint,
    bidder: principal,
    amount: uint,
    submitted-at: uint,
    notes: (string-ascii 200)
  }
)

;; Contract bids index - maps contract-id to list of bid-ids
(define-map contract-bid-index
  { contract-id: uint, bid-index: uint }
  uint
)

;; Milestones for contract execution tracking
(define-map milestones
  uint
  {
    milestone-id: uint,
    contract-id: uint,
    description: (string-ascii 300),
    completed: bool,
    verified: bool,
    payment-amount: uint,
    completed-at: uint
  }
)

;; Contract milestone index
(define-map contract-milestone-index
  { contract-id: uint, milestone-index: uint }
  uint
)

(define-map contract-milestone-count
  uint
  uint
)

;; Audit records
(define-map audits
  uint
  {
    audit-id: uint,
    contract-id: uint,
    auditor: principal,
    findings: (string-ascii 500),
    compliant: bool,
    audited-at: uint
  }
)

;; Document hashes for procurement documents
(define-map documents
  uint
  {
    document-id: uint,
    contract-id: uint,
    document-hash: (buff 32),
    document-type: (string-ascii 50),
    uploaded-by: principal,
    uploaded-at: uint
  }
)

;; Authorized agencies list
(define-map authorized-agencies
  principal
  bool
)

;; Authorized auditors list
(define-map authorized-auditors
  principal
  bool
)

;; Vendor registration
(define-map registered-vendors
  principal
  {
    vendor-name: (string-ascii 100),
    registration-date: uint,
    total-bids: uint,
    total-wins: uint
  }
)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-authorized-agency (agency principal))
  (default-to false (map-get? authorized-agencies agency))
)

(define-private (is-authorized-auditor (auditor principal))
  (default-to false (map-get? authorized-auditors auditor))
)

;; Public Functions

;; Administrative Functions

(define-public (add-authorized-agency (agency principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set authorized-agencies agency true))
  )
)

(define-public (remove-authorized-agency (agency principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set authorized-agencies agency false))
  )
)

(define-public (add-authorized-auditor (auditor principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set authorized-auditors auditor true))
  )
)

(define-public (remove-authorized-auditor (auditor principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set authorized-auditors auditor false))
  )
)

;; Vendor Management

(define-public (register-vendor (vendor-name (string-ascii 100)))
  (let
    (
      (vendor tx-sender)
    )
    (asserts! (is-none (map-get? registered-vendors vendor)) err-already-exists)
    (ok (map-set registered-vendors vendor {
      vendor-name: vendor-name,
      registration-date: stacks-block-height,
      total-bids: u0,
      total-wins: u0
    }))
  )
)

;; Procurement Contract Management

(define-public (register-procurement-contract 
    (budget uint)
    (description (string-ascii 500))
    (category (string-ascii 100))
    (deadline uint)
  )
  (let
    (
      (new-contract-id (+ (var-get contract-counter) u1))
      (agency tx-sender)
    )
    (asserts! (is-authorized-agency agency) err-unauthorized)
    (asserts! (> budget u0) err-invalid-amount)
    (asserts! (> deadline stacks-block-height) err-deadline-passed)
    
    (map-set procurement-contracts new-contract-id {
      contract-id: new-contract-id,
      agency: agency,
      budget: budget,
      description: description,
      category: category,
      created-at: stacks-block-height,
      deadline: deadline,
      status: status-open,
      awarded-to: none,
      total-bids: u0
    })
    
    (var-set contract-counter new-contract-id)
    (ok new-contract-id)
  )
)

(define-public (submit-bid
    (contract-id uint)
    (amount uint)
    (notes (string-ascii 200))
  )
  (let
    (
      (contract (unwrap! (map-get? procurement-contracts contract-id) err-not-found))
      (bidder tx-sender)
      (new-bid-id (+ (var-get bid-counter) u1))
      (current-bids (get total-bids contract))
    )
    (asserts! (is-some (map-get? registered-vendors bidder)) err-unauthorized)
    (asserts! (is-eq (get status contract) status-open) err-not-open)
    (asserts! (<= stacks-block-height (get deadline contract)) err-deadline-passed)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount (get budget contract)) err-invalid-bid)
    
    (map-set bids new-bid-id {
      bid-id: new-bid-id,
      contract-id: contract-id,
      bidder: bidder,
      amount: amount,
      submitted-at: stacks-block-height,
      notes: notes
    })
    
    (map-set contract-bid-index 
      { contract-id: contract-id, bid-index: current-bids }
      new-bid-id
    )
    
    (map-set procurement-contracts contract-id
      (merge contract { total-bids: (+ current-bids u1) })
    )
    
    (let
      (
        (vendor-data (unwrap! (map-get? registered-vendors bidder) err-not-found))
      )
      (map-set registered-vendors bidder
        (merge vendor-data { total-bids: (+ (get total-bids vendor-data) u1) })
      )
    )
    
    (var-set bid-counter new-bid-id)
    (ok new-bid-id)
  )
)

(define-public (award-contract
    (contract-id uint)
    (winner principal)
  )
  (let
    (
      (contract (unwrap! (map-get? procurement-contracts contract-id) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get agency contract)) (is-contract-owner)) err-unauthorized)
    (asserts! (is-eq (get status contract) status-open) err-not-open)
    (asserts! (is-some (map-get? registered-vendors winner)) err-unauthorized)
    
    (map-set procurement-contracts contract-id
      (merge contract {
        status: status-awarded,
        awarded-to: (some winner)
      })
    )
    
    (let
      (
        (vendor-data (unwrap! (map-get? registered-vendors winner) err-not-found))
      )
      (map-set registered-vendors winner
        (merge vendor-data { total-wins: (+ (get total-wins vendor-data) u1) })
      )
    )
    
    (ok true)
  )
)

(define-public (add-milestone
    (contract-id uint)
    (description (string-ascii 300))
    (payment-amount uint)
  )
  (let
    (
      (contract (unwrap! (map-get? procurement-contracts contract-id) err-not-found))
      (new-milestone-id (+ (var-get milestone-counter) u1))
      (milestone-count (default-to u0 (map-get? contract-milestone-count contract-id)))
    )
    (asserts! (is-eq (get status contract) status-awarded) err-not-awarded)
    (asserts! (or 
      (is-eq tx-sender (get agency contract))
      (is-eq (some tx-sender) (get awarded-to contract))
      (is-contract-owner)
    ) err-unauthorized)
    
    (map-set milestones new-milestone-id {
      milestone-id: new-milestone-id,
      contract-id: contract-id,
      description: description,
      completed: false,
      verified: false,
      payment-amount: payment-amount,
      completed-at: u0
    })
    
    (map-set contract-milestone-index
      { contract-id: contract-id, milestone-index: milestone-count }
      new-milestone-id
    )
    
    (map-set contract-milestone-count contract-id (+ milestone-count u1))
    
    (var-set milestone-counter new-milestone-id)
    (ok new-milestone-id)
  )
)

(define-public (complete-milestone
    (milestone-id uint)
  )
  (let
    (
      (milestone (unwrap! (map-get? milestones milestone-id) err-not-found))
      (contract (unwrap! (map-get? procurement-contracts (get contract-id milestone)) err-not-found))
    )
    (asserts! (is-eq (some tx-sender) (get awarded-to contract)) err-unauthorized)
    (asserts! (not (get completed milestone)) err-invalid-milestone)
    
    (ok (map-set milestones milestone-id
      (merge milestone {
        completed: true,
        completed-at: stacks-block-height
      })
    ))
  )
)

(define-public (verify-milestone
    (milestone-id uint)
  )
  (let
    (
      (milestone (unwrap! (map-get? milestones milestone-id) err-not-found))
      (contract (unwrap! (map-get? procurement-contracts (get contract-id milestone)) err-not-found))
    )
    (asserts! (or 
      (is-eq tx-sender (get agency contract))
      (is-authorized-auditor tx-sender)
      (is-contract-owner)
    ) err-unauthorized)
    (asserts! (get completed milestone) err-invalid-milestone)
    
    (ok (map-set milestones milestone-id
      (merge milestone { verified: true })
    ))
  )
)

(define-public (complete-contract
    (contract-id uint)
  )
  (let
    (
      (contract (unwrap! (map-get? procurement-contracts contract-id) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get agency contract)) (is-contract-owner)) err-unauthorized)
    (asserts! (is-eq (get status contract) status-awarded) err-invalid-status)
    
    (ok (map-set procurement-contracts contract-id
      (merge contract { status: status-completed })
    ))
  )
)

(define-public (cancel-contract
    (contract-id uint)
  )
  (let
    (
      (contract (unwrap! (map-get? procurement-contracts contract-id) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get agency contract)) (is-contract-owner)) err-unauthorized)
    (asserts! (not (is-eq (get status contract) status-completed)) err-invalid-status)
    
    (ok (map-set procurement-contracts contract-id
      (merge contract { status: status-cancelled })
    ))
  )
)

;; Audit Functions

(define-public (submit-audit
    (contract-id uint)
    (findings (string-ascii 500))
    (compliant bool)
  )
  (let
    (
      (contract (unwrap! (map-get? procurement-contracts contract-id) err-not-found))
      (auditor tx-sender)
      (new-audit-id (+ (var-get audit-counter) u1))
    )
    (asserts! (is-authorized-auditor auditor) err-unauthorized)
    
    (map-set audits new-audit-id {
      audit-id: new-audit-id,
      contract-id: contract-id,
      auditor: auditor,
      findings: findings,
      compliant: compliant,
      audited-at: stacks-block-height
    })
    
    (var-set audit-counter new-audit-id)
    (ok new-audit-id)
  )
)

;; Document Management

(define-public (add-document
    (contract-id uint)
    (document-hash (buff 32))
    (document-type (string-ascii 50))
  )
  (let
    (
      (contract (unwrap! (map-get? procurement-contracts contract-id) err-not-found))
      (new-document-id (+ (var-get document-counter) u1))
    )
    (asserts! (or 
      (is-eq tx-sender (get agency contract))
      (is-eq (some tx-sender) (get awarded-to contract))
      (is-contract-owner)
    ) err-unauthorized)
    
    (map-set documents new-document-id {
      document-id: new-document-id,
      contract-id: contract-id,
      document-hash: document-hash,
      document-type: document-type,
      uploaded-by: tx-sender,
      uploaded-at: stacks-block-height
    })
    
    (var-set document-counter new-document-id)
    (ok new-document-id)
  )
)

;; Read-only Functions

(define-read-only (get-contract (contract-id uint))
  (map-get? procurement-contracts contract-id)
)

(define-read-only (get-bid (bid-id uint))
  (map-get? bids bid-id)
)

(define-read-only (get-contract-bid (contract-id uint) (bid-index uint))
  (let
    (
      (bid-id (map-get? contract-bid-index { contract-id: contract-id, bid-index: bid-index }))
    )
    (match bid-id
      bid-value (map-get? bids bid-value)
      none
    )
  )
)

(define-read-only (get-milestone (milestone-id uint))
  (map-get? milestones milestone-id)
)

(define-read-only (get-contract-milestone (contract-id uint) (milestone-index uint))
  (let
    (
      (milestone-id (map-get? contract-milestone-index { contract-id: contract-id, milestone-index: milestone-index }))
    )
    (match milestone-id
      milestone-value (map-get? milestones milestone-value)
      none
    )
  )
)

(define-read-only (get-audit (audit-id uint))
  (map-get? audits audit-id)
)

(define-read-only (get-document (document-id uint))
  (map-get? documents document-id)
)

(define-read-only (get-vendor (vendor principal))
  (map-get? registered-vendors vendor)
)

(define-read-only (is-agency-authorized (agency principal))
  (is-authorized-agency agency)
)

(define-read-only (is-auditor-authorized (auditor principal))
  (is-authorized-auditor auditor)
)

(define-read-only (get-contract-count)
  (var-get contract-counter)
)

(define-read-only (get-bid-count)
  (var-get bid-counter)
)

(define-read-only (get-milestone-count)
  (var-get milestone-counter)
)

(define-read-only (get-audit-count)
  (var-get audit-counter)
)

(define-read-only (get-document-count)
  (var-get document-counter)
)

(define-read-only (get-contract-milestone-total (contract-id uint))
  (default-to u0 (map-get? contract-milestone-count contract-id))
)

;; title: procurement-registry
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

