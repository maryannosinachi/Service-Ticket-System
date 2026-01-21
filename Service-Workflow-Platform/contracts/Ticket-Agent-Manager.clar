;; Customer Support Ticket Management System Smart Contract
;; A decentralized smart contract for managing end-to-end customer support operations
;; including ticket lifecycle management, agent assignment, SLA tracking, escalation
;; workflows, customer satisfaction ratings, and self-service knowledge base functionality

;; Error constants for authorization and validation failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-TICKET-NOT-FOUND (err u101))
(define-constant ERR-INVALID-STATUS (err u102))
(define-constant ERR-TICKET-ALREADY-CLOSED (err u103))
(define-constant ERR-AGENT-NOT-FOUND (err u104))
(define-constant ERR-INVALID-PRIORITY (err u105))
(define-constant ERR-TICKET-ALREADY-ASSIGNED (err u106))
(define-constant ERR-INVALID-RATING (err u107))
(define-constant ERR-TICKET-NOT-CLOSED (err u108))
(define-constant ERR-ALREADY-RATED (err u109))
(define-constant ERR-INVALID-ESCALATION (err u110))
(define-constant ERR-TICKET-NOT-ASSIGNED (err u111))
(define-constant ERR-NO-RESPONSE-YET (err u112))
(define-constant ERR-INVALID-RESPONSE-INDEX (err u113))
(define-constant ERR-INVALID-INPUT (err u114))

;; Contract owner principal for administrative operations
(define-constant contract-administrator tx-sender)

;; Ticket status workflow constants
(define-constant STATUS-OPEN u1)
(define-constant STATUS-IN-PROGRESS u2)
(define-constant STATUS-RESOLVED u3)
(define-constant STATUS-CLOSED u4)

;; Priority level constants for SLA calculation
(define-constant PRIORITY-LOW u1)
(define-constant PRIORITY-MEDIUM u2)
(define-constant PRIORITY-HIGH u3)
(define-constant PRIORITY-CRITICAL u4)

;; Global counters for entity ID generation
(define-data-var ticket-id-counter uint u0)
(define-data-var agent-id-counter uint u0)
(define-data-var article-id-counter uint u0)

;; Primary ticket storage mapping
(define-map tickets
    uint
    {
        customer: principal,
        assigned-to: (optional principal),
        title: (string-ascii 100),
        description: (string-ascii 500),
        status: uint,
        priority: uint,
        created-at: uint,
        updated-at: uint,
        resolved-at: (optional uint),
        rating: (optional uint)
    }
)

;; Agent profile and performance tracking
(define-map agents
    principal
    {
        id: uint,
        name: (string-ascii 50),
        active: bool,
        tickets-resolved: uint,
        average-rating: uint,
        rating-count: uint
    }
)

;; Customer's ticket history list
(define-map customer-tickets
    principal
    (list 100 uint)
)

;; Agent's assigned ticket list
(define-map agent-tickets
    principal
    (list 100 uint)
)

;; Ticket conversation messages
(define-map ticket-messages
    uint
    (list 50 {
        author: principal,
        content: (string-ascii 500),
        timestamp: uint,
        from-agent: bool
    })
)

;; Escalation records for critical tickets
(define-map escalations
    uint
    {
        ticket-id: uint,
        requested-by: principal,
        reason: (string-ascii 300),
        created-at: uint,
        resolved: bool,
        resolved-at: (optional uint)
    }
)

;; Knowledge base article storage
(define-map articles
    uint
    {
        id: uint,
        title: (string-ascii 100),
        content: (string-ascii 1000),
        category: (string-ascii 50),
        author: principal,
        published-at: uint,
        views: uint,
        helpful-votes: uint
    }
)

;; SLA compliance tracking per ticket
(define-map sla-tracking
    uint
    {
        response-due: uint,
        resolution-due: uint,
        first-response: (optional uint),
        violated: bool
    }
)

