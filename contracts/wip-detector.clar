;; wip-detector.clar
;; Flags 'temporary' hacks older than your repo
;; Analyzes WIP commits and detects stale temporary solutions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-commit (err u101))
(define-constant err-commit-not-found (err u102))
(define-constant err-invalid-age (err u103))
(define-constant err-already-exists (err u104))

;; Thresholds for staleness detection (in blocks)
(define-constant stale-threshold-short u1000)   ;; ~7 days
(define-constant stale-threshold-medium u4320)  ;; ~30 days
(define-constant stale-threshold-long u12960)   ;; ~90 days

;; Data Variables
(define-data-var total-commits uint u0)
(define-data-var total-stale-commits uint u0)
(define-data-var repo-creation-block uint u0)

;; Data Maps
(define-map commits
  { commit-id: (string-ascii 64) }
  {
    author: principal,
    message-hash: (buff 32),
    block-height: uint,
    is-wip: bool,
    is-temporary: bool,
    is-stale: bool,
    staleness-score: uint
  }
)

(define-map commit-keywords
  { commit-id: (string-ascii 64) }
  {
    has-wip: bool,
    has-temp: bool,
    has-todo: bool,
    has-fixme: bool,
    has-hack: bool
  }
)

(define-map author-stats
  { author: principal }
  {
    total-commits: uint,
    wip-commits: uint,
    stale-commits: uint,
    average-staleness: uint
  }
)

;; Read-only functions
(define-read-only (get-commit (commit-id (string-ascii 64)))
  (map-get? commits { commit-id: commit-id })
)

(define-read-only (get-commit-keywords (commit-id (string-ascii 64)))
  (map-get? commit-keywords { commit-id: commit-id })
)

(define-read-only (get-author-stats (author principal))
  (map-get? author-stats { author: author })
)

(define-read-only (get-total-commits)
  (ok (var-get total-commits))
)

(define-read-only (get-total-stale-commits)
  (ok (var-get total-stale-commits))
)

(define-read-only (get-repo-age)
  (ok (- stacks-block-height (var-get repo-creation-block)))
)

(define-read-only (calculate-staleness-score (commit-age uint))
  (if (>= commit-age stale-threshold-long)
    u100
    (if (>= commit-age stale-threshold-medium)
      u70
      (if (>= commit-age stale-threshold-short)
        u40
        u0
      )
    )
  )
)

;; Public functions
(define-public (register-commit
  (commit-id (string-ascii 64))
  (message-hash (buff 32))
  (has-wip bool)
  (has-temp bool)
  (has-todo bool)
  (has-fixme bool)
  (has-hack bool)
)
  (let
    (
      (is-wip-commit (or has-wip has-todo))
      (is-temp-commit (or has-temp has-hack has-fixme))
      (commit-exists (is-some (map-get? commits { commit-id: commit-id })))
    )
    (asserts! (not commit-exists) err-already-exists)
    
    ;; Store commit data
    (map-set commits
      { commit-id: commit-id }
      {
        author: tx-sender,
        message-hash: message-hash,
        block-height: stacks-block-height,
        is-wip: is-wip-commit,
        is-temporary: is-temp-commit,
        is-stale: false,
        staleness-score: u0
      }
    )
    
    ;; Store keyword analysis
    (map-set commit-keywords
      { commit-id: commit-id }
      {
        has-wip: has-wip,
        has-temp: has-temp,
        has-todo: has-todo,
        has-fixme: has-fixme,
        has-hack: has-hack
      }
    )
    
    ;; Update author stats
    (update-author-stats tx-sender is-wip-commit)
    
    ;; Update total commits
    (var-set total-commits (+ (var-get total-commits) u1))
    
    (ok commit-id)
  )
)

(define-public (analyze-staleness (commit-id (string-ascii 64)))
  (let
    (
      (commit-data (unwrap! (map-get? commits { commit-id: commit-id }) err-commit-not-found))
      (commit-age (- stacks-block-height (get block-height commit-data)))
      (staleness-score (calculate-staleness-score commit-age))
      (is-now-stale (>= staleness-score u40))
    )
    ;; Update commit with staleness information
    (map-set commits
      { commit-id: commit-id }
      (merge commit-data {
        is-stale: is-now-stale,
        staleness-score: staleness-score
      })
    )
    
    ;; Update stale counter if newly marked as stale
    (if (and is-now-stale (not (get is-stale commit-data)))
      (var-set total-stale-commits (+ (var-get total-stale-commits) u1))
      true
    )
    
    (ok { staleness-score: staleness-score, is-stale: is-now-stale, commit-age: commit-age })
  )
)

(define-public (set-repo-creation-block (creation-block uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= creation-block stacks-block-height) err-invalid-age)
    (var-set repo-creation-block creation-block)
    (ok true)
  )
)

;; Private functions
(define-private (update-author-stats (author principal) (is-wip bool))
  (let
    (
      (current-stats (default-to
        { total-commits: u0, wip-commits: u0, stale-commits: u0, average-staleness: u0 }
        (map-get? author-stats { author: author })
      ))
      (new-total (+ (get total-commits current-stats) u1))
      (new-wip (if is-wip (+ (get wip-commits current-stats) u1) (get wip-commits current-stats)))
    )
    (map-set author-stats
      { author: author }
      {
        total-commits: new-total,
        wip-commits: new-wip,
        stale-commits: (get stale-commits current-stats),
        average-staleness: (get average-staleness current-stats)
      }
    )
  )
)

;; title: wip-detector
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

