;; Peer Review Tracker Smart Contract
;; Manages transparent peer review processes for academic publications
;; Handles reviewer registration, assignment, evaluation, and incentive distribution

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant MIN_REVIEWERS u2) ;; Minimum reviewers per publication
(define-constant MAX_REVIEWERS u5) ;; Maximum reviewers per publication
(define-constant REVIEW_PERIOD u2160) ;; ~15 days for review completion
(define-constant REVISION_PERIOD u1440) ;; ~10 days for author revisions
(define-constant REVIEWER_STAKE u1000000) ;; Minimum stake for reviewers
(define-constant QUALITY_THRESHOLD u70) ;; Minimum quality score for acceptance

;; Error constants
(define-constant ERR_UNAUTHORIZED (err u7001))
(define-constant ERR_INVALID_REVIEWER (err u7002))
(define-constant ERR_PUBLICATION_NOT_FOUND (err u7003))
(define-constant ERR_ALREADY_REVIEWED (err u7004))
(define-constant ERR_REVIEW_PERIOD_EXPIRED (err u7005))
(define-constant ERR_INSUFFICIENT_STAKE (err u7006))
(define-constant ERR_REVIEW_NOT_FOUND (err u7007))
(define-constant ERR_INVALID_SCORE (err u7008))
(define-constant ERR_NOT_ASSIGNED_REVIEWER (err u7009))
(define-constant ERR_REVIEW_ALREADY_SUBMITTED (err u7010))
(define-constant ERR_INSUFFICIENT_REVIEWS (err u7011))

;; Data Variables
(define-data-var total-reviewers uint u0)
(define-data-var total-reviews uint u0)
(define-data-var next-review-id uint u1)
(define-data-var review-reward uint u500000) ;; Reward per quality review
(define-data-var editorial-board-size uint u0)

;; Reviewer registration and profile management
(define-map reviewers principal {
    expertise-areas: (list 5 (string-ascii 30)),
    primary-discipline: (string-ascii 30),
    qualifications: (string-ascii 200),
    registration-date: uint,
    total-reviews: uint,
    avg-review-quality: uint,
    reputation-score: uint,
    stake-amount: uint,
    status: (string-ascii 20), ;; "active", "suspended", "emeritus"
    specialization-rating: uint
})

;; Publication review assignments
(define-map review-assignments {
    publication-id: uint,
    reviewer: principal
} {
    assignment-date: uint,
    review-deadline: uint,
    review-stage: (string-ascii 20), ;; "initial", "revision", "final"
    reviewer-expertise-match: uint,
    assignment-method: (string-ascii 20), ;; "automatic", "editorial", "invited"
    completed: bool
})

;; Individual review submissions
(define-map reviews uint {
    publication-id: uint,
    reviewer: principal,
    overall-score: uint, ;; 0-100 overall quality score
    methodology-score: uint,
    novelty-score: uint,
    clarity-score: uint,
    significance-score: uint,
    detailed-comments: (string-ascii 1000),
    recommendation: (string-ascii 20), ;; "accept", "minor-revision", "major-revision", "reject"
    review-date: uint,
    review-quality: uint, ;; Assessed by editorial board
    anonymous: bool,
    review-stage: (string-ascii 20)
})

;; Editorial decisions and consensus tracking
(define-map editorial-decisions uint {
    publication-id: uint,
    decision-maker: principal,
    final-decision: (string-ascii 20),
    avg-reviewer-score: uint,
    total-reviews-received: uint,
    consensus-level: uint,
    decision-rationale: (string-ascii 500),
    decision-date: uint,
    revision-required: bool
})

;; Editorial board member management
(define-map editorial-board principal {
    discipline: (string-ascii 30),
    appointment-date: uint,
    decisions-made: uint,
    decision-quality: uint,
    term-length: uint,
    status: (string-ascii 20), ;; "active", "rotating-off", "emeritus"
    voting-power: uint
})

;; Review quality assessment by editors
(define-map review-quality-assessments uint {
    review-id: uint,
    assessor: principal,
    quality-score: uint, ;; 0-100 quality of the review itself
    timeliness-score: uint,
    constructiveness-score: uint,
    thoroughness-score: uint,
    assessment-notes: (string-ascii 300),
    assessment-date: uint
})

;; Reviewer incentive tracking
(define-map reviewer-incentives principal {
    total-earned: uint,
    quality-bonuses: uint,
    timeliness-bonuses: uint,
    last-reward-date: uint,
    performance-tier: (string-ascii 20), ;; "bronze", "silver", "gold", "platinum"
    next-tier-threshold: uint
})

