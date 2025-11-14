;; Relief Equipment Rental System
;; A blockchain-based solution for NGOs to coordinate shared logistics equipment

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-equipment-unavailable (err u105))
(define-constant err-insufficient-payment (err u106))
(define-constant err-rental-not-active (err u107))
(define-constant err-rental-expired (err u108))
(define-constant err-invalid-parameters (err u109))
(define-constant err-equipment-in-use (err u110))

;; Equipment status codes
(define-constant status-available u1)
(define-constant status-rented u2)
(define-constant status-maintenance u3)
(define-constant status-retired u4)

;; Rental status codes
(define-constant rental-pending u1)
(define-constant rental-active u2)
(define-constant rental-completed u3)
(define-constant rental-cancelled u4)

;; Payment types
(define-constant payment-rental-fee u1)
(define-constant payment-security-deposit u2)
(define-constant payment-penalty u3)
(define-constant payment-maintenance u4)

;; Data Variables
(define-data-var equipment-id-nonce uint u0)
(define-data-var rental-id-nonce uint u0)
(define-data-var payment-id-nonce uint u0)
(define-data-var maintenance-id-nonce uint u0)
(define-data-var total-equipment-count uint u0)
(define-data-var total-rental-count uint u0)
(define-data-var platform-fee-percentage uint u5)

;; Data Maps

;; Organization registry
(define-map organizations
  principal
  {
    name: (string-ascii 100),
    registered-at: uint,
    total-rentals: uint,
    reputation-score: uint,
    is-active: bool
  }
)

;; Equipment registry
(define-map equipment
  uint
  {
    equipment-type: (string-ascii 50),
    description: (string-ascii 200),
    owner: principal,
    current-holder: principal,
    status: uint,
    location: (string-ascii 100),
    daily-rate: uint,
    security-deposit: uint,
    condition-rating: uint,
    total-rental-days: uint,
    last-maintenance: uint,
    created-at: uint
  }
)

;; Rental agreements
(define-map rentals
  uint
  {
    equipment-id: uint,
    renter: principal,
    owner: principal,
    start-block: uint,
    end-block: uint,
    daily-rate: uint,
    security-deposit-paid: uint,
    total-amount-paid: uint,
    status: uint,
    actual-end-block: (optional uint),
    condition-at-return: (optional uint),
    penalty-amount: uint
  }
)

;; Payment records
(define-map payments
  uint
  {
    rental-id: uint,
    payer: principal,
    recipient: principal,
    amount: uint,
    payment-type: uint,
    block-height: uint,
    description: (string-ascii 100)
  }
)

;; Maintenance records
(define-map maintenance-logs
  uint
  {
    equipment-id: uint,
    performed-by: principal,
    maintenance-type: (string-ascii 50),
    description: (string-ascii 200),
    cost: uint,
    block-height: uint,
    next-maintenance-due: uint
  }
)

;; Equipment availability index
(define-map equipment-by-owner
  { owner: principal, equipment-id: uint }
  bool
)

;; Active rentals by equipment
(define-map active-rental-by-equipment
  uint
  (optional uint)
)

;; Private Functions

(define-private (calculate-rental-cost (daily-rate uint) (days uint))
  (* daily-rate days)
)

(define-private (calculate-penalty (daily-rate uint) (days-late uint))
  (* daily-rate (/ (* days-late u150) u100))
)

(define-private (calculate-duration-in-days (start-block uint) (end-block uint))
  (/ (- end-block start-block) u144)
)

(define-private (is-equipment-owner (equipment-id uint) (caller principal))
  (match (map-get? equipment equipment-id)
    equipment-data (is-eq (get owner equipment-data) caller)
    false
  )
)

(define-private (is-rental-active (rental-id uint))
  (match (map-get? rentals rental-id)
    rental-data (is-eq (get status rental-data) rental-active)
    false
  )
)

;; Public Functions - Organization Management

(define-public (register-organization (name (string-ascii 100)))
  (let
    (
      (caller tx-sender)
      (current-block stacks-block-height)
    )
    (asserts! (is-none (map-get? organizations caller)) err-already-exists)
    (ok (map-set organizations caller {
      name: name,
      registered-at: current-block,
      total-rentals: u0,
      reputation-score: u100,
      is-active: true
    }))
  )
)

