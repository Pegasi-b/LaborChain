
;; title: LaborChain
;; version: 1.0.0
;; summary: Transparent voting system for union officer elections and collective bargaining approvals
;; description: A smart contract that enables secure, transparent voting for union activities including officer elections and collective bargaining decisions

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-VOTE (err u101))
(define-constant ERR-VOTING-CLOSED (err u102))
(define-constant ERR-ALREADY-VOTED (err u103))
(define-constant ERR-VOTE-NOT-FOUND (err u104))
(define-constant ERR-NOT-UNION-MEMBER (err u105))
(define-constant ERR-INVALID-CANDIDATE (err u106))

;; Contract owner (union admin)
(define-data-var contract-owner principal tx-sender)

;; Vote counter for unique vote IDs
(define-data-var vote-counter uint u0)

;; Data structures for votes
(define-map votes
  uint ;; vote-id
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    vote-type: (string-ascii 20), ;; "election" or "bargaining"
    start-block: uint,
    end-block: uint,
    creator: principal,
    is-active: bool
  }
)

;; Candidates for elections (only used for election-type votes)
(define-map vote-candidates
  { vote-id: uint, candidate-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    vote-count: uint
  }
)

;; For bargaining votes (yes/no votes)
(define-map bargaining-results
  uint ;; vote-id
  {
    yes-votes: uint,
    no-votes: uint
  }
)

;; Track which members have voted in which votes
(define-map member-votes
  { voter: principal, vote-id: uint }
  { voted: bool, choice: uint } ;; choice: candidate-id for elections, 1=yes/0=no for bargaining
)

;; Union membership registry
(define-map union-members
  principal
  { is-member: bool, member-since: uint }
)

;; Admin functions

;; Add a union member (only contract owner)
(define-public (add-union-member (member principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (ok (map-set union-members member { is-member: true, member-since: block-height }))
  )
)

;; Remove a union member (only contract owner)
(define-public (remove-union-member (member principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (ok (map-set union-members member { is-member: false, member-since: u0 }))
  )
)

;; Create a new vote (only contract owner)
(define-public (create-vote (title (string-ascii 100)) (description (string-ascii 500)) (vote-type (string-ascii 20)) (duration-blocks uint))
  (let
    (
      (new-vote-id (+ (var-get vote-counter) u1))
      (end-block (+ block-height duration-blocks))
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (map-set votes new-vote-id
      {
        title: title,
        description: description,
        vote-type: vote-type,
        start-block: block-height,
        end-block: end-block,
        creator: tx-sender,
        is-active: true
      }
    )
    (var-set vote-counter new-vote-id)
    ;; Initialize bargaining results for bargaining votes
    (if (is-eq vote-type "bargaining")
      (map-set bargaining-results new-vote-id { yes-votes: u0, no-votes: u0 })
      true
    )
    (ok new-vote-id)
  )
)

;; Add candidate to election vote (only contract owner)
(define-public (add-candidate (vote-id uint) (candidate-id uint) (name (string-ascii 50)) (description (string-ascii 200)))
  (let
    (
      (vote-info (unwrap! (map-get? votes vote-id) ERR-VOTE-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get vote-type vote-info) "election") ERR-INVALID-VOTE)
    (ok (map-set vote-candidates { vote-id: vote-id, candidate-id: candidate-id }
      {
        name: name,
        description: description,
        vote-count: u0
      }
    ))
  )
)

;; Voting functions

;; Cast vote in election
(define-public (vote-for-candidate (vote-id uint) (candidate-id uint))
  (let
    (
      (vote-info (unwrap! (map-get? votes vote-id) ERR-VOTE-NOT-FOUND))
      (member-info (unwrap! (map-get? union-members tx-sender) ERR-NOT-UNION-MEMBER))
      (candidate-info (unwrap! (map-get? vote-candidates { vote-id: vote-id, candidate-id: candidate-id }) ERR-INVALID-CANDIDATE))
      (existing-vote (map-get? member-votes { voter: tx-sender, vote-id: vote-id }))
    )
    (asserts! (get is-member member-info) ERR-NOT-UNION-MEMBER)
    (asserts! (get is-active vote-info) ERR-VOTING-CLOSED)
    (asserts! (<= block-height (get end-block vote-info)) ERR-VOTING-CLOSED)
    (asserts! (is-eq (get vote-type vote-info) "election") ERR-INVALID-VOTE)
    (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)

    ;; Record the vote
    (map-set member-votes { voter: tx-sender, vote-id: vote-id }
      { voted: true, choice: candidate-id }
    )

    ;; Increment candidate vote count
    (map-set vote-candidates { vote-id: vote-id, candidate-id: candidate-id }
      (merge candidate-info { vote-count: (+ (get vote-count candidate-info) u1) })
    )

    (ok true)
  )
)

;; Cast vote in bargaining (yes/no vote)
(define-public (vote-bargaining (vote-id uint) (vote-yes bool))
  (let
    (
      (vote-info (unwrap! (map-get? votes vote-id) ERR-VOTE-NOT-FOUND))
      (member-info (unwrap! (map-get? union-members tx-sender) ERR-NOT-UNION-MEMBER))
      (current-results (unwrap! (map-get? bargaining-results vote-id) ERR-VOTE-NOT-FOUND))
      (existing-vote (map-get? member-votes { voter: tx-sender, vote-id: vote-id }))
    )
    (asserts! (get is-member member-info) ERR-NOT-UNION-MEMBER)
    (asserts! (get is-active vote-info) ERR-VOTING-CLOSED)
    (asserts! (<= block-height (get end-block vote-info)) ERR-VOTING-CLOSED)
    (asserts! (is-eq (get vote-type vote-info) "bargaining") ERR-INVALID-VOTE)
    (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)

    ;; Record the vote
    (map-set member-votes { voter: tx-sender, vote-id: vote-id }
      { voted: true, choice: (if vote-yes u1 u0) }
    )

    ;; Update vote counts
    (if vote-yes
      (map-set bargaining-results vote-id
        (merge current-results { yes-votes: (+ (get yes-votes current-results) u1) })
      )
      (map-set bargaining-results vote-id
        (merge current-results { no-votes: (+ (get no-votes current-results) u1) })
      )
    )

    (ok true)
  )
)

;; Close a vote (only contract owner)
(define-public (close-vote (vote-id uint))
  (let
    (
      (vote-info (unwrap! (map-get? votes vote-id) ERR-VOTE-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (ok (map-set votes vote-id
      (merge vote-info { is-active: false })
    ))
  )
)

;; Read-only functions

;; Get vote information
(define-read-only (get-vote (vote-id uint))
  (map-get? votes vote-id)
)

;; Get candidate information
(define-read-only (get-candidate (vote-id uint) (candidate-id uint))
  (map-get? vote-candidates { vote-id: vote-id, candidate-id: candidate-id })
)

;; Get bargaining results
(define-read-only (get-bargaining-results (vote-id uint))
  (map-get? bargaining-results vote-id)
)

;; Check if member has voted
(define-read-only (has-voted (voter principal) (vote-id uint))
  (is-some (map-get? member-votes { voter: voter, vote-id: vote-id }))
)

;; Get member vote choice
(define-read-only (get-member-vote (voter principal) (vote-id uint))
  (map-get? member-votes { voter: voter, vote-id: vote-id })
)

;; Check union membership
(define-read-only (is-union-member (member principal))
  (match (map-get? union-members member)
    member-info (get is-member member-info)
    false
  )
)

;; Get current vote counter
(define-read-only (get-vote-counter)
  (var-get vote-counter)
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (var-get contract-owner)
)
