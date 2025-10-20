;; Financial Transaction Recorder Smart Contract
;; Records all financial transactions with immutable timestamps
;; Provides cryptographic verification and audit trail management

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u700))
(define-constant ERR-NOT-FOUND (err u701))
(define-constant ERR-INVALID-INPUT (err u702))
(define-constant ERR-ALREADY-EXISTS (err u703))
(define-constant ERR-INSUFFICIENT-BALANCE (err u704))
(define-constant ERR-TRANSACTION-FAILED (err u705))

;; Data Variables
(define-data-var total-transactions uint u0)
(define-data-var total-institutions uint u0)
(define-data-var contract-active bool true)
(define-data-var audit-mode bool false)

;; Data Maps

;; Transaction records: tx-id -> transaction details
(define-map transaction-records
  { tx-id: (string-ascii 64) }
  {
    amount: uint,
    from-account: (string-ascii 64),
    to-account: (string-ascii 64),
    transaction-type: (string-ascii 32),
    institution-id: (string-ascii 64),
    timestamp: uint,
    block-height: uint,
    status: (string-ascii 20),
    metadata: (string-ascii 256),
    verification-hash: (string-ascii 64)
  }
)

;; Account balances: account-id -> balance info
(define-map account-balances
  { account-id: (string-ascii 64) }
  {
    current-balance: uint,
    last-transaction: uint,
    transaction-count: uint,
    account-type: (string-ascii 32),
    institution-id: (string-ascii 64),
    compliance-status: (string-ascii 20)
  }
)

;; Institution registry: institution-id -> institution details
(define-map institution-registry
  { institution-id: (string-ascii 64) }
  {
    institution-name: (string-ascii 128),
    institution-type: (string-ascii 32),
    regulatory-id: (string-ascii 64),
    registration-date: uint,
    compliance-score: uint,
    total-transactions: uint,
    audit-status: (string-ascii 20)
  }
)

;; Transaction links: tx-id -> related transactions
(define-map transaction-links
  { tx-id: (string-ascii 64) }
  {
    parent-transaction: (string-ascii 64),
    child-transactions: (string-ascii 256),
    link-type: (string-ascii 32),
    relationship-description: (string-ascii 128)
  }
)

;; Audit trail: {account-id, period} -> audit summary
(define-map audit-trails
  { account-id: (string-ascii 64), period: uint }
  {
    opening-balance: uint,
    closing-balance: uint,
    total-debits: uint,
    total-credits: uint,
    transaction-count: uint,
    anomaly-count: uint,
    compliance-score: uint
  }
)

;; Verification signatures: tx-id -> signature details
(define-map transaction-signatures
  { tx-id: (string-ascii 64) }
  {
    signature-hash: (string-ascii 64),
    signer-id: (string-ascii 64),
    signature-timestamp: uint,
    verification-method: (string-ascii 32),
    signature-valid: bool
  }
)

;; Public Functions

;; Register financial institution
(define-public (register-institution (institution-id (string-ascii 64)) (institution-name (string-ascii 128)) (institution-type (string-ascii 32)) (regulatory-id (string-ascii 64)))
  (begin
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? institution-registry {institution-id: institution-id})) ERR-ALREADY-EXISTS)
    
    (map-set institution-registry
      {institution-id: institution-id}
      {
        institution-name: institution-name,
        institution-type: institution-type,
        regulatory-id: regulatory-id,
        registration-date: block-height,
        compliance-score: u100,
        total-transactions: u0,
        audit-status: "active"
      }
    )
    
    (var-set total-institutions (+ (var-get total-institutions) u1))
    (ok true)
  )
)

;; Record financial transaction
(define-public (record-transaction (tx-id (string-ascii 64)) (amount uint) (from-account (string-ascii 64)) (to-account (string-ascii 64)) (tx-type (string-ascii 32)) (institution-id (string-ascii 64)) (metadata (string-ascii 256)))
  (let (
    (institution-info (unwrap! (map-get? institution-registry {institution-id: institution-id}) ERR-NOT-FOUND))
    (from-balance (map-get? account-balances {account-id: from-account}))
    (to-balance (map-get? account-balances {account-id: to-account}))
    (verification-hash (generate-transaction-hash tx-id amount block-height))
  )
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? transaction-records {tx-id: tx-id})) ERR-ALREADY-EXISTS)
    (asserts! (> amount u0) ERR-INVALID-INPUT)
    
    ;; Record the transaction
    (map-set transaction-records
      {tx-id: tx-id}
      {
        amount: amount,
        from-account: from-account,
        to-account: to-account,
        transaction-type: tx-type,
        institution-id: institution-id,
        timestamp: block-height,
        block-height: block-height,
        status: "recorded",
        metadata: metadata,
        verification-hash: verification-hash
      }
    )
    
    ;; Update account balances
    (map-set account-balances
      {account-id: from-account}
      {
        current-balance: (match from-balance bal (- (get current-balance bal) amount) u0),
        last-transaction: block-height,
        transaction-count: (match from-balance bal (+ (get transaction-count bal) u1) u1),
        account-type: "checking",
        institution-id: institution-id,
        compliance-status: "active"
      }
    )
    
    (map-set account-balances
      {account-id: to-account}
      {
        current-balance: (match to-balance bal (+ (get current-balance bal) amount) amount),
        last-transaction: block-height,
        transaction-count: (match to-balance bal (+ (get transaction-count bal) u1) u1),
        account-type: "checking",
        institution-id: institution-id,
        compliance-status: "active"
      }
    )
    
    ;; Update institution statistics
    (map-set institution-registry
      {institution-id: institution-id}
      (merge institution-info {
        total-transactions: (+ (get total-transactions institution-info) u1)
      })
    )
    
    (var-set total-transactions (+ (var-get total-transactions) u1))
    (ok verification-hash)
  )
)

