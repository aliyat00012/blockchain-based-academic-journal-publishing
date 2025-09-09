;; Publication Registry Smart Contract
;; Permanent registry for academic publications with immutable records
;; Handles publication metadata, citations, DOI assignment, and access control

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant MAX_AUTHORS u10) ;; Maximum authors per publication
(define-constant MIN_TITLE_LENGTH u10) ;; Minimum title length
(define-constant MAX_ABSTRACT_LENGTH u2000) ;; Maximum abstract length
(define-constant DOI_PREFIX "10.blockchain/")

;; Error constants
(define-constant ERR_UNAUTHORIZED (err u8001))
(define-constant ERR_INVALID_PUBLICATION (err u8002))
(define-constant ERR_PUBLICATION_EXISTS (err u8003))
(define-constant ERR_PUBLICATION_NOT_FOUND (err u8004))
(define-constant ERR_INVALID_AUTHOR (err u8005))
(define-constant ERR_VERSION_CONFLICT (err u8006))
(define-constant ERR_ACCESS_DENIED (err u8007))
(define-constant ERR_INVALID_CITATION (err u8008))

;; Data Variables
(define-data-var next-publication-id uint u1)
(define-data-var total-publications uint u0)
(define-data-var total-citations uint u0)
(define-data-var next-doi-counter uint u1)

;; Publication registry with comprehensive metadata
(define-map publications uint {
    title: (string-ascii 200),
    abstract: (string-ascii 2000),
    authors: (list 10 principal),
    corresponding-author: principal,
    discipline: (string-ascii 50),
    keywords: (list 10 (string-ascii 30)),
    publication-type: (string-ascii 30), ;; "article", "review", "case-study", "report"
    content-hash: (string-ascii 64), ;; IPFS hash or similar
    submission-date: uint,
    publication-date: uint,
    doi: (string-ascii 50),
    version: uint,
    status: (string-ascii 20), ;; "submitted", "under-review", "published", "retracted"
    license: (string-ascii 30), ;; "CC-BY", "CC-BY-SA", "MIT", etc.
    journal: (string-ascii 100),
    volume: uint,
    issue: uint,
    pages: (string-ascii 20)
})

;; Author contribution tracking
(define-map author-contributions {
    publication-id: uint,
    author: principal
} {
    contribution-type: (list 5 (string-ascii 30)), ;; "conceptualization", "methodology", "analysis", etc.
    contribution-percentage: uint,
    order-in-authorship: uint,
    verified: bool
})

;; Citation network
(define-map citations {
    citing-publication: uint,
    cited-publication: uint
} {
    citation-context: (string-ascii 200),
    citation-date: uint,
    citation-type: (string-ascii 20), ;; "direct", "supportive", "contrasting"
    page-reference: (string-ascii 20)
})

;; Publication metrics
(define-map publication-metrics uint {
    total-citations: uint,
    h-index-contribution: uint,
    download-count: uint,
    view-count: uint,
    social-mentions: uint,
    last-metrics-update: uint,
    impact-score: uint
})

;; Version control
(define-map publication-versions {
    publication-id: uint,
    version: uint
} {
    content-hash: (string-ascii 64),
    version-date: uint,
    change-summary: (string-ascii 500),
    previous-version: uint,
    approved-by: principal
})

;; Publication access control
(define-map access-permissions uint {
    is-open-access: bool,
    embargo-end-date: uint,
    institutional-access: (list 20 principal),
    subscription-required: bool,
    download-fee: uint
})

;; Journal and venue information
(define-map journals (string-ascii 100) {
    issn: (string-ascii 20),
    publisher: (string-ascii 100),
    impact-factor: uint,
    discipline: (string-ascii 50),
    open-access: bool,
    peer-reviewed: bool,
    established-date: uint
})

;; Research data links
(define-map research-data uint {
    publication-id: uint,
    data-repository: (string-ascii 100),
    data-doi: (string-ascii 50),
    data-type: (string-ascii 30),
    access-level: (string-ascii 20), ;; "open", "restricted", "private"
    data-size: uint
})

;; Supplementary materials
(define-map supplementary-materials uint {
    publication-id: uint,
    material-type: (string-ascii 30), ;; "code", "data", "video", "appendix"
    storage-hash: (string-ascii 64),
    description: (string-ascii 200),
    file-size: uint
})

;; Data counters
(define-data-var research-data-counter uint u0)
(define-data-var supplementary-counter uint u0)

;; Private Functions

