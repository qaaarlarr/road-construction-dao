;; Road Construction DAO
;; A decentralized system for citizen-funded road construction with milestone-based contractor payments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-project-not-approved (err u107))
(define-constant err-milestone-incomplete (err u108))
(define-constant err-already-voted (err u109))
(define-constant err-invalid-status (err u110))
(define-constant err-deadline-passed (err u111))
(define-constant err-contractor-not-registered (err u112))
(define-constant err-insufficient-bond (err u113))
(define-constant err-no-contribution (err u114))
(define-constant err-refund-not-available (err u115))
(define-constant err-milestone-not-ready (err u116))

;; Voting period in blocks
(define-constant voting-period u1440)
(define-constant min-proposal-amount u1000000000)
(define-constant min-contractor-bond u5000000000)
(define-constant milestone-verification-threshold u66)

;; Data Variables
(define-data-var project-nonce uint u0)
(define-data-var milestone-nonce uint u0)
(define-data-var contractor-nonce uint u0)

;; Project Status Types
(define-constant status-proposed u1)
(define-constant status-voting u2)
(define-constant status-approved u3)
(define-constant status-funding u4)
(define-constant status-in-progress u5)
(define-constant status-completed u6)
(define-constant status-cancelled u7)

;; Data Maps

;; Projects: stores all road construction projects
(define-map projects
  { project-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    location: (string-ascii 200),
    description: (string-ascii 500),
    total-cost: uint,
    funds-raised: uint,
    status: uint,
    contractor: (optional principal),
    created-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    construction-deadline: uint,
    total-milestones: uint,
    completed-milestones: uint,
    funds-disbursed: uint
  }
)

;; Milestones: tracks construction progress checkpoints
(define-map milestones
  { milestone-id: uint }
  {
    project-id: uint,
    milestone-number: uint,
    description: (string-ascii 300),
    payment-amount: uint,
    completed: bool,
    verified: bool,
    verification-votes: uint,
    total-verification-votes: uint,
    evidence-hash: (optional (string-ascii 64)),
    submitted-at: (optional uint),
    verified-at: (optional uint)
  }
)

;; Contributors: tracks individual funding contributions
(define-map contributions
  { project-id: uint, contributor: principal }
  {
    amount: uint,
    contributed-at: uint,
    refunded: bool,
    refund-amount: uint
  }
)

;; Votes: tracks proposal voting
(define-map proposal-votes
  { project-id: uint, voter: principal }
  {
    vote: bool,
    weight: uint,
    voted-at: uint
  }
)

;; Milestone Verification Votes
(define-map milestone-verification-votes
  { milestone-id: uint, voter: principal }
  {
    approved: bool,
    voted-at: uint
  }
)

;; Contractors: registered construction contractors
(define-map contractors
  { contractor: principal }
  {
    name: (string-ascii 100),
    bond-amount: uint,
    projects-completed: uint,
    total-earned: uint,
    reputation-score: uint,
    registered-at: uint,
    active: bool
  }
)

;; Project-Milestone mapping
(define-map project-milestone-ids
  { project-id: uint, milestone-number: uint }
  { milestone-id: uint }
)

;; Read-only functions

(define-read-only (get-project (project-id uint))
  (map-get? projects { project-id: project-id })
)

(define-read-only (get-milestone (milestone-id uint))
  (map-get? milestones { milestone-id: milestone-id })
)

(define-read-only (get-contribution (project-id uint) (contributor principal))
  (map-get? contributions { project-id: project-id, contributor: contributor })
)

(define-read-only (get-contractor (contractor principal))
  (map-get? contractors { contractor: contractor })
)

(define-read-only (get-proposal-vote (project-id uint) (voter principal))
  (map-get? proposal-votes { project-id: project-id, voter: voter })
)

(define-read-only (get-milestone-verification-vote (milestone-id uint) (voter principal))
  (map-get? milestone-verification-votes { milestone-id: milestone-id, voter: voter })
)

(define-read-only (get-project-nonce)
  (var-get project-nonce)
)

(define-read-only (get-milestone-nonce)
  (var-get milestone-nonce)
)

(define-read-only (get-project-milestone-id (project-id uint) (milestone-number uint))
  (map-get? project-milestone-ids { project-id: project-id, milestone-number: milestone-number })
)

