;; title: not-interested-button-futility-calculator
;; version: 1.0.0
;; summary: Measures the complete ineffectiveness of telling algorithms you don't want to see certain content
;; description: This contract tracks user feedback submissions and measures platform compliance rates

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u401))
(define-constant ERR_INVALID_INPUT (err u400))
(define-constant ERR_USER_NOT_FOUND (err u404))
(define-constant ERR_FEEDBACK_NOT_FOUND (err u405))
(define-constant MIN_SCORE u0)
(define-constant MAX_SCORE u100)
(define-constant FUTILITY_THRESHOLD u75)
(define-constant PLATFORM_FACEBOOK u1)
(define-constant PLATFORM_TWITTER u2)
(define-constant PLATFORM_INSTAGRAM u3)
(define-constant PLATFORM_YOUTUBE u4)
(define-constant PLATFORM_TIKTOK u5)

;; data vars
(define-data-var total-feedback-submissions uint u0)
(define-data-var total-ignored-feedback uint u0)
(define-data-var global-futility-score uint u0)
(define-data-var contract-enabled bool true)

;; data maps
;; User feedback tracking
(define-map user-feedback-stats
    { user: principal }
    {
        total-submissions: uint,
        ignored-submissions: uint,
        personal-futility-score: uint,
        platforms-used: (list 10 uint),
        first-submission: uint,
        last-submission: uint
    }
)

;; Individual feedback entries
(define-map feedback-entries
    { user: principal, feedback-id: uint }
    {
        platform: uint,
        content-type: (string-ascii 50),
        timestamp: uint,
        algorithm-response: uint,
        content-persistence-days: uint,
        user-frustration-level: uint
    }
)

;; Platform statistics
(define-map platform-stats
    { platform: uint }
    {
        total-feedback: uint,
        ignored-feedback: uint,
        platform-futility-score: uint,
        avg-response-time: uint,
        worst-offender: bool
    }
)

;; Content type tracking
(define-map content-type-stats
    { content-type: (string-ascii 50) }
    {
        feedback-count: uint,
        ignore-rate: uint,
        avg-persistence: uint
    }
)

;; User feedback counter
(define-map user-feedback-counter
    { user: principal }
    { counter: uint }
)

;; public functions
;; Submit user feedback about unwanted content
(define-public (submit-feedback 
    (platform uint) 
    (content-type (string-ascii 50)) 
    (user-frustration-level uint))
    (let 
        (
            (user tx-sender)
            (current-time u1)
            (feedback-counter (default-to u0 (get counter (map-get? user-feedback-counter { user: user }))))
            (new-feedback-id (+ feedback-counter u1))
        )
        ;; Validate inputs
        (asserts! (get-contract-enabled) ERR_NOT_AUTHORIZED)
        (asserts! (and (>= platform u1) (<= platform u5)) ERR_INVALID_INPUT)
        (asserts! (and (>= user-frustration-level u1) (<= user-frustration-level u10)) ERR_INVALID_INPUT)
        (asserts! (> (len content-type) u0) ERR_INVALID_INPUT)
        
        ;; Update user feedback counter
        (map-set user-feedback-counter 
            { user: user } 
            { counter: new-feedback-id })
        
        ;; Create feedback entry
        (map-set feedback-entries
            { user: user, feedback-id: new-feedback-id }
            {
                platform: platform,
                content-type: content-type,
                timestamp: current-time,
                algorithm-response: u0,
                content-persistence-days: u0,
                user-frustration-level: user-frustration-level
            }
        )
        
        ;; Update user stats
        (unwrap-panic (update-user-feedback-stats user new-feedback-id current-time))
        
        ;; Update global stats
        (var-set total-feedback-submissions (+ (var-get total-feedback-submissions) u1))
        
        ;; Update platform stats
        (unwrap-panic (update-platform-stats platform))
        
        ;; Update content type stats
        (unwrap-panic (update-content-type-stats content-type))
        
        (ok new-feedback-id)
    )
)

;; Track algorithm response to feedback
(define-public (track-algorithm-response 
    (user principal)
    (feedback-id uint) 
    (algorithm-response uint)
    (content-persistence-days uint))
    (let 
        (
            (feedback-entry (unwrap! (map-get? feedback-entries { user: user, feedback-id: feedback-id }) ERR_FEEDBACK_NOT_FOUND))
        )
        ;; Validate inputs
        (asserts! (get-contract-enabled) ERR_NOT_AUTHORIZED)
        (asserts! (and (>= algorithm-response u1) (<= algorithm-response u5)) ERR_INVALID_INPUT)
        (asserts! (<= content-persistence-days u365) ERR_INVALID_INPUT)
        
        ;; Update feedback entry with algorithm response
        (map-set feedback-entries
            { user: user, feedback-id: feedback-id }
            (merge feedback-entry {
                algorithm-response: algorithm-response,
                content-persistence-days: content-persistence-days
            })
        )
        
        ;; If algorithm ignored feedback (response 4 or 5), update ignored count
        (if (>= algorithm-response u4)
            (begin
                (var-set total-ignored-feedback (+ (var-get total-ignored-feedback) u1))
                (unwrap-panic (update-user-ignored-feedback user))
                (unwrap-panic (update-platform-ignored-feedback (get platform feedback-entry)))
            )
            true
        )
        
        ;; Recalculate futility scores
        (unwrap-panic (recalculate-global-futility-score))
        
        (ok true)
    )
)

