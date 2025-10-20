;; Financial Audit Generator Smart Contract
;; Generates audit reports and compliance documentation
;; Provides automated regulatory reporting and compliance monitoring

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u800))
(define-constant ERR-NOT-FOUND (err u801))
(define-constant ERR-INVALID-INPUT (err u802))
(define-constant ERR-ALREADY-EXISTS (err u803))
(define-constant ERR-REPORT-GENERATION-FAILED (err u804))

;; Data Variables
(define-data-var total-reports-generated uint u0)
(define-data-var total-compliance-checks uint u0)
(define-data-var contract-active bool true)
(define-data-var reporting-active bool true)

;; Data Maps

;; Audit reports: report-id -> report details
(define-map audit-reports
  { report-id: (string-ascii 64) }
  {
    institution-id: (string-ascii 64),
    report-type: (string-ascii 32),
    reporting-period: uint,
    generation-date: uint,
    report-status: (string-ascii 20),
    compliance-score: uint,
    total-transactions: uint,
    flagged-transactions: uint,
    regulatory-framework: (string-ascii 64)
  }
)

;; Compliance schedules: schedule-id -> schedule details
(define-map compliance-schedules
  { schedule-id: (string-ascii 64) }
  {
    institution-id: (string-ascii 64),
    check-frequency: uint,
    next-check-date: uint,
    regulations: (string-ascii 256),
    auto-generate-reports: bool,
    notification-enabled: bool,
    schedule-status: (string-ascii 20)
  }
)

;; Compliance alerts: alert-id -> alert details
(define-map compliance-alerts
  { alert-id: (string-ascii 64) }
  {
    institution-id: (string-ascii 64),
    alert-type: (string-ascii 32),
    severity-level: (string-ascii 16),
    violation-description: (string-ascii 256),
    affected-accounts: (string-ascii 256),
    detection-date: uint,
    resolution-status: (string-ascii 20),
    regulatory-impact: uint
  }
)

;; Regulatory templates: template-id -> template details
(define-map regulatory-templates
  { template-id: (string-ascii 64) }
  {
    jurisdiction: (string-ascii 64),
    regulation-name: (string-ascii 128),
    template-version: (string-ascii 16),
    required-fields: (string-ascii 256),
    reporting-frequency: uint,
    template-status: (string-ascii 20)
  }
)

;; Audit findings: {report-id, finding-id} -> finding details
(define-map audit-findings
  { report-id: (string-ascii 64), finding-id: (string-ascii 64) }
  {
    finding-type: (string-ascii 32),
    severity: (string-ascii 16),
    description: (string-ascii 256),
    affected-transactions: (string-ascii 256),
    recommendation: (string-ascii 256),
    remediation-deadline: uint,
    finding-status: (string-ascii 20)
  }
)

;; Report exports: export-id -> export details
(define-map report-exports
  { export-id: (string-ascii 64) }
  {
    report-id: (string-ascii 64),
    export-format: (string-ascii 16),
    jurisdiction: (string-ascii 64),
    export-date: uint,
    file-hash: (string-ascii 64),
    export-status: (string-ascii 20)
  }
)

;; Public Functions

;; Generate comprehensive audit report
(define-public (generate-audit-report (report-id (string-ascii 64)) (institution-id (string-ascii 64)) (report-type (string-ascii 32)) (period uint) (total-tx uint) (flagged-tx uint) (regulatory-framework (string-ascii 64)))
  (let (
    (compliance-score (calculate-compliance-score total-tx flagged-tx))
  )
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (var-get reporting-active) ERR-UNAUTHORIZED)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? audit-reports {report-id: report-id})) ERR-ALREADY-EXISTS)
    (asserts! (> total-tx u0) ERR-INVALID-INPUT)
    
    (map-set audit-reports
      {report-id: report-id}
      {
        institution-id: institution-id,
        report-type: report-type,
        reporting-period: period,
        generation-date: block-height,
        report-status: "generated",
        compliance-score: compliance-score,
        total-transactions: total-tx,
        flagged-transactions: flagged-tx,
        regulatory-framework: regulatory-framework
      }
    )
    
    (var-set total-reports-generated (+ (var-get total-reports-generated) u1))
    (ok compliance-score)
  )
)

;; Schedule compliance check
(define-public (schedule-compliance-check (schedule-id (string-ascii 64)) (institution-id (string-ascii 64)) (frequency uint) (regulations (string-ascii 256)) (auto-generate bool))
  (begin
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? compliance-schedules {schedule-id: schedule-id})) ERR-ALREADY-EXISTS)
    (asserts! (> frequency u0) ERR-INVALID-INPUT)
    
    (map-set compliance-schedules
      {schedule-id: schedule-id}
      {
        institution-id: institution-id,
        check-frequency: frequency,
        next-check-date: (+ block-height frequency),
        regulations: regulations,
        auto-generate-reports: auto-generate,
        notification-enabled: true,
        schedule-status: "active"
      }
    )
    
    (ok true)
  )
)

;; Trigger compliance alert
(define-public (trigger-compliance-alert (alert-id (string-ascii 64)) (institution-id (string-ascii 64)) (alert-type (string-ascii 32)) (severity (string-ascii 16)) (violation-description (string-ascii 256)) (affected-accounts (string-ascii 256)) (regulatory-impact uint))
  (begin
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? compliance-alerts {alert-id: alert-id})) ERR-ALREADY-EXISTS)
    
    (map-set compliance-alerts
      {alert-id: alert-id}
      {
        institution-id: institution-id,
        alert-type: alert-type,
        severity-level: severity,
        violation-description: violation-description,
        affected-accounts: affected-accounts,
        detection-date: block-height,
        resolution-status: "open",
        regulatory-impact: regulatory-impact
      }
    )
    
    (ok true)
  )
)

