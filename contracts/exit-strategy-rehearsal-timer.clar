;; title: exit-strategy-rehearsal-timer
;; version: 1.0.0
;; summary: Counts how many times you glance at your watch per minute
;; description: Tracks watch glance frequency during social interactions to measure social battery depletion

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-GLANCE-COUNT (err u101))
(define-constant ERR-USER-NOT-FOUND (err u102))
(define-constant ERR-INVALID-THRESHOLD (err u103))
(define-constant ERR-SESSION-NOT-FOUND (err u104))
(define-constant ERR-INVALID-DURATION (err u105))

(define-constant SECONDS-PER-MINUTE u60)
(define-constant MAX-GLANCES-PER-SESSION u1000)

;; Data Variables
(define-data-var total-sessions uint u0)
(define-data-var global-glance-count uint u0)

;; Data Maps

;; Store user glance statistics
(define-map user-glance-data
  principal
  {
    total-glances: uint,
    session-count: uint,
    last-glance-time: uint,
    personal-threshold: uint,
    total-minutes-tracked: uint
  }
)

;; Store individual session data
(define-map session-data
  { user: principal, session-id: uint }
  {
    glance-count: uint,
    start-time: uint,
    end-time: uint,
    duration-seconds: uint,
    glances-per-minute: uint,
    is-active: bool
  }
)

;; Store glance events with timestamps
(define-map glance-events
  { user: principal, event-id: uint }
  {
    timestamp: uint,
    session-id: uint,
    cumulative-count: uint
  }
)

;; Track user's current session
(define-map user-current-session
  principal
  uint
)

;; Public Functions

;; Initialize user profile
(define-public (initialize-user (threshold uint))
  (let
    (
      (user tx-sender)
    )
    (asserts! (> threshold u0) ERR-INVALID-THRESHOLD)
    (ok (map-set user-glance-data
      user
      {
        total-glances: u0,
        session-count: u0,
        last-glance-time: u0,
        personal-threshold: threshold,
        total-minutes-tracked: u0
      }
    ))
  )
)

;; Start a new tracking session
(define-public (start-session)
  (let
    (
      (user tx-sender)
      (current-time stacks-block-height)
      (user-data (default-to
        { total-glances: u0, session-count: u0, last-glance-time: u0, personal-threshold: u10, total-minutes-tracked: u0 }
        (map-get? user-glance-data user)
      ))
      (new-session-id (+ (get session-count user-data) u1))
    )
    (map-set user-current-session user new-session-id)
    (map-set session-data
      { user: user, session-id: new-session-id }
      {
        glance-count: u0,
        start-time: current-time,
        end-time: u0,
        duration-seconds: u0,
        glances-per-minute: u0,
        is-active: true
      }
    )
    (map-set user-glance-data
      user
      (merge user-data { session-count: new-session-id })
    )
    (var-set total-sessions (+ (var-get total-sessions) u1))
    (ok new-session-id)
  )
)

;; Record a watch glance
(define-public (record-glance)
  (let
    (
      (user tx-sender)
      (current-time stacks-block-height)
      (session-id (unwrap! (map-get? user-current-session user) ERR-SESSION-NOT-FOUND))
      (session (unwrap! (map-get? session-data { user: user, session-id: session-id }) ERR-SESSION-NOT-FOUND))
      (user-data (unwrap! (map-get? user-glance-data user) ERR-USER-NOT-FOUND))
      (new-glance-count (+ (get glance-count session) u1))
      (new-total-glances (+ (get total-glances user-data) u1))
    )
    (asserts! (get is-active session) ERR-SESSION-NOT-FOUND)
    (asserts! (< new-glance-count MAX-GLANCES-PER-SESSION) ERR-INVALID-GLANCE-COUNT)
    
    ;; Update session data
    (map-set session-data
      { user: user, session-id: session-id }
      (merge session { glance-count: new-glance-count })
    )
    
    ;; Update user data
    (map-set user-glance-data
      user
      (merge user-data { 
        total-glances: new-total-glances,
        last-glance-time: current-time
      })
    )
    
    ;; Record glance event
    (map-set glance-events
      { user: user, event-id: new-total-glances }
      {
        timestamp: current-time,
        session-id: session-id,
        cumulative-count: new-total-glances
      }
    )
    
    (var-set global-glance-count (+ (var-get global-glance-count) u1))
    (ok new-glance-count)
  )
)

