;; hotfix-vs-heroics.clar
;; Separates actual hotfixes from dramatic storytelling
;; Scores commit messages for authenticity vs. dramatization

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-commit (err u201))
(define-constant err-commit-not-found (err u202))
(define-constant err-invalid-score (err u203))
(define-constant err-already-exists (err u204))

;; Scoring thresholds
(define-constant authentic-hotfix-threshold u70)
(define-constant suspicious-threshold u40)
(define-constant drama-threshold u20)

;; Drama keywords weight values
(define-constant weight-critical u25)
(define-constant weight-urgent u20)
(define-constant weight-emergency u25)
(define-constant weight-production u15)
(define-constant weight-hotfix u10)

;; Data Variables
(define-data-var total-analyzed uint u0)
(define-data-var authentic-hotfixes uint u0)
(define-data-var dramatic-commits uint u0)
(define-data-var suspicious-commits uint u0)

;; Data Maps
(define-map commit-analysis
  { commit-id: (string-ascii 64) }
  {
    author: principal,
    message-hash: (buff 32),
    block-height: uint,
    authenticity-score: uint,
    drama-score: uint,
    is-authentic: bool,
    is-dramatic: bool,
    files-changed: uint,
    time-to-merge: uint
  }
)

(define-map drama-indicators
  { commit-id: (string-ascii 64) }
  {
    has-critical: bool,
    has-urgent: bool,
    has-emergency: bool,
    has-production: bool,
    has-hotfix: bool,
    exclamation-count: uint,
    caps-percentage: uint
  }
)

(define-map author-credibility
  { author: principal }
  {
    total-claims: uint,
    authentic-claims: uint,
    dramatic-claims: uint,
    credibility-score: uint
  }
)

(define-map commit-impact
  { commit-id: (string-ascii 64) }
  {
    lines-added: uint,
    lines-deleted: uint,
    files-modified: uint,
    is-single-file: bool,
    is-config-only: bool
  }
)

;; Read-only functions
(define-read-only (get-commit-analysis (commit-id (string-ascii 64)))
  (map-get? commit-analysis { commit-id: commit-id })
)

(define-read-only (get-drama-indicators (commit-id (string-ascii 64)))
  (map-get? drama-indicators { commit-id: commit-id })
)

(define-read-only (get-author-credibility (author principal))
  (map-get? author-credibility { author: author })
)

(define-read-only (get-commit-impact (commit-id (string-ascii 64)))
  (map-get? commit-impact { commit-id: commit-id })
)

(define-read-only (get-statistics)
  (ok {
    total-analyzed: (var-get total-analyzed),
    authentic-hotfixes: (var-get authentic-hotfixes),
    dramatic-commits: (var-get dramatic-commits),
    suspicious-commits: (var-get suspicious-commits)
  })
)

(define-read-only (calculate-drama-score
  (has-critical bool)
  (has-urgent bool)
  (has-emergency bool)
  (has-production bool)
  (has-hotfix bool)
  (exclamation-count uint)
)
  (let
    (
      (keyword-score (+
        (if has-critical weight-critical u0)
        (if has-urgent weight-urgent u0)
        (if has-emergency weight-emergency u0)
        (if has-production weight-production u0)
        (if has-hotfix weight-hotfix u0)
      ))
      (exclamation-penalty (if (> exclamation-count u2) u10 u0))
    )
    (+ keyword-score exclamation-penalty)
  )
)

