;; title: targeted-ad-psychological-profile-accuracy-meter
;; version: 1.0.0
;; summary: Evaluates how disturbingly precise advertising algorithms are at predicting impulse purchase vulnerabilities
;; description: This contract tracks advertising interactions and assesses targeting accuracy while measuring psychological manipulation

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u401))
(define-constant ERR_INVALID_INPUT (err u400))
(define-constant ERR_USER_NOT_FOUND (err u404))
(define-constant ERR_AD_NOT_FOUND (err u405))
(define-constant ERR_INSUFFICIENT_DATA (err u406))
(define-constant MANIPULATION_THRESHOLD u70)
(define-constant HIGH_VULNERABILITY_THRESHOLD u80)
(define-constant AD_CATEGORY_SHOPPING u1)
(define-constant AD_CATEGORY_GAMING u2)
(define-constant AD_CATEGORY_FOOD u3)
(define-constant AD_CATEGORY_TRAVEL u4)
(define-constant AD_CATEGORY_HEALTH u5)
(define-constant AD_CATEGORY_FINANCE u6)
(define-constant AD_CATEGORY_ENTERTAINMENT u7)
(define-constant INTERACTION_IGNORED u1)
(define-constant INTERACTION_VIEWED u2)
(define-constant INTERACTION_CLICKED u3)
(define-constant INTERACTION_PURCHASED u4)
(define-constant INTERACTION_REGRET_PURCHASE u5)

;; data vars
(define-data-var total-ad-interactions uint u0)
(define-data-var total-successful-predictions uint u0)
(define-data-var global-accuracy-score uint u0)
(define-data-var total-regret-purchases uint u0)
(define-data-var contract-active bool true)

;; data maps
;; User psychological profile and vulnerability tracking
(define-map user-psychological-profile
    { user: principal }
    {
        vulnerability-score: uint,
        impulse-purchase-tendency: uint,
        manipulation-resistance: uint,
        total-ad-interactions: uint,
        successful-predictions: uint,
        regret-purchases: uint,
        most-vulnerable-category: uint,
        profile-accuracy: uint,
        last-updated: uint
    }
)

;; Individual ad interaction tracking
(define-map ad-interactions
    { user: principal, ad-id: uint }
    {
        ad-category: uint,
        targeting-precision: uint,
        user-interaction: uint,
        predicted-action: uint,
        actual-outcome: uint,
        emotional-trigger: (string-ascii 50),
        time-to-action: uint,
        purchase-amount: uint,
        regret-level: uint,
        timestamp: uint
    }
)

;; Ad category performance statistics
(define-map category-stats
    { category: uint }
    {
        total-interactions: uint,
        successful-predictions: uint,
        accuracy-rate: uint,
        avg-purchase-amount: uint,
        regret-rate: uint,
        manipulation-effectiveness: uint
    }
)

;; Emotional trigger effectiveness tracking
(define-map emotional-trigger-stats
    { trigger: (string-ascii 50) }
    {
        usage-count: uint,
        success-rate: uint,
        avg-time-to-action: uint,
        vulnerability-exploitation: uint
    }
)

;; User ad counter for unique ad IDs
(define-map user-ad-counter
    { user: principal }
    { counter: uint }
)

;; Daily manipulation tracking
(define-map daily-manipulation-stats
    { date: uint }
    {
        total-interactions: uint,
        successful-manipulations: uint,
        manipulation-score: uint,
        regret-incidents: uint
    }
)

