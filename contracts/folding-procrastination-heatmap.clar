;; title: folding-procrastination-heatmap
;; version: 1.0.0
;; summary: Visualizes weekly cycle of 'I'll fold it tomorrow' promises
;; description: Tracks procrastination patterns for laundry folding habits and generates heatmap data

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-day (err u101))
(define-constant err-invalid-value (err u102))
(define-constant err-user-not-found (err u103))
(define-constant err-already-logged (err u104))
(define-constant days-in-week u7)
(define-constant max-procrastination-score u100)

;; data vars
(define-data-var total-users uint u0)
(define-data-var global-procrastination-total uint u0)

;; data maps
;; Stores user procrastination data per day of week (0-6)
(define-map user-daily-procrastination
  { user: principal, day: uint }
  { 
    procrastination-count: uint,
    last-logged: uint,
    total-promises: uint,
    promises-kept: uint
  }
)

;; Stores user weekly statistics
(define-map user-weekly-stats
  { user: principal }
  {
    current-streak: uint,
    longest-streak: uint,
    total-events: uint,
    average-score: uint,
    registered-block: uint
  }
)

;; Stores daily global statistics
(define-map daily-global-stats
  { day: uint }
  {
    total-procrastinations: uint,
    unique-users: uint,
    average-promises: uint
  }
)

;; Stores user's weekly heatmap intensity (0-100)
(define-map weekly-heatmap-data
  { user: principal, week-number: uint, day: uint }
  { intensity: uint }
)

;; public functions