;; Calculate futility score for a user
(define-public (calculate-user-futility-score (user principal))
    (let 
        (
            (user-stats (unwrap! (map-get? user-feedback-stats { user: user }) ERR_USER_NOT_FOUND))
            (total-submissions (get total-submissions user-stats))
            (ignored-submissions (get ignored-submissions user-stats))
            (futility-score (if (> total-submissions u0)
                               (/ (* ignored-submissions u100) total-submissions)
                               u0))
        )
        ;; Update user's personal futility score
        (map-set user-feedback-stats
            { user: user }
            (merge user-stats { personal-futility-score: futility-score })
        )
        
        (ok futility-score)
    )
)

;; Admin function to toggle contract
(define-public (toggle-contract-status)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (var-set contract-enabled (not (var-get contract-enabled)))
        (ok (var-get contract-enabled))
    )
)

;; read only functions
;; Get user statistics
(define-read-only (get-user-stats (user principal))
    (map-get? user-feedback-stats { user: user })
)

;; Get feedback entry details
(define-read-only (get-feedback-entry (user principal) (feedback-id uint))
    (map-get? feedback-entries { user: user, feedback-id: feedback-id })
)

;; Get platform statistics
(define-read-only (get-platform-stats (platform uint))
    (map-get? platform-stats { platform: platform })
)

;; Get content type statistics
(define-read-only (get-content-type-stats (content-type (string-ascii 50)))
    (map-get? content-type-stats { content-type: content-type })
)

;; Get global statistics
(define-read-only (get-global-stats)
    {
        total-feedback-submissions: (var-get total-feedback-submissions),
        total-ignored-feedback: (var-get total-ignored-feedback),
        global-futility-score: (var-get global-futility-score),
        contract-enabled: (var-get contract-enabled)
    }
)

;; Check if futility threshold is exceeded
(define-read-only (is-futility-threshold-exceeded (user principal))
    (match (map-get? user-feedback-stats { user: user })
        user-stats (>= (get personal-futility-score user-stats) FUTILITY_THRESHOLD)
        false
    )
)

;; Get contract enabled status
(define-read-only (get-contract-enabled)
    (var-get contract-enabled)
)

;; Get user feedback counter
(define-read-only (get-user-feedback-counter (user principal))
    (default-to u0 (get counter (map-get? user-feedback-counter { user: user })))
)

;; private functions
;; Update user feedback statistics
(define-private (update-user-feedback-stats (user principal) (feedback-id uint) (current-time uint))
    (let 
        (
            (existing-stats (default-to 
                {
                    total-submissions: u0,
                    ignored-submissions: u0,
                    personal-futility-score: u0,
                    platforms-used: (list),
                    first-submission: current-time,
                    last-submission: current-time
                }
                (map-get? user-feedback-stats { user: user })
            ))
            (new-total (+ (get total-submissions existing-stats) u1))
        )
        (map-set user-feedback-stats
            { user: user }
            (merge existing-stats {
                total-submissions: new-total,
                last-submission: current-time,
                first-submission: (if (is-eq (get total-submissions existing-stats) u0)
                                    current-time
                                    (get first-submission existing-stats))
            })
        )
        (ok true)
    )
)

;; Update user ignored feedback count
(define-private (update-user-ignored-feedback (user principal))
    (match (map-get? user-feedback-stats { user: user })
        user-stats 
        (begin
            (map-set user-feedback-stats
                { user: user }
                (merge user-stats {
                    ignored-submissions: (+ (get ignored-submissions user-stats) u1)
                })
            )
            (ok true)
        )
        (err u404)
    )
)

;; Update platform statistics
(define-private (update-platform-stats (platform uint))
    (let 
        (
            (existing-stats (default-to 
                {
                    total-feedback: u0,
                    ignored-feedback: u0,
                    platform-futility-score: u0,
                    avg-response-time: u0,
                    worst-offender: false
                }
                (map-get? platform-stats { platform: platform })
            ))
        )
        (map-set platform-stats
            { platform: platform }
            (merge existing-stats {
                total-feedback: (+ (get total-feedback existing-stats) u1)
            })
        )
        (ok true)
    )
)

;; Update platform ignored feedback
(define-private (update-platform-ignored-feedback (platform uint))
    (match (map-get? platform-stats { platform: platform })
        stats
        (let 
            (
                (new-ignored (+ (get ignored-feedback stats) u1))
                (total (get total-feedback stats))
                (new-futility-score (if (> total u0)
                                     (/ (* new-ignored u100) total)
                                     u0))
            )
            (map-set platform-stats
                { platform: platform }
                (merge stats {
                    ignored-feedback: new-ignored,
                    platform-futility-score: new-futility-score,
                    worst-offender: (>= new-futility-score u80)
                })
            )
            (ok true)
        )
        (err u404)
    )
)

;; Update content type statistics
(define-private (update-content-type-stats (content-type (string-ascii 50)))
    (let 
        (
            (existing-stats (default-to 
                {
                    feedback-count: u0,
                    ignore-rate: u0,
                    avg-persistence: u0
                }
                (map-get? content-type-stats { content-type: content-type })
            ))
        )
        (map-set content-type-stats
            { content-type: content-type }
            (merge existing-stats {
                feedback-count: (+ (get feedback-count existing-stats) u1)
            })
        )
        (ok true)
    )
)

;; Recalculate global futility score
(define-private (recalculate-global-futility-score)
    (let 
        (
            (total-submissions (var-get total-feedback-submissions))
            (total-ignored (var-get total-ignored-feedback))
            (new-global-score (if (> total-submissions u0)
                               (/ (* total-ignored u100) total-submissions)
                               u0))
        )
        (var-set global-futility-score new-global-score)
        (ok new-global-score)
    )
)