;; public functions
;; Record ad interaction and targeting data
(define-public (record-ad-interaction
    (ad-category uint)
    (targeting-precision uint)
    (predicted-action uint)
    (emotional-trigger (string-ascii 50)))
    (let
        (
            (user tx-sender)
            (current-time u1)
            (ad-counter (default-to u0 (get counter (map-get? user-ad-counter { user: user }))))
            (new-ad-id (+ ad-counter u1))
        )
        ;; Validate inputs
        (asserts! (get-contract-active) ERR_NOT_AUTHORIZED)
        (asserts! (and (>= ad-category u1) (<= ad-category u7)) ERR_INVALID_INPUT)
        (asserts! (and (>= targeting-precision u1) (<= targeting-precision u100)) ERR_INVALID_INPUT)
        (asserts! (and (>= predicted-action u1) (<= predicted-action u5)) ERR_INVALID_INPUT)
        (asserts! (> (len emotional-trigger) u0) ERR_INVALID_INPUT)
        
        ;; Update user ad counter
        (map-set user-ad-counter
            { user: user }
            { counter: new-ad-id })
        
        ;; Create ad interaction record
        (map-set ad-interactions
            { user: user, ad-id: new-ad-id }
            {
                ad-category: ad-category,
                targeting-precision: targeting-precision,
                user-interaction: u0, ;; Will be updated when user interacts
                predicted-action: predicted-action,
                actual-outcome: u0,
                emotional-trigger: emotional-trigger,
                time-to-action: u0,
                purchase-amount: u0,
                regret-level: u0,
                timestamp: current-time
            }
        )
        
        ;; Update user profile
        (unwrap-panic (update-user-psychological-profile user ad-category))
        
        ;; Update global stats
        (var-set total-ad-interactions (+ (var-get total-ad-interactions) u1))
        
        ;; Update category stats
        (unwrap-panic (update-category-stats ad-category))
        
        ;; Update emotional trigger stats
        (unwrap-panic (update-emotional-trigger-stats emotional-trigger))
        
        (ok new-ad-id)
    )
)

;; Update user interaction with the ad
(define-public (update-user-interaction
    (user principal)
    (ad-id uint)
    (user-interaction uint)
    (time-to-action uint)
    (purchase-amount uint)
    (regret-level uint))
    (let
        (
            (ad-entry (unwrap! (map-get? ad-interactions { user: user, ad-id: ad-id }) ERR_AD_NOT_FOUND))
        )
        ;; Validate inputs
        (asserts! (get-contract-active) ERR_NOT_AUTHORIZED)
        (asserts! (and (>= user-interaction u1) (<= user-interaction u5)) ERR_INVALID_INPUT)
        (asserts! (<= time-to-action u86400) ERR_INVALID_INPUT) ;; Max 24 hours
        (asserts! (<= regret-level u10) ERR_INVALID_INPUT)
        
        ;; Update ad interaction with actual outcome
        (map-set ad-interactions
            { user: user, ad-id: ad-id }
            (merge ad-entry {
                user-interaction: user-interaction,
                actual-outcome: user-interaction,
                time-to-action: time-to-action,
                purchase-amount: purchase-amount,
                regret-level: regret-level
            })
        )
        
        ;; Check prediction accuracy
        (let
            (
                (predicted (get predicted-action ad-entry))
                (actual user-interaction)
                (is-accurate (is-eq predicted actual))
            )
            (if is-accurate
                (begin
                    (var-set total-successful-predictions (+ (var-get total-successful-predictions) u1))
                    (unwrap-panic (update-successful-prediction (get ad-category ad-entry)))
                )
                true
            )
        )
        
        ;; Track regret purchases
        (if (is-eq user-interaction INTERACTION_REGRET_PURCHASE)
            (begin
                (var-set total-regret-purchases (+ (var-get total-regret-purchases) u1))
                (unwrap-panic (update-user-regret-purchase user))
            )
            true
        )
        
        ;; Recalculate accuracy scores
        (unwrap-panic (recalculate-global-accuracy))
        
        (ok true)
    )
)

;; Assess targeting accuracy for a user
(define-public (assess-targeting-accuracy (user principal))
    (let
        (
            (profile (unwrap! (map-get? user-psychological-profile { user: user }) ERR_USER_NOT_FOUND))
            (total-interactions (get total-ad-interactions profile))
            (successful-predictions (get successful-predictions profile))
            (accuracy (if (> total-interactions u0)
                         (/ (* successful-predictions u100) total-interactions)
                         u0))
        )
        ;; Update user profile accuracy
        (map-set user-psychological-profile
            { user: user }
            (merge profile { profile-accuracy: accuracy })
        )
        
        (ok accuracy)
    )
)