(define-public (update-organization-status (organization principal) (active bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? organizations organization)
      org-data
        (ok (map-set organizations organization
          (merge org-data { is-active: active })
        ))
      err-not-found
    )
  )
)

;; Public Functions - Equipment Management

(define-public (register-equipment
  (equipment-type (string-ascii 50))
  (description (string-ascii 200))
  (location (string-ascii 100))
  (daily-rate uint)
  (security-deposit uint)
)
  (let
    (
      (new-equipment-id (+ (var-get equipment-id-nonce) u1))
      (caller tx-sender)
      (current-block stacks-block-height)
    )
    (asserts! (> daily-rate u0) err-invalid-parameters)
    (asserts! (> security-deposit u0) err-invalid-parameters)
    
    (map-set equipment new-equipment-id {
      equipment-type: equipment-type,
      description: description,
      owner: caller,
      current-holder: caller,
      status: status-available,
      location: location,
      daily-rate: daily-rate,
      security-deposit: security-deposit,
      condition-rating: u100,
      total-rental-days: u0,
      last-maintenance: current-block,
      created-at: current-block
    })
    
    (map-set equipment-by-owner { owner: caller, equipment-id: new-equipment-id } true)
    (var-set equipment-id-nonce new-equipment-id)
    (var-set total-equipment-count (+ (var-get total-equipment-count) u1))
    
    (ok new-equipment-id)
  )
)

(define-public (update-equipment-status (equipment-id uint) (new-status uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-equipment-owner equipment-id caller) err-unauthorized)
    (asserts! (<= new-status status-retired) err-invalid-status)
    
    (match (map-get? equipment equipment-id)
      equipment-data
        (begin
          (asserts! (is-none (map-get? active-rental-by-equipment equipment-id)) err-equipment-in-use)
          (ok (map-set equipment equipment-id
            (merge equipment-data { status: new-status })
          ))
        )
      err-not-found
    )
  )
)

(define-public (update-equipment-location (equipment-id uint) (new-location (string-ascii 100)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-equipment-owner equipment-id caller) err-unauthorized)
    
    (match (map-get? equipment equipment-id)
      equipment-data
        (ok (map-set equipment equipment-id
          (merge equipment-data { location: new-location })
        ))
      err-not-found
    )
  )
)

(define-public (update-equipment-rates (equipment-id uint) (new-daily-rate uint) (new-deposit uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-equipment-owner equipment-id caller) err-unauthorized)
    (asserts! (> new-daily-rate u0) err-invalid-parameters)
    (asserts! (> new-deposit u0) err-invalid-parameters)
    
    (match (map-get? equipment equipment-id)
      equipment-data
        (begin
          (asserts! (is-eq (get status equipment-data) status-available) err-equipment-unavailable)
          (ok (map-set equipment equipment-id
            (merge equipment-data {
              daily-rate: new-daily-rate,
              security-deposit: new-deposit
            })
          ))
        )
      err-not-found
    )
  )
)

;; Public Functions - Rental Management