;; Publication review status tracking
(define-map publication-review-status uint {
    assigned-reviewers: uint,
    completed-reviews: uint,
    avg-overall-score: uint,
    review-deadline: uint,
    current-stage: (string-ascii 20), ;; "under-review", "revision", "final-review", "decided"
    requires-additional-reviewers: bool,
    fast-track-eligible: bool
})

;; Data counters
(define-data-var quality-assessment-counter uint u0)
(define-data-var decision-counter uint u0)

;; Private Functions

;; Calculate reviewer expertise match score
(define-private (calculate-expertise-match 
    (reviewer principal) 
    (publication-discipline (string-ascii 30))
    (publication-keywords (list 5 (string-ascii 30)))
)
    (match (map-get? reviewers reviewer)
        reviewer-data
        (let (
            (primary-match (if (is-eq (get primary-discipline reviewer-data) publication-discipline) u40 u0))
            (expertise-areas (get expertise-areas reviewer-data))
            ;; Simplified matching - in production would use more sophisticated algorithms
            (keyword-matches u30) ;; Would calculate actual keyword overlap
        )
            (+ primary-match keyword-matches)
        )
        u0
    )
)

;; Determine if reviewer is available for assignment
(define-private (is-reviewer-available (reviewer principal))
    (match (map-get? reviewers reviewer)
        reviewer-data
        (let (
            (current-workload (get total-reviews reviewer-data)) ;; Simplified - would check active assignments
            (status (get status reviewer-data))
        )
            (and 
                (is-eq status "active")
                (< current-workload u10) ;; Max 10 concurrent reviews
                (>= (get stake-amount reviewer-data) REVIEWER_STAKE)
            )
        )
        false
    )
)

;; Calculate consensus level among reviewers
(define-private (calculate-consensus (publication-id uint))
    ;; Simplified consensus calculation
    ;; In production, would analyze review score variance and recommendations
    u75 ;; Return 75% consensus as example
)

;; Calculate review quality score based on multiple factors
(define-private (assess-review-quality (review-id uint))
    (match (map-get? reviews review-id)
        review-data
        (let (
            (completeness-score (if (> (len (get detailed-comments review-data)) u100) u25 u15))
            (score-consistency u20) ;; Would check if scores align with comments
            (timeliness-score u25) ;; Would check if submitted on time
            (constructiveness u30) ;; Would analyze comment quality
        )
            (+ completeness-score (+ score-consistency (+ timeliness-score constructiveness)))
        )
        u50 ;; Default quality score
    )
)

;; Public Functions

;; Register as peer reviewer
(define-public (register-reviewer 
    (primary-discipline (string-ascii 30))
    (expertise-areas (list 5 (string-ascii 30)))
    (qualifications (string-ascii 200))
    (stake-amount uint)
)
    (begin
        (asserts! (>= stake-amount REVIEWER_STAKE) ERR_INSUFFICIENT_STAKE)
        (asserts! (is-none (map-get? reviewers tx-sender)) ERR_INVALID_REVIEWER)
        (asserts! (> (len primary-discipline) u0) ERR_INVALID_REVIEWER)
        
        ;; Register reviewer profile
        (map-set reviewers tx-sender {
            expertise-areas: expertise-areas,
            primary-discipline: primary-discipline,
            qualifications: qualifications,
            registration-date: block-height,
            total-reviews: u0,
            avg-review-quality: u75, ;; Starting quality score
            reputation-score: u1000,
            stake-amount: stake-amount,
            status: "active",
            specialization-rating: u50
        })
        
        ;; Initialize incentive tracking
        (map-set reviewer-incentives tx-sender {
            total-earned: u0,
            quality-bonuses: u0,
            timeliness-bonuses: u0,
            last-reward-date: u0,
            performance-tier: "bronze",
            next-tier-threshold: u5000000
        })
        
        (var-set total-reviewers (+ (var-get total-reviewers) u1))
        (ok true)
    )
)