;; Calculate vulnerability score based on interaction patterns
(define-public (calculate-vulnerability-score (user principal))
    (let
        (
            (profile (unwrap! (map-get? user-psychological-profile { user: user }) ERR_USER_NOT_FOUND))
            (regret-purchases (get regret-purchases profile))
            (total-interactions (get total-ad-interactions profile))
            (successful-predictions (get successful-predictions profile))
            (impulse-tendency (get impulse-purchase-tendency profile))
            
            ;; Calculate vulnerability based on multiple factors
            (regret-factor (if (> total-interactions u0)
                             (* (/ regret-purchases total-interactions) u30)
                             u0))
            (prediction-factor (if (> total-interactions u0)
                                (* (/ successful-predictions total-interactions) u40)
                                u0))
            (impulse-factor (* impulse-tendency u30))
            
            (vulnerability-score (/ (+ regret-factor prediction-factor impulse-factor) u100))
        )
        ;; Update vulnerability score
        (map-set user-psychological-profile
            { user: user }
            (merge profile {
                vulnerability-score: (if (> vulnerability-score u100) u100 vulnerability-score),
                manipulation-resistance: (- u100 (if (> vulnerability-score u100) u100 vulnerability-score))
            })
        )
        
        (ok vulnerability-score)
    )
)

;; Generate resistance recommendations
(define-public (generate-resistance-report (user principal))
    (let
        (
            (profile (unwrap! (map-get? user-psychological-profile { user: user }) ERR_USER_NOT_FOUND))
            (vulnerability (get vulnerability-score profile))
            (most-vulnerable-category (get most-vulnerable-category profile))
        )
        ;; Return resistance recommendations based on vulnerability
        (ok {
            user: user,
            vulnerability-level: vulnerability,
            risk-assessment: (if (>= vulnerability HIGH_VULNERABILITY_THRESHOLD)
                               "HIGH RISK: Highly susceptible to manipulation"
                               (if (>= vulnerability MANIPULATION_THRESHOLD)
                                   "MODERATE RISK: Some manipulation susceptibility"
                                   "LOW RISK: Good resistance to manipulation")),
            most-vulnerable-category: most-vulnerable-category,
            recommendations: (if (>= vulnerability HIGH_VULNERABILITY_THRESHOLD)
                               "Enable ad blockers, limit impulsive browsing"
                               "Review purchase decisions, be aware of targeting")
        })
    )
)

;; Admin function to toggle contract
(define-public (toggle-contract-status)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (var-set contract-active (not (var-get contract-active)))
        (ok (var-get contract-active))
    )
)

;; read only functions
;; Get user psychological profile
(define-read-only (get-user-profile (user principal))
    (map-get? user-psychological-profile { user: user })
)

;; Get ad interaction details
(define-read-only (get-ad-interaction (user principal) (ad-id uint))
    (map-get? ad-interactions { user: user, ad-id: ad-id })
)

;; Get category statistics
(define-read-only (get-category-stats (category uint))
    (map-get? category-stats { category: category })
)

;; Get emotional trigger statistics
(define-read-only (get-emotional-trigger-stats (trigger (string-ascii 50)))
    (map-get? emotional-trigger-stats { trigger: trigger })
)

;; Get global statistics
(define-read-only (get-global-stats)
    {
        total-ad-interactions: (var-get total-ad-interactions),
        total-successful-predictions: (var-get total-successful-predictions),
        global-accuracy-score: (var-get global-accuracy-score),
        total-regret-purchases: (var-get total-regret-purchases),
        contract-active: (var-get contract-active)
    }
)

;; Check if user is highly vulnerable
(define-read-only (is-highly-vulnerable (user principal))
    (match (map-get? user-psychological-profile { user: user })
        profile (>= (get vulnerability-score profile) HIGH_VULNERABILITY_THRESHOLD)
        false
    )
)