;; Read-only function to retrieve ticket information
(define-read-only (get-ticket (ticket-id uint))
    (map-get? tickets ticket-id)
)

;; Read-only function to retrieve agent profile
(define-read-only (get-agent (agent-principal principal))
    (map-get? agents agent-principal)
)

;; Read-only function to get customer's ticket list
(define-read-only (get-customer-tickets (customer principal))
    (default-to (list) (map-get? customer-tickets customer))
)

;; Read-only function to get agent's workload
(define-read-only (get-agent-workload (agent principal))
    (default-to (list) (map-get? agent-tickets agent))
)

;; Read-only function to get total ticket count
(define-read-only (get-ticket-count)
    (var-get ticket-id-counter)
)

;; Read-only function to check if principal is an agent
(define-read-only (is-agent (principal-address principal))
    (is-some (map-get? agents principal-address))
)

;; Read-only function to check if principal is contract owner
(define-read-only (is-contract-owner (principal-address principal))
    (is-eq principal-address contract-administrator)
)

;; Read-only function to retrieve ticket conversation
(define-read-only (get-ticket-messages (ticket-id uint))
    (default-to (list) (map-get? ticket-messages ticket-id))
)

;; Read-only function to retrieve escalation information
(define-read-only (get-escalation (ticket-id uint))
    (map-get? escalations ticket-id)
)

;; Read-only function to retrieve knowledge base article
(define-read-only (get-article (article-id uint))
    (map-get? articles article-id)
)

;; Read-only function to retrieve SLA metrics
(define-read-only (get-sla-metrics (ticket-id uint))
    (map-get? sla-tracking ticket-id)
)

;; Read-only function to get total article count
(define-read-only (get-article-count)
    (var-get article-id-counter)
)

;; Private helper to validate status values
(define-private (is-valid-status (status-value uint))
    (or (is-eq status-value STATUS-OPEN)
        (or (is-eq status-value STATUS-IN-PROGRESS)
            (or (is-eq status-value STATUS-RESOLVED)
                (is-eq status-value STATUS-CLOSED))))
)

;; Private helper to validate priority values
(define-private (is-valid-priority (priority-value uint))
    (or (is-eq priority-value PRIORITY-LOW)
        (or (is-eq priority-value PRIORITY-MEDIUM)
            (or (is-eq priority-value PRIORITY-HIGH)
                (is-eq priority-value PRIORITY-CRITICAL))))
)

;; Private helper to check if string is not empty
(define-private (is-non-empty-string (text (string-ascii 1000)))
    (> (len text) u0)
)

;; Private helper to validate agent name length
(define-private (is-valid-agent-name (name (string-ascii 50)))
    (and (> (len name) u0) (<= (len name) u50))
)

;; Private helper to validate ticket title length
(define-private (is-valid-title (title (string-ascii 100)))
    (and (> (len title) u0) (<= (len title) u100))
)

;; Private helper to validate ticket description length
(define-private (is-valid-description (description (string-ascii 500)))
    (and (> (len description) u0) (<= (len description) u500))
)

;; Private helper to validate escalation reason length
(define-private (is-valid-escalation-reason (reason (string-ascii 300)))
    (and (> (len reason) u0) (<= (len reason) u300))
)

;; Private helper to validate message content length
(define-private (is-valid-message (message (string-ascii 500)))
    (and (> (len message) u0) (<= (len message) u500))
)

;; Private helper to validate article content length
(define-private (is-valid-article-content (content (string-ascii 1000)))
    (and (> (len content) u0) (<= (len content) u1000))
)

;; Private helper to validate article category length
(define-private (is-valid-category (category (string-ascii 50)))
    (and (> (len category) u0) (<= (len category) u50))
)

;; Private helper to add ticket to customer history
(define-private (add-to-customer-history (customer principal) (ticket-id uint))
    (let ((current-list (get-customer-tickets customer)))
        (map-set customer-tickets customer 
            (unwrap-panic (as-max-len? (append current-list ticket-id) u100)))
    )
)

