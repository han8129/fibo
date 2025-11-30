;; fibo/src/use-cases/compute-fibonacci.rkt
#lang racket/base

(require racket/contract)
(require "../interfaces/cache-repository.rkt")

(provide
 (contract-out
  [compute-fibonacci
   (-> exact-nonnegative-integer?
       cache-repo?
       (values exact-integer? boolean?))]))

;; ------------------------------------------------------------------
;; Fully cache-aware, top-down memoized Fibonacci
;; ------------------------------------------------------------------
(define (compute-fibonacci n repo)
  (unless (exact-nonnegative-integer? n)
    (raise-argument-error 'compute-fibonacci "exact-nonnegative-integer?" n))

  ;; Inner memoized function — checks cache on every call
  (define (fib k)
    (define cached (cache-get repo k))
    (if cached
        cached
        (let ([result
               (cond
                 [(= k 0) 0]
                 [(= k 1) 1]
                 [else (+ (fib (- k 1))
                          (fib (- k 2)))])])
          (cache-set! repo k result)
          result)))

  ;; Top-level cache check with accurate hit/miss reporting
  (define cached (cache-get repo n))
  (if cached
      (begin
        (printf "Cache HIT for fib(~a)\n" n)
        (values cached #t))
      (begin
        (printf "Cache MISS for fib(~a) → computing\n" n)
        (let ([result (fib n)])
          (values result #f)))))