(define-public (create-rental-request
  (equipment-id uint)
  (duration-days uint)
)
  (let
    (
      (new-rental-id (+ (var-get rental-id-nonce) u1))
      (caller tx-sender)
      (current-block stacks-block-height)
      (start-block current-block)
      (end-block (+ current-block (* duration-days u144)))
    )
    (asserts! (> duration-days u0) err-invalid-parameters)
    
    (match (map-get? equipment equipment-id)
      equipment-data
        (begin
          (asserts! (is-eq (get status equipment-data) status-available) err-equipment-unavailable)
          (asserts! (not (is-eq (get owner equipment-data) caller)) err-unauthorized)
          (asserts! (is-none (map-get? active-rental-by-equipment equipment-id)) err-equipment-unavailable)
          
          (let
            (
              (total-cost (calculate-rental-cost (get daily-rate equipment-data) duration-days))
              (deposit-amount (get security-deposit equipment-data))
            )
            
            (try! (stx-transfer? (+ total-cost deposit-amount) caller (as-contract tx-sender)))
            
            (map-set rentals new-rental-id {
              equipment-id: equipment-id,
              renter: caller,
              owner: (get owner equipment-data),
              start-block: start-block,
              end-block: end-block,
              daily-rate: (get daily-rate equipment-data),
              security-deposit-paid: deposit-amount,
              total-amount-paid: total-cost,
              status: rental-active,
              actual-end-block: none,
              condition-at-return: none,
              penalty-amount: u0
            })
            
            (map-set equipment equipment-id
              (merge equipment-data {
                status: status-rented,
                current-holder: caller
              })
            )
            
            (map-set active-rental-by-equipment equipment-id (some new-rental-id))
            
            (let
              (
                (payment-id (+ (var-get payment-id-nonce) u1))
              )
              (map-set payments payment-id {
                rental-id: new-rental-id,
                payer: caller,
                recipient: (get owner equipment-data),
                amount: total-cost,
                payment-type: payment-rental-fee,
                block-height: current-block,
                description: "Rental payment"
              })
              (var-set payment-id-nonce payment-id)
            )
            
            (var-set rental-id-nonce new-rental-id)
            (var-set total-rental-count (+ (var-get total-rental-count) u1))
            
            (ok new-rental-id)
          )
        )
      err-not-found
    )
  )
)

(define-public (complete-rental (rental-id uint) (condition-rating uint))
  (let
    (
      (caller tx-sender)
      (current-block stacks-block-height)
    )
    (asserts! (<= condition-rating u100) err-invalid-parameters)
    
    (match (map-get? rentals rental-id)
      rental-data
        (begin
          (asserts! (is-eq (get renter rental-data) caller) err-unauthorized)
          (asserts! (is-eq (get status rental-data) rental-active) err-rental-not-active)
          
          (let
            (
              (equipment-id (get equipment-id rental-data))
              (end-block (get end-block rental-data))
              (days-late (if (> current-block end-block)
                           (calculate-duration-in-days end-block current-block)
                           u0))
              (penalty (if (> days-late u0)
                          (calculate-penalty (get daily-rate rental-data) days-late)
                          u0))
            )
            
            (if (> penalty u0)
              (try! (stx-transfer? penalty caller (as-contract tx-sender)))
              true
            )
            
            (match (map-get? equipment equipment-id)
              equipment-data
                (begin
                  (map-set equipment equipment-id
                    (merge equipment-data {
                      status: status-available,
                      current-holder: (get owner equipment-data),
                      condition-rating: condition-rating,
                      total-rental-days: (+ (get total-rental-days equipment-data)
                                           (calculate-duration-in-days (get start-block rental-data) current-block))
                    })
                  )
                  
                  (map-set rentals rental-id
                    (merge rental-data {
                      status: rental-completed,
                      actual-end-block: (some current-block),
                      condition-at-return: (some condition-rating),
                      penalty-amount: penalty
                    })
                  )
                  
                  (map-delete active-rental-by-equipment equipment-id)
                  
                  (try! (as-contract (stx-transfer? (get security-deposit-paid rental-data)
                                                    tx-sender
                                                    (get renter rental-data))))
                  
                  (if (> penalty u0)
                    (let
                      (
                        (payment-id (+ (var-get payment-id-nonce) u1))
                      )
                      (map-set payments payment-id {
                        rental-id: rental-id,
                        payer: caller,
                        recipient: (get owner rental-data),
                        amount: penalty,
                        payment-type: payment-penalty,
                        block-height: current-block,
                        description: "Late return penalty"
                      })
                      (var-set payment-id-nonce payment-id)
                      (ok true)
                    )
                    (ok true)
                  )
                )
              err-not-found
            )
          )
        )
      err-not-found
    )
  )
)