;; Private helper to add ticket to agent workload
(define-private (add-to-agent-workload (agent principal) (ticket-id uint))
    (let ((current-list (get-agent-workload agent)))
        (map-set agent-tickets agent 
            (unwrap-panic (as-max-len? (append current-list ticket-id) u100)))
    )
)

;; Private helper to calculate SLA deadlines based on priority
(define-private (calculate-sla-deadlines (priority uint))
    (if (is-eq priority PRIORITY-CRITICAL)
        {response-hours: u6, resolution-hours: u24}
        (if (is-eq priority PRIORITY-HIGH)
            {response-hours: u12, resolution-hours: u48}
            (if (is-eq priority PRIORITY-MEDIUM)
                {response-hours: u24, resolution-hours: u72}
                {response-hours: u48, resolution-hours: u120}
            )
        )
    )
)

;; Public function to register a new support agent
(define-public (register-agent (agent-name (string-ascii 50)))
    (begin
        (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-agent-name agent-name) ERR-INVALID-INPUT)
        (let ((new-id (+ (var-get agent-id-counter) u1)))
            (map-set agents tx-sender {
                id: new-id,
                name: agent-name,
                active: true,
                tickets-resolved: u0,
                average-rating: u0,
                rating-count: u0
            })
            (var-set agent-id-counter new-id)
            (ok new-id)
        )
    )
)

;; Public function to create a new support ticket
(define-public (create-ticket (title (string-ascii 100)) (description (string-ascii 500)) (priority uint))
    (begin
        (asserts! (is-valid-title title) ERR-INVALID-INPUT)
        (asserts! (is-valid-description description) ERR-INVALID-INPUT)
        (asserts! (is-valid-priority priority) ERR-INVALID-PRIORITY)
        (let ((new-id (+ (var-get ticket-id-counter) u1))
              (sla-deadlines (calculate-sla-deadlines priority)))
            (map-set tickets new-id {
                customer: tx-sender,
                assigned-to: none,
                title: title,
                description: description,
                status: STATUS-OPEN,
                priority: priority,
                created-at: block-height,
                updated-at: block-height,
                resolved-at: none,
                rating: none
            })
            (map-set sla-tracking new-id {
                response-due: (+ block-height (get response-hours sla-deadlines)),
                resolution-due: (+ block-height (get resolution-hours sla-deadlines)),
                first-response: none,
                violated: false
            })
            (add-to-customer-history tx-sender new-id)
            (var-set ticket-id-counter new-id)
            (ok new-id)
        )
    )
)

;; Public function to assign a ticket to an agent
(define-public (assign-ticket (ticket-id uint) (agent principal))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND))
          (agent-profile (unwrap! (map-get? agents agent) ERR-AGENT-NOT-FOUND)))
        (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-none (get assigned-to ticket)) ERR-TICKET-ALREADY-ASSIGNED)
        (asserts! (get active agent-profile) ERR-AGENT-NOT-FOUND)
        (map-set tickets ticket-id (merge ticket {
            assigned-to: (some agent),
            status: STATUS-IN-PROGRESS,
            updated-at: block-height
        }))
        (add-to-agent-workload agent ticket-id)
        (ok true)
    )
)

;; Public function to update ticket status
(define-public (update-ticket-status (ticket-id uint) (new-status uint))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND)))
        (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
        (asserts! (or (is-eq tx-sender (get customer ticket))
                      (is-eq (some tx-sender) (get assigned-to ticket))
                      (is-contract-owner tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq (get status ticket) STATUS-CLOSED)) ERR-TICKET-ALREADY-CLOSED)
        (if (is-eq new-status STATUS-RESOLVED)
            (map-set tickets ticket-id (merge ticket {
                status: new-status,
                updated-at: block-height,
                resolved-at: (some block-height)
            }))
            (map-set tickets ticket-id (merge ticket {
                status: new-status,
                updated-at: block-height
            }))
        )
        (ok true)
    )
)