(define-read-only (calculate-voting-power (project-id uint) (voter principal))
  (match (get-contribution project-id voter)
    contribution (get amount contribution)
    u0
  )
)

;; Public functions

;; Register as a contractor
(define-public (register-contractor (name (string-ascii 100)))
  (let
    (
      (contractor tx-sender)
    )
    (asserts! (is-none (map-get? contractors { contractor: contractor })) err-already-exists)
    (try! (stx-transfer? min-contractor-bond tx-sender (as-contract tx-sender)))
    (ok (map-set contractors
      { contractor: contractor }
      {
        name: name,
        bond-amount: min-contractor-bond,
        projects-completed: u0,
        total-earned: u0,
        reputation-score: u100,
        registered-at: burn-block-height,
        active: true
      }
    ))
  )
)

;; Create a new road construction proposal
(define-public (create-proposal 
  (title (string-ascii 100))
  (location (string-ascii 200))
  (description (string-ascii 500))
  (total-cost uint)
  (construction-deadline uint)
  (total-milestones uint)
)
  (let
    (
      (project-id (+ (var-get project-nonce) u1))
      (voting-ends (+ burn-block-height voting-period))
    )
    (asserts! (>= total-cost min-proposal-amount) err-invalid-amount)
    (asserts! (> total-milestones u0) err-invalid-amount)
    (asserts! (> construction-deadline burn-block-height) err-invalid-amount)
    
    (map-set projects
      { project-id: project-id }
      {
        creator: tx-sender,
        title: title,
        location: location,
        description: description,
        total-cost: total-cost,
        funds-raised: u0,
        status: status-voting,
        contractor: none,
        created-at: burn-block-height,
        voting-ends-at: voting-ends,
        votes-for: u0,
        votes-against: u0,
        construction-deadline: construction-deadline,
        total-milestones: total-milestones,
        completed-milestones: u0,
        funds-disbursed: u0
      }
    )
    (var-set project-nonce project-id)
    (ok project-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (project-id uint) (vote-for bool) (weight uint))
  (let
    (
      (project (unwrap! (get-project project-id) err-not-found))
      (voter tx-sender)
    )
    (asserts! (is-eq (get status project) status-voting) err-invalid-status)
    (asserts! (<= burn-block-height (get voting-ends-at project)) err-voting-closed)
    (asserts! (is-none (get-proposal-vote project-id voter)) err-already-voted)
    
    (map-set proposal-votes
      { project-id: project-id, voter: voter }
      { vote: vote-for, weight: weight, voted-at: burn-block-height }
    )
    
    (map-set projects
      { project-id: project-id }
      (merge project {
        votes-for: (if vote-for (+ (get votes-for project) weight) (get votes-for project)),
        votes-against: (if vote-for (get votes-against project) (+ (get votes-against project) weight))
      })
    )
    (ok true)
  )
)

;; Finalize voting and approve/reject proposal
(define-public (finalize-proposal-voting (project-id uint))
  (let
    (
      (project (unwrap! (get-project project-id) err-not-found))
    )
    (asserts! (is-eq (get status project) status-voting) err-invalid-status)
    (asserts! (> burn-block-height (get voting-ends-at project)) err-voting-closed)
    
    (if (> (get votes-for project) (get votes-against project))
      (begin
        (map-set projects
          { project-id: project-id }
          (merge project { status: status-approved })
        )
        (ok true)
      )
      (begin
        (map-set projects
          { project-id: project-id }
          (merge project { status: status-cancelled })
        )
        (ok false)
      )
    )
  )
)

;; Contribute funds to an approved project
(define-public (contribute-to-project (project-id uint) (amount uint))
  (let
    (
      (project (unwrap! (get-project project-id) err-not-found))
      (contributor tx-sender)
      (existing-contribution (default-to 
        { amount: u0, contributed-at: u0, refunded: false, refund-amount: u0 }
        (get-contribution project-id contributor)
      ))
    )
    (asserts! (is-eq (get status project) status-approved) err-project-not-approved)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= (+ (get funds-raised project) amount) (get total-cost project)) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set contributions
      { project-id: project-id, contributor: contributor }
      {
        amount: (+ (get amount existing-contribution) amount),
        contributed-at: burn-block-height,
        refunded: false,
        refund-amount: u0
      }
    )
    
    (let
      (
        (new-funds-raised (+ (get funds-raised project) amount))
      )
      (map-set projects
        { project-id: project-id }
        (merge project {
          funds-raised: new-funds-raised,
          status: (if (>= new-funds-raised (get total-cost project)) status-funding status-approved)
        })
      )
    )
    (ok true)
  )
)