(define-public (extend-rental (rental-id uint) (additional-days uint))
  (let
    (
      (caller tx-sender)
      (current-block stacks-block-height)
    )
    (asserts! (> additional-days u0) err-invalid-parameters)
    
    (match (map-get? rentals rental-id)
      rental-data
        (begin
          (asserts! (is-eq (get renter rental-data) caller) err-unauthorized)
          (asserts! (is-eq (get status rental-data) rental-active) err-rental-not-active)
          
          (let
            (
              (additional-cost (calculate-rental-cost (get daily-rate rental-data) additional-days))
              (new-end-block (+ (get end-block rental-data) (* additional-days u144)))
            )
            
            (try! (stx-transfer? additional-cost caller (as-contract tx-sender)))
            
            (map-set rentals rental-id
              (merge rental-data {
                end-block: new-end-block,
                total-amount-paid: (+ (get total-amount-paid rental-data) additional-cost)
              })
            )
            
            (let
              (
                (payment-id (+ (var-get payment-id-nonce) u1))
              )
              (map-set payments payment-id {
                rental-id: rental-id,
                payer: caller,
                recipient: (get owner rental-data),
                amount: additional-cost,
                payment-type: payment-rental-fee,
                block-height: current-block,
                description: "Rental extension payment"
              })
              (var-set payment-id-nonce payment-id)
            )
            
            (ok true)
          )
        )
      err-not-found
    )
  )
)

;; Public Functions - Maintenance Management

(define-public (log-maintenance
  (equipment-id uint)
  (maintenance-type (string-ascii 50))
  (description (string-ascii 200))
  (cost uint)
  (next-maintenance-blocks uint)
)
  (let
    (
      (caller tx-sender)
      (new-maintenance-id (+ (var-get maintenance-id-nonce) u1))
      (current-block stacks-block-height)
    )
    (asserts! (is-equipment-owner equipment-id caller) err-unauthorized)
    
    (match (map-get? equipment equipment-id)
      equipment-data
        (begin
          (map-set maintenance-logs new-maintenance-id {
            equipment-id: equipment-id,
            performed-by: caller,
            maintenance-type: maintenance-type,
            description: description,
            cost: cost,
            block-height: current-block,
            next-maintenance-due: (+ current-block next-maintenance-blocks)
          })
          
          (map-set equipment equipment-id
            (merge equipment-data {
              last-maintenance: current-block
            })
          )
          
          (var-set maintenance-id-nonce new-maintenance-id)
          
          (ok new-maintenance-id)
        )
      err-not-found
    )
  )
)

;; Read-only Functions

(define-read-only (get-equipment-details (equipment-id uint))
  (map-get? equipment equipment-id)
)

(define-read-only (get-rental-details (rental-id uint))
  (map-get? rentals rental-id)
)

(define-read-only (get-organization-details (organization principal))
  (map-get? organizations organization)
)

(define-read-only (get-payment-details (payment-id uint))
  (map-get? payments payment-id)
)

(define-read-only (get-maintenance-log (maintenance-id uint))
  (map-get? maintenance-logs maintenance-id)
)

(define-read-only (get-active-rental-for-equipment (equipment-id uint))
  (map-get? active-rental-by-equipment equipment-id)
)

(define-read-only (is-equipment-available (equipment-id uint))
  (match (map-get? equipment equipment-id)
    equipment-data
      (and
        (is-eq (get status equipment-data) status-available)
        (is-none (map-get? active-rental-by-equipment equipment-id))
      )
    false
  )
)

(define-read-only (get-equipment-count)
  (var-get total-equipment-count)
)

(define-read-only (get-rental-count)
  (var-get total-rental-count)
)

(define-read-only (get-platform-fee-percentage)
  (var-get platform-fee-percentage)
)

(define-read-only (calculate-rental-quote (equipment-id uint) (duration-days uint))
  (match (map-get? equipment equipment-id)
    equipment-data
      (ok {
        rental-cost: (calculate-rental-cost (get daily-rate equipment-data) duration-days),
        security-deposit: (get security-deposit equipment-data),
        total-upfront: (+ (calculate-rental-cost (get daily-rate equipment-data) duration-days)
                         (get security-deposit equipment-data))
      })
    err-not-found
  )
)

(define-read-only (get-contract-owner)
  contract-owner
)

;; title: equipment-rental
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