;; Public functions
(define-public (analyze-commit
  (commit-id (string-ascii 64))
  (message-hash (buff 32))
  (has-critical bool)
  (has-urgent bool)
  (has-emergency bool)
  (has-production bool)
  (has-hotfix bool)
  (exclamation-count uint)
  (files-changed uint)
  (time-to-merge uint)
)
  (let
    (
      (drama-score (calculate-drama-score has-critical has-urgent has-emergency has-production has-hotfix exclamation-count))
      (size-factor (if (<= files-changed u3) u20 u0))
      (speed-factor (if (<= time-to-merge u10) u20 u0))
      (authenticity-score (+ size-factor speed-factor))
      (final-authenticity (if (> drama-score u50) (/ authenticity-score u2) authenticity-score))
      (is-authentic (>= final-authenticity authentic-hotfix-threshold))
      (is-dramatic (>= drama-score drama-threshold))
      (commit-exists (is-some (map-get? commit-analysis { commit-id: commit-id })))
    )
    (asserts! (not commit-exists) err-already-exists)
    
    ;; Store commit analysis
    (map-set commit-analysis
      { commit-id: commit-id }
      {
        author: tx-sender,
        message-hash: message-hash,
        block-height: stacks-block-height,
        authenticity-score: final-authenticity,
        drama-score: drama-score,
        is-authentic: is-authentic,
        is-dramatic: is-dramatic,
        files-changed: files-changed,
        time-to-merge: time-to-merge
      }
    )
    
    ;; Store drama indicators
    (map-set drama-indicators
      { commit-id: commit-id }
      {
        has-critical: has-critical,
        has-urgent: has-urgent,
        has-emergency: has-emergency,
        has-production: has-production,
        has-hotfix: has-hotfix,
        exclamation-count: exclamation-count,
        caps-percentage: u0
      }
    )
    
    ;; Update statistics
    (var-set total-analyzed (+ (var-get total-analyzed) u1))
    (if is-authentic
      (var-set authentic-hotfixes (+ (var-get authentic-hotfixes) u1))
      true
    )
    (if is-dramatic
      (var-set dramatic-commits (+ (var-get dramatic-commits) u1))
      true
    )
    (if (and (not is-authentic) is-dramatic)
      (var-set suspicious-commits (+ (var-get suspicious-commits) u1))
      true
    )
    
    ;; Update author credibility
    (update-author-credibility tx-sender is-authentic is-dramatic)
    
    (ok {
      authenticity-score: final-authenticity,
      drama-score: drama-score,
      is-authentic: is-authentic,
      is-dramatic: is-dramatic
    })
  )
)

(define-public (record-commit-impact
  (commit-id (string-ascii 64))
  (lines-added uint)
  (lines-deleted uint)
  (files-modified uint)
)
  (let
    (
      (commit-exists (is-some (map-get? commit-analysis { commit-id: commit-id })))
      (is-single (is-eq files-modified u1))
      (total-changes (+ lines-added lines-deleted))
      (is-config (and is-single (<= total-changes u10)))
    )
    (asserts! commit-exists err-commit-not-found)
    
    (map-set commit-impact
      { commit-id: commit-id }
      {
        lines-added: lines-added,
        lines-deleted: lines-deleted,
        files-modified: files-modified,
        is-single-file: is-single,
        is-config-only: is-config
      }
    )
    
    (ok true)
  )
)

;; Private functions
(define-private (update-author-credibility (author principal) (is-authentic bool) (is-dramatic bool))
  (let
    (
      (current-cred (default-to
        { total-claims: u0, authentic-claims: u0, dramatic-claims: u0, credibility-score: u100 }
        (map-get? author-credibility { author: author })
      ))
      (new-total (+ (get total-claims current-cred) u1))
      (new-authentic (if is-authentic (+ (get authentic-claims current-cred) u1) (get authentic-claims current-cred)))
      (new-dramatic (if is-dramatic (+ (get dramatic-claims current-cred) u1) (get dramatic-claims current-cred)))
      (new-score (if (> new-total u0)
        (/ (* new-authentic u100) new-total)
        u100
      ))
    )
    (map-set author-credibility
      { author: author }
      {
        total-claims: new-total,
        authentic-claims: new-authentic,
        dramatic-claims: new-dramatic,
        credibility-score: new-score
      }
    )
  )
)

;; title: hotfix-vs-heroics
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