;; Create regulatory template
(define-public (create-regulatory-template (template-id (string-ascii 64)) (jurisdiction (string-ascii 64)) (regulation-name (string-ascii 128)) (template-version (string-ascii 16)) (required-fields (string-ascii 256)) (frequency uint))
  (begin
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? regulatory-templates {template-id: template-id})) ERR-ALREADY-EXISTS)
    
    (map-set regulatory-templates
      {template-id: template-id}
      {
        jurisdiction: jurisdiction,
        regulation-name: regulation-name,
        template-version: template-version,
        required-fields: required-fields,
        reporting-frequency: frequency,
        template-status: "active"
      }
    )
    
    (ok true)
  )
)

;; Add audit finding to report
(define-public (add-audit-finding (report-id (string-ascii 64)) (finding-id (string-ascii 64)) (finding-type (string-ascii 32)) (severity (string-ascii 16)) (description (string-ascii 256)) (affected-tx (string-ascii 256)) (recommendation (string-ascii 256)) (deadline uint))
  (let (
    (report-info (unwrap! (map-get? audit-reports {report-id: report-id}) ERR-NOT-FOUND))
  )
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? audit-findings {report-id: report-id, finding-id: finding-id})) ERR-ALREADY-EXISTS)
    
    (map-set audit-findings
      {report-id: report-id, finding-id: finding-id}
      {
        finding-type: finding-type,
        severity: severity,
        description: description,
        affected-transactions: affected-tx,
        recommendation: recommendation,
        remediation-deadline: deadline,
        finding-status: "open"
      }
    )
    
    (ok true)
  )
)

;; Export regulatory report
(define-public (export-regulatory-report (export-id (string-ascii 64)) (report-id (string-ascii 64)) (export-format (string-ascii 16)) (jurisdiction (string-ascii 64)) (file-hash (string-ascii 64)))
  (let (
    (report-info (unwrap! (map-get? audit-reports {report-id: report-id}) ERR-NOT-FOUND))
  )
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    
    (map-set report-exports
      {export-id: export-id}
      {
        report-id: report-id,
        export-format: export-format,
        jurisdiction: jurisdiction,
        export-date: block-height,
        file-hash: file-hash,
        export-status: "completed"
      }
    )
    
    (ok true)
  )
)

;; Execute scheduled compliance check
(define-public (execute-compliance-check (schedule-id (string-ascii 64)) (compliance-result uint) (violations-found uint))
  (let (
    (schedule-info (unwrap! (map-get? compliance-schedules {schedule-id: schedule-id}) ERR-NOT-FOUND))
  )
    (asserts! (var-get contract-active) ERR-UNAUTHORIZED)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (<= compliance-result u100) ERR-INVALID-INPUT)
    
    ;; Update next check date
    (map-set compliance-schedules
      {schedule-id: schedule-id}
      (merge schedule-info {
        next-check-date: (+ block-height (get check-frequency schedule-info))
      })
    )
    
    (var-set total-compliance-checks (+ (var-get total-compliance-checks) u1))
    (ok compliance-result)
  )
)

;; Read-only Functions

;; Get audit report
(define-read-only (get-audit-report (report-id (string-ascii 64)))
  (map-get? audit-reports {report-id: report-id})
)

;; Get compliance schedule
(define-read-only (get-compliance-schedule (schedule-id (string-ascii 64)))
  (map-get? compliance-schedules {schedule-id: schedule-id})
)

;; Get compliance alert
(define-read-only (get-compliance-alert (alert-id (string-ascii 64)))
  (map-get? compliance-alerts {alert-id: alert-id})
)

;; Get regulatory template
(define-read-only (get-regulatory-template (template-id (string-ascii 64)))
  (map-get? regulatory-templates {template-id: template-id})
)

;; Get audit finding
(define-read-only (get-audit-finding (report-id (string-ascii 64)) (finding-id (string-ascii 64)))
  (map-get? audit-findings {report-id: report-id, finding-id: finding-id})
)

;; Get report export
(define-read-only (get-report-export (export-id (string-ascii 64)))
  (map-get? report-exports {export-id: export-id})
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-reports: (var-get total-reports-generated),
    total-compliance-checks: (var-get total-compliance-checks),
    contract-active: (var-get contract-active),
    reporting-active: (var-get reporting-active)
  }
)

;; Private Functions

;; Helper function to get minimum of two values
(define-private (min-uint (a uint) (b uint))
  (if (< a b) a b)
)

;; Calculate compliance score based on transaction analysis
(define-private (calculate-compliance-score (total-transactions uint) (flagged-transactions uint))
  (if (> total-transactions u0)
    (let (
      (clean-transactions (- total-transactions flagged-transactions))
      (compliance-ratio (/ (* clean-transactions u100) total-transactions))
    )
      (min-uint compliance-ratio u100)
    )
    u100
  )
)

;; Toggle reporting active state (admin only)
(define-public (toggle-reporting-state)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set reporting-active (not (var-get reporting-active)))
    (ok (var-get reporting-active))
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