;; Assign reviewers to publication (called by editorial board)
(define-public (assign-reviewer 
    (publication-id uint)
    (reviewer principal)
    (expertise-match uint)
)
    (let (
        (assignment-key { publication-id: publication-id, reviewer: reviewer })
        (review-deadline (+ block-height REVIEW_PERIOD))
    )
        ;; Validation checks
        (asserts! (is-some (map-get? editorial-board tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (is-reviewer-available reviewer) ERR_INVALID_REVIEWER)
        (asserts! (is-none (map-get? review-assignments assignment-key)) ERR_ALREADY_REVIEWED)
        
        ;; Create assignment
        (map-set review-assignments assignment-key {
            assignment-date: block-height,
            review-deadline: review-deadline,
            review-stage: "initial",
            reviewer-expertise-match: expertise-match,
            assignment-method: "editorial",
            completed: false
        })
        
        ;; Update publication review status
        (match (map-get? publication-review-status publication-id)
            status
            (map-set publication-review-status publication-id
                (merge status {
                    assigned-reviewers: (+ (get assigned-reviewers status) u1),
                    review-deadline: review-deadline
                })
            )
            ;; Create initial status if doesn't exist
            (map-set publication-review-status publication-id {
                assigned-reviewers: u1,
                completed-reviews: u0,
                avg-overall-score: u0,
                review-deadline: review-deadline,
                current-stage: "under-review",
                requires-additional-reviewers: false,
                fast-track-eligible: false
            })
        )
        
        (ok true)
    )
)

;; Submit peer review
(define-public (submit-review 
    (publication-id uint)
    (overall-score uint)
    (methodology-score uint)
    (novelty-score uint)
    (clarity-score uint)
    (significance-score uint)
    (detailed-comments (string-ascii 1000))
    (recommendation (string-ascii 20))
)
    (let (
        (assignment-key { publication-id: publication-id, reviewer: tx-sender })
        (review-id (var-get next-review-id))
    )
        ;; Validation checks
        (asserts! (is-some (map-get? review-assignments assignment-key)) ERR_NOT_ASSIGNED_REVIEWER)
        (asserts! (and (>= overall-score u0) (<= overall-score u100)) ERR_INVALID_SCORE)
        (asserts! (> (len detailed-comments) u50) ERR_INVALID_SCORE) ;; Require substantial comments
        
        (let (
            (assignment (unwrap! (map-get? review-assignments assignment-key) ERR_NOT_ASSIGNED_REVIEWER))
        )
            (asserts! (<= block-height (get review-deadline assignment)) ERR_REVIEW_PERIOD_EXPIRED)
            (asserts! (not (get completed assignment)) ERR_REVIEW_ALREADY_SUBMITTED)
            
            ;; Submit review
            (map-set reviews review-id {
                publication-id: publication-id,
                reviewer: tx-sender,
                overall-score: overall-score,
                methodology-score: methodology-score,
                novelty-score: novelty-score,
                clarity-score: clarity-score,
                significance-score: significance-score,
                detailed-comments: detailed-comments,
                recommendation: recommendation,
                review-date: block-height,
                review-quality: u0, ;; Will be assessed by editorial board
                anonymous: true,
                review-stage: (get review-stage assignment)
            })
            
            ;; Mark assignment as completed
            (map-set review-assignments assignment-key
                (merge assignment { completed: true })
            )
            
            ;; Update publication review status
            (match (map-get? publication-review-status publication-id)
                status
                (let (
                    (new-completed (+ (get completed-reviews status) u1))
                    (total-assigned (get assigned-reviewers status))
                )
                    (map-set publication-review-status publication-id
                        (merge status {
                            completed-reviews: new-completed,
                            current-stage: (if (>= new-completed total-assigned) "review-complete" "under-review")
                        })
                    )
                )
                false
            )
            
            ;; Update reviewer statistics
            (match (map-get? reviewers tx-sender)
                reviewer-data
                (map-set reviewers tx-sender
                    (merge reviewer-data {
                        total-reviews: (+ (get total-reviews reviewer-data) u1)
                    })
                )
                false
            )
            
            ;; Update counters
            (var-set next-review-id (+ review-id u1))
            (var-set total-reviews (+ (var-get total-reviews) u1))
            
            (ok review-id)
        )
    )
)

;; Make editorial decision based on reviews
(define-public (make-editorial-decision 
    (publication-id uint)
    (final-decision (string-ascii 20))
    (decision-rationale (string-ascii 500))
)
    (let (
        (decision-id (+ (var-get decision-counter) u1))
        (status (unwrap! (map-get? publication-review-status publication-id) ERR_PUBLICATION_NOT_FOUND))
    )
        ;; Validation checks
        (asserts! (is-some (map-get? editorial-board tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (>= (get completed-reviews status) MIN_REVIEWERS) ERR_INSUFFICIENT_REVIEWS)
        
        (let (
            (consensus-level (calculate-consensus publication-id))
            (avg-score u80) ;; Would calculate from actual reviews
        )
            ;; Record editorial decision
            (map-set editorial-decisions decision-id {
                publication-id: publication-id,
                decision-maker: tx-sender,
                final-decision: final-decision,
                avg-reviewer-score: avg-score,
                total-reviews-received: (get completed-reviews status),
                consensus-level: consensus-level,
                decision-rationale: decision-rationale,
                decision-date: block-height,
                revision-required: (or (is-eq final-decision "minor-revision") (is-eq final-decision "major-revision"))
            })
            
            ;; Update publication status
            (map-set publication-review-status publication-id
                (merge status {
                    current-stage: "decided",
                    avg-overall-score: avg-score
                })
            )
            
            ;; Update editorial board member stats
            (match (map-get? editorial-board tx-sender)
                board-member
                (map-set editorial-board tx-sender
                    (merge board-member {
                        decisions-made: (+ (get decisions-made board-member) u1)
                    })
                )
                false
            )
            
            (var-set decision-counter decision-id)
            (ok decision-id)
        )
    )
)

;; Assess review quality (called by editorial board)
(define-public (assess-review-quality-manual 
    (review-id uint)
    (quality-score uint)
    (assessment-notes (string-ascii 300))
)
    (let (
        (assessment-id (+ (var-get quality-assessment-counter) u1))
    )
        (asserts! (is-some (map-get? editorial-board tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (is-some (map-get? reviews review-id)) ERR_REVIEW_NOT_FOUND)
        (asserts! (and (>= quality-score u0) (<= quality-score u100)) ERR_INVALID_SCORE)
        
        ;; Record quality assessment
        (map-set review-quality-assessments assessment-id {
            review-id: review-id,
            assessor: tx-sender,
            quality-score: quality-score,
            timeliness-score: u85, ;; Would calculate based on submission timing
            constructiveness-score: u80, ;; Would analyze comment quality
            thoroughness-score: u90, ;; Would assess review completeness
            assessment-notes: assessment-notes,
            assessment-date: block-height
        })
        
        ;; Update review quality in reviews map
        (match (map-get? reviews review-id)
            review
            (map-set reviews review-id
                (merge review { review-quality: quality-score })
            )
            false
        )
        
        ;; Distribute rewards for quality reviews
        (if (>= quality-score u80)
            (let (
                (review (unwrap-panic (map-get? reviews review-id)))
                (reviewer (get reviewer review))
            )
                (match (map-get? reviewer-incentives reviewer)
                    incentives
                    (map-set reviewer-incentives reviewer
                        (merge incentives {
                            total-earned: (+ (get total-earned incentives) (var-get review-reward)),
                            quality-bonuses: (+ (get quality-bonuses incentives) u1),
                            last-reward-date: block-height
                        })
                    )
                    false
                )
                true
            )
            true
        )
        
        (var-set quality-assessment-counter assessment-id)
        (ok assessment-id)
    )
)

;; Add editorial board member
(define-public (add-editorial-board-member 
    (member principal)
    (discipline (string-ascii 30))
    (term-length uint)
)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-none (map-get? editorial-board member)) ERR_UNAUTHORIZED)
        
        (map-set editorial-board member {
            discipline: discipline,
            appointment-date: block-height,
            decisions-made: u0,
            decision-quality: u75,
            term-length: term-length,
            status: "active",
            voting-power: u1
        })
        
        (var-set editorial-board-size (+ (var-get editorial-board-size) u1))
        (ok true)
    )
)

;; Read-only Functions

;; Get reviewer profile
(define-read-only (get-reviewer-profile (reviewer principal))
    (map-get? reviewers reviewer)
)

;; Get review details
(define-read-only (get-review-details (review-id uint))
    (map-get? reviews review-id)
)

;; Get publication review status
(define-read-only (get-publication-review-status (publication-id uint))
    (map-get? publication-review-status publication-id)
)

;; Get editorial decision
(define-read-only (get-editorial-decision (decision-id uint))
    (map-get? editorial-decisions decision-id)
)

;; Get reviewer incentives
(define-read-only (get-reviewer-incentives (reviewer principal))
    (map-get? reviewer-incentives reviewer)
)

;; Get system statistics
(define-read-only (get-system-stats)
    {
        total-reviewers: (var-get total-reviewers),
        total-reviews: (var-get total-reviews),
        editorial-board-size: (var-get editorial-board-size),
        review-reward: (var-get review-reward)
    }
)

;; Check if user is qualified reviewer
(define-read-only (is-qualified-reviewer (reviewer principal))
    (match (map-get? reviewers reviewer)
        reviewer-data
        (and 
            (is-eq (get status reviewer-data) "active")
            (>= (get stake-amount reviewer-data) REVIEWER_STAKE)
            (>= (get reputation-score reviewer-data) u500)
        )
        false
    )
)