;; Public function to close a resolved ticket
(define-public (close-ticket (ticket-id uint))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND)))
        (asserts! (or (is-eq tx-sender (get customer ticket))
                      (is-contract-owner tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status ticket) STATUS-RESOLVED) ERR-INVALID-STATUS)
        (map-set tickets ticket-id (merge ticket {
            status: STATUS-CLOSED,
            updated-at: block-height
        }))
        (ok true)
    )
)

;; Public function to rate a closed ticket
(define-public (rate-ticket (ticket-id uint) (rating-value uint))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND))
          (agent (unwrap! (get assigned-to ticket) ERR-AGENT-NOT-FOUND))
          (agent-profile (unwrap! (map-get? agents agent) ERR-AGENT-NOT-FOUND)))
        (asserts! (is-eq tx-sender (get customer ticket)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status ticket) STATUS-CLOSED) ERR-TICKET-NOT-CLOSED)
        (asserts! (is-none (get rating ticket)) ERR-ALREADY-RATED)
        (asserts! (and (>= rating-value u1) (<= rating-value u5)) ERR-INVALID-RATING)
        (let ((new-rating-count (+ (get rating-count agent-profile) u1))
              (new-average (/ (+ (* (get average-rating agent-profile) (get rating-count agent-profile)) rating-value) new-rating-count)))
            (map-set tickets ticket-id (merge ticket {
                rating: (some rating-value),
                updated-at: block-height
            }))
            (map-set agents agent (merge agent-profile {
                tickets-resolved: (+ (get tickets-resolved agent-profile) u1),
                average-rating: new-average,
                rating-count: new-rating-count
            }))
            (ok true)
        )
    )
)

;; Public function to toggle agent active status
(define-public (toggle-agent-status (agent-principal principal))
    (let ((agent-profile (unwrap! (map-get? agents agent-principal) ERR-AGENT-NOT-FOUND)))
        (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-standard agent-principal) ERR-INVALID-INPUT)
        (map-set agents agent-principal (merge agent-profile {
            active: (not (get active agent-profile))
        }))
        (ok true)
    )
)

;; Public function to change ticket priority
(define-public (change-ticket-priority (ticket-id uint) (new-priority uint))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND)))
        (asserts! (is-valid-priority new-priority) ERR-INVALID-PRIORITY)
        (asserts! (or (is-contract-owner tx-sender)
                      (is-eq (some tx-sender) (get assigned-to ticket))) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq (get status ticket) STATUS-CLOSED)) ERR-TICKET-ALREADY-CLOSED)
        (map-set tickets ticket-id (merge ticket {
            priority: new-priority,
            updated-at: block-height
        }))
        (ok true)
    )
)

;; Public function to add a message to ticket conversation
(define-public (add-message (ticket-id uint) (message-text (string-ascii 500)))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND))
          (conversation (get-ticket-messages ticket-id))
          (sender-is-agent (is-agent tx-sender))
          (sla (unwrap! (map-get? sla-tracking ticket-id) ERR-TICKET-NOT-FOUND)))
        (asserts! (is-valid-message message-text) ERR-INVALID-INPUT)
        (asserts! (or (is-eq tx-sender (get customer ticket))
                      (is-eq (some tx-sender) (get assigned-to ticket))
                      (is-contract-owner tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq (get status ticket) STATUS-CLOSED)) ERR-TICKET-ALREADY-CLOSED)
        (let ((new-message {
                author: tx-sender,
                content: message-text,
                timestamp: block-height,
                from-agent: sender-is-agent
              }))
            (map-set ticket-messages ticket-id 
                (unwrap-panic (as-max-len? (append conversation new-message) u50)))
            (if (and sender-is-agent (is-none (get first-response sla)))
                (map-set sla-tracking ticket-id (merge sla {
                    first-response: (some block-height),
                    violated: (> block-height (get response-due sla))
                }))
                true
            )
            (ok true)
        )
    )
)

