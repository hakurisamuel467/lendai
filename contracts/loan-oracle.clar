;; AI Loan Oracle Smart Contract - LendAI
;; Predicts borrower repayment probability using AI-driven risk assessment
;; Version: 1.0.0

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-BORROWER (err u101))
(define-constant ERR-LOAN-NOT-FOUND (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INVALID-CREDIT-SCORE (err u104))
(define-constant ERR-INSUFFICIENT-HISTORY (err u105))
(define-constant ERR-PREDICTION-EXISTS (err u106))
(define-constant ERR-INVALID-PREDICTION (err u107))
(define-constant ERR-LOAN-ALREADY-PROCESSED (err u108))
(define-constant ERR-INVALID-PARAMETERS (err u109))

;; Risk thresholds
(define-constant MIN-CREDIT-SCORE u300)
(define-constant MAX-CREDIT-SCORE u850)
(define-constant HIGH-RISK-THRESHOLD u30)
(define-constant MEDIUM-RISK-THRESHOLD u70)
(define-constant MIN-LOAN-AMOUNT u1000)
(define-constant MAX-LOAN-AMOUNT u1000000)

;; Data Variables
(define-data-var total-loans-processed uint u0)
(define-data-var total-predictions-made uint u0)
(define-data-var oracle-fee uint u50) ;; Fee in basis points (0.5%)
(define-data-var min-data-points uint u3)

;; Borrower profile data structure
(define-map borrower-profiles
  principal
  {
    credit-score: uint,
    income: uint,
    debt-to-income-ratio: uint,
    employment-history: uint, ;; months
    loan-history-count: uint,
    default-count: uint,
    total-repaid: uint,
    last-updated: uint,
    is-active: bool
  }
)

;; Loan application data
(define-map loan-applications
  uint ;; loan-id
  {
    borrower: principal,
    amount: uint,
    purpose: (string-ascii 50),
    term-months: uint,
    requested-rate: uint, ;; basis points
    application-time: uint,
    status: (string-ascii 20), ;; "pending", "approved", "rejected", "funded"
    risk-factors: (list 10 (string-ascii 30))
  }
)

;; AI prediction results
(define-map ai-predictions
  uint ;; loan-id
  {
    repayment-probability: uint, ;; percentage 0-100
    risk-category: (string-ascii 10), ;; "low", "medium", "high"
    confidence-score: uint, ;; percentage 0-100
    prediction-factors: (list 5 (string-ascii 40)),
    recommended-rate: uint, ;; basis points
    max-loan-amount: uint,
    prediction-time: uint,
    model-version: (string-ascii 10)
  }
)

;; Historical loan performance
(define-map loan-performance
  uint ;; loan-id
  {
    actual-repaid: uint,
    expected-repaid: uint,
    days-late: uint,
    final-status: (string-ascii 15), ;; "paid", "defaulted", "ongoing"
    completion-time: uint,
    prediction-accuracy: uint ;; how accurate was the AI prediction
  }
)

;; Oracle authorized agents (for AI model updates)
(define-map authorized-agents principal bool)

;; Risk assessment weights for different factors
(define-map risk-weights
  (string-ascii 30)
  uint ;; weight in basis points
)

;; Initialize default risk weights
(define-private (initialize-risk-weights)
  (begin
    (map-set risk-weights "credit-score" u4000)
    (map-set risk-weights "income-stability" u2000)
    (map-set risk-weights "debt-ratio" u2500)
    (map-set risk-weights "employment-history" u1000)
    (map-set risk-weights "loan-history" u500)
  )
)

;; Initialize contract
(initialize-risk-weights)
(map-set authorized-agents CONTRACT-OWNER true)

;; Read-only functions

;; Get borrower profile
(define-read-only (get-borrower-profile (borrower principal))
  (map-get? borrower-profiles borrower)
)

;; Get loan application details
(define-read-only (get-loan-application (loan-id uint))
  (map-get? loan-applications loan-id)
)

;; Get AI prediction for a loan
(define-read-only (get-ai-prediction (loan-id uint))
  (map-get? ai-predictions loan-id)
)

;; Get loan performance data
(define-read-only (get-loan-performance (loan-id uint))
  (map-get? loan-performance loan-id)
)

;; Calculate basic risk score based on borrower profile
(define-read-only (calculate-basic-risk-score (borrower principal))
  (match (map-get? borrower-profiles borrower)
    profile
    (let (
      (credit-component (/ (* (get credit-score profile) u100) MAX-CREDIT-SCORE))
      (debt-penalty (if (> (get debt-to-income-ratio profile) u50) u20 u0))
      (history-bonus (if (> (get employment-history profile) u24) u10 u0))
      (default-penalty (* (get default-count profile) u15))
    )
    (ok (if (> (+ credit-component history-bonus) (+ debt-penalty default-penalty))
         (- (+ credit-component history-bonus) (+ debt-penalty default-penalty))
         u0))
    )
    (err ERR-INVALID-BORROWER)
  )
)

;; Check if borrower meets minimum requirements
(define-read-only (meets-minimum-requirements (borrower principal))
  (match (map-get? borrower-profiles borrower)
    profile
    (and 
      (>= (get credit-score profile) MIN-CREDIT-SCORE)
      (> (get income profile) u0)
      (< (get debt-to-income-ratio profile) u80)
      (> (get employment-history profile) u6)
    )
    false
  )
)

;; Get oracle statistics
(define-read-only (get-oracle-stats)
  {
    total-loans: (var-get total-loans-processed),
    total-predictions: (var-get total-predictions-made),
    oracle-fee: (var-get oracle-fee),
    min-data-points: (var-get min-data-points)
  }
)

;; Public functions

;; Register or update borrower profile
(define-public (register-borrower-profile 
    (credit-score uint)
    (income uint)
    (debt-to-income-ratio uint)
    (employment-history uint)
    (loan-history-count uint)
    (default-count uint))
  (let (
    (borrower tx-sender)
  )
  (asserts! (and (>= credit-score MIN-CREDIT-SCORE) (<= credit-score MAX-CREDIT-SCORE)) ERR-INVALID-CREDIT-SCORE)
  (asserts! (> income u0) ERR-INVALID-PARAMETERS)
  (asserts! (<= debt-to-income-ratio u100) ERR-INVALID-PARAMETERS)
  
  (ok (map-set borrower-profiles borrower {
    credit-score: credit-score,
    income: income,
    debt-to-income-ratio: debt-to-income-ratio,
    employment-history: employment-history,
    loan-history-count: loan-history-count,
    default-count: default-count,
    total-repaid: (default-to u0 (get total-repaid (map-get? borrower-profiles borrower))),
    last-updated: stacks-block-height,
    is-active: true
  }))
  )
)

;; Submit loan application
(define-public (submit-loan-application
    (loan-id uint)
    (amount uint)
    (purpose (string-ascii 50))
    (term-months uint)
    (requested-rate uint))
  (let (
    (borrower tx-sender)
  )
  (asserts! (is-some (map-get? borrower-profiles borrower)) ERR-INVALID-BORROWER)
  (asserts! (meets-minimum-requirements borrower) ERR-INSUFFICIENT-HISTORY)
  (asserts! (and (>= amount MIN-LOAN-AMOUNT) (<= amount MAX-LOAN-AMOUNT)) ERR-INVALID-AMOUNT)
  (asserts! (is-none (map-get? loan-applications loan-id)) ERR-LOAN-ALREADY-PROCESSED)
  (asserts! (and (>= term-months u6) (<= term-months u360)) ERR-INVALID-PARAMETERS)
  
  (map-set loan-applications loan-id {
    borrower: borrower,
    amount: amount,
    purpose: purpose,
    term-months: term-months,
    requested-rate: requested-rate,
    application-time: stacks-block-height,
    status: "pending",
    risk-factors: (list)
  })
  
  (var-set total-loans-processed (+ (var-get total-loans-processed) u1))
  (ok loan-id)
  )
)

;; Generate AI prediction for loan application
(define-public (generate-ai-prediction
    (loan-id uint)
    (repayment-probability uint)
    (confidence-score uint)
    (prediction-factors (list 5 (string-ascii 40)))
    (model-version (string-ascii 10)))
  (let (
    (loan-app (unwrap! (map-get? loan-applications loan-id) ERR-LOAN-NOT-FOUND))
    (borrower (get borrower loan-app))
    (risk-category (if (<= repayment-probability HIGH-RISK-THRESHOLD) "high"
                    (if (<= repayment-probability MEDIUM-RISK-THRESHOLD) "medium" "low")))
    (recommended-rate (calculate-risk-based-rate repayment-probability (get requested-rate loan-app)))
    (max-amount (calculate-max-loan-amount borrower repayment-probability))
  )
  (asserts! (default-to false (map-get? authorized-agents tx-sender)) ERR-UNAUTHORIZED)
  (asserts! (is-none (map-get? ai-predictions loan-id)) ERR-PREDICTION-EXISTS)
  (asserts! (and (<= repayment-probability u100) (<= confidence-score u100)) ERR-INVALID-PREDICTION)
  
  (map-set ai-predictions loan-id {
    repayment-probability: repayment-probability,
    risk-category: risk-category,
    confidence-score: confidence-score,
    prediction-factors: prediction-factors,
    recommended-rate: recommended-rate,
    max-loan-amount: max-amount,
    prediction-time: stacks-block-height,
    model-version: model-version
  })
  
  (var-set total-predictions-made (+ (var-get total-predictions-made) u1))
  (ok true)
  )
)

;; Update loan status based on AI prediction
(define-public (update-loan-status (loan-id uint) (new-status (string-ascii 20)))
  (let (
    (loan-app (unwrap! (map-get? loan-applications loan-id) ERR-LOAN-NOT-FOUND))
  )
  (asserts! (default-to false (map-get? authorized-agents tx-sender)) ERR-UNAUTHORIZED)
  
  (ok (map-set loan-applications loan-id 
    (merge loan-app { status: new-status })
  ))
  )
)

;; Record actual loan performance for model training
(define-public (record-loan-performance
    (loan-id uint)
    (actual-repaid uint)
    (expected-repaid uint)
    (days-late uint)
    (final-status (string-ascii 15)))
  (let (
    (loan-app (unwrap! (map-get? loan-applications loan-id) ERR-LOAN-NOT-FOUND))
    (prediction (map-get? ai-predictions loan-id))
    (accuracy (calculate-prediction-accuracy prediction actual-repaid expected-repaid))
  )
  (asserts! (default-to false (map-get? authorized-agents tx-sender)) ERR-UNAUTHORIZED)
  
  (map-set loan-performance loan-id {
    actual-repaid: actual-repaid,
    expected-repaid: expected-repaid,
    days-late: days-late,
    final-status: final-status,
    completion-time: stacks-block-height,
    prediction-accuracy: accuracy
  })
  
  ;; Update borrower profile with new performance data
  (update-borrower-performance-history (get borrower loan-app) actual-repaid final-status)
  
  (ok true)
  )
)

;; Admin functions

;; Add authorized agent for AI model operations
(define-public (add-authorized-agent (agent principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (ok (map-set authorized-agents agent true))
  )
)

;; Remove authorized agent
(define-public (remove-authorized-agent (agent principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (ok (map-delete authorized-agents agent))
  )
)

;; Update oracle fee
(define-public (set-oracle-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (<= new-fee u1000) ERR-INVALID-PARAMETERS) ;; Max 10%
    (ok (var-set oracle-fee new-fee))
  )
)

;; Update risk weight for a factor
(define-public (update-risk-weight (factor (string-ascii 30)) (weight uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (<= weight u10000) ERR-INVALID-PARAMETERS) ;; Max 100%
    (ok (map-set risk-weights factor weight))
  )
)

;; Private helper functions

;; Calculate risk-based interest rate
(define-private (calculate-risk-based-rate (repayment-probability uint) (base-rate uint))
  (let (
    (risk-premium (if (<= repayment-probability HIGH-RISK-THRESHOLD) u800
                   (if (<= repayment-probability MEDIUM-RISK-THRESHOLD) u400 u100)))
  )
  (+ base-rate risk-premium)
  )
)

;; Calculate maximum loan amount based on risk
(define-private (calculate-max-loan-amount (borrower principal) (repayment-probability uint))
  (match (map-get? borrower-profiles borrower)
    profile
    (let (
      (base-amount (* (get income profile) u3)) ;; 3x annual income
      (risk-multiplier (if (>= repayment-probability u80) u100
                       (if (>= repayment-probability u60) u75 u50)))
    )
    (/ (* base-amount risk-multiplier) u100)
    )
    u0
  )
)

;; Calculate prediction accuracy
(define-private (calculate-prediction-accuracy 
    (prediction (optional {repayment-probability: uint, risk-category: (string-ascii 10), confidence-score: uint, prediction-factors: (list 5 (string-ascii 40)), recommended-rate: uint, max-loan-amount: uint, prediction-time: uint, model-version: (string-ascii 10)}))
    (actual-repaid uint)
    (expected-repaid uint))
  (match prediction
    pred-data
    (let (
      (predicted-prob (get repayment-probability pred-data))
      (actual-ratio (if (> expected-repaid u0) (/ (* actual-repaid u100) expected-repaid) u0))
      (accuracy-diff (if (> predicted-prob actual-ratio) (- predicted-prob actual-ratio) (- actual-ratio predicted-prob)))
    )
    (if (<= accuracy-diff u20) u100 (- u100 (/ accuracy-diff u5)))
    )
    u0
  )
)

;; Update borrower performance history
(define-private (update-borrower-performance-history (borrower principal) (amount-repaid uint) (status (string-ascii 15)))
  (match (map-get? borrower-profiles borrower)
    profile
    (let (
      (new-total-repaid (+ (get total-repaid profile) amount-repaid))
      (new-loan-count (+ (get loan-history-count profile) u1))
      (new-default-count (if (is-eq status "defaulted") (+ (get default-count profile) u1) (get default-count profile)))
    )
    (map-set borrower-profiles borrower 
      (merge profile {
        total-repaid: new-total-repaid,
        loan-history-count: new-loan-count,
        default-count: new-default-count,
        last-updated: stacks-block-height
      })
    )
    )
    false
  )
)

;; title: loan-oracle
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