;; Generate DOI for publication
(define-private (generate-doi)
    (let (
        (doi-number (var-get next-doi-counter))
    )
        (var-set next-doi-counter (+ doi-number u1))
        ;; Simplified DOI generation - in production would use proper formatting
        DOI_PREFIX
    )
)

;; Validate publication metadata
(define-private (validate-publication-data 
    (title (string-ascii 200))
    (abstract (string-ascii 2000))
    (authors (list 10 principal))
)
    (and 
        (>= (len title) MIN_TITLE_LENGTH)
        (<= (len abstract) MAX_ABSTRACT_LENGTH)
        (> (len authors) u0)
        (<= (len authors) MAX_AUTHORS)
    )
)

;; Calculate publication impact score
(define-private (calculate-impact-score (publication-id uint))
    (match (map-get? publication-metrics publication-id)
        metrics
        (let (
            (citation-count (get total-citations metrics))
            (downloads (get download-count metrics))
            (social (get social-mentions metrics))
        )
            ;; Simplified impact calculation
            (+ (* citation-count u10) (+ (/ downloads u100) social))
        )
        u0
    )
)

;; Public Functions

;; Submit publication for registry
(define-public (submit-publication 
    (title (string-ascii 200))
    (abstract (string-ascii 2000))
    (authors (list 10 principal))
    (discipline (string-ascii 50))
    (keywords (list 10 (string-ascii 30)))
    (publication-type (string-ascii 30))
    (content-hash (string-ascii 64))
    (journal (string-ascii 100))
)
    (let (
        (publication-id (var-get next-publication-id))
        (doi (generate-doi))
    )
        ;; Validation
        (asserts! (validate-publication-data title abstract authors) ERR_INVALID_PUBLICATION)
        (asserts! (> (len discipline) u0) ERR_INVALID_PUBLICATION)
        
        ;; Create publication record
        (map-set publications publication-id {
            title: title,
            abstract: abstract,
            authors: authors,
            corresponding-author: tx-sender,
            discipline: discipline,
            keywords: keywords,
            publication-type: publication-type,
            content-hash: content-hash,
            submission-date: block-height,
            publication-date: u0,
            doi: doi,
            version: u1,
            status: "submitted",
            license: "CC-BY",
            journal: journal,
            volume: u0,
            issue: u0,
            pages: ""
        })
        
        ;; Initialize metrics
        (map-set publication-metrics publication-id {
            total-citations: u0,
            h-index-contribution: u0,
            download-count: u0,
            view-count: u0,
            social-mentions: u0,
            last-metrics-update: block-height,
            impact-score: u0
        })
        
        ;; Set access permissions (default open access)
        (map-set access-permissions publication-id {
            is-open-access: true,
            embargo-end-date: u0,
            institutional-access: (list),
            subscription-required: false,
            download-fee: u0
        })
        
        ;; Initialize author contributions (simplified - would iterate through authors in production)
        (let (
            (author-count (len authors))
            (contribution-pct (if (> author-count u0) (/ u100 author-count) u0))
        )
            ;; Would set up author contributions for each author
            true
        )
        
        ;; Update counters
        (var-set next-publication-id (+ publication-id u1))
        (var-set total-publications (+ (var-get total-publications) u1))
        
        (ok publication-id)
    )
)

;; Publish accepted paper
(define-public (publish-paper 
    (publication-id uint)
    (volume uint)
    (issue uint)
    (pages (string-ascii 20))
)
    (let (
        (publication (unwrap! (map-get? publications publication-id) ERR_PUBLICATION_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status publication) "submitted") ERR_INVALID_PUBLICATION)
        
        ;; Update publication status
        (map-set publications publication-id
            (merge publication {
                publication-date: block-height,
                status: "published",
                volume: volume,
                issue: issue,
                pages: pages
            })
        )
        
        (ok true)
    )
)

