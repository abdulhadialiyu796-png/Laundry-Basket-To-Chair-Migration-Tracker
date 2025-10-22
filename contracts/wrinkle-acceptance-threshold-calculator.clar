;; title: wrinkle-acceptance-threshold-calculator
;; version: 1.0.0
;; summary: Determines at what point ironing becomes optional
;; description: Calculates wrinkle acceptance thresholds based on garment type, event importance, and time

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-garment (err u201))
(define-constant err-invalid-event (err u202))
(define-constant err-invalid-wrinkle-score (err u203))
(define-constant err-user-not-found (err u204))
(define-constant err-garment-not-found (err u205))

;; Garment type constants
(define-constant garment-tshirt u1)
(define-constant garment-dress-shirt u2)
(define-constant garment-pants u3)
(define-constant garment-jeans u4)
(define-constant garment-dress u5)
(define-constant garment-suit u6)

;; Event importance constants
(define-constant event-casual u1)
(define-constant event-work u2)
(define-constant event-meeting u3)
(define-constant event-date u4)
(define-constant event-wedding u5)

;; Threshold constants
(define-constant max-wrinkle-score u100)
(define-constant base-threshold u50)
(define-constant time-factor u5) ;; wrinkle accumulation per hour

;; data vars
(define-data-var total-garments-tracked uint u0)
(define-data-var total-calculations uint u0)

;; data maps

;; Stores garment base wrinkle tolerance
(define-map garment-tolerance
  { garment-type: uint }
  { 
    base-tolerance: uint,
    ironing-priority: uint,
    fabric-resilience: uint
  }
)

;; Stores event importance weights
(define-map event-weights
  { event-type: uint }
  {
    importance-multiplier: uint,
    acceptability-threshold: uint
  }
)

;; Stores user's personal threshold preferences
(define-map user-preferences
  { user: principal }
  {
    strictness-level: uint,
    default-tolerance: uint,
    total-garments: uint,
    total-ironed: uint,
    registered-block: uint
  }
)

;; Stores garment tracking data
(define-map garment-tracking
  { user: principal, garment-id: uint }
  {
    garment-type: uint,
    time-on-chair: uint,
    current-wrinkle-score: uint,
    times-worn-wrinkled: uint,
    last-ironed: uint
  }
)

;; Stores calculation history
(define-map calculation-history
  { user: principal, calculation-id: uint }
  {
    garment-type: uint,
    event-type: uint,
    wrinkle-score: uint,
    threshold: uint,
    needs-ironing: bool,
    block-height: uint
  }
)

;; public functions