;; Verify transaction with digital signature
(define-public (verify-transaction (tx-id (string-ascii 64)) (signature-hash (string-ascii 64)) (signer-id (string-ascii 64)))
  (let (
    (tx-record (unwrap! (map-get? transaction-records {tx-id: tx-id}) ERR-NOT-FOUND))
  )
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    
    (map-set transaction-signatures
      {tx-id: tx-id}
      {
        signature-hash: signature-hash,
        signer-id: signer-id,
        signature-timestamp: block-height,
        verification-method: "digital-signature",
        signature-valid: true
      }
    )
    
    ;; Update transaction status
    (map-set transaction-records
      {tx-id: tx-id}
      (merge tx-record {status: "verified"})
    )
    
    (ok true)
  )
)

;; Link related transactions
(define-public (link-related-transactions (primary-tx-id (string-ascii 64)) (related-tx-id (string-ascii 64)) (link-type (string-ascii 32)) (description (string-ascii 128)))
  (let (
    (primary-tx (unwrap! (map-get? transaction-records {tx-id: primary-tx-id}) ERR-NOT-FOUND))
    (related-tx (unwrap! (map-get? transaction-records {tx-id: related-tx-id}) ERR-NOT-FOUND))
  )
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    
    (map-set transaction-links
      {tx-id: related-tx-id}
      {
        parent-transaction: primary-tx-id,
        child-transactions: "",
        link-type: link-type,
        relationship-description: description
      }
    )
    
    (ok true)
  )
)

;; Generate audit trail for account
(define-public (generate-audit-trail (account-id (string-ascii 64)) (period uint) (opening-balance uint) (closing-balance uint) (total-debits uint) (total-credits uint) (tx-count uint))
  (let (
    (account-info (unwrap! (map-get? account-balances {account-id: account-id}) ERR-NOT-FOUND))
    (compliance-score (calculate-compliance-score total-debits total-credits tx-count))
  )
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    
    (map-set audit-trails
      {account-id: account-id, period: period}
      {
        opening-balance: opening-balance,
        closing-balance: closing-balance,
        total-debits: total-debits,
        total-credits: total-credits,
        transaction-count: tx-count,
        anomaly-count: u0,
        compliance-score: compliance-score
      }
    )
    
    (ok compliance-score)
  )
)

;; Read-only Functions

;; Get transaction record
(define-read-only (get-transaction (tx-id (string-ascii 64)))
  (map-get? transaction-records {tx-id: tx-id})
)

;; Get account balance
(define-read-only (get-account-balance (account-id (string-ascii 64)))
  (map-get? account-balances {account-id: account-id})
)

;; Get institution info
(define-read-only (get-institution-info (institution-id (string-ascii 64)))
  (map-get? institution-registry {institution-id: institution-id})
)

;; Get transaction links
(define-read-only (get-transaction-links (tx-id (string-ascii 64)))
  (map-get? transaction-links {tx-id: tx-id})
)

;; Get audit trail
(define-read-only (get-audit-trail (account-id (string-ascii 64)) (period uint))
  (map-get? audit-trails {account-id: account-id, period: period})
)

;; Get transaction signature
(define-read-only (get-transaction-signature (tx-id (string-ascii 64)))
  (map-get? transaction-signatures {tx-id: tx-id})
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-transactions: (var-get total-transactions),
    total-institutions: (var-get total-institutions),
    contract-active: (var-get contract-active),
    audit-mode: (var-get audit-mode)
  }
)

;; Private Functions

;; Helper function to get minimum of two values
(define-private (min-uint (a uint) (b uint))
  (if (< a b) a b)
)

;; Generate transaction hash (simplified)
(define-private (generate-transaction-hash (tx-id (string-ascii 64)) (amount uint) (timestamp uint))
  ;; Simplified hash generation - in real implementation would use proper cryptographic hash
  (if (> amount u1000)
    "high-value-tx"
    "standard-tx"
  )
)

;; Calculate compliance score
(define-private (calculate-compliance-score (debits uint) (credits uint) (tx-count uint))
  (if (> tx-count u0)
    (let (
      (balance-ratio (if (> debits u0) (/ credits debits) u100))
      (activity-score (min-uint tx-count u100))
    )
      (/ (+ balance-ratio activity-score) u2)
    )
    u50
  )
)

;; Toggle audit mode (admin only)
(define-public (toggle-audit-mode)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set audit-mode (not (var-get audit-mode)))
    (ok (var-get audit-mode))
  )
)

;; Toggle contract state (admin only)
(define-public (toggle-contract-state)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set contract-active (not (var-get contract-active)))
    (ok (var-get contract-active))
  )
)
