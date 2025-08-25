;; CodeReview - Decentralized Code Audit Network
;; Author: Creative Dev
;; Description: A smart contract that manages code audits and rewards security researchers

;; Constants for error handling
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROJECT-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-AUDITED (err u102))
(define-constant ERR-INVALID-SECURITY-SCORE (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-NOT-AUDITOR (err u105))
(define-constant ERR-PROJECT-EXISTS (err u106))
(define-constant ERR-EMPTY-HASH (err u107))
(define-constant ERR-INVALID-ID (err u108))
(define-constant ERR-EMPTY-REASON (err u109))
(define-constant ERR-SELF-OBJECTION (err u110))
(define-constant ERR-EMPTY-STATUS (err u111))
(define-constant ERR-INVALID-STATUS (err u112))
(define-constant ERR-ALREADY-REGISTERED (err u113))

;; Data Variables
(define-data-var min-bond uint u100) ;; Minimum STX required to bond as security auditor
(define-data-var audit-bounty uint u50) ;; STX bounty per audit
(define-data-var lead-developer principal tx-sender)

;; Data Maps
(define-map CodeRepository 
    { project-id: uint }
    {
        developer: principal,
        codebase-hash: (string-ascii 64),
        status: (string-ascii 20),
        audit-count: uint,
        total-security-score: uint,
        creation-time: uint
    }
)

(define-map SecurityAudits
    { project-id: uint, auditor: principal }
    {
        security-score: uint,
        findings-hash: (string-ascii 64),
        timestamp: uint,
        status: (string-ascii 20)
    }
)

(define-map SecurityAuditors
    { auditor: principal }
    {
        bond: uint,
        audit-count: uint,
        reputation-score: uint,
        status: (string-ascii 20)
    }
)

;; Authorization check
(define-private (is-lead-developer)
    (is-eq tx-sender (var-get lead-developer))
)

;; Submit new project
(define-public (submit-project (codebase-hash (string-ascii 64)) (project-id uint))
    (let
        (
            (project-data {
                developer: tx-sender,
                codebase-hash: codebase-hash,
                status: "pending",
                audit-count: u0,
                total-security-score: u0,
                creation-time: stacks-block-height
            })
        )
        ;; Additional validations
        (asserts! (> (len codebase-hash) u0) ERR-EMPTY-HASH)
        (asserts! (>= project-id u0) ERR-INVALID-ID)
        (asserts! (is-none (map-get? CodeRepository { project-id: project-id })) ERR-PROJECT-EXISTS)
        
        (ok (map-set CodeRepository { project-id: project-id } project-data))
    )
)

;; Register as security auditor
(define-public (register-auditor)
    (let
        (
            (bond-amount (var-get min-bond))
            (auditor-data {
                bond: bond-amount,
                audit-count: u0,
                reputation-score: u100,
                status: "active"
            })
        )
        ;; Additional validations
        (asserts! (is-none (map-get? SecurityAuditors { auditor: tx-sender })) ERR-ALREADY-REGISTERED)
        (asserts! (>= (stx-get-balance tx-sender) bond-amount) ERR-INSUFFICIENT-BALANCE)
        
        (try! (stx-transfer? bond-amount tx-sender (as-contract tx-sender)))
        (ok (map-set SecurityAuditors { auditor: tx-sender } auditor-data))
    )
)

;; Submit security audit
(define-public (submit-audit 
    (project-id uint) 
    (security-score uint) 
    (findings-hash (string-ascii 64)))
    (let (
        (project-data (unwrap! (map-get? CodeRepository { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
        (auditor-data (unwrap! (map-get? SecurityAuditors { auditor: tx-sender }) ERR-NOT-AUDITOR))
    )
        ;; Additional validations
        (asserts! (> (len findings-hash) u0) ERR-EMPTY-HASH)
        (asserts! (and (>= security-score u0) (<= security-score u100)) ERR-INVALID-SECURITY-SCORE)
        (asserts! (not (is-eq (get developer project-data) tx-sender)) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? SecurityAudits { project-id: project-id, auditor: tx-sender })) ERR-ALREADY-AUDITED)
        (asserts! (is-eq (get status auditor-data) "active") ERR-NOT-AUTHORIZED)
        
        ;; Set security audit
        (map-set SecurityAudits 
            { project-id: project-id, auditor: tx-sender }
            {
                security-score: security-score,
                findings-hash: findings-hash,
                timestamp: stacks-block-height,
                status: "submitted"
            }
        )
        
        ;; Update project data
        (map-set CodeRepository
            { project-id: project-id }
            {
                developer: (get developer project-data),
                codebase-hash: (get codebase-hash project-data),
                status: "audited",
                audit-count: (+ (get audit-count project-data) u1),
                total-security-score: (+ (get total-security-score project-data) security-score),
                creation-time: (get creation-time project-data)
            }
        )
        
        ;; Update auditor stats and send bounty
        (map-set SecurityAuditors
            { auditor: tx-sender }
            {
                bond: (get bond auditor-data),
                audit-count: (+ (get audit-count auditor-data) u1),
                reputation-score: (+ (get reputation-score auditor-data) u1),
                status: (get status auditor-data)
            }
        )
        
        (try! (stx-transfer? (var-get audit-bounty) (as-contract tx-sender) tx-sender))
        (ok true)
    ))

;; Withdraw bonded tokens (only for paused or inactive auditors)
(define-public (withdraw-bond)
    (let (
        (auditor-data (unwrap! (map-get? SecurityAuditors { auditor: tx-sender }) ERR-NOT-AUDITOR))
    )
        ;; Additional validations
        (asserts! (or (is-eq (get status auditor-data) "paused") 
                     (is-eq (get status auditor-data) "inactive")) 
                 ERR-NOT-AUTHORIZED)
        
        (try! (stx-transfer? (get bond auditor-data) (as-contract tx-sender) tx-sender))
        (ok (map-delete SecurityAuditors { auditor: tx-sender }))
    )
)

;; Object to a security audit
(define-public (object-audit (project-id uint) (auditor principal) (reason (string-ascii 256)))
    (let (
        (audit-data (unwrap! (map-get? SecurityAudits { project-id: project-id, auditor: auditor }) ERR-PROJECT-NOT-FOUND))
        (objection-fee (var-get min-bond))
    )
        ;; Additional validations
        (asserts! (> (len reason) u0) ERR-EMPTY-REASON)
        (asserts! (not (is-eq auditor tx-sender)) ERR-SELF-OBJECTION)
        (asserts! (>= (stx-get-balance tx-sender) objection-fee) ERR-INSUFFICIENT-BALANCE)
        
        (try! (stx-transfer? objection-fee tx-sender (as-contract tx-sender)))
        
        (map-set SecurityAudits
            { project-id: project-id, auditor: auditor }
            {
                security-score: (get security-score audit-data),
                findings-hash: (get findings-hash audit-data),
                timestamp: (get timestamp audit-data),
                status: "objected"
            }
        )
        (ok true)
    )
)

;; Update project status
(define-public (update-project-status (project-id uint) (new-status (string-ascii 20)))
    (let (
        (project-data (unwrap! (map-get? CodeRepository { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    )
        ;; Additional validations
        (asserts! (> (len new-status) u0) ERR-EMPTY-STATUS)
        (asserts! (or (is-eq new-status "pending") 
                     (is-eq new-status "audited")
                     (is-eq new-status "rejected")
                     (is-eq new-status "certified")) ERR-INVALID-STATUS)
        (asserts! (is-eq tx-sender (get developer project-data)) ERR-NOT-AUTHORIZED)
        
        (ok (map-set CodeRepository
            { project-id: project-id }
            {
                developer: (get developer project-data),
                codebase-hash: (get codebase-hash project-data),
                status: new-status,
                audit-count: (get audit-count project-data),
                total-security-score: (get total-security-score project-data),
                creation-time: (get creation-time project-data)
            }
        ))
    )
)

;; Read-only functions
(define-read-only (get-project-details (project-id uint))
    (map-get? CodeRepository { project-id: project-id })
)

(define-read-only (get-audit-details (project-id uint) (auditor principal))
    (map-get? SecurityAudits { project-id: project-id, auditor: auditor })
)

(define-read-only (get-auditor-details (auditor principal))
    (map-get? SecurityAuditors { auditor: auditor })
)

(define-read-only (get-auditor-earnings (auditor principal))
    (match (map-get? SecurityAuditors { auditor: auditor })
        auditor-data (ok (* (get audit-count auditor-data) (var-get audit-bounty)))
        ERR-NOT-AUDITOR)
)

;; Administrative functions
(define-public (update-platform-settings 
    (new-min-bond uint)
    (new-audit-bounty uint))
    (begin
        (asserts! (is-lead-developer) ERR-NOT-AUTHORIZED)
        (var-set min-bond new-min-bond)
        (var-set audit-bounty new-audit-bounty)
        (ok true)
    )
)

(define-public (suspend-auditor (auditor principal))
    (let (
        (auditor-data (unwrap! (map-get? SecurityAuditors { auditor: auditor }) ERR-NOT-AUDITOR))
    )
        (asserts! (is-lead-developer) ERR-NOT-AUTHORIZED)
        (ok (map-set SecurityAuditors
            { auditor: auditor }
            {
                bond: (get bond auditor-data),
                audit-count: (get audit-count auditor-data),
                reputation-score: (get reputation-score auditor-data),
                status: "paused"
            }
        ))
    )
)