;; Assign contractor to fully funded project
(define-public (assign-contractor (project-id uint) (contractor-principal principal))
  (let
    (
      (project (unwrap! (get-project project-id) err-not-found))
      (contractor-info (unwrap! (get-contractor contractor-principal) err-contractor-not-registered))
    )
    (asserts! (is-eq tx-sender (get creator project)) err-unauthorized)
    (asserts! (is-eq (get status project) status-funding) err-invalid-status)
    (asserts! (get active contractor-info) err-contractor-not-registered)
    (asserts! (>= (get funds-raised project) (get total-cost project)) err-insufficient-funds)
    
    (map-set projects
      { project-id: project-id }
      (merge project {
        contractor: (some contractor-principal),
        status: status-in-progress
      })
    )
    (ok true)
  )
)

;; Create milestones for a project
(define-public (create-milestone 
  (project-id uint)
  (milestone-number uint)
  (description (string-ascii 300))
  (payment-amount uint)
)
  (let
    (
      (project (unwrap! (get-project project-id) err-not-found))
      (milestone-id (+ (var-get milestone-nonce) u1))
    )
    (asserts! (is-eq tx-sender (get creator project)) err-unauthorized)
    (asserts! (<= milestone-number (get total-milestones project)) err-invalid-amount)
    (asserts! (> payment-amount u0) err-invalid-amount)
    
    (map-set milestones
      { milestone-id: milestone-id }
      {
        project-id: project-id,
        milestone-number: milestone-number,
        description: description,
        payment-amount: payment-amount,
        completed: false,
        verified: false,
        verification-votes: u0,
        total-verification-votes: u0,
        evidence-hash: none,
        submitted-at: none,
        verified-at: none
      }
    )
    
    (map-set project-milestone-ids
      { project-id: project-id, milestone-number: milestone-number }
      { milestone-id: milestone-id }
    )
    
    (var-set milestone-nonce milestone-id)
    (ok milestone-id)
  )
)

;; Submit milestone completion evidence
(define-public (submit-milestone-completion 
  (milestone-id uint)
  (evidence-hash (string-ascii 64))
)
  (let
    (
      (milestone (unwrap! (get-milestone milestone-id) err-not-found))
      (project (unwrap! (get-project (get project-id milestone)) err-not-found))
    )
    (asserts! (is-eq (some tx-sender) (get contractor project)) err-unauthorized)
    (asserts! (not (get completed milestone)) err-milestone-incomplete)
    (asserts! (is-eq (get status project) status-in-progress) err-invalid-status)
    
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone {
        completed: true,
        evidence-hash: (some evidence-hash),
        submitted-at: (some burn-block-height)
      })
    )
    (ok true)
  )
)

;; Vote to verify milestone completion
(define-public (verify-milestone (milestone-id uint) (approved bool))
  (let
    (
      (milestone (unwrap! (get-milestone milestone-id) err-not-found))
      (project (unwrap! (get-project (get project-id milestone)) err-not-found))
      (voter tx-sender)
      (voting-power (calculate-voting-power (get project-id milestone) voter))
    )
    (asserts! (> voting-power u0) err-no-contribution)
    (asserts! (get completed milestone) err-milestone-not-ready)
    (asserts! (not (get verified milestone)) err-invalid-status)
    (asserts! (is-none (get-milestone-verification-vote milestone-id voter)) err-already-voted)
    
    (map-set milestone-verification-votes
      { milestone-id: milestone-id, voter: voter }
      { approved: approved, voted-at: burn-block-height }
    )
    
    (let
      (
        (new-verification-votes (if approved (+ (get verification-votes milestone) voting-power) (get verification-votes milestone)))
        (new-total-votes (+ (get total-verification-votes milestone) voting-power))
        (verification-percentage (/ (* new-verification-votes u100) (get funds-raised project)))
      )
      (map-set milestones
        { milestone-id: milestone-id }
        (merge milestone {
          verification-votes: new-verification-votes,
          total-verification-votes: new-total-votes
        })
      )
      
      (if (>= verification-percentage milestone-verification-threshold)
        (begin
          (map-set milestones
            { milestone-id: milestone-id }
            (merge milestone {
              verified: true,
              verified-at: (some burn-block-height),
              verification-votes: new-verification-votes,
              total-verification-votes: new-total-votes
            })
          )
          (ok true)
        )
        (ok false)
      )
    )
  )
)