;; Initialize user profile
(define-public (register-user)
  (let
    (
      (user tx-sender)
      (existing (map-get? user-weekly-stats { user: user }))
    )
    (asserts! (is-none existing) err-already-logged)
    (map-set user-weekly-stats
      { user: user }
      {
        current-streak: u0,
        longest-streak: u0,
        total-events: u0,
        average-score: u0,
        registered-block: stacks-block-height
      }
    )
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

;; Log a procrastination event for a specific day
(define-public (log-procrastination (day uint) (promises-made uint))
  (let
    (
      (user tx-sender)
      (current-block stacks-block-height)
      (existing-data (map-get? user-daily-procrastination { user: user, day: day }))
      (user-stats (unwrap! (map-get? user-weekly-stats { user: user }) err-user-not-found))
      (week-num (calculate-week-number current-block))
    )
    (asserts! (< day days-in-week) err-invalid-day)
    (asserts! (> promises-made u0) err-invalid-value)
    
    ;; Update daily procrastination data
    (map-set user-daily-procrastination
      { user: user, day: day }
      (merge
        (default-to 
          { procrastination-count: u0, last-logged: u0, total-promises: u0, promises-kept: u0 }
          existing-data
        )
        {
          procrastination-count: (+ (get procrastination-count (default-to { procrastination-count: u0, last-logged: u0, total-promises: u0, promises-kept: u0 } existing-data)) u1),
          last-logged: current-block,
          total-promises: (+ (get total-promises (default-to { procrastination-count: u0, last-logged: u0, total-promises: u0, promises-kept: u0 } existing-data)) promises-made)
        }
      )
    )
    
    ;; Update weekly stats
    (map-set user-weekly-stats
      { user: user }
      {
        current-streak: (+ (get current-streak user-stats) u1),
        longest-streak: (if (> (+ (get current-streak user-stats) u1) (get longest-streak user-stats))
                           (+ (get current-streak user-stats) u1)
                           (get longest-streak user-stats)),
        total-events: (+ (get total-events user-stats) u1),
        average-score: (calculate-new-average (get average-score user-stats) (get total-events user-stats) promises-made),
        registered-block: (get registered-block user-stats)
      }
    )
    
    ;; Update heatmap intensity
    (map-set weekly-heatmap-data
      { user: user, week-number: week-num, day: day }
      { intensity: (min max-procrastination-score (+ promises-made u10)) }
    )
    
    ;; Update global stats
    (var-set global-procrastination-total (+ (var-get global-procrastination-total) promises-made))
    (update-daily-global-stats day promises-made)
    
    (ok true)
  )
)

;; Mark promises as kept for a day
(define-public (mark-promises-kept (day uint) (kept-count uint))
  (let
    (
      (user tx-sender)
      (existing-data (unwrap! (map-get? user-daily-procrastination { user: user, day: day }) err-user-not-found))
      (user-stats (unwrap! (map-get? user-weekly-stats { user: user }) err-user-not-found))
    )
    (asserts! (< day days-in-week) err-invalid-day)
    (asserts! (<= kept-count (get total-promises existing-data)) err-invalid-value)
    
    ;; Update kept promises
    (map-set user-daily-procrastination
      { user: user, day: day }
      (merge existing-data { promises-kept: (+ (get promises-kept existing-data) kept-count) })
    )
    
    ;; Reset streak if promises kept
    (if (> kept-count u0)
      (map-set user-weekly-stats
        { user: user }
        (merge user-stats { current-streak: u0 })
      )
      true
    )
    
    (ok true)
  )
)

;; read only functions

;; Get user's daily procrastination data
(define-read-only (get-daily-data (user principal) (day uint))
  (ok (map-get? user-daily-procrastination { user: user, day: day }))
)

;; Get user's weekly statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-weekly-stats { user: user }))
)

;; Get weekly heatmap for user
(define-read-only (get-weekly-heatmap (user principal) (week-number uint))
  (ok {
    day-0: (default-to { intensity: u0 } (map-get? weekly-heatmap-data { user: user, week-number: week-number, day: u0 })),
    day-1: (default-to { intensity: u0 } (map-get? weekly-heatmap-data { user: user, week-number: week-number, day: u1 })),
    day-2: (default-to { intensity: u0 } (map-get? weekly-heatmap-data { user: user, week-number: week-number, day: u2 })),
    day-3: (default-to { intensity: u0 } (map-get? weekly-heatmap-data { user: user, week-number: week-number, day: u3 })),
    day-4: (default-to { intensity: u0 } (map-get? weekly-heatmap-data { user: user, week-number: week-number, day: u4 })),
    day-5: (default-to { intensity: u0 } (map-get? weekly-heatmap-data { user: user, week-number: week-number, day: u5 })),
    day-6: (default-to { intensity: u0 } (map-get? weekly-heatmap-data { user: user, week-number: week-number, day: u6 }))
  })
)

;; Get promise-to-action ratio for user and day
(define-read-only (get-promise-ratio (user principal) (day uint))
  (let
    (
      (data (map-get? user-daily-procrastination { user: user, day: day }))
    )
    (match data
      entry
        (if (> (get total-promises entry) u0)
          (ok (/ (* (get promises-kept entry) u100) (get total-promises entry)))
          (ok u0)
        )
      (ok u0)
    )
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-users: (var-get total-users),
    global-procrastination-total: (var-get global-procrastination-total),
    average-per-user: (if (> (var-get total-users) u0)
                        (/ (var-get global-procrastination-total) (var-get total-users))
                        u0)
  })
)

;; Get daily global statistics
(define-read-only (get-daily-global-stats (day uint))
  (ok (map-get? daily-global-stats { day: day }))
)

;; private functions

;; Calculate week number from block height
(define-private (calculate-week-number (block uint))
  (/ block u1008) ;; Assuming ~1008 blocks per week (144 blocks/day * 7 days)
)

;; Calculate new average score
(define-private (calculate-new-average (current-avg uint) (count uint) (new-value uint))
  (if (is-eq count u0)
    new-value
    (/ (+ (* current-avg count) new-value) (+ count u1))
  )
)

;; Update daily global statistics
(define-private (update-daily-global-stats (day uint) (promises uint))
  (let
    (
      (existing (default-to 
        { total-procrastinations: u0, unique-users: u0, average-promises: u0 }
        (map-get? daily-global-stats { day: day })
      ))
    )
    (map-set daily-global-stats
      { day: day }
      {
        total-procrastinations: (+ (get total-procrastinations existing) u1),
        unique-users: (+ (get unique-users existing) u1),
        average-promises: (calculate-new-average 
          (get average-promises existing) 
          (get total-procrastinations existing) 
          promises
        )
      }
    )
  )
)

;; Helper function to get minimum of two values
(define-private (min (a uint) (b uint))
  (if (< a b) a b)
)

