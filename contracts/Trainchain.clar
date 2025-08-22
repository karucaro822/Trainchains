(define-trait nft-trait
  (
    (get-last-token-id () (response uint uint))
    (get-token-uri (uint) (response (optional (string-ascii 256)) uint))
    (get-owner (uint) (response (optional principal) uint))
    (transfer (uint principal principal) (response bool uint))
  )
)

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-listing-exists (err u102))
(define-constant err-wrong-commission (err u103))
(define-constant err-listing-not-found (err u104))
(define-constant err-nft-not-found (err u105))
(define-constant err-sender-equals-recipient (err u106))
(define-constant err-invalid-apprenticeship (err u107))
(define-constant err-credential-exists (err u108))
(define-constant err-unauthorized-issuer (err u109))
(define-constant err-invalid-skill-level (err u110))

(define-non-fungible-token apprenticeship-credential uint)

(define-data-var last-token-id uint u0)

(define-map token-count principal uint)
(define-map market {token-id: uint} {price: uint, commission: principal})
(define-map program-stats (string-ascii 64) uint)

(define-map credential-metadata 
  uint 
  {
    apprentice: principal,
    program-name: (string-ascii 64),
    issuing-authority: principal,
    completion-date: uint,
    skill-level: (string-ascii 20),
    verification-hash: (buff 32),
    specialization: (string-ascii 64),
    duration-months: uint,
    grade: (string-ascii 10)
  }
)

(define-map authorized-issuers principal bool)
(define-map apprenticeship-programs (string-ascii 64) {authority: principal, active: bool})
(define-map issuer-credentials principal (list 100 uint))

(define-public (get-last-token-id)
  (ok (var-get last-token-id))
)

(define-public (get-token-uri (token-id uint))
  (ok none)
)

(define-public (get-owner (token-id uint))
  (ok (nft-get-owner? apprenticeship-credential token-id))
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) err-not-token-owner)
    (asserts! (not (is-eq sender recipient)) err-sender-equals-recipient)
    (nft-transfer? apprenticeship-credential token-id sender recipient)
  )
)

(define-public (authorize-issuer (issuer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-issuers issuer true))
  )
)

(define-public (revoke-issuer (issuer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete authorized-issuers issuer))
  )
)

(define-public (register-apprenticeship-program (program-name (string-ascii 64)))
  (let ((issuer tx-sender))
    (asserts! (default-to false (map-get? authorized-issuers issuer)) err-unauthorized-issuer)
    (ok (map-set apprenticeship-programs program-name {authority: issuer, active: true}))
  )
)

(define-public (deactivate-program (program-name (string-ascii 64)))
  (let ((program-data (unwrap! (map-get? apprenticeship-programs program-name) err-invalid-apprenticeship)))
    (asserts! (is-eq tx-sender (get authority program-data)) err-unauthorized-issuer)
    (ok (map-set apprenticeship-programs program-name {authority: (get authority program-data), active: false}))
  )
)

(define-public (issue-credential 
  (apprentice principal)
  (program-name (string-ascii 64))
  (skill-level (string-ascii 20))
  (verification-hash (buff 32))
  (specialization (string-ascii 64))
  (duration-months uint)
  (grade (string-ascii 10))
)
  (let 
    (
      (token-id (+ (var-get last-token-id) u1))
      (program-data (unwrap! (map-get? apprenticeship-programs program-name) err-invalid-apprenticeship))
    )
    (asserts! (default-to false (map-get? authorized-issuers tx-sender)) err-unauthorized-issuer)
    (asserts! (get active program-data) err-invalid-apprenticeship)
    (asserts! (is-eq tx-sender (get authority program-data)) err-unauthorized-issuer)
    (asserts! (or (is-eq skill-level "beginner") (or (is-eq skill-level "intermediate") (or (is-eq skill-level "advanced") (is-eq skill-level "expert")))) err-invalid-skill-level)
    
    (try! (nft-mint? apprenticeship-credential token-id apprentice))
    (map-set credential-metadata token-id {
      apprentice: apprentice,
      program-name: program-name,
      issuing-authority: tx-sender,
      completion-date: stacks-block-height,
      skill-level: skill-level,
      verification-hash: verification-hash,
      specialization: specialization,
      duration-months: duration-months,
      grade: grade
    })
    
    (map-set token-count apprentice (+ (default-to u0 (map-get? token-count apprentice)) u1))
    (var-set last-token-id token-id)
    
    (let ((existing-creds (default-to (list) (map-get? issuer-credentials tx-sender))))
      (map-set issuer-credentials tx-sender (unwrap! (as-max-len? (append existing-creds token-id) u100) (err u999)))
    )
    
    (map-set program-stats program-name (+ (default-to u0 (map-get? program-stats program-name)) u1))
    
    (ok token-id)
  )
)

(define-public (verify-credential (token-id uint))
  (let ((metadata (unwrap! (map-get? credential-metadata token-id) err-nft-not-found)))
    (ok {
      is-valid: true,
      apprentice: (get apprentice metadata),
      program: (get program-name metadata),
      authority: (get issuing-authority metadata),
      completion: (get completion-date metadata),
      level: (get skill-level metadata),
      specialization: (get specialization metadata),
      duration: (get duration-months metadata),
      grade: (get grade metadata)
    })
  )
)

