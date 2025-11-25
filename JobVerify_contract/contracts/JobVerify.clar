;; title: JobVerify
;; version: 1.0.0
;; summary: Proves employment status or income bracket without disclosing employer, salary, or job title
;; description: A privacy-preserving employment verification system that allows authorized verifiers
;;              to issue verifiable credentials about employment status and income brackets without
;;              revealing sensitive personal information.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_PARAMS (err u103))
(define-constant ERR_EXPIRED (err u104))

;; Income bracket constants (annual income ranges in USD)
(define-constant BRACKET_0_30K u1)
(define-constant BRACKET_30K_60K u2)
(define-constant BRACKET_60K_100K u3)
(define-constant BRACKET_100K_150K u4)
(define-constant BRACKET_150K_PLUS u5)

;; Employment status constants
(define-constant STATUS_EMPLOYED u1)
(define-constant STATUS_SELF_EMPLOYED u2)
(define-constant STATUS_CONTRACTOR u3)

;; data vars
;;
(define-data-var contract-owner principal CONTRACT_OWNER)

;; data maps
;;

;; Map of authorized verifiers (e.g., HR systems, payroll services, government agencies)
(define-map authorized-verifiers
    principal
    {
        name: (string-ascii 100),
        active: bool,
        verified-count: uint
    }
)

;; Map of employment credentials
(define-map employment-credentials
    principal  ;; user's principal
    {
        employment-status: uint,
        income-bracket: uint,
        verified-by: principal,
        issued-at: uint,
        expires-at: uint,
        is-active: bool
    }
)

;; Map to track credential history (for revocations and updates)
(define-map credential-versions
    { user: principal, version: uint }
    {
        employment-status: uint,
        income-bracket: uint,
        verified-by: principal,
        issued-at: uint,
        revoked-at: (optional uint)
    }
)

;; Track version count per user
(define-map user-version-count principal uint)

;; public functions
;;

;; Add a new authorized verifier (only contract owner)
(define-public (add-verifier (verifier principal) (name (string-ascii 100)))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)
        (asserts! (is-none (map-get? authorized-verifiers verifier)) ERR_ALREADY_EXISTS)
        (ok (map-set authorized-verifiers verifier {
            name: name,
            active: true,
            verified-count: u0
        }))
    )
)