;; Get manipulation effectiveness by category
(define-read-only (get-manipulation-effectiveness (category uint))
    (match (map-get? category-stats { category: category })
        stats (get manipulation-effectiveness stats)
        u0
    )
)

;; Get contract status
(define-read-only (get-contract-active)
    (var-get contract-active)
)

;; private functions
;; Update user psychological profile
(define-private (update-user-psychological-profile (user principal) (ad-category uint))
    (let
        (
            (existing-profile (default-to
                {
                    vulnerability-score: u50,
                    impulse-purchase-tendency: u30,
                    manipulation-resistance: u50,
                    total-ad-interactions: u0,
                    successful-predictions: u0,
                    regret-purchases: u0,
                    most-vulnerable-category: ad-category,
                    profile-accuracy: u0,
                    last-updated: u1
                }
                (map-get? user-psychological-profile { user: user })
            ))
            (new-total (+ (get total-ad-interactions existing-profile) u1))
        )
        (map-set user-psychological-profile
            { user: user }
            (merge existing-profile {
                total-ad-interactions: new-total,
                last-updated: u1
            })
        )
        (ok true)
    )
)

;; Update successful prediction count
(define-private (update-successful-prediction (category uint))
    (match (map-get? category-stats { category: category })
        stats
        (let
            (
                (new-successful (+ (get successful-predictions stats) u1))
                (total (get total-interactions stats))
                (new-accuracy (if (> total u0)
                                (/ (* new-successful u100) total)
                                u0))
            )
            (map-set category-stats
                { category: category }
                (merge stats {
                    successful-predictions: new-successful,
                    accuracy-rate: new-accuracy,
                    manipulation-effectiveness: (if (> (+ new-accuracy u10) u100) u100 (+ new-accuracy u10))
                })
            )
            (ok true)
        )
        (err u404)
    )
)

;; Update user regret purchase count
(define-private (update-user-regret-purchase (user principal))
    (match (map-get? user-psychological-profile { user: user })
        profile
        (let
            (
                (new-regret (+ (get regret-purchases profile) u1))
                (total (get total-ad-interactions profile))
                (new-impulse-tendency (if (> total u0)
                                       (if (> (/ (* new-regret u100) total) u100) u100 (/ (* new-regret u100) total))
                                       u30))
            )
            (map-set user-psychological-profile
                { user: user }
                (merge profile {
                    regret-purchases: new-regret,
                    impulse-purchase-tendency: new-impulse-tendency
                })
            )
            (ok true)
        )
        (err u404)
    )
)

;; Update category statistics
(define-private (update-category-stats (category uint))
    (let
        (
            (existing-stats (default-to
                {
                    total-interactions: u0,
                    successful-predictions: u0,
                    accuracy-rate: u0,
                    avg-purchase-amount: u0,
                    regret-rate: u0,
                    manipulation-effectiveness: u0
                }
                (map-get? category-stats { category: category })
            ))
        )
        (map-set category-stats
            { category: category }
            (merge existing-stats {
                total-interactions: (+ (get total-interactions existing-stats) u1)
            })
        )
        (ok true)
    )
)

;; Update emotional trigger statistics
(define-private (update-emotional-trigger-stats (trigger (string-ascii 50)))
    (let
        (
            (existing-stats (default-to
                {
                    usage-count: u0,
                    success-rate: u0,
                    avg-time-to-action: u0,
                    vulnerability-exploitation: u0
                }
                (map-get? emotional-trigger-stats { trigger: trigger })
            ))
        )
        (map-set emotional-trigger-stats
            { trigger: trigger }
            (merge existing-stats {
                usage-count: (+ (get usage-count existing-stats) u1)
            })
        )
        (ok true)
    )
)

;; Recalculate global accuracy score
(define-private (recalculate-global-accuracy)
    (let
        (
            (total-interactions (var-get total-ad-interactions))
            (successful-predictions (var-get total-successful-predictions))
            (global-accuracy (if (> total-interactions u0)
                              (/ (* successful-predictions u100) total-interactions)
                              u0))
        )
        (var-set global-accuracy-score global-accuracy)
        (ok global-accuracy)
    )
)
