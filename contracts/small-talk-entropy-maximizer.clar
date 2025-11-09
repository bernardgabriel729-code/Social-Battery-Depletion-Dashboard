;; title: small-talk-entropy-maximizer
;; version: 1.0.0
;; summary: Tracks conversational loops about weather and traffic
;; description: Monitors repetitive discussion patterns and measures entropy levels of conversations

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-TOPIC (err u201))
(define-constant ERR-USER-NOT-FOUND (err u202))
(define-constant ERR-CONVERSATION-NOT-FOUND (err u203))
(define-constant ERR-INVALID-DURATION (err u204))
(define-constant ERR-TOPIC-LIMIT-REACHED (err u205))
(define-constant ERR-INVALID-SCORE (err u206))

(define-constant MAX-TOPICS-PER-CONVERSATION u100)
(define-constant MAX-TOPIC-LENGTH u50)
(define-constant MIN-ENTROPY-THRESHOLD u25)
(define-constant WEATHER-TOPIC-ID u1)
(define-constant TRAFFIC-TOPIC-ID u2)

;; Data Variables
(define-data-var total-conversations uint u0)
(define-data-var global-topic-count uint u0)
(define-data-var total-unique-topics uint u0)

;; Data Maps

;; Store user conversation statistics
(define-map user-conversation-data
  principal
  {
    total-conversations: uint,
    total-topics-discussed: uint,
    unique-topics: uint,
    average-entropy: uint,
    last-conversation-time: uint,
    total-repetitions: uint
  }
)

;; Store individual conversation data
(define-map conversation-data
  { user: principal, conversation-id: uint }
  {
    topic-count: uint,
    unique-topic-count: uint,
    start-time: uint,
    end-time: uint,
    duration-blocks: uint,
    entropy-score: uint,
    repetition-count: uint,
    is-active: bool
  }
)

;; Store topic occurrences in conversations
(define-map topic-occurrences
  { user: principal, conversation-id: uint, topic-id: uint }
  {
    topic-hash: (buff 32),
    count: uint,
    first-mention: uint,
    last-mention: uint
  }
)

;; Track user's current conversation
(define-map user-current-conversation
  principal
  uint
)

;; Global topic registry
(define-map global-topics
  uint
  {
    topic-hash: (buff 32),
    total-mentions: uint,
    first-seen: uint
  }
)

;; Public Functions

;; Initialize user profile
(define-public (initialize-user)
  (let
    (
      (user tx-sender)
    )
    (ok (map-set user-conversation-data
      user
      {
        total-conversations: u0,
        total-topics-discussed: u0,
        unique-topics: u0,
        average-entropy: u100,
        last-conversation-time: u0,
        total-repetitions: u0
      }
    ))
  )
)

;; Start a new conversation tracking session
(define-public (start-conversation)
  (let
    (
      (user tx-sender)
      (current-time stacks-block-height)
      (user-data (default-to
        { total-conversations: u0, total-topics-discussed: u0, unique-topics: u0, average-entropy: u100, last-conversation-time: u0, total-repetitions: u0 }
        (map-get? user-conversation-data user)
      ))
      (new-conversation-id (+ (get total-conversations user-data) u1))
    )
    (map-set user-current-conversation user new-conversation-id)
    (map-set conversation-data
      { user: user, conversation-id: new-conversation-id }
      {
        topic-count: u0,
        unique-topic-count: u0,
        start-time: current-time,
        end-time: u0,
        duration-blocks: u0,
        entropy-score: u100,
        repetition-count: u0,
        is-active: true
      }
    )
    (map-set user-conversation-data
      user
      (merge user-data { total-conversations: new-conversation-id })
    )
    (var-set total-conversations (+ (var-get total-conversations) u1))
    (ok new-conversation-id)
  )
)