;; End current session and calculate statistics
(define-public (end-session)
  (let
    (
      (user tx-sender)
      (current-time stacks-block-height)
      (session-id (unwrap! (map-get? user-current-session user) ERR-SESSION-NOT-FOUND))
      (session (unwrap! (map-get? session-data { user: user, session-id: session-id }) ERR-SESSION-NOT-FOUND))
      (user-data (unwrap! (map-get? user-glance-data user) ERR-USER-NOT-FOUND))
      (duration (- current-time (get start-time session)))
      (duration-minutes (/ duration SECONDS-PER-MINUTE))
      (glances-per-min (if (> duration-minutes u0)
        (/ (get glance-count session) duration-minutes)
        u0
      ))
    )
    (asserts! (get is-active session) ERR-SESSION-NOT-FOUND)
    (asserts! (> duration u0) ERR-INVALID-DURATION)
    
    (map-set session-data
      { user: user, session-id: session-id }
      (merge session {
        end-time: current-time,
        duration-seconds: duration,
        glances-per-minute: glances-per-min,
        is-active: false
      })
    )
    
    (map-set user-glance-data
      user
      (merge user-data {
        total-minutes-tracked: (+ (get total-minutes-tracked user-data) duration-minutes)
      })
    )
    
    (ok { session-id: session-id, glances: (get glance-count session), rate: glances-per-min })
  )
)

;; Update personal threshold
(define-public (update-threshold (new-threshold uint))
  (let
    (
      (user tx-sender)
      (user-data (unwrap! (map-get? user-glance-data user) ERR-USER-NOT-FOUND))
    )
    (asserts! (> new-threshold u0) ERR-INVALID-THRESHOLD)
    (ok (map-set user-glance-data
      user
      (merge user-data { personal-threshold: new-threshold })
    ))
  )
)

;; Read-Only Functions

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-glance-data user))
)

;; Get session details
(define-read-only (get-session (user principal) (session-id uint))
  (ok (map-get? session-data { user: user, session-id: session-id }))
)

;; Get glance event
(define-read-only (get-glance-event (user principal) (event-id uint))
  (ok (map-get? glance-events { user: user, event-id: event-id }))
)

;; Get current active session ID
(define-read-only (get-current-session (user principal))
  (ok (map-get? user-current-session user))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-sessions: (var-get total-sessions),
    global-glance-count: (var-get global-glance-count)
  })
)

;; Check if user exceeds threshold in current session
(define-read-only (check-threshold-alert (user principal))
  (let
    (
      (session-id-opt (map-get? user-current-session user))
      (user-data-opt (map-get? user-glance-data user))
    )
    (match session-id-opt
      session-id
        (match user-data-opt
          user-data
            (match (map-get? session-data { user: user, session-id: session-id })
              session
                (ok (>= (get glances-per-minute session) (get personal-threshold user-data)))
              (ok false)
            )
          (ok false)
        )
      (ok false)
    )
  )
)

;; Calculate average glances per minute for user
(define-read-only (get-average-glances-per-minute (user principal))
  (match (map-get? user-glance-data user)
    user-data
      (let
        (
          (total-minutes (get total-minutes-tracked user-data))
          (total-glances (get total-glances user-data))
        )
        (ok (if (> total-minutes u0)
          (/ total-glances total-minutes)
          u0
        ))
      )
    ERR-USER-NOT-FOUND
  )
)