;; Release payment for verified milestone
(define-public (release-milestone-payment (milestone-id uint))
  (let
    (
      (milestone (unwrap! (get-milestone milestone-id) err-not-found))
      (project (unwrap! (get-project (get project-id milestone)) err-not-found))
      (contractor-principal (unwrap! (get contractor project) err-contractor-not-registered))
      (contractor-info (unwrap! (get-contractor contractor-principal) err-contractor-not-registered))
    )
    (asserts! (get verified milestone) err-milestone-incomplete)
    (asserts! (>= (get funds-raised project) (get payment-amount milestone)) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? (get payment-amount milestone) tx-sender contractor-principal)))
    
    (let
      (
        (new-funds-disbursed (+ (get funds-disbursed project) (get payment-amount milestone)))
        (new-completed-milestones (+ (get completed-milestones project) u1))
      )
      (map-set projects
        { project-id: (get project-id milestone) }
        (merge project {
          funds-disbursed: new-funds-disbursed,
          completed-milestones: new-completed-milestones,
          status: (if (>= new-completed-milestones (get total-milestones project)) status-completed status-in-progress)
        })
      )
      
      (map-set contractors
        { contractor: contractor-principal }
        (merge contractor-info {
          total-earned: (+ (get total-earned contractor-info) (get payment-amount milestone)),
          projects-completed: (if (>= new-completed-milestones (get total-milestones project)) 
            (+ (get projects-completed contractor-info) u1)
            (get projects-completed contractor-info)
          )
        })
      )
    )
    (ok true)
  )
)

;; Request refund for cancelled or failed project
(define-public (request-refund (project-id uint))
  (let
    (
      (project (unwrap! (get-project project-id) err-not-found))
      (contributor tx-sender)
      (contribution (unwrap! (get-contribution project-id contributor) err-no-contribution))
      (refund-amount (- (get amount contribution) (get refund-amount contribution)))
      (available-funds (- (get funds-raised project) (get funds-disbursed project)))
      (proportional-refund (/ (* refund-amount available-funds) (get funds-raised project)))
    )
    (asserts! (or (is-eq (get status project) status-cancelled) 
                 (> burn-block-height (get construction-deadline project))) 
              err-refund-not-available)
    (asserts! (not (get refunded contribution)) err-refund-not-available)
    (asserts! (> proportional-refund u0) err-invalid-amount)
    
    (try! (as-contract (stx-transfer? proportional-refund tx-sender contributor)))
    
    (map-set contributions
      { project-id: project-id, contributor: contributor }
      (merge contribution {
        refunded: true,
        refund-amount: (+ (get refund-amount contribution) proportional-refund)
      })
    )
    (ok proportional-refund)
  )
)

;; Deactivate contractor for poor performance
(define-public (deactivate-contractor (contractor-principal principal))
  (let
    (
      (contractor-info (unwrap! (get-contractor contractor-principal) err-contractor-not-registered))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set contractors
      { contractor: contractor-principal }
      (merge contractor-info { active: false })
    )
    (ok true)
  )
)

;; Withdraw contractor bond
(define-public (withdraw-contractor-bond)
  (let
    (
      (contractor tx-sender)
      (contractor-info (unwrap! (get-contractor contractor) err-contractor-not-registered))
    )
    (asserts! (not (get active contractor-info)) err-invalid-status)
    (asserts! (> (get bond-amount contractor-info) u0) err-insufficient-bond)
    
    (try! (as-contract (stx-transfer? (get bond-amount contractor-info) tx-sender contractor)))
    
    (map-set contractors
      { contractor: contractor }
      (merge contractor-info { bond-amount: u0 })
    )
    (ok true)
  )
)

;; title: road-construction-dao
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