;; Log a topic mention in current conversation
(define-public (log-topic (topic-id uint) (topic-hash (buff 32)))
  (let
    (
      (user tx-sender)
      (current-time stacks-block-height)
      (conversation-id (unwrap! (map-get? user-current-conversation user) ERR-CONVERSATION-NOT-FOUND))
      (conversation (unwrap! (map-get? conversation-data { user: user, conversation-id: conversation-id }) ERR-CONVERSATION-NOT-FOUND))
      (user-data (unwrap! (map-get? user-conversation-data user) ERR-USER-NOT-FOUND))
      (existing-topic (map-get? topic-occurrences { user: user, conversation-id: conversation-id, topic-id: topic-id }))
      (is-new-topic (is-none existing-topic))
      (old-count (if is-new-topic u0 (get count (unwrap-panic existing-topic))))
      (new-count (+ old-count u1))
      (new-topic-total (+ (get topic-count conversation) u1))
      (new-unique-count (if is-new-topic (+ (get unique-topic-count conversation) u1) (get unique-topic-count conversation)))
    )
    (asserts! (get is-active conversation) ERR-CONVERSATION-NOT-FOUND)
    (asserts! (< new-topic-total MAX-TOPICS-PER-CONVERSATION) ERR-TOPIC-LIMIT-REACHED)
    
    ;; Update topic occurrence
    (map-set topic-occurrences
      { user: user, conversation-id: conversation-id, topic-id: topic-id }
      {
        topic-hash: topic-hash,
        count: new-count,
        first-mention: (if is-new-topic current-time (get first-mention (unwrap-panic existing-topic))),
        last-mention: current-time
      }
    )
    
    ;; Update conversation data
    (map-set conversation-data
      { user: user, conversation-id: conversation-id }
      (merge conversation {
        topic-count: new-topic-total,
        unique-topic-count: new-unique-count,
        repetition-count: (if (> new-count u1) (+ (get repetition-count conversation) u1) (get repetition-count conversation))
      })
    )
    
    ;; Update user data
    (map-set user-conversation-data
      user
      (merge user-data {
        total-topics-discussed: (+ (get total-topics-discussed user-data) u1),
        unique-topics: (if is-new-topic (+ (get unique-topics user-data) u1) (get unique-topics user-data)),
        total-repetitions: (if (> new-count u1) (+ (get total-repetitions user-data) u1) (get total-repetitions user-data))
      })
    )
    
    ;; Update global tracking
    (var-set global-topic-count (+ (var-get global-topic-count) u1))
    (if is-new-topic
      (var-set total-unique-topics (+ (var-get total-unique-topics) u1))
      true
    )
    
    (ok { topic-id: topic-id, count: new-count, is-repetition: (> new-count u1) })
  )
)

;; End conversation and calculate entropy
(define-public (end-conversation)
  (let
    (
      (user tx-sender)
      (current-time stacks-block-height)
      (conversation-id (unwrap! (map-get? user-current-conversation user) ERR-CONVERSATION-NOT-FOUND))
      (conversation (unwrap! (map-get? conversation-data { user: user, conversation-id: conversation-id }) ERR-CONVERSATION-NOT-FOUND))
      (user-data (unwrap! (map-get? user-conversation-data user) ERR-USER-NOT-FOUND))
      (duration (- current-time (get start-time conversation)))
      (topic-count (get topic-count conversation))
      (unique-count (get unique-topic-count conversation))
      (entropy (if (> topic-count u0)
        (/ (* unique-count u100) topic-count)
        u0
      ))
    )
    (asserts! (get is-active conversation) ERR-CONVERSATION-NOT-FOUND)
    (asserts! (> duration u0) ERR-INVALID-DURATION)
    
    (map-set conversation-data
      { user: user, conversation-id: conversation-id }
      (merge conversation {
        end-time: current-time,
        duration-blocks: duration,
        entropy-score: entropy,
        is-active: false
      })
    )
    
    ;; Update user average entropy
    (let
      (
        (total-convos (get total-conversations user-data))
        (old-avg (get average-entropy user-data))
        (new-avg (/ (+ (* old-avg (- total-convos u1)) entropy) total-convos))
      )
      (map-set user-conversation-data
        user
        (merge user-data {
          average-entropy: new-avg,
          last-conversation-time: current-time
        })
      )
    )
    
    (ok { 
      conversation-id: conversation-id, 
      entropy: entropy, 
      topics: topic-count, 
      unique: unique-count,
      quality: (if (>= entropy MIN-ENTROPY-THRESHOLD) "diverse" "repetitive")
    })
  )
)