(define-public (batch-issue-credentials 
  (recipients (list 10 principal))
  (program-name (string-ascii 64))
  (skill-level (string-ascii 20))
  (specialization (string-ascii 64))
  (duration-months uint)
  (grade (string-ascii 10))
)
  (let ((program-data (unwrap! (map-get? apprenticeship-programs program-name) err-invalid-apprenticeship)))
    (asserts! (default-to false (map-get? authorized-issuers tx-sender)) err-unauthorized-issuer)
    (asserts! (get active program-data) err-invalid-apprenticeship)
    (asserts! (is-eq tx-sender (get authority program-data)) err-unauthorized-issuer)
    
    (ok (fold batch-issue-credential recipients {program: program-name, skill: skill-level, spec: specialization, duration: duration-months, grade: grade, count: u0}))
  )
)

(define-private (batch-issue-credential 
  (recipient principal)
  (params {program: (string-ascii 64), skill: (string-ascii 20), spec: (string-ascii 64), duration: uint, grade: (string-ascii 10), count: uint})
)
  (let ((verification-hash (sha256 (concat (concat (unwrap-panic (to-consensus-buff? recipient)) (unwrap-panic (to-consensus-buff? (get program params)))) (unwrap-panic (to-consensus-buff? stacks-block-height))))))
    (match (issue-credential recipient (get program params) (get skill params) verification-hash (get spec params) (get duration params) (get grade params))
      success {program: (get program params), skill: (get skill params), spec: (get spec params), duration: (get duration params), grade: (get grade params), count: (+ (get count params) u1)}
      error params
    )
  )
)

(define-public (update-credential-grade (token-id uint) (new-grade (string-ascii 10)))
  (let ((metadata (unwrap! (map-get? credential-metadata token-id) err-nft-not-found)))
    (asserts! (is-eq tx-sender (get issuing-authority metadata)) err-unauthorized-issuer)
    (ok (map-set credential-metadata token-id (merge metadata {grade: new-grade})))
  )
)

(define-public (list-in-market (token-id uint) (price uint) (commission principal))
  (let ((owner (unwrap! (nft-get-owner? apprenticeship-credential token-id) err-nft-not-found)))
    (asserts! (is-eq owner tx-sender) err-not-token-owner)
    (asserts! (is-none (map-get? market {token-id: token-id})) err-listing-exists)
    (map-set market {token-id: token-id} {price: price, commission: commission})
    (ok true)
  )
)

(define-public (unlist-in-market (token-id uint))
  (let ((owner (unwrap! (nft-get-owner? apprenticeship-credential token-id) err-nft-not-found)))
    (asserts! (is-eq owner tx-sender) err-not-token-owner)
    (asserts! (is-some (map-get? market {token-id: token-id})) err-listing-not-found)
    (map-delete market {token-id: token-id})
    (ok true)
  )
)

(define-public (buy-in-market (token-id uint))
  (let 
    (
      (owner (unwrap! (nft-get-owner? apprenticeship-credential token-id) err-nft-not-found))
      (listing (unwrap! (map-get? market {token-id: token-id}) err-listing-not-found))
      (price (get price listing))
      (commission (get commission listing))
    )
    (asserts! (not (is-eq tx-sender owner)) err-sender-equals-recipient)
    (try! (stx-transfer? price tx-sender owner))
    (try! (nft-transfer? apprenticeship-credential token-id owner tx-sender))
    (map-delete market {token-id: token-id})
    
    (map-set token-count owner (- (default-to u0 (map-get? token-count owner)) u1))
    (map-set token-count tx-sender (+ (default-to u0 (map-get? token-count tx-sender)) u1))
    
    (ok true)
  )
)

(define-read-only (get-balance (owner principal))
  (default-to u0 (map-get? token-count owner))
)

(define-read-only (get-overall-balance (owner principal))
  (default-to u0 (map-get? token-count owner))
)

(define-read-only (get-overall-supply)
  (var-get last-token-id)
)

(define-read-only (get-credential-metadata (token-id uint))
  (map-get? credential-metadata token-id)
)

(define-read-only (get-program-info (program-name (string-ascii 64)))
  (map-get? apprenticeship-programs program-name)
)

(define-read-only (is-authorized-issuer (issuer principal))
  (default-to false (map-get? authorized-issuers issuer))
)

(define-read-only (get-issuer-credentials (issuer principal))
  (default-to (list) (map-get? issuer-credentials issuer))
)

(define-read-only (get-market-listing (token-id uint))
  (map-get? market {token-id: token-id})
)

(define-read-only (get-program-credential-count (program-name (string-ascii 64)))
  (default-to u0 (map-get? program-stats program-name))
)

(define-read-only (get-issuer-stats (issuer principal))
  (len (default-to (list) (map-get? issuer-credentials issuer)))
)

(begin
  (map-set authorized-issuers contract-owner true)
  (map-set apprenticeship-programs "blockchain-development" {authority: contract-owner, active: true})
  (map-set apprenticeship-programs "web3-security" {authority: contract-owner, active: true})
  (map-set apprenticeship-programs "smart-contract-auditing" {authority: contract-owner, active: true})
)