;; Initialize user profile with preferences
(define-public (register-user (strictness uint))
  (let
    (
      (user tx-sender)
    )
    (asserts! (<= strictness u10) err-invalid-wrinkle-score)
    (map-set user-preferences
      { user: user }
      {
        strictness-level: strictness,
        default-tolerance: (+ base-threshold (* strictness u5)),
        total-garments: u0,
        total-ironed: u0,
        registered-block: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Add a garment to tracking
(define-public (add-garment (garment-type uint))
  (let
    (
      (user tx-sender)
      (prefs (unwrap! (map-get? user-preferences { user: user }) err-user-not-found))
      (garment-id (+ (get total-garments prefs) u1))
    )
    (asserts! (and (>= garment-type u1) (<= garment-type u6)) err-invalid-garment)
    
    (map-set garment-tracking
      { user: user, garment-id: garment-id }
      {
        garment-type: garment-type,
        time-on-chair: u0,
        current-wrinkle-score: u0,
        times-worn-wrinkled: u0,
        last-ironed: stacks-block-height
      }
    )
    
    (map-set user-preferences
      { user: user }
      (merge prefs { total-garments: garment-id })
    )
    
    (var-set total-garments-tracked (+ (var-get total-garments-tracked) u1))
    (ok garment-id)
  )
)

;; Update garment wrinkle score based on time
(define-public (update-wrinkle-score (garment-id uint) (hours-on-chair uint))
  (let
    (
      (user tx-sender)
      (garment (unwrap! (map-get? garment-tracking { user: user, garment-id: garment-id }) err-garment-not-found))
      (new-score (min max-wrinkle-score (+ (get current-wrinkle-score garment) (* hours-on-chair time-factor))))
    )
    (map-set garment-tracking
      { user: user, garment-id: garment-id }
      (merge garment 
        { 
          time-on-chair: (+ (get time-on-chair garment) hours-on-chair),
          current-wrinkle-score: new-score
        }
      )
    )
    (ok new-score)
  )
)

;; Calculate if ironing is needed
(define-public (calculate-threshold (garment-id uint) (event-type uint))
  (let
    (
      (user tx-sender)
      (garment (unwrap! (map-get? garment-tracking { user: user, garment-id: garment-id }) err-garment-not-found))
      (prefs (unwrap! (map-get? user-preferences { user: user }) err-user-not-found))
      (garment-type (get garment-type garment))
      (wrinkle-score (get current-wrinkle-score garment))
      (threshold (calculate-acceptance-threshold garment-type event-type (get strictness-level prefs)))
      (needs-iron (> wrinkle-score threshold))
      (calc-id (+ (var-get total-calculations) u1))
    )
    (asserts! (and (>= event-type u1) (<= event-type u5)) err-invalid-event)
    
    ;; Store calculation history
    (map-set calculation-history
      { user: user, calculation-id: calc-id }
      {
        garment-type: garment-type,
        event-type: event-type,
        wrinkle-score: wrinkle-score,
        threshold: threshold,
        needs-ironing: needs-iron,
        block-height: stacks-block-height
      }
    )
    
    (var-set total-calculations calc-id)
    
    (ok {
      wrinkle-score: wrinkle-score,
      threshold: threshold,
      needs-ironing: needs-iron,
      recommendation: (get-ironing-recommendation wrinkle-score threshold)
    })
  )
)

;; Mark garment as ironed
(define-public (iron-garment (garment-id uint))
  (let
    (
      (user tx-sender)
      (garment (unwrap! (map-get? garment-tracking { user: user, garment-id: garment-id }) err-garment-not-found))
      (prefs (unwrap! (map-get? user-preferences { user: user }) err-user-not-found))
    )
    (map-set garment-tracking
      { user: user, garment-id: garment-id }
      (merge garment 
        {
          current-wrinkle-score: u0,
          time-on-chair: u0,
          last-ironed: stacks-block-height
        }
      )
    )
    
    (map-set user-preferences
      { user: user }
      (merge prefs { total-ironed: (+ (get total-ironed prefs) u1) })
    )
    
    (ok true)
  )
)

;; Record wearing garment without ironing
(define-public (wear-wrinkled (garment-id uint))
  (let
    (
      (user tx-sender)
      (garment (unwrap! (map-get? garment-tracking { user: user, garment-id: garment-id }) err-garment-not-found))
    )
    (map-set garment-tracking
      { user: user, garment-id: garment-id }
      (merge garment { times-worn-wrinkled: (+ (get times-worn-wrinkled garment) u1) })
    )
    (ok true)
  )
)

;; Update user strictness level
(define-public (update-strictness (new-strictness uint))
  (let
    (
      (user tx-sender)
      (prefs (unwrap! (map-get? user-preferences { user: user }) err-user-not-found))
    )
    (asserts! (<= new-strictness u10) err-invalid-wrinkle-score)
    (map-set user-preferences
      { user: user }
      (merge prefs 
        {
          strictness-level: new-strictness,
          default-tolerance: (+ base-threshold (* new-strictness u5))
        }
      )
    )
    (ok true)
  )
)

;; read only functions

;; Get garment details
(define-read-only (get-garment-info (user principal) (garment-id uint))
  (ok (map-get? garment-tracking { user: user, garment-id: garment-id }))
)

;; Get user preferences
(define-read-only (get-user-preferences (user principal))
  (ok (map-get? user-preferences { user: user }))
)

;; Check if ironing is needed
(define-read-only (needs-ironing (user principal) (garment-id uint) (event-type uint))
  (let
    (
      (garment (map-get? garment-tracking { user: user, garment-id: garment-id }))
      (prefs (map-get? user-preferences { user: user }))
    )
    (match garment
      g
        (match prefs
          p
            (let
              (
                (threshold (calculate-acceptance-threshold 
                  (get garment-type g) 
                  event-type 
                  (get strictness-level p)
                ))
              )
              (ok (> (get current-wrinkle-score g) threshold))
            )
          (ok false)
        )
      (ok false)
    )
  )
)

;; Get calculation history
(define-read-only (get-calculation (user principal) (calculation-id uint))
  (ok (map-get? calculation-history { user: user, calculation-id: calculation-id }))
)

;; Get ironing statistics
(define-read-only (get-ironing-stats (user principal))
  (match (map-get? user-preferences { user: user })
    prefs
      (ok {
        total-garments: (get total-garments prefs),
        total-ironed: (get total-ironed prefs),
        ironing-rate: (if (> (get total-garments prefs) u0)
                        (/ (* (get total-ironed prefs) u100) (get total-garments prefs))
                        u0)
      })
    (ok { total-garments: u0, total-ironed: u0, ironing-rate: u0 })
  )
)

;; Get garment wrinkle status
(define-read-only (get-wrinkle-status (user principal) (garment-id uint))
  (match (map-get? garment-tracking { user: user, garment-id: garment-id })
    garment
      (ok {
        current-score: (get current-wrinkle-score garment),
        severity: (get-wrinkle-severity (get current-wrinkle-score garment)),
        time-on-chair: (get time-on-chair garment)
      })
    (err err-garment-not-found)
  )
)

;; private functions

;; Calculate acceptance threshold based on parameters
(define-private (calculate-acceptance-threshold (garment-type uint) (event-type uint) (strictness uint))
  (let
    (
      (base (get-garment-base-tolerance garment-type))
      (event-modifier (get-event-modifier event-type))
      (strictness-modifier (+ u10 (* strictness u5)))
    )
    ;; Lower threshold = need to iron sooner
    (/ (* base strictness-modifier) event-modifier)
  )
)

;; Get garment base tolerance
(define-private (get-garment-base-tolerance (garment-type uint))
  (if (is-eq garment-type garment-tshirt) u80
  (if (is-eq garment-type garment-dress-shirt) u30
  (if (is-eq garment-type garment-pants) u50
  (if (is-eq garment-type garment-jeans) u90
  (if (is-eq garment-type garment-dress) u25
  (if (is-eq garment-type garment-suit) u20
    base-threshold
  ))))))
)

;; Get event importance modifier
(define-private (get-event-modifier (event-type uint))
  (if (is-eq event-type event-casual) u10
  (if (is-eq event-type event-work) u7
  (if (is-eq event-type event-meeting) u5
  (if (is-eq event-type event-date) u4
  (if (is-eq event-type event-wedding) u2
    u8
  )))))
)

;; Get wrinkle severity level
(define-private (get-wrinkle-severity (score uint))
  (if (< score u20) u1      ;; minimal
  (if (< score u40) u2      ;; light
  (if (< score u60) u3      ;; moderate
  (if (< score u80) u4      ;; significant
    u5                      ;; severe
  ))))
)

;; Get ironing recommendation text code
(define-private (get-ironing-recommendation (wrinkle-score uint) (threshold uint))
  (let
    (
      (difference (if (> wrinkle-score threshold) 
                    (- wrinkle-score threshold) 
                    u0))
    )
    (if (is-eq difference u0) u0      ;; No ironing needed
    (if (< difference u10) u1         ;; Optional
    (if (< difference u25) u2         ;; Recommended
    (if (< difference u50) u3         ;; Strongly recommended
      u4                              ;; Essential
    ))))
  )
)

;; Helper function to get minimum of two values
(define-private (min (a uint) (b uint))
  (if (< a b) a b)
)