;; Remove or deactivate a verifier (only contract owner)
(define-public (deactivate-verifier (verifier principal))
    (let (
        (verifier-data (unwrap! (map-get? authorized-verifiers verifier) ERR_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)
        (ok (map-set authorized-verifiers verifier
            (merge verifier-data { active: false })
        ))
    )
)

;; Issue or update an employment credential (only authorized verifiers)
(define-public (issue-credential
    (user principal)
    (employment-status uint)
    (income-bracket uint)
    (validity-period uint)  ;; in blocks
)
    (let (
        (verifier-data (unwrap! (map-get? authorized-verifiers tx-sender) ERR_UNAUTHORIZED))
        (version (default-to u0 (map-get? user-version-count user)))
        (new-version (+ version u1))
    )
        ;; Verify the verifier is active
        (asserts! (get active verifier-data) ERR_UNAUTHORIZED)

        ;; Validate parameters
        (asserts! (and
            (>= employment-status STATUS_EMPLOYED)
            (<= employment-status STATUS_CONTRACTOR)
        ) ERR_INVALID_PARAMS)

        (asserts! (and
            (>= income-bracket BRACKET_0_30K)
            (<= income-bracket BRACKET_150K_PLUS)
        ) ERR_INVALID_PARAMS)

        (asserts! (> validity-period u0) ERR_INVALID_PARAMS)

        ;; Store the credential
        (map-set employment-credentials user {
            employment-status: employment-status,
            income-bracket: income-bracket,
            verified-by: tx-sender,
            issued-at: stacks-block-height,
            expires-at: (+ stacks-block-height validity-period),
            is-active: true
        })

        ;; Store version history
        (map-set credential-versions { user: user, version: new-version } {
            employment-status: employment-status,
            income-bracket: income-bracket,
            verified-by: tx-sender,
            issued-at: stacks-block-height,
            revoked-at: none
        })

        ;; Update version count
        (map-set user-version-count user new-version)

        ;; Update verifier's verified count
        (map-set authorized-verifiers tx-sender
            (merge verifier-data { verified-count: (+ (get verified-count verifier-data) u1) })
        )

        (ok true)
    )
)

;; Revoke a credential (by verifier who issued it or contract owner)
(define-public (revoke-credential (user principal))
    (let (
        (credential (unwrap! (map-get? employment-credentials user) ERR_NOT_FOUND))
        (is-owner (is-eq tx-sender (var-get contract-owner)))
        (is-issuer (is-eq tx-sender (get verified-by credential)))
    )
        (asserts! (or is-owner is-issuer) ERR_UNAUTHORIZED)

        ;; Deactivate the credential
        (map-set employment-credentials user
            (merge credential { is-active: false })
        )

        ;; Mark the latest version as revoked
        (let (
            (version (default-to u0 (map-get? user-version-count user)))
        )
            (match (map-get? credential-versions { user: user, version: version })
                version-data (map-set credential-versions { user: user, version: version }
                    (merge version-data { revoked-at: (some stacks-block-height) })
                )
                true
            )
        )

        (ok true)
    )
)

;; User can voluntarily deactivate their own credential
(define-public (deactivate-my-credential)
    (let (
        (credential (unwrap! (map-get? employment-credentials tx-sender) ERR_NOT_FOUND))
    )
        (ok (map-set employment-credentials tx-sender
            (merge credential { is-active: false })
        ))
    )
)

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; read only functions
;;

;; Check if a user has a valid employment credential
(define-read-only (has-valid-credential (user principal))
    (match (map-get? employment-credentials user)
        credential (and
            (get is-active credential)
            (< stacks-block-height (get expires-at credential))
        )
        false
    )
)

;; Get employment status (without revealing other details)
(define-read-only (get-employment-status (user principal))
    (let (
        (credential (unwrap! (map-get? employment-credentials user) ERR_NOT_FOUND))
    )
        (asserts! (get is-active credential) ERR_NOT_FOUND)
        (asserts! (< stacks-block-height (get expires-at credential)) ERR_EXPIRED)
        (ok (get employment-status credential))
    )
)

;; Get income bracket (without revealing other details)
(define-read-only (get-income-bracket (user principal))
    (let (
        (credential (unwrap! (map-get? employment-credentials user) ERR_NOT_FOUND))
    )
        (asserts! (get is-active credential) ERR_NOT_FOUND)
        (asserts! (< stacks-block-height (get expires-at credential)) ERR_EXPIRED)
        (ok (get income-bracket credential))
    )
)

;; Get full credential info (user can share their own details)
(define-read-only (get-credential (user principal))
    (ok (map-get? employment-credentials user))
)

;; Check if a principal is an authorized verifier
(define-read-only (is-authorized-verifier (verifier principal))
    (match (map-get? authorized-verifiers verifier)
        verifier-data (get active verifier-data)
        false
    )
)

;; Get verifier info
(define-read-only (get-verifier-info (verifier principal))
    (ok (map-get? authorized-verifiers verifier))
)

;; Get credential history for a user
(define-read-only (get-credential-version (user principal) (version uint))
    (ok (map-get? credential-versions { user: user, version: version }))
)

;; Get current version count for a user
(define-read-only (get-version-count (user principal))
    (ok (default-to u0 (map-get? user-version-count user)))
)

;; Verify if income is above a certain bracket (privacy-preserving comparison)
(define-read-only (verify-income-above-bracket (user principal) (min-bracket uint))
    (let (
        (credential (unwrap! (map-get? employment-credentials user) ERR_NOT_FOUND))
    )
        (asserts! (get is-active credential) ERR_NOT_FOUND)
        (asserts! (< stacks-block-height (get expires-at credential)) ERR_EXPIRED)
        (ok (>= (get income-bracket credential) min-bracket))
    )
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok (var-get contract-owner))
)

;; private functions
;;
