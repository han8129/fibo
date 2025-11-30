;; fibo/src/interfaces/web-controller.rkt
#lang racket/base

(require web-server/http
         web-server/http/bindings
         web-server/http/request-structs   ; ← provides url-path
         net/url
         json
         racket/async-channel
         racket/match
         "../use-cases/compute-fibonacci.rkt"
         "../interfaces/cache-repository.rkt")

(provide fib-handler root-handler status-handler)

;; In-memory store for background computations: id → async-channel
(define computations (make-hash))

;; ------------------------------------------------------------------
;; /fib endpoint — synchronous for small n, async for big n
;; ------------------------------------------------------------------

(define (fib-handler req cache-repo)
  (define n
    (let* ([binds (request-bindings/raw req)]
           [b     (bindings-assq #"n" binds)])
      (and b
           (let ([s (bytes->string/utf-8 (binding:form-value b))])
             (let ([num (string->number s)])
               (and (exact-nonnegative-integer? num) num))))))

  (cond
    ;; 1. Invalid input
    [(not n)
     (response/jsexpr #:code 400
       (hasheq 'error "Invalid or missing 'n' — must be non-negative integer"))]

    ;; 2. Cache HIT — return immediately (even if n is 1,000,000!)
    [(cache-get cache-repo n)
     => (λ (value)
          (printf "Cache HIT for fib(~a) — instant response\n" n)
          (response/jsexpr #:code 200
            (hasheq 'n       n
                    'fib     value
                    'cached  #t
                    'source  "cache")))]

    ;; 3. Cache MISS + large n → async background job
    [(> n 1000)
     (define job-id (format "fib-~a" (gensym)))
     (define result-ch (make-async-channel))
     (hash-set! computations job-id result-ch)

     (thread
      (λ ()
        (with-handlers ([exn? (λ (ex)
                                (async-channel-put result-ch
                                  (hasheq 'error "computation failed"
                                          'details (exn-message ex))))])
          (let-values ([(value cached?) (compute-fibonacci n cache-repo)])
            (async-channel-put result-ch
              (hasheq 'n       n
                      'fib     value
                      'cached  cached?
                      'source  (if cached? "cache" "computed")))))
        (hash-remove! computations job-id)))

     (response/jsexpr #:code 202
       (hasheq 'status   "processing"
               'job-id   job-id
               'poll-url (format "/status/~a" job-id)
               'message  (format "Computing fib(~a) in background…" n)))]

    ;; 4. Cache MISS + small n → compute synchronously (fast)
    [else
     (let-values ([(value cached?) (compute-fibonacci n cache-repo)])
       (response/jsexpr #:code 200
         (hasheq 'n       n
                 'fib     value
                 'cached  cached?
                 'source  (if cached? "cache" "computed"))))]))

;; ------------------------------------------------------------------
;; /status/<job-id>  –  simple, reliable string parsing
;; ------------------------------------------------------------------
;; ────────────────────────────── /status/<job-id> ──────────────────────────────
(define (status-handler req)
  (match (url-path (request-uri req))
    ;; Matches exactly: /status/<some-id>
    [(list (path/param "status" '())          ; first segment: "status"
           (path/param job-id   '()))         ; second segment: the job ID
     (define ch (hash-ref computations job-id #f))

     (cond
       [(not ch)
        (response/jsexpr #:code 404
          (hasheq 'error "Job not found or expired"))]

       [(async-channel-try-get ch)
        => (λ (result)
             (hash-remove! computations job-id)   ; cleanup
             (response/jsexpr #:code 200 result))]

       [else
        (response/jsexpr #:code 202
          (hasheq 'status   "computing"
                  'job-id   job-id
                  'message  "Still computing… poll again"))])]

    ;; Anything else → 400
    [_ (response/jsexpr #:code 400
         (hasheq 'error "Invalid status URL — expected /status/<id>"))]))

;; ------------------------------------------------------------------
;; Root page
;; ------------------------------------------------------------------
(define (root-handler req)
  (response/xexpr
   '(html
     (head (title "Racket Fibonacci – Non-blocking"))
     (body
      (h1 "Fibonacci Server")
      (p "Fully non-blocking for huge numbers!")
      (form ([action "/fib"] [method "get"])
            "n = " (input ([type "text"] [name "n"] [value "100000"]))
            (input ([type "submit"] [value "Go"])))
      (hr)
      (p "Examples: "
         (a ([href "/fib?n=42"]) "fib(42) – instant")
         " | "
         (a ([href "/fib?n=200000"]) "fib(200000) – async + poll"))))))