;; Add citation link between publications
(define-public (add-citation 
    (citing-publication-id uint)
    (cited-publication-id uint)
    (citation-context (string-ascii 200))
    (citation-type (string-ascii 20))
)
    (let (
        (citation-key { citing-publication: citing-publication-id, cited-publication: cited-publication-id })
    )
        ;; Validation
        (asserts! (is-some (map-get? publications citing-publication-id)) ERR_PUBLICATION_NOT_FOUND)
        (asserts! (is-some (map-get? publications cited-publication-id)) ERR_PUBLICATION_NOT_FOUND)
        (asserts! (not (is-eq citing-publication-id cited-publication-id)) ERR_INVALID_CITATION)
        
        ;; Add citation
        (map-set citations citation-key {
            citation-context: citation-context,
            citation-date: block-height,
            citation-type: citation-type,
            page-reference: ""
        })
        
        ;; Update metrics for cited publication
        (match (map-get? publication-metrics cited-publication-id)
            metrics
            (let (
                (new-citation-count (+ (get total-citations metrics) u1))
                (new-impact-score (calculate-impact-score cited-publication-id))
            )
                (map-set publication-metrics cited-publication-id
                    (merge metrics {
                        total-citations: new-citation-count,
                        impact-score: new-impact-score,
                        last-metrics-update: block-height
                    })
                )
            )
            false
        )
        
        (var-set total-citations (+ (var-get total-citations) u1))
        (ok true)
    )
)

;; Update publication version
(define-public (update-publication-version 
    (publication-id uint)
    (new-content-hash (string-ascii 64))
    (change-summary (string-ascii 500))
)
    (let (
        (publication (unwrap! (map-get? publications publication-id) ERR_PUBLICATION_NOT_FOUND))
        (current-version (get version publication))
        (new-version (+ current-version u1))
    )
        ;; Validation
        (asserts! (is-eq tx-sender (get corresponding-author publication)) ERR_UNAUTHORIZED)
        
        ;; Record version history
        (map-set publication-versions {
            publication-id: publication-id,
            version: current-version
        } {
            content-hash: (get content-hash publication),
            version-date: (get publication-date publication),
            change-summary: "Previous version",
            previous-version: (if (> current-version u1) (- current-version u1) u0),
            approved-by: tx-sender
        })
        
        ;; Update publication with new version
        (map-set publications publication-id
            (merge publication {
                content-hash: new-content-hash,
                version: new-version
            })
        )
        
        ;; Record new version
        (map-set publication-versions {
            publication-id: publication-id,
            version: new-version
        } {
            content-hash: new-content-hash,
            version-date: block-height,
            change-summary: change-summary,
            previous-version: current-version,
            approved-by: tx-sender
        })
        
        (ok new-version)
    )
)

;; Add research data reference
(define-public (add-research-data 
    (publication-id uint)
    (data-repository (string-ascii 100))
    (data-doi (string-ascii 50))
    (data-type (string-ascii 30))
    (access-level (string-ascii 20))
)
    (let (
        (data-id (+ (var-get research-data-counter) u1))
    )
        (asserts! (is-some (map-get? publications publication-id)) ERR_PUBLICATION_NOT_FOUND)
        
        (map-set research-data data-id {
            publication-id: publication-id,
            data-repository: data-repository,
            data-doi: data-doi,
            data-type: data-type,
            access-level: access-level,
            data-size: u0
        })
        
        (var-set research-data-counter data-id)
        (ok data-id)
    )
)

;; Register journal
(define-public (register-journal 
    (journal-name (string-ascii 100))
    (issn (string-ascii 20))
    (publisher (string-ascii 100))
    (discipline (string-ascii 50))
    (open-access bool)
)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        
        (map-set journals journal-name {
            issn: issn,
            publisher: publisher,
            impact-factor: u0,
            discipline: discipline,
            open-access: open-access,
            peer-reviewed: true,
            established-date: block-height
        })
        
        (ok true)
    )
)

;; Read-only Functions

;; Get publication details
(define-read-only (get-publication (publication-id uint))
    (map-get? publications publication-id)
)

;; Get publication metrics
(define-read-only (get-publication-metrics (publication-id uint))
    (map-get? publication-metrics publication-id)
)

;; Get citations for publication
(define-read-only (get-citation-info (citing-publication uint) (cited-publication uint))
    (map-get? citations { citing-publication: citing-publication, cited-publication: cited-publication })
)

;; Get author contributions
(define-read-only (get-author-contribution (publication-id uint) (author principal))
    (map-get? author-contributions { publication-id: publication-id, author: author })
)

;; Get publication version info
(define-read-only (get-version-info (publication-id uint) (version uint))
    (map-get? publication-versions { publication-id: publication-id, version: version })
)

;; Get journal information
(define-read-only (get-journal-info (journal-name (string-ascii 100)))
    (map-get? journals journal-name)
)

;; Get system statistics
(define-read-only (get-registry-stats)
    {
        total-publications: (var-get total-publications),
        total-citations: (var-get total-citations),
        next-publication-id: (var-get next-publication-id)
    }
)