;; Public function to escalate a ticket
(define-public (escalate-ticket (ticket-id uint) (escalation-reason (string-ascii 300)))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND))
          (existing-escalation (map-get? escalations ticket-id)))
        (asserts! (is-valid-escalation-reason escalation-reason) ERR-INVALID-INPUT)
        (asserts! (is-none existing-escalation) ERR-INVALID-ESCALATION)
        (asserts! (or (is-eq tx-sender (get customer ticket))
                      (is-eq (some tx-sender) (get assigned-to ticket))) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-some (get assigned-to ticket)) ERR-TICKET-NOT-ASSIGNED)
        (asserts! (not (is-eq (get status ticket) STATUS-CLOSED)) ERR-TICKET-ALREADY-CLOSED)
        (map-set escalations ticket-id {
            ticket-id: ticket-id,
            requested-by: tx-sender,
            reason: escalation-reason,
            created-at: block-height,
            resolved: false,
            resolved-at: none
        })
        (map-set tickets ticket-id (merge ticket {
            priority: PRIORITY-CRITICAL,
            updated-at: block-height
        }))
        (ok true)
    )
)

;; Public function to resolve an escalation
(define-public (resolve-escalation (ticket-id uint))
    (let ((escalation (unwrap! (map-get? escalations ticket-id) ERR-TICKET-NOT-FOUND)))
        (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (get resolved escalation)) ERR-INVALID-ESCALATION)
        (map-set escalations ticket-id (merge escalation {
            resolved: true,
            resolved-at: (some block-height)
        }))
        (ok true)
    )
)

;; Public function to publish a knowledge base article
(define-public (publish-article (title (string-ascii 100)) (content (string-ascii 1000)) (category (string-ascii 50)))
    (begin
        (asserts! (or (is-agent tx-sender) (is-contract-owner tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-title title) ERR-INVALID-INPUT)
        (asserts! (is-valid-article-content content) ERR-INVALID-INPUT)
        (asserts! (is-valid-category category) ERR-INVALID-INPUT)
        (let ((new-id (+ (var-get article-id-counter) u1)))
            (map-set articles new-id {
                id: new-id,
                title: title,
                content: content,
                category: category,
                author: tx-sender,
                published-at: block-height,
                views: u0,
                helpful-votes: u0
            })
            (var-set article-id-counter new-id)
            (ok new-id)
        )
    )
)

;; Public function to track article views
(define-public (view-article (article-id uint))
    (let ((article (unwrap! (map-get? articles article-id) ERR-TICKET-NOT-FOUND)))
        (asserts! (> article-id u0) ERR-INVALID-INPUT)
        (asserts! (<= article-id (var-get article-id-counter)) ERR-TICKET-NOT-FOUND)
        (map-set articles article-id (merge article {
            views: (+ (get views article) u1)
        }))
        (ok true)
    )
)

;; Public function to vote an article as helpful
(define-public (vote-helpful (article-id uint))
    (let ((article (unwrap! (map-get? articles article-id) ERR-TICKET-NOT-FOUND)))
        (asserts! (> article-id u0) ERR-INVALID-INPUT)
        (asserts! (<= article-id (var-get article-id-counter)) ERR-TICKET-NOT-FOUND)
        (map-set articles article-id (merge article {
            helpful-votes: (+ (get helpful-votes article) u1)
        }))
        (ok true)
    )
)

;; Public function to check and update SLA compliance
(define-public (check-sla-compliance (ticket-id uint))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND))
          (sla (unwrap! (map-get? sla-tracking ticket-id) ERR-TICKET-NOT-FOUND)))
        (if (and (not (is-eq (get status ticket) STATUS-CLOSED))
                 (> block-height (get resolution-due sla)))
            (begin
                (map-set sla-tracking ticket-id (merge sla {
                    violated: true
                }))
                (ok true)
            )
            (ok false)
        )
    )
)