;; Read-Only Functions

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-conversation-data user))
)

;; Get conversation details
(define-read-only (get-conversation (user principal) (conversation-id uint))
  (ok (map-get? conversation-data { user: user, conversation-id: conversation-id }))
)

;; Get topic occurrence in conversation
(define-read-only (get-topic-occurrence (user principal) (conversation-id uint) (topic-id uint))
  (ok (map-get? topic-occurrences { user: user, conversation-id: conversation-id, topic-id: topic-id }))
)

;; Get current active conversation ID
(define-read-only (get-current-conversation (user principal))
  (ok (map-get? user-current-conversation user))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-conversations: (var-get total-conversations),
    global-topic-count: (var-get global-topic-count),
    total-unique-topics: (var-get total-unique-topics)
  })
)

;; Calculate diversity score for user
(define-read-only (get-diversity-score (user principal))
  (match (map-get? user-conversation-data user)
    user-data
      (let
        (
          (total-topics (get total-topics-discussed user-data))
          (unique-topics (get unique-topics user-data))
        )
        (ok (if (> total-topics u0)
          (/ (* unique-topics u100) total-topics)
          u0
        ))
      )
    ERR-USER-NOT-FOUND
  )
)

;; Check if conversation is below entropy threshold
(define-read-only (is-boring-conversation (user principal))
  (match (map-get? user-current-conversation user)
    conversation-id
      (match (map-get? conversation-data { user: user, conversation-id: conversation-id })
        conversation
          (let
            (
              (topic-count (get topic-count conversation))
              (unique-count (get unique-topic-count conversation))
              (current-entropy (if (> topic-count u0)
                (/ (* unique-count u100) topic-count)
                u100
              ))
            )
            (ok (< current-entropy MIN-ENTROPY-THRESHOLD))
          )
        (ok false)
      )
    (ok false)
  )
)

;; Get repetition rate for user
(define-read-only (get-repetition-rate (user principal))
  (match (map-get? user-conversation-data user)
    user-data
      (let
        (
          (total-topics (get total-topics-discussed user-data))
          (repetitions (get total-repetitions user-data))
        )
        (ok (if (> total-topics u0)
          (/ (* repetitions u100) total-topics)
          u0
        ))
      )
    ERR-USER-NOT-FOUND
  )
)

;; Check if weather or traffic dominated
(define-read-only (check-small-talk-dominance (user principal) (conversation-id uint))
  (let
    (
      (weather-data (map-get? topic-occurrences { user: user, conversation-id: conversation-id, topic-id: WEATHER-TOPIC-ID }))
      (traffic-data (map-get? topic-occurrences { user: user, conversation-id: conversation-id, topic-id: TRAFFIC-TOPIC-ID }))
      (conversation (map-get? conversation-data { user: user, conversation-id: conversation-id }))
    )
    (match conversation
      conv
        (let
          (
            (weather-count (if (is-some weather-data) (get count (unwrap-panic weather-data)) u0))
            (traffic-count (if (is-some traffic-data) (get count (unwrap-panic traffic-data)) u0))
            (small-talk-total (+ weather-count traffic-count))
            (total-topics (get topic-count conv))
            (small-talk-percentage (if (> total-topics u0)
              (/ (* small-talk-total u100) total-topics)
              u0
            ))
          )
          (ok {
            percentage: small-talk-percentage,
            is-dominated: (> small-talk-percentage u50)
          })
        )
      ERR-CONVERSATION-NOT-FOUND
    )
  )
